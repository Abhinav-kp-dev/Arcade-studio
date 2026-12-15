-- World 1 · Rainwood Rootvault · The Walking Grove. Roots seal every lane between the clearings
-- unless a spirit is holding them apart. Send your own fox to the glowing hollow (the spirit
-- command), cross while it waits, take the lane the lit lantern marks, and call it back from the
-- next clearing. A dead-end lane turns you back to the clearing you left, the fox ready again.
local Spirits = require(script.Parent.Parent.Services.Spirits)
local Stage3 = require(script.Parent.Parent.World.Stage3)

local AMBER = Color3.fromRGB(255, 190, 90)

return function(run)
	local R = run:layout("Grove")
	local arena = run.arena
	local rng = Random.new()
	local live = true
	run:onCleanup(function()
		live = false
	end)
	local function alive(): boolean
		return live
	end
	local function W(v: Vector3): Vector3
		return Stage3.world(run, v)
	end

	run:checkpoint(R.Arrive)
	run:say({
		{ "Captain Mira", "The grove walks, and the roots shut every lane behind you. Your fox can hold them apart. Ask it to wait in a lit hollow." },
	})
	run:waitArrival()
	run:giveSpirits()

	-- which lane is the true one at each fork: the lantern is lit there, and its far end is open
	local goods = {}
	for k, fork in arena.forks do
		local good = if rng:NextInteger(1, 2) == 1 then "north" else "south"
		goods[k] = good
		for side, lamp in fork.lamps do
			lamp(side == good)
		end
		fork.ends[good].hide()
	end

	-- a root that swings across the lane while the way is open, in a beat: open, then shut
	local function pause(seconds: number, flag)
		local untilAt = os.clock() + seconds
		while live and flag.on and os.clock() < untilAt do
			task.wait(0.1)
		end
	end
	local function sweep(fork, flag)
		task.spawn(function()
			local swing = fork.sweeper
			while live and flag.on do
				swing.collapse()
				pause(3.6, flag)
				if not (live and flag.on) then
					break
				end
				Stage3.close(run, swing, function()
					return live and flag.on
				end, 30)
				pause(2.2, flag)
			end
			if live then
				swing.collapse()
			end
		end)
	end

	local by: Player? = nil
	for k = 1, 3 do
		local fork = arena.forks[k]
		local bad = if goods[k] == "north" then "south" else "north"
		local hollowAt = W(fork.hollow)
		local rest = W(fork.rest)
		local nextRest = if k < 3 then W(arena.forks[k + 1].rest) else W(arena.grid.pos(31, 3))
		local trap = fork.trap[bad]

		run:checkpoint(rest)
		local crossed = false
		while not crossed do
			fork.setHollow(true)
			run:objective("Stand by the glowing hollow and command your spirit to hold it.", hollowAt)
			by = run:socket(hollowAt + Vector3.new(0, -0.6, 0), 16)
			fork.gate.collapse()
			run:fx({ kind = "sound", name = "Rumble" })
			run:fx({ kind = "shake", amount = 0.6 })
			local flag = { on = true }
			sweep(fork, flag)
			run:objective("The roots are apart while your fox waits. Cross, and take the lane the lit lantern marks.", W(fork.plaza))

			local verdict: string? = nil
			run:waitUntil(function()
				if Stage3.anyone(run, function(l)
					return l.X > fork.edge
				end) then
					verdict = "ok"
				elseif Stage3.anyone(run, function(l)
					return math.abs(l.X - trap.X) < 3.6 and math.abs(l.Z - trap.Z) < 3.6
				end) then
					verdict = "wrong"
				end
				return verdict ~= nil
			end)
			flag.on = false

			if verdict == "ok" then
				crossed = true
			else
				run:fx({ kind = "toast", text = "A dead end. The roots turn you back to the clearing. Your spirit is ready again." })
				run:fx({ kind = "sound", name = "Rumble" })
				Spirits.holdAt(by :: Player, nil)
				task.wait(0.4)
				run:resetTo(rest, rest + Vector3.xAxis)
				task.wait(1.4)
				Stage3.close(run, fork.gate, alive)
			end
		end

		-- in the next clearing: call the fox back, and the roots grow shut behind
		run:checkpoint(nextRest)
		local stone = arena.recalls[k + 1]
		run:objective("You are across. Touch the hollow stone to call your spirit back.", W(stone.pos))
		run:prompt(stone.part, "Call", "your spirit")
		Spirits.holdAt(by :: Player, nil)
		fork.setHollow(false)
		run:fx({ kind = "burst", position = hollowAt + Vector3.new(0, 3, 0), color = AMBER })
		if not Stage3.anyone(run, function(l)
			return l.X < fork.edge - 2 * 7
		end) then
			run:fx({ kind = "sound", name = "Rumble" })
			Stage3.close(run, fork.gate, alive)
		end
	end

	run:objective("Walk to the stone arch to leave the grove.", W(arena.archAt))
	run:waitNear(W(arena.archAt), 9)
	arena.arch(true)
	run:fx({ kind = "sound", name = "Chime" })
	run:fx({ kind = "burst", position = W(arena.archAt) + Vector3.new(0, 6, 0), color = AMBER })
	task.wait(1.4)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "The grove let you through. Not many leave it with their fox still at their heel." },
	})
end
