-- World 1 · Bellkeeper · A Light in the Rain. A fox leads you over a flooded ford. It stops at the
-- bank and lights a few stepping stones at a time; fall in and you are back on the near bank,
-- and it starts the route again.
return function(run)
	local R = run:layout("Ford")
	local arena = run.arena
	local nearBank = run:at(-4, 0, 0)

	run:checkpoint(R.Arrive)
	local fox = run:companion(run:at(-30, 0, 4), "Guide fox")
	run:say({
		{ "Captain Mira", "The rain took the bridge. Follow the fox. It knows where the stones are." },
	})
	run:waitArrival()
	run:objective("Follow the fox across the flooded ford.", run:at(-4, 0, 0))

	local failed = false
	run:watchFall(-3, function()
		failed = true
		run:fx({ kind = "toast", text = "The current takes you back to the near bank. The fox starts again." })
		run:resetTo(R.Arrive)
	end)

	local stones = arena.stonesAt
	local function lastOf(group: number): Vector3
		local x = stones[group][#stones[group]]
		return run:at(x, 0, if (group + #stones[group]) % 2 == 0 then 3 else -3)
	end

	-- one attempt at the whole route; false if someone fell
	local function route(): boolean
		for g = 1, #stones do
			arena.stones[g].hide()
		end
		fox.place(run:at(-30, 0, 4), Vector3.xAxis)
		fox.walkTo(nearBank, 12)
		fox.face(run:at(20, 0, 0))
		for g = 1, #stones do
			-- it stops, and lights this group
			task.wait(0.6)
			run:fx({ kind = "burst", position = fox.at() + Vector3.new(0, 3, 0), color = Color3.fromRGB(255, 190, 90) })
			run:fx({ kind = "sound", name = "Shimmer" })
			arena.stones[g].reveal(0.3)
			task.wait(1.6)
			-- then trots out to the last of them and waits
			fox.walkTo(lastOf(g), 11)
			run:waitUntil(function()
				return failed or run:near(fox.at(), 7)
			end)
			if failed then
				return false
			end
		end
		fox.walkTo(run:at(52, 0, 0), 12)
		fox.walkTo(run:at(86, 0, 4), 14)
		run:objective("Reach the lantern on the far bank.", run:at(90, 0, 0))
		run:waitUntil(function()
			return failed or run:near(run:at(90, 0, 0), 8)
		end)
		return not failed
	end

	while true do
		failed = false
		if route() then
			break
		end
		task.wait(1)
		run:objective("Follow the fox across the flooded ford.", run:at(-4, 0, 0))
	end

	arena.FarLantern(true)
	run:fx({ kind = "sound", name = "Chime" })
	run:fx({ kind = "burst", position = run:at(90, 5, 0), color = Color3.fromRGB(255, 190, 90) })
	task.wait(1.4)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "The fox found the old crossing. That lantern was lit by a hand that knew these stones." },
	})
end
