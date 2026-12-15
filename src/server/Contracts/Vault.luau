-- World 1 · Drowned Archive · Find the Archivist's Map (the stage's map contract). Go down into the
-- vault and take the map from its stand. The door gate drops behind you and the water starts to
-- rise; follow the lit markers up the winding stair to the dry ledge. If the water catches anyone,
-- everyone goes back to the vault door, the water drains and the map is on its stand again. Reaching
-- the ledge clears it, and the map marks the Drowned Archivist's entrance (the board grants it).
--
-- The flood is a function of the time since the map was lifted, computed in this thread's own loop,
-- so what the water does and what the catch test uses are the same number, and both stop with the run.
local Layout = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Layout)
local Stage2 = require(script.Parent.Parent.World.Stage2)

local RISE_DELAY = 1.5 -- seconds before the water starts to climb
local RISE_RATE = 2.0 -- studs per second
local GIVE_UP = 26 -- seconds after the lift with nobody on the ledge (everyone fell, say) and it resets

return function(run)
	local R = run:layout("Vault")
	local arena = run.arena
	local V = Stage2.Vault
	local H = Layout.H

	run:checkpoint(R.Arrive)
	run:say({
		{ "Captain Mira", "The archive's pass opened the vault door. The Archivist's map is on a stand in the pit below." },
		{ "Captain Mira", "Lift it and the vault will flood. Note the way up before you take it: the stair leaves from the stand, and its markers light when the water starts." },
	})
	run:waitArrival()

	-- is this player inside the pit (so that the water can reach them)?
	local function inPit(local3: Vector3): boolean
		return local3.X > V.x0 and local3.X < V.x1 and local3.Z > V.z0 and local3.Z < V.z1
	end

	while true do
		-- the vault as it starts: dry, open, map on its stand, markers dark
		arena.setWater(V.floor)
		arena.markers(false)
		arena.gate.open(true)
		arena.map.Transparency = 0
		run:objective("Go down into the vault and take the Archivist's map from its stand.", arena.standAt)
		run:prompt(arena.stand, "Take", "Archivist's map")
		arena.map.Transparency = 1

		-- the vault wakes
		arena.gate.close()
		arena.markers(true)
		run:fx({ kind = "sound", name = "Shimmer" })
		run:fx({ kind = "toast", text = "The vault door slams shut. Water is pouring in. Follow the lit markers up." })
		run:objective("The water is rising. Climb the stair by the lit markers to the dry ledge.", arena.ledgeAt)
		run:note("Get to the dry ledge before the water catches you.")
		run:broadcast()

		local start = os.clock()
		local level = V.floor
		local caught, reached = false, false
		while not caught and not reached do
			task.wait()
			local t = os.clock() - start
			level = math.min(V.floor + math.max(t - RISE_DELAY, 0) * RISE_RATE, V.maxWater)
			arena.setWater(level)
			for _, player in run:members() do
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hrp and run.inside[player.UserId] then
					local at = run:localPos(hrp.Position)
					if (hrp.Position - arena.ledgeAt).Magnitude < 11 and hrp.Position.Y > H + V.ledge - 2 then
						reached = true
					elseif inPit(at) and at.Y - H < level - 0.2 then
						caught = true
					end
				end
			end
			if t > GIVE_UP and not reached then
				caught = true
			end
		end

		if reached then
			break
		end
		-- the water has them: back to the door, drained, the map on its stand
		run:fx({ kind = "toast", text = "The water catches you. Back to the vault door." })
		run:note(nil)
		task.wait(0.5)
		run:resetTo(R.Arrive)
		task.wait(1.6)
	end

	arena.ledgeLantern(true)
	run:fx({ kind = "sound", name = "Chime" })
	run:fx({ kind = "burst", position = arena.ledgeAt + Vector3.new(0, 5, 0), color = Color3.fromRGB(255, 220, 140) })
	run:note(nil)
	run:say({
		{ "You", "Dry stone at last. The map is folded in oilcloth. Its seal draws a road south, through the marsh." },
	})
	task.wait(1)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "That seal shows the way from Wickrest to the Drowned Archive. The Archivist waits where the water is deepest." },
		{ "Captain Mira", "See the margin? A second road, faint as breath. It will appear in the water-ink once the Archivist falls." },
		{ "Captain Mira", "A night ferry, I think, to the Far Shore. Lanterns lit for it, long ago." },
	})
end
