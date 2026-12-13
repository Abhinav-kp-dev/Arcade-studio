-- Chapter 1, part 3: Warden of the Old Bridge. The guild work of rank D.
local Services = script.Parent.Parent.Services
local Actors = require(Services.Actors)

return function(run)
	local W = run:layout("Warden")
	local arena = run.arena

	run:checkpoint(W.Arrive)
	run:giveSpirits()
	run:say({
		{ "Captain Mira", "Orin was my teacher. He has held his bridge in the gorge since the night the lanterns broke." },
		{ "Captain Mira", "He will not yield to words. Break his guard. Come back alive." },
	})
	run:waitArrival()
	run:objective("Walk on to the Old Bridge.", run:at(60, 0, 0))
	run:waitPast(function(p)
		local q = run:localPos(p)
		return q.X > 55 and q.X < 100
	end)
	run:checkpoint(W.Checkpoint)

	local orin = run:spawn("orin", W.Orin, W.Bounds)
	orin.nextAttack += 3
	run:fx({ kind = "music", name = "BossMusic" })
	run:fx({ kind = "sound", name = "Growl" })
	run:fx({ kind = "cinematic", from = run:at(62, 14, 22), to = run:at(80, 6, 0), time = 3 })
	run:say({ { "Warden Orin", "No road past me until the lanterns burn. Turn back, child." } })
	run:onCleanup(function()
		run:fx({ kind = "music", name = "VillageMusic" })
	end)

	run:objective("Break Orin's guard. His heavy overhead leaves him open: dodge it, then strike.", W.Orin)
	run:waitUntil(function()
		return orin.staggerCount > 0
	end)

	run:objective("Orin is staggered! Command your spirit to hold light at the old lantern.", W.Socket)
	run:socket(W.Socket, 20)
	arena.NearLantern(true)
	arena.OldBridge.reveal(0.07)
	run:fx({ kind = "sound", name = "Rumble" })
	run:fx({ kind = "sound", name = "Shimmer" })
	run:fx({ kind = "cinematic", from = run:at(86, 24, 34), to = run:at(126, -2, 0), time = 3 })
	run:say({
		{ "You", "The bridge is drawing itself back into the world." },
		{ "Warden Orin", "That light... No. It is not safe yet!" },
	})

	orin.phase = 2
	orin.pattern = 1
	orin.nextAttack += 3
	local helpers = { run:spawn("blot", run:at(168, 0, -8), W.FarBounds) }
	if run.scale > 1 then
		table.insert(helpers, run:spawn("husk", run:at(64, 0, 14), W.Bounds))
	end
	run:objective("Cross the restored road and seal the far lantern.", W.Far)
	run:prompt(arena.FarAnchor, "Seal", "Far anchor")

	arena.FarLantern(true)
	arena.OldBridge.restore()
	for _, helper in helpers do
		Actors.remove(helper)
	end
	orin.passive = true
	orin.attack = nil
	orin.root:SetAttribute("Shape", nil)
	orin.root:SetAttribute("Pose", "kneel")
	Actors.setState(orin, "kneel")
	run:objective("Orin recognises that light. Listen.")
	run:fx({ kind = "music", name = "VillageMusic" })
	run:fx({ kind = "sound", name = "Bell" })
	run:fx({ kind = "cinematic", from = run:at(70, 12, 18), to = run:at(80, 4, 0), time = 4 })
	run:say({
		{ "Warden Orin", "Your spirit. I watched them scatter, the night the lanterns broke." },
		{ "Warden Orin", "They came back. All of them." },
		{ "Warden Orin", "(He sets down his blade.) Then it is time. The crossing is yours." },
		{ "A voice beyond", "Did Wickrest remember us?" },
	})
	task.wait(6)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "He let you through? Then the southern wards will let you through too." },
		{ "Captain Mira", "Odile has a chart for what lies beyond the marsh. Clear what it marks and you stand as rank C." },
		{ "Captain Mira", "And we have some very old questions to answer." },
		{ "Captain Mira", "The great ravine bridge answers to you now. Go and see the far shore." },
	})
end
