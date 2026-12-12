-- Chapter 1, part 1: A Light in the Rain. Dodge a husk, rescue Flicker, reveal the way home.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Services = script.Parent.Parent.Services
local World = require(Services.WorldService)
local Actors = require(Services.Actors)

return function(run)
	local R = Layout.Rain
	World.Log.restore()
	World.Stones.hide()
	World.WornLantern.Transparency = 0
	local fox = Actors.npc("Flicker?", R.Lantern + Vector3.new(2.5, 0, 0), Vector3.new(1, 0, 0), "fox")
	run:onCleanup(function()
		fox:Destroy()
		World.Log.restore()
		World.Stones.hide()
	end)

	run:checkpoint(R.Checkpoint)
	run:say({
		{ "Captain Mira", "A parcel for the west watch post. Easy first job, recruit." },
		{ "Captain Mira", "Stay on the trail. The old log over the stream has seen better days." },
	})
	run:objective("Follow the rain trail west and cross the old log.", Layout.at(-70, 0, 0))
	run:waitPast(function(p)
		return p.X < -105 and p.Y > Layout.H
	end)

	World.Log.collapse()
	run:fx({ kind = "sound", name = "Rumble" })
	run:fx({ kind = "shake", amount = 1 })
	run:checkpoint(R.FarCheckpoint)
	run:say({ { "You", "The log! There is no way back across." }, { "You", "Something is crying out past the trees." } })

	local husk = run:spawn("husk", R.Husk, R.Bounds)
	run:objective("A husk is circling a light. Watch the red mark, dodge (Shift), then strike (F).", R.Husk)
	run:waitDefeated({ husk })

	run:objective("Kneel by the worn lantern.", R.Lantern)
	run:prompt(World.WornLantern, "Rescue", "Frightened spirit")
	fox:Destroy()
	run:giveSpirits(R.Lantern + Vector3.new(2.5, 1, 0))
	run:fx({ kind = "sound", name = "Chime" })
	run:fx({ kind = "burst", position = R.Lantern + Vector3.new(0, 3, 0), color = Color3.fromRGB(255, 180, 90) })
	run:say({
		{ "You", "A little fox made of lamplight... it was guarding this child's lantern." },
		{ "Flicker", "(It trots to the stream and stares at empty air.)" },
	})

	run:objective("Go to the stream and command Flicker to reveal the way home (Q).", R.Socket)
	run:socket(R.Socket, 18)
	World.Stones.reveal(0.35)
	run:fx({ kind = "cinematic", from = Layout.at(-92, 18, 30), to = Layout.at(-86, 0, 6), time = 2.6 })
	run:say({ { "You", "Stepping stones. There was a crossing here all along." } })

	run:checkpoint(R.FarCheckpoint)
	run:objective("Cross the revealed stones back toward Wickrest.", Layout.at(-66, 0, 0))
	run:waitPast(function(p)
		return p.X > -67 and p.X < -30
	end)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "A spirit? Hand that lantern to the surveyor. Guild rules." },
		{ "Captain Mira", "...It chose you. Fine. The den behind the hall is yours. Look after it." },
	})
end
