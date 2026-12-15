-- World 1 · Rainwood Rootvault · The Three Broken Wards. Three stone markers by the door name the
-- wards in the order they must be restored (a new order every run). A hub reaches all three ward
-- chambers at once, so a wrong choice is always one walk away; each correct ward shifts the roots,
-- opening the outer lane to the next ward and sealing the one before. A wrong ward puts every ward
-- out and sends you back to the entrance marker.
local Kit = require(script.Parent.Parent.World.Kit)
local Stage3 = require(script.Parent.Parent.World.Stage3)

local WORDS = { "FIRST", "SECOND", "THIRD" }

local function shuffled(list, rng: Random)
	local copy = table.clone(list)
	for i = #copy, 2, -1 do
		local j = rng:NextInteger(1, i)
		copy[i], copy[j] = copy[j], copy[i]
	end
	return copy
end

return function(run)
	local R = run:layout("Wards")
	local arena = run.arena
	local rng = Random.new()
	local live = true
	run:onCleanup(function()
		live = false
	end)
	local function alive(): boolean
		return live
	end
	local function W(v: Vector3): Vector3
		return Stage3.world(run, v)
	end

	run:checkpoint(R.Arrive)
	run:say({
		{ "Captain Mira", "Three wards hold the Rootvault shut, and all three are broken. The markers by the door say which to mend first." },
	})
	run:waitArrival()

	-- who is who: a seal on every ward, and the order the markers carry
	local seals = shuffled(Stage3.Seals, rng)
	for i, ward in arena.wards do
		ward.name(seals[i].name, seals[i].color)
	end
	local order = shuffled({ 1, 2, 3 }, rng)
	for i = 1, 3 do
		arena.steles[i](`{WORDS[i]}\n{seals[order[i]].name}`, seals[order[i]].color)
	end

	-- the hub's three spokes stay open; the outer lanes and the way out start shut
	for _, spoke in arena.gates.spoke do
		spoke.hide()
	end

	-- the lane that joins two wards
	local function ringBetween(a: number, b: number)
		if b == a % 3 + 1 then
			return arena.gates.ring[a]
		end
		return arena.gates.ring[b]
	end

	local step, busy, done = 1, false, false
	local restored: { [number]: boolean } = {}
	local prompts = {}
	local lastRing = nil
	run:note("0 of 3 wards restored")

	local function reset()
		run:fx({ kind = "toast", text = "That ward is not next. The roots snap back and every ward goes dark. Read the markers again." })
		run:fx({ kind = "sound", name = "Rumble" })
		run:fx({ kind = "shake", amount = 1 })
		step, restored, lastRing = 1, {}, nil
		for i, ward in arena.wards do
			ward.lit(false)
			prompts[i].Enabled = true
		end
		run:note("0 of 3 wards restored")
		run:resetTo(R.Arrive)
		task.wait(1.4)
		for _, ring in arena.gates.ring do
			if not ring.visible then
				Stage3.close(run, ring, alive)
			end
		end
		for _, spoke in arena.gates.spoke do
			if spoke.visible then
				spoke.collapse()
			end
		end
		run:objective("Read the markers by the door, then restore the wards in that order.", W(arena.grid.pos(2, 8)))
		run:broadcast()
	end

	for i, ward in arena.wards do
		local prompt = Kit.prompt(ward.prompt, "Restore", "Broken ward", 0.8)
		prompts[i] = prompt
		prompt.Triggered:Connect(function(player)
			if busy or done or restored[i] or not live or not run.roster[player.UserId] then
				return
			end
			busy = true
			if i ~= order[step] then
				reset()
				busy = false
				return
			end
			restored[i] = true
			prompt.Enabled = false
			ward.lit(true)
			run:fx({ kind = "sound", name = "Chime" })
			run:fx({ kind = "burst", position = W(ward.pos) + Vector3.new(0, 4, 0), color = ward.color })
			step += 1
			run:note(`{step - 1} of 3 wards restored`)
			if step <= 3 then
				-- the roots shift: the lane to the next ward opens, and the last one closes
				local ring = ringBetween(i, order[step])
				run:fx({ kind = "toast", text = "The roots shift. A new lane opens." })
				run:fx({ kind = "sound", name = "Rumble" })
				ring.collapse()
				if lastRing then
					Stage3.close(run, lastRing, alive)
				end
				lastRing = ring
				-- and the way back to the hub from this ward seals, so the new lane is the way on
				Stage3.close(run, arena.gates.spoke[i], alive)
				run:objective("Ward restored. The roots have shifted. Read the markers: the next ward is called " .. seals[order[step]].name .. ".", W(arena.grid.pos(15, 9)))
			else
				-- the last ward burns: every way back to the hub opens again
				for _, spoke in arena.gates.spoke do
					if spoke.visible then
						spoke.collapse()
					end
				end
				done = true
			end
			run:broadcast()
			busy = false
		end)
	end
	run:objective("Read the markers by the door, then restore the wards in that order.", W(arena.grid.pos(2, 8)))
	run:broadcast()

	run:waitUntil(function()
		return done
	end)
	task.wait(1)
	arena.gates.exit.collapse()
	arena.arch(true)
	run:fx({ kind = "sound", name = "Chime" })
	run:fx({ kind = "shake", amount = 0.6 })
	run:objective("All three wards burn. The way out is open: walk to the arch.", W(arena.exitAt))
	run:waitNear(W(arena.exitAt), 9)
	task.wait(1)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "Three wards lit and the roots at rest. Whatever sleeps in the vault knows someone has been through." },
	})
end
