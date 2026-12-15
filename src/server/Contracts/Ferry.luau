-- World 1 · Drowned Archive · The Ferry That Never Docked. Take the helm of the ferry and steer it
-- down a winding channel, through each pair of marker lanterns, to the archive dock. The current
-- sets the boat towards the outer bank of every bend; running onto a bank puts the ferry back at
-- the last marker it passed, riders and all. Docking after the last marker, slowly, clears it.
--
-- The ferry is an anchored model moved from this loop with PivotTo, driven by the helm's
-- ThrottleFloat / SteerFloat (a VehicleSeat, so phones and pads use their default controls). The
-- whole loop runs on the contract's own thread, so it ends with the run.
local Kit = require(script.Parent.Parent.World.Kit)

local MAX_SPEED, REVERSE_SPEED = 22, 7 -- studs per second
local ACCEL, TURN = 1.1, 1.5
local DOCK_SPEED = 9 -- slower than this at the dock, and the ferry ties up

local function sit(player: Player, seat: any)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or seat.Occupant then
		return
	end
	local ok = pcall(function()
		seat:Sit(humanoid)
	end)
	if not ok and character then
		-- no Seat:Sit here: drop them onto the seat and let it catch them
		character:PivotTo(seat.CFrame + Vector3.new(0, 3, 0))
	end
end

local function seated(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.SeatPart ~= nil
end

return function(run)
	local R = run:layout("Ferry")
	local arena = run.arena
	local ch, boat, gates = arena.channel, arena.boat, arena.gates
	local helm = boat.helm

	run:checkpoint(R.Arrive)
	run:say({
		{ "Captain Mira", "The old ferry keeps slipping its mooring and drifting off. Take her down the channel and bring her to the archive dock." },
		{ "Captain Mira", "Pass between each pair of lanterns. The current pushes you wide at the bends. Slow down at the dock." },
	})
	run:waitArrival()

	-- boarding: a prompt on every seat, shown only while it is empty
	local prompts = {}
	for _, seat in boat.seats do
		local prompt = Kit.prompt(seat, if seat == helm then "Take the helm" else "Board", "Ferry", 0.2)
		prompt.Triggered:Connect(function(player)
			if run.roster[player.UserId] then
				sit(player, seat)
			end
		end)
		table.insert(prompts, { prompt = prompt, seat = seat })
	end
	local function refreshPrompts(on: boolean)
		for _, entry in prompts do
			entry.prompt.Enabled = on and entry.seat.Occupant == nil
		end
	end

	run:objective("Take the helm of the ferry at the landing.", boat.position())
	run:waitUntil(function()
		refreshPrompts(true)
		return helm.Occupant ~= nil
	end)

	-- the boat's state, in the arena's local coordinates
	local x, z, a, v = boat.startX, boat.startZ, 0, 0
	local passed = 0
	local function gateAt(i: number): Vector3
		return run:at(gates[i].x, 0, ch.center(gates[i].x))
	end
	local function lightGates()
		for i, gate in gates do
			gate.set(if i <= passed then "lit" elseif i == passed + 1 then "guide" else "off")
		end
	end
	local function announce()
		if passed < #gates then
			run:objective("Steer between the next pair of lanterns.", gateAt(passed + 1))
		else
			run:objective("Bring the ferry in to the archive dock. Ease off the throttle.", arena.dockAt)
		end
		run:note(`{passed} of {#gates} markers passed`)
		run:broadcast()
	end
	local function putAt(marker: number)
		if marker == 0 then
			x, z, a = boat.startX, boat.startZ, 0
		else
			x = gates[marker].x + 1.5
			z = ch.center(x)
			a = ch.heading(x)
		end
		v = 0
		boat.pose(x, z, a)
	end
	-- anyone who is not in a seat (they jumped, or fell in) is sat back aboard
	local function seatAll()
		local taken = {}
		for _, player in run:members() do
			if run.inside[player.UserId] and not seated(player) then
				for _, seat in boat.seats do
					if not seat.Occupant and not taken[seat] then
						taken[seat] = true
						sit(player, seat)
						break
					end
				end
			end
		end
	end
	local function beach(why: string)
		boat.wake.Rate = 0
		v = 0
		run:fx({ kind = "sound", name = "Click" })
		run:fx({ kind = "toast", text = if passed == 0 then `{why} Back to the landing.` else `{why} Back to marker {passed}.` })
		task.wait(0.8)
		putAt(passed)
		task.wait(0.2)
		seatAll()
		task.wait(0.6)
	end

	run:say({ { "You", "The lanterns ahead glow teal. Steer between them." } })
	lightGates()
	putAt(0)
	announce()

	local docked = false
	local warned = false
	local unmanned = 0
	while not docked do
		local dt = math.min(task.wait(), 0.1)
		refreshPrompts(true)
		local driver = helm.Occupant
		local throttle = if driver then helm.ThrottleFloat else 0
		local steer = if driver then helm.SteerFloat else 0
		if driver then
			unmanned = 0
		else
			unmanned += dt
			if unmanned > 10 then
				unmanned = 0
				seatAll()
			end
		end

		-- drive
		local target = if throttle >= 0 then throttle * MAX_SPEED else throttle * REVERSE_SPEED
		v += (target - v) * math.min(1, dt * ACCEL)
		local grip = math.clamp(math.abs(v) / 5, 0, 1)
		a += steer * TURN * grip * dt * (if v < 0 then -1 else 1)
		x += math.cos(a) * v * dt
		z += math.sin(a) * v * dt + ch.push(x) * dt
		if x < ch.startX + 2 then
			x = ch.startX + 2
			v = math.max(v, 0)
		end
		boat.pose(x, z, a)
		boat.wake.Rate = math.clamp(math.abs(v) * 2.5, 0, 50)

		local off = z - ch.center(x)
		if math.abs(off) > ch.width(x) - 1.5 then
			beach("The ferry grinds onto the bank.")
			continue
		end

		-- a marker passed
		local nextGate = gates[passed + 1]
		if nextGate and x >= nextGate.x then
			passed += 1
			lightGates()
			announce()
			run:fx({ kind = "sound", name = "Chime" })
			run:fx({ kind = "burst", position = gateAt(passed) + Vector3.new(0, 6, 0), color = Color3.fromRGB(255, 190, 90) })
		end

		-- the dock
		if passed >= #gates then
			if x > ch.dockX - 30 and v > 13 and not warned then
				warned = true
				run:fx({ kind = "toast", text = "The dock is close. Ease off the throttle." })
			elseif v < 8 then
				warned = false
			end
			if x >= ch.dockX then
				if v < DOCK_SPEED and math.abs(off) < 9 then
					docked = true
				elseif x >= ch.endX - 2 then
					beach("Too fast! The ferry slams into the quay.")
				end
			end
		end
	end

	-- tied up
	boat.wake.Rate = 0
	refreshPrompts(false)
	arena.dockLantern(true)
	run:fx({ kind = "sound", name = "Chime" })
	run:fx({ kind = "burst", position = arena.dockAt + Vector3.new(6, 6, 0), color = Color3.fromRGB(255, 190, 90) })
	for _, seat in boat.seats do
		seat.Disabled = true
	end
	for _, player in run:members() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Sit = false
		end
	end
	run:say({ { "You", "Docked. The old ferry sits still at last. The lantern over the archive door is lit." } })
	task.wait(1.4)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "Someone kept casting her off at night. Whoever it was wanted the dock dark. Keep that in mind in the archive." },
	})
end
