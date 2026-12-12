-- Chapter 1, part 1: A Light in the Rain. Deep in Rainwood the log bridge falls behind the
-- party, a husk circles a child's lantern, and your own spirit shows the way back.
return function(run)
	local R = run:layout("Rain")
	local arena = run.arena

	run:checkpoint(R.Arrive)
	run:say({
		{ "Captain Mira", "So your spirit found you. Good. They only answer to the person they were calling." },
		{ "Captain Mira", "A parcel for the west watch post, past the gate at the far end of Rainwood." },
	})
	run:waitArrival()
	run:giveSpirits()

	run:checkpoint(R.Checkpoint)
	run:objective("Follow the rain trail west and cross the old log.", run:at(-70, 0, 0))
	run:waitPast(function(p)
		local q = run:localPos(p)
		return q.X < -108 and q.X > -160 and p.Y > R.Checkpoint.Y - 2
	end)

	arena.Log.collapse()
	run:fx({ kind = "sound", name = "Rumble" })
	run:fx({ kind = "shake", amount = 1 })
	run:checkpoint(R.FarCheckpoint)
	run:say({ { "You", "The log! There is no way back across." }, { "You", "Something is glowing past the trees." } })

	local husk = run:spawn("husk", R.Husk, R.Bounds)
	run:objective("A husk is circling a light. Watch the red mark, dodge, then strike.", R.Husk)
	run:waitDefeated({ husk })

	run:objective("Kneel by the worn lantern.", R.Lantern)
	run:prompt(arena.WornLantern, "Take", "A child's lantern")
	run:fx({ kind = "sound", name = "Chime" })
	run:fx({ kind = "burst", position = R.Lantern + Vector3.new(0, 3, 0), color = Color3.fromRGB(255, 180, 90) })
	run:say({
		{ "You", "A child's lantern, still warm. Who walked this road?" },
		{ "You", "My spirit is staring at the empty air over the stream." },
	})

	run:objective("Go to the stream and command your spirit to reveal the way home.", R.Socket)
	run:socket(R.Socket, 18)
	arena.Stones.reveal(0.35)
	run:fx({ kind = "cinematic", from = run:at(-88, 20, 32), to = run:at(-88, 0, 0), time = 2.6 })
	run:say({ { "You", "Stepping stones. There was a crossing here all along." } })

	run:checkpoint(R.FarCheckpoint)
	run:objective("Cross the revealed stones back toward the trailhead.", run:at(-60, 0, 0))
	run:waitPast(function(p)
		local q = run:localPos(p)
		return q.X > -68 and q.X < -20 and p.Y > R.Checkpoint.Y - 2
	end)
	run:fx({ kind = "sound", name = "Chime" })
	task.wait(1.2)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "A lantern on a road no map shows? Give that to the surveyor. Guild rules." },
		{ "Captain Mira", "...Put your trophy on your own shelf first. You earned it." },
	})
end
