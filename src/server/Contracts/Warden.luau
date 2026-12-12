-- Chapter 1, part 3: Warden of the Old Bridge. The D-rank field trial.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Services = script.Parent.Parent.Services
local World = require(Services.WorldService)
local Actors = require(Services.Actors)
local PlayerData = require(Services.PlayerData)

-- The bridge stays up for the next visit once anyone present has unlocked the route.
local function restoreRoute()
	for _, player in game:GetService("Players"):GetPlayers() do
		local entry = PlayerData.get(player)
		if entry and entry.data.routes.oldBridge then
			World.OldBridge.restore()
			World.NearLantern(true)
			World.FarLantern(true)
			return
		end
	end
	World.OldBridge.hide()
	World.NearLantern(false)
	World.FarLantern(false)
end

return function(run)
	local W = Layout.Warden
	World.OldBridge.hide()
	World.NearLantern(false)
	World.FarLantern(false)
	run:onCleanup(function()
		task.defer(restoreRoute)
	end)

	run:checkpoint(W.Checkpoint)
	run:giveSpirits()
	run:say({
		{ "Captain Mira", "Orin was my teacher. He has held that bridge since the night the lanterns broke." },
		{ "Captain Mira", "He will not yield to words. Break his guard. Come back alive." },
	})
	run:objective("Go east to the Old Bridge.", Layout.at(60, 0, 0))
	run:waitPast(function(p)
		return p.X > 55 and p.X < 100
	end)
	run:checkpoint(W.Checkpoint)

	local orin = run:spawn("orin", W.Orin, W.Bounds)
	orin.nextAttack += 3
	run:fx({ kind = "music", name = "BossMusic" })
	run:fx({ kind = "sound", name = "Growl" })
	run:fx({ kind = "cinematic", from = Layout.at(62, 14, 22), to = Layout.at(80, 6, 0), time = 3 })
	run:say({ { "Warden Orin", "No road past me until the lanterns burn. Turn back, child." } })
	run:onCleanup(function()
		run:fx({ kind = "music", name = "VillageMusic" })
	end)

	run:objective("Break Orin's guard. His heavy overhead leaves him open: dodge it, then strike.", W.Orin)
	run:waitUntil(function()
		return orin.staggerCount > 0
	end)

	run:objective("Orin is staggered! Command Flicker to hold light at the old lantern (Q).", W.Socket)
	run:socket(W.Socket, 20)
	World.NearLantern(true)
	World.OldBridge.reveal(0.07)
	run:fx({ kind = "sound", name = "Rumble" })
	run:fx({ kind = "sound", name = "Shimmer" })
	run:fx({ kind = "cinematic", from = Layout.at(86, 24, 34), to = Layout.at(126, -2, 0), time = 3 })
	run:say({
		{ "You", "The bridge is drawing itself back into the world." },
		{ "Warden Orin", "That light... No. It is not safe yet!" },
	})

	orin.phase = 2
	orin.pattern = 1
	orin.nextAttack += 3
	local helpers = { run:spawn("blot", Layout.at(168, 0, -8), W.FarBounds) }
	if run.scale > 1 then
		table.insert(helpers, run:spawn("husk", Layout.at(64, 0, 14), W.Bounds))
	end
	run:objective("Cross the restored road and seal the far lantern.", W.Far)
	run:prompt(World.FarAnchor, "Seal", "Far anchor")

	World.FarLantern(true)
	World.OldBridge.restore()
	for _, helper in helpers do
		Actors.remove(helper)
	end
	orin.passive = true
	orin.attack = nil
	orin.root:SetAttribute("Shape", nil)
	orin.root:SetAttribute("Pose", "kneel")
	Actors.setState(orin, "kneel")
	run:objective("Orin recognises the spirit. Listen.")
	run:fx({ kind = "music", name = "VillageMusic" })
	run:fx({ kind = "sound", name = "Bell" })
	run:fx({ kind = "cinematic", from = Layout.at(70, 12, 18), to = Layout.at(80, 4, 0), time = 4 })
	run:say({
		{ "Warden Orin", "That little spirit. It walked this road beside my daughter." },
		{ "Warden Orin", "(He sets down his blade.) Then it is time. The crossing is yours." },
		{ "A voice beyond", "Did Wickrest remember us?" },
	})
	task.wait(6)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "He let you through? Then you pass, Rank D." },
		{ "Captain Mira", "And we have some very old questions to answer." },
	})
end
