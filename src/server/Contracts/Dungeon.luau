-- The three dungeons share one story shape: a hall of guardians, a broken way only your spirit
-- can raise, a second hall, then the boss and its chest. What differs is in Config/Contracts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared.Config.Contracts)
local Actors = require(script.Parent.Parent.Services.Actors)

-- Guardians stand spread across the hall ahead.
local function wave(run, kinds, centre: Vector3, bounds)
	local list = {}
	for i, kind in kinds do
		local row = (i - 1) % 2
		local position = centre + Vector3.new(row * 14 - 4, 0, (i - (#kinds + 1) / 2) * 9)
		local actor = run:spawn(kind, position, bounds)
		actor.nextAttack += i * 0.35
		table.insert(list, actor)
	end
	return list
end

return function(run)
	local spec = Contracts[run.id]
	local D = run:layout(run.id:sub(1, 1):upper() .. run.id:sub(2))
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
	run:objective("Go in. Guardians hold the first hall.", D.Hall)
	past(16)
	run:fx({ kind = "sound", name = "Growl" })
	local first = wave(run, spec.Waves[1], D.Hall, D.HallBounds)
	run:objective("Defeat the guardians of the first hall.", D.Hall)
	run:waitDefeated(first)

	run:objective("The way is broken. Command your spirit at the glowing ring.", D.Socket)
	run:socket(D.Socket, 16)
	arena.Crossing.reveal(0.08)
	arena.SocketRing.Transparency = 1
	run:fx({ kind = "sound", name = "Rumble" })
	run:objective("Cross into the second hall.", D.Second)
	past(110)
	run:checkpoint(run:at(112, 0, 0))
	local second = wave(run, spec.Waves[2], D.Second, D.SecondBounds)
	run:objective("Defeat the guardians of the second hall.", D.Second)
	run:waitDefeated(second)

	arena.BossDoor.collapse()
	run:fx({ kind = "sound", name = "Bell" })
	run:objective("The last door is open.", D.Boss)
	past(172)
	run:checkpoint(run:at(150, 0, 0))

	local boss = run:spawn(spec.Boss, D.Boss, D.BossBounds)
	boss.nextAttack += 3
	run:fx({ kind = "music", name = "BossMusic" })
	run:fx({ kind = "sound", name = "Growl" })
	run:fx({ kind = "cinematic", from = run:at(176, 12, 20), to = run:at(204, 6, 0), time = 2.6 })
	run:say(spec.Lines.Boss)
	run:onCleanup(function()
		run:fx({ kind = "music", name = "VillageMusic" })
	end)
	local name = boss.root:GetAttribute("DisplayName")
	run:objective(`Defeat {name}. Red marks show where it will strike.`, D.Boss)

	run:waitUntil(function()
		return boss.health <= boss.maxHealth / 2
	end)
	boss.phase, boss.pattern = 2, 0
	run:fx({ kind = "sound", name = "Rumble" })
	run:fx({ kind = "toast", text = `{name} is roused!` })
	local adds = {}
	for i, kind in spec.Adds do
		table.insert(adds, run:spawn(kind, run:at(216, 0, if i % 2 == 0 then 22 else -22), D.BossBounds))
	end

	run:waitDefeated({ boss })
	for _, add in adds do
		Actors.remove(add)
	end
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
