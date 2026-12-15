-- World 1 · Bellkeeper · A Bell for the Watch. Light two watch lanterns and the old bell answers
-- with a three-ring pattern, each ring lighting its bell symbol. Ring the three bells in that
-- order; a wrong ring resets the sequence and the cord beside the rack plays it again.
local Kit = require(script.Parent.Parent.World.Kit)

return function(run)
	local R = run:layout("Watch")
	local arena = run.arena
	local rng = Random.new()

	run:checkpoint(R.Arrive)
	run:say({
		{ "Captain Mira", "Light the two watch lanterns. Listen closely when the old bell answers." },
	})
	run:waitArrival()
	run:objective("Light both watch lanterns.", run:at(0, 0, -12))

	local lanternsLit = 0
	for _, lantern in arena.lanterns do
		local prompt = Kit.prompt(lantern.prompt, "Light", "Watch lantern", 0.3)
		local done = false
		prompt.Triggered:Connect(function(player)
			if done or not run.roster[player.UserId] then
				return
			end
			done = true
			prompt:Destroy()
			lantern.set(true)
			lanternsLit += 1
			run:fx({ kind = "sound", name = "Chime" })
			run:note(`{lanternsLit} of 2 lanterns lit`)
			run:broadcast()
		end)
	end
	run:note("0 of 2 lanterns lit")
	run:broadcast()
	run:waitUntil(function()
		return lanternsLit >= 2
	end)

	-- the old bell answers: three rings, never all the same
	local pattern
	repeat
		pattern = { rng:NextInteger(1, 3), rng:NextInteger(1, 3), rng:NextInteger(1, 3) }
	until not (pattern[1] == pattern[2] and pattern[2] == pattern[3])

	local playing = false
	local function play()
		playing = true
		task.wait(0.8)
		for _, bell in pattern do
			arena.bells[bell].ring()
			task.wait(1.0)
		end
		playing = false
	end

	run:objective("Listen to the old bell, then ring the same three bells in the same order.", run:at(0, 0, -26))
	run:say({ { "You", "The watch bell is answering. Three rings. Each lights a symbol." } })
	play()

	local step, solved = 1, false
	for index, bell in arena.bells do
		local prompt = Kit.prompt(bell.prompt, "Ring", "Watch bell", 0.2)
		prompt.MaxActivationDistance = 12
		prompt.Triggered:Connect(function(player)
			if playing or solved or not run.roster[player.UserId] then
				return
			end
			bell.ring()
			if pattern[step] == index then
				step += 1
				run:note(`{step - 1} of 3 rings right`)
				run:broadcast()
				if step > 3 then
					solved = true
				end
			else
				step = 1
				run:note("Wrong ring: start again. The cord beside the rack plays the signal.")
				run:broadcast()
				run:fx({ kind = "sound", name = "Rumble" })
				run:fx({ kind = "toast", text = "A wrong ring. The sequence resets. Pull the cord to hear it again." })
			end
		end)
	end
	run:note("0 of 3 rings right")
	run:broadcast()

	local cord = Kit.prompt(arena.cord, "Pull", "Cord", 0.3)
	cord.Triggered:Connect(function(player)
		if playing or solved or not run.roster[player.UserId] then
			return
		end
		step = 1
		run:note("0 of 3 rings right")
		run:broadcast()
		play()
	end)

	run:waitUntil(function()
		return solved
	end)
	task.wait(0.8)
	run:fx({ kind = "sound", name = "Chime" })
	for i = 1, 3 do
		arena.bells[i].ring()
		task.wait(0.35)
	end
	task.wait(1.2)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "That is the signal the old watch used. Somewhere, the bell tower just opened." },
	})
end
