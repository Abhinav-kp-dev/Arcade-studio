-- Chapter 1, part 2: The Missing Marker. Two routes across a break; Rook takes the other one.
local Services = script.Parent.Parent.Services
local Actors = require(Services.Actors)
local Kit = require(script.Parent.Parent.World.Kit)

local DEFEND_SECONDS = 30

return function(run)
	local M = run:layout("Marker")
	local arena = run.arena
	local rook = Actors.npc("Rook", run:at(5, 0, -68), Vector3.new(0, 0, -1), "rook")
	run:onCleanup(function()
		rook:Destroy()
	end)

	run:checkpoint(M.Arrive)
	run:giveSpirits()
	run:say({
		{ "Captain Mira", "A marked road has stopped appearing on the survey. Climb the Highlands and find the marker." },
		{ "Rook", "Race you. Official routes are safe. That is the whole point of them." },
	})
	run:waitArrival()

	run:checkpoint(M.Checkpoint)
	run:objective("Follow the marked road north.", run:at(0, 0, -70))
	run:waitPast(function(p)
		local q = run:localPos(p)
		return q.Z < -62 and q.Z > -90 and math.abs(q.X) < 36
	end)
	run:say({
		{ "Rook", "The road just... stops. I will light the official trail. Follow or don't." },
		{ "You", "My spirit is pulling toward the left edge. The guild beacon could raise the long bridge instead." },
	})

	-- Choose a route: reveal the close ledge, or hold the beacon for the long bridge.
	local choice = nil
	local beaconPrompt = Kit.prompt(arena.BeaconPart, "Light beacon", "Long route (defend)", 0.5)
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
	run:objective("Choose: command your spirit at the left edge, or light the beacon on the right.", M.Ledge)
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
		arena.Ledge.reveal(0.25)
		run:fx({ kind = "sound", name = "Shimmer" })
		run:fx({ kind = "cinematic", from = run:at(-34, 20, -60), to = run:at(-14, -2, -106), time = 2.6 })
		task.spawn(function()
			task.wait(1)
			arena.RopeBridge.reveal(0.08)
			task.wait(4)
			arena.RopeBridge.collapse()
			run:fx({ kind = "sound", name = "Rumble" })
			run:say({ { "Rook", "The official trail is giving way! I am across, but that was close!" } })
		end)
	else
		arena.setBeacon(true)
		run:fx({ kind = "sound", name = "Bell" })
		local wave = { run:spawn("husk", run:at(-12, 0, -46), M.NearBounds), run:spawn("husk", run:at(12, 0, -44), M.NearBounds) }
		run:say({ { "Rook", "I'll take the ledge. Keep that beacon burning!" } })
		local held, spawned, shown = 0, false, -1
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
			-- Only send when the bar visibly moves.
			if run.progress - shown >= 0.03 or run.progress >= 1 then
				shown = run.progress
				run:broadcast()
			end
			if held > DEFEND_SECONDS * 0.45 and not spawned then
				spawned = true
				table.insert(wave, run:spawn("blot", run:at(-20, 0, -52), M.NearBounds))
				table.insert(wave, run:spawn("husk", run:at(0, 0, -40), M.NearBounds))
			end
			return held >= DEFEND_SECONDS
		end)
		arena.RopeBridge.reveal(0.1)
		run:fx({ kind = "sound", name = "Chime" })
		run:fx({ kind = "cinematic", from = run:at(38, 20, -62), to = run:at(12, -2, -108), time = 2.6 })
	end

	rook.CFrame = CFrame.new(run:at(6, 0, -153))
	run:objective("Cross to the far side.", M.FarCheckpoint)
	run:waitPast(function(p)
		local q = run:localPos(p)
		return q.Z < -135 and q.Z > -190 and p.Y > M.Checkpoint.Y - 2
	end)
	run:checkpoint(M.FarCheckpoint)

	local guards = { run:spawn("husk", run:at(-9, 0, -164), M.FarBounds), run:spawn("blot", run:at(10, 0, -172), M.FarBounds) }
	run:objective("Something guards the marker. Defeat it. Ash Arc hits wide.", M.Sign)
	run:waitDefeated(guards)

	run:objective("Recover the erased sign.", M.Sign)
	run:prompt(arena.SignBoard, "Recover", "Erased sign")
	run:fx({ kind = "sound", name = "Chime" })
	rook.CFrame = CFrame.lookAt(M.Sign + Vector3.new(6, 0, 4), Vector3.new(M.Sign.X, M.Sign.Y, M.Sign.Z + 4))
	run:say({
		{ "Rook", "Beat you here. ...Wait. Look under the scratches." },
		{ "You", "That is the guild's own seal." },
		{ "Rook", "So the guild scrubbed this road off the map? There has to be a reason." },
	})
	task.wait(6)
	run:claimAtBoard()
	run:say({
		{ "Surveyor Nera", "Our seal, on an erased road. Say nothing yet." },
		{ "Captain Mira", "One thing stands between you and rank D: the Bellkeeper's Crypt. Nobody remembers the way. Odile has a map." },
	})
end
