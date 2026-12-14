-- The Bellkeeper's Crypt. Arena 1, the Forgotten Guard: waves, then the spirit wakes the bell
-- mechanism, which opens the gate and raises the way across. Arena 2, the Chamber of Echoes:
-- waves, then the Echo Bell is rung to open the last door. Then the throne: the Bellkeeper.
-- Every gate only ever opens, so falling in battle can never lock anyone out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared.Config.Contracts)
local Actors = require(script.Parent.Parent.Services.Actors)

local TOLL_AT_ONCE = 2 -- never more than this many called creatures alive together

-- One wave, spread across the far side of a hall.
local function wave(run, kinds, centre: Vector3, bounds)
	local list = {}
	for i, kind in kinds do
		local position = centre + Vector3.new(8, 0, (i - (#kinds + 1) / 2) * 16)
		local actor = run:spawn(kind, position, bounds)
		actor.nextAttack += 0.8 + i * 0.7 -- never all at once
		table.insert(list, actor)
		run:fx({ kind = "burst", position = position + Vector3.new(0, 3, 0), color = Color3.fromRGB(190, 140, 255) })
	end
	return list
end

local function hall(run, waves, centre: Vector3, bounds, text: string)
	for i, kinds in waves do
		run:fx({ kind = "sound", name = "Growl" })
		local list = wave(run, kinds, centre, bounds)
		run:objective(`{text}  Wave {i} of {#waves}.`, centre)
		run:waitDefeated(list)
		task.wait(1.2) -- a breath between waves
	end
end

return function(run)
	local spec = Contracts[run.id]
	local D = run:layout("Crypt")
	local arena = run.arena
	local function past(x: number)
		run:waitPast(function(p)
			local q = run:localPos(p)
			return q.X > x and math.abs(q.Z) < 46
		end)
	end

	run:checkpoint(D.Arrive)
	run:giveSpirits()
	run:waitUntil(function()
		return next(run.inside) ~= nil
	end)
	run:say(spec.Lines.Enter)
	run:objective("Go in. The Forgotten Guard waits in the first hall.", D.Hall)
	past(16)
	hall(run, spec.Halls[1], D.Hall, D.HallBounds, "Clear the first hall.")

	run:objective("Command your spirit at the bell mechanism.", D.Socket)
	run:socket(D.Socket, 16)
	run:fx({ kind = "sound", name = "Bell" })
	arena.Gate.collapse()
	arena.Crossing.reveal(0.08)
	arena.SocketRing.Transparency = 1
	run:fx({ kind = "sound", name = "Rumble" })
	run:objective("The gate is open. Cross into the Chamber of Echoes.", D.Second)
	past(110)
	run:checkpoint(run:at(112, 0, 0))
	hall(run, spec.Halls[2], D.Second, D.SecondBounds, "Silence the Chamber of Echoes.")

	run:objective("Ring the Echo Bell to open the last door.", run:at(152, 0, -15))
	run:prompt(arena.EchoBell, "Ring", "Echo Bell")
	arena.BossDoor.collapse()
	run:fx({ kind = "sound", name = "Bell" })
	run:objective("The last door is open.", D.Boss)
	past(174)
	run:checkpoint(run:at(150, 0, 0))

	local boss = run:spawn(spec.Boss, D.Boss, D.BossBounds)
	boss.nextAttack += 3

	-- Keeper's Toll: a set list of helpers, each called once, a few alive at most.
	local called: { any } = {}
	local nextCall = 1
	local function alive(): number
		local n = 0
		for _, actor in called do
			if actor.alive then
				n += 1
			end
		end
		return n
	end
	local function dismiss()
		for _, actor in called do
			Actors.remove(actor)
		end
		table.clear(called)
		nextCall = 1
	end
	boss.canSummon = function()
		return nextCall <= #spec.Toll and alive() < TOLL_AT_ONCE
	end
	boss.summon = function()
		local kind = spec.Toll[nextCall]
		if not kind or not boss.alive then
			return
		end
		nextCall += 1
		local position = run:at(214, 0, if nextCall % 2 == 0 then 22 else -22)
		local actor = run:spawn(kind, position, D.BossBounds)
		actor.nextAttack += 1.5
		table.insert(called, actor)
		run:fx({ kind = "sound", name = "Bell" })
		run:fx({ kind = "burst", position = position + Vector3.new(0, 4, 0), color = Color3.fromRGB(255, 196, 90) })
	end
	boss.onReset = function()
		-- everyone fell: the fight starts over, helpers and all
		dismiss()
		boss.nextAttack += 2
	end

	run:fx({ kind = "music", name = "BossMusic" })
	run:fx({ kind = "sound", name = "Growl" })
	run:fx({ kind = "cinematic", from = run:at(178, 12, 20), to = run:at(204, 6, 0), time = 2.6 })
	run:say(spec.Lines.Boss)
	run:onCleanup(function()
		run:fx({ kind = "music", name = "VillageMusic" })
	end)
	local name = boss.root:GetAttribute("DisplayName")
	run:objective(`Defeat {name}. Step or dodge out of the red marks.`, D.Boss)

	local roused = false
	run:waitUntil(function()
		if not roused and boss.health <= boss.maxHealth / 2 then
			roused = true
			boss.phase, boss.pattern = 2, 0
			run:fx({ kind = "sound", name = "Rumble" })
			run:fx({ kind = "toast", text = `{name} is roused!` })
		elseif roused and boss.phase == 1 then
			roused = false -- the fight was reset
		end
		return not boss.alive
	end)

	dismiss()
	run:fx({ kind = "music", name = "VillageMusic" })
	run:fx({ kind = "sound", name = "Chime" })
	run:say(spec.Lines.Fall)
	arena.Chest.reveal(0)
	run:objective("Open the chest.", D.Chest)
	run:prompt(arena.ChestPart, "Open", "Dungeon chest")
	run:fx({ kind = "burst", position = D.Chest + Vector3.new(0, 4, 0), color = Color3.fromRGB(255, 214, 120) })
	run:fx({ kind = "sound", name = "Shimmer" })
	task.wait(0.8)
end
