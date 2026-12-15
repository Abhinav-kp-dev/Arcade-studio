-- World 1 · Drowned Archive · Open the Floodgates. Three islands of ground with two locks between
-- them. The west gate (a wheel on the landing, another on the control platform) lowers the water in
-- the west lock; that lifts the portcullis and uncovers the lower passage to the control platform.
-- There the east gate fills the dry east basin, and the walkway lying on its bed floats up level
-- with the ground. Reaching the far platform clears. Both gates turn back again; stairs lead up
-- out of either basin to the controls.
local Kit = require(script.Parent.Parent.World.Kit)

return function(run)
	local R = run:layout("Floodgates")
	local arena = run.arena

	run:checkpoint(R.Arrive)
	run:say({
		{ "Captain Mira", "The archive's old locks flooded the way in. The west gate drains the first lock. Once you are through, the east gate floats the walkway." },
		{ "Captain Mira", "The wheels turn both ways. If you end up in a basin, the stairs lead back to the controls." },
	})
	run:waitArrival()

	run:watchFall(-12, function()
		run:fx({ kind = "toast", text = "You slip off the ledge. Back to the landing." })
		run:resetTo(R.Arrive)
	end)

	-- a wheel turns its gate; both wheels of a gate stay in step
	local busy = {}
	local function wire(wheel, gate, name: string)
		local prompt = Kit.prompt(wheel.stand, "Turn wheel", name, 0.5)
		local function refresh()
			prompt.ActionText = if gate.open then "Close the gate" else "Open the gate"
		end
		refresh()
		prompt.Triggered:Connect(function(player)
			if not run.roster[player.UserId] or os.clock() < (busy[gate] or 0) then
				return
			end
			busy[gate] = os.clock() + 1.2
			gate.set(not gate.open)
			run:fx({ kind = "sound", name = "Click" })
			run:fx({ kind = "toast", text = if gate.open then `The {name} opens. The water starts to move.` else `The {name} closes. The water comes back.` })
		end)
		return refresh -- called often, so the wording is right even when the other wheel was turned
	end
	local refreshers = {}
	for _, wheel in arena.wheels.west do
		table.insert(refreshers, wire(wheel, arena.west, "west gate"))
	end
	for _, wheel in arena.wheels.east do
		table.insert(refreshers, wire(wheel, arena.east, "east gate"))
	end

	local westEver, reachedControls = false, false
	local stage = 0
	local function setStage(n: number)
		if n == stage then
			return
		end
		stage = n
		if n == 1 then
			run:objective("Turn the west gate wheel to drain the lock.", arena.westWheelAt)
		elseif n == 2 then
			run:objective("Walk the lower passage through the lock to the control platform.", arena.controlAt)
		elseif n == 3 then
			run:objective("Turn the east gate wheel to fill the second basin.", arena.eastWheelAt)
		else
			run:objective("Cross the floating walkway to the far platform.", arena.farAt)
		end
	end

	setStage(1)
	run:waitUntil(function()
		for _, refresh in refreshers do
			refresh()
		end
		if arena.west.open then
			westEver = true
		end
		if westEver and run:near(arena.controlAt, 16) then
			reachedControls = true
		end
		if not westEver then
			setStage(1)
		elseif not reachedControls then
			setStage(2)
		elseif not arena.east.isUp() then
			setStage(3)
		else
			setStage(4)
		end
		-- on the far platform (nothing but the walkway leads there)
		return run:near(arena.farAt, 7)
	end)

	arena.FarLantern(true)
	run:fx({ kind = "sound", name = "Chime" })
	run:fx({ kind = "burst", position = arena.farAt + Vector3.new(0, 5, 0), color = Color3.fromRGB(255, 190, 90) })
	run:say({ { "You", "The far lantern is lit. The way into the archive's lower halls is open." } })
	task.wait(1.4)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "Whoever built those locks meant them to be turned by one pair of hands in the right order. Someone is keeping the archive dry for a reason." },
	})
end
