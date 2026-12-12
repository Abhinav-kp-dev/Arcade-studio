-- Chapter 1, part 2: The Missing Marker. Two routes across a break; Rook takes the other one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Services = script.Parent.Parent.Services
local World = require(Services.WorldService)
local Actors = require(Services.Actors)
local Kit = require(script.Parent.Parent.World.Kit)

local DEFEND_SECONDS = 30

return function(run)
	local M = Layout.Marker
	World.Ledge.hide()
	World.RopeBridge.hide()
	World.setBeacon(false)
	local rook = Actors.npc("Rook", Layout.at(5, 0, -68), Vector3.new(0, 0, -1), "rook")
	run:onCleanup(function()
		rook:Destroy()
		World.Ledge.hide()
		World.RopeBridge.hide()
		World.setBeacon(false)
	end)

	run:checkpoint(M.Checkpoint)
	run:giveSpirits()
	run:say({
		{ "Captain Mira", "A marked road north has stopped appearing on the survey. Find the marker." },
		{ "Rook", "Race you. Official routes are safe. That is the whole point of them." },
	})
	run:objective("Follow the marked road north.", Layout.at(0, 0, -70))
	run:waitPast(function(p)
		return p.Z < -62 and math.abs(p.X) < 30
	end)
	run:say({
		{ "Rook", "The road just... stops. I will light the official trail. Follow or don't." },
		{ "You", "Flicker is pulling toward the left edge. The guild beacon could raise the long bridge instead." },
	})

	-- Choose a route: reveal the close ledge, or hold the beacon for the long bridge.
	local choice = nil
	local beaconPrompt = Kit.prompt(World.BeaconPart, "Light beacon", "Long route (defend)", 0.5)
	beaconPrompt.Triggered:Connect(function(player)
		if run.roster[player.UserId] and not choice then
			choice = "beacon"
		end
	end)
	run:onCleanup(function()
		beaconPrompt:Destroy()
	end)
	local socket = { position = M.Ledge, radius = 16, by = nil }
	run.sockets[socket] = true
	run.socketPos = M.Ledge
	run:objective("Choose: command Flicker at the left edge (Q), or light the beacon on the right.", M.Ledge)
	run:waitUntil(function()
		if socket.by and not choice then
			choice = "ledge"
		end
		return choice ~= nil
	end)
	run.sockets[socket] = nil
	run.socketPos = nil
	beaconPrompt:Destroy()

	if choice == "ledge" then
		World.Ledge.reveal(0.25)
		run:fx({ kind = "sound", name = "Shimmer" })
		run:fx({ kind = "cinematic", from = Layout.at(-34, 20, -60), to = Layout.at(-14, -2, -106), time = 2.6 })
		task.spawn(function()
			task.wait(1)
			World.RopeBridge.reveal(0.08)
			task.wait(4)
			World.RopeBridge.collapse()
			run:fx({ kind = "sound", name = "Rumble" })
			run:say({ { "Rook", "The official trail is giving way! I am across, but that was close!" } })
		end)
	else
		World.setBeacon(true)
		run:fx({ kind = "sound", name = "Bell" })
		local wave = { run:spawn("husk", Layout.at(-12, 0, -46), M.NearBounds), run:spawn("husk", Layout.at(12, 0, -44), M.NearBounds) }
		run:say({ { "Rook", "I'll take the ledge. Keep that beacon burning!" } })
		local held, spawned = 0, false
		local last = os.clock()
		run.text = "Defend the beacon. Stay near it while the bridge lowers."
		run.marker = M.Beacon
		run:waitUntil(function()
			local t = os.clock()
			if run:near(M.Beacon, 24) then
				held += t - last
			end
			last = t
			run.progress = math.clamp(held / DEFEND_SECONDS, 0, 1)
			run:broadcast()
			if held > DEFEND_SECONDS * 0.45 and not spawned then
				spawned = true
				table.insert(wave, run:spawn("blot", Layout.at(-20, 0, -52), M.NearBounds))
				table.insert(wave, run:spawn("husk", Layout.at(0, 0, -40), M.NearBounds))
			end
			return held >= DEFEND_SECONDS
		end)
		World.RopeBridge.reveal(0.1)
		run:fx({ kind = "sound", name = "Chime" })
		run:fx({ kind = "cinematic", from = Layout.at(38, 20, -62), to = Layout.at(12, -2, -108), time = 2.6 })
	end

	rook.CFrame = CFrame.new(Layout.at(6, 0, -150))
	run:objective("Cross to the far side.", M.FarCheckpoint)
	run:waitPast(function(p)
		return p.Z < -133 and p.Y > Layout.H
	end)
	run:checkpoint(M.FarCheckpoint)

	local guards = { run:spawn("husk", Layout.at(-9, 0, -162), M.FarBounds), run:spawn("blot", Layout.at(10, 0, -170), M.FarBounds) }
	run:objective("Something guards the marker. Defeat it. Ash Arc (T) hits wide.", M.Sign)
	run:waitDefeated(guards)

	run:objective("Recover the erased sign.", M.Sign)
	run:prompt(World.SignBoard, "Recover", "Erased sign")
	run:fx({ kind = "sound", name = "Chime" })
	rook.CFrame = CFrame.lookAt(M.Sign + Vector3.new(6, 0, 4), Vector3.new(M.Sign.X, M.Sign.Y, M.Sign.Z + 4))
	run:say({
		{ "Rook", "Beat you here. ...Wait. Look under the scratches." },
		{ "You", "That is the guild's own seal." },
		{ "Rook", "So the guild scrubbed this road off the map? There has to be a reason." },
	})
	task.wait(3)
	run:claimAtBoard()
	run:say({
		{ "Surveyor Nera", "Our seal, on an erased road. Say nothing yet." },
		{ "Captain Mira", "You are ready for the D-rank field trial. The Old Bridge, east of town." },
	})
end
