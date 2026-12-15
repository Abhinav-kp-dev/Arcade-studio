-- World 1 · Bellkeeper · Find the Bellkeeper's Map (the stage's map contract). Climb the bell
-- tower by its lit landings to the cache beneath the bell. Fall on the stairs and you restart at
-- the tower door. Taking the map marks the Bellkeeper's entrance (the board grants it).
local Kit = require(script.Parent.Parent.World.Kit)

return function(run)
	local R = run:layout("Belfry")
	local arena = run.arena
	local door = R.Arrive

	run:checkpoint(door)
	run:say({
		{ "Captain Mira", "The watch signal opened the bell tower. The Bellkeeper left a map in the keeper's cache." },
	})
	run:waitArrival()
	run:objective("Climb the bell tower and collect the map.", arena.landings[1].position)

	local failed = false
	run:watchFall(-6, function()
		failed = true
	end)
	-- a fall is only a fall below the stair: anywhere on it, or on a landing, is a step. Below the
	-- steps' own height the player has left the tower's inside.
	local lastLanding = 0
	local function landingsLit(n: number)
		for i, landing in arena.landings do
			landing.light(i <= n)
		end
	end
	landingsLit(1)

	while true do
		failed = false
		lastLanding = 1
		landingsLit(1)
		run:objective("Climb the bell tower and collect the map.", arena.landings[1].position)
		-- each landing lights the next
		local reached = false
		run:waitUntil(function()
			for _, player in run:members() do
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hrp and run.inside[player.UserId] then
					for i, landing in arena.landings do
						if i > lastLanding and (hrp.Position - landing.position).Magnitude < 7 then
							lastLanding = i
							landingsLit(math.min(i + 1, #arena.landings))
							if i < #arena.landings then
								run:objective("Follow the lit landings up the tower.", arena.landings[i + 1].position)
							else
								run:objective("Open the keeper's cache beneath the bell.", arena.chestAt)
							end
						end
					end
					if (hrp.Position - arena.chestAt).Magnitude < 12 and hrp.Position.Y > arena.chestAt.Y - 2 then
						reached = true
					end
				end
			end
			return failed or reached
		end)
		if reached then
			break
		end
		run:fx({ kind = "toast", text = "You slip on the stair. Back to the tower door." })
		task.wait(0.4)
		run:resetTo(door)
		task.wait(1)
	end

	run:objective("Open the keeper's cache beneath the bell.", arena.chestAt)
	run:prompt(arena.chest, "Open", "Keeper's cache")
	arena.scroll.Transparency = 0
	run:fx({ kind = "sound", name = "Chime" })
	run:fx({ kind = "burst", position = arena.chestAt + Vector3.new(0, 4, 0), color = Color3.fromRGB(255, 220, 140) })
	run:say({
		{ "You", "A map, folded in oilcloth. Its seal glows, and a road draws itself north from Wickrest." },
	})
	task.wait(1)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "Keep that map close. Its seal draws our road to a door no one has found in years." },
		{ "Captain Mira", "Walk it, and the crypt will show itself. The Bellkeeper will be waiting." },
	})
end
