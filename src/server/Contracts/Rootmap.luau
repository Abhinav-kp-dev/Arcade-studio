-- World 1 · Rainwood Rootvault · Find the Rootvault Map (the stage's map contract). The vault seal
-- is carved at the chamber door; three alcoves each hold a map with a seal of its own. The matching
-- map starts the roots closing, stage by stage: first the door behind you, then every opening but
-- one in each of three root walls, then the last opening too. Your fox's glow runs ahead through the
-- openings that stay. A decoy map, or being left on the wrong side when a wall seals, puts you back
-- at the chamber door with the maps in their alcoves again.
local Kit = require(script.Parent.Parent.World.Kit)
local Stage3 = require(script.Parent.Parent.World.Stage3)

local AMBER = Color3.fromRGB(255, 190, 90)

local function shuffled(list, rng: Random)
	local copy = table.clone(list)
	for i = #copy, 2, -1 do
		local j = rng:NextInteger(1, i)
		copy[i], copy[j] = copy[j], copy[i]
	end
	return copy
end

return function(run)
	local R = run:layout("Rootmap")
	local arena = run.arena
	local rng = Random.new()
	local live = true
	run:onCleanup(function()
		live = false
	end)
	local function W(v: Vector3): Vector3
		return Stage3.world(run, v)
	end
	local g = arena.grid

	run:checkpoint(R.Arrive)
	run:say({
		{ "Captain Mira", "The Rootvault's map is somewhere in that chamber, among copies. Match the seal on the door. A decoy will not open anything." },
	})
	run:waitArrival()
	run:giveSpirits()

	-- the seal at the door, and which alcove holds the match
	local seals = shuffled(Stage3.Seals, rng)
	local right = rng:NextInteger(1, 3)
	arena.setSeal(`SEAL\n{seals[right].name}`, seals[right].color)
	for i, alcove in arena.alcoves do
		alcove.tag(seals[i].name, seals[i].color)
	end

	local phase = "pick" -- pick, escape or reset
	local chosen: number? = nil
	local prompts = {}
	for i, alcove in arena.alcoves do
		local prompt = Kit.prompt(alcove.prompt, "Take", "Map", 0.4)
		prompts[i] = prompt
		prompt.Triggered:Connect(function(player)
			if phase == "pick" and chosen == nil and live and run.roster[player.UserId] then
				chosen = i
			end
		end)
	end

	local attemptId = 0

	-- One go at the whole chamber. True if someone reached the far arch in time.
	local function attempt(): boolean
		attemptId += 1
		local mine = attemptId
		local function ok(): boolean
			return live and attemptId == mine
		end
		phase, chosen = "pick", nil
		for i, alcove in arena.alcoves do
			alcove.scroll.Transparency = 0
			prompts[i].Enabled = true
		end
		arena.door.hide()
		for _, wall in arena.walls do
			for _, gate in wall do
				gate.hide()
			end
		end
		arena.arch(false)
		run:objective("Compare the seal at the door with the three maps, then take the one that matches.", W(arena.hallAt))
		run:waitUntil(function()
			return chosen ~= nil
		end)
		local picked = chosen :: number
		arena.alcoves[picked].scroll.Transparency = 1
		for _, prompt in prompts do
			prompt.Enabled = false
		end

		if picked ~= right then
			phase = "reset"
			run:fx({ kind = "toast", text = "A decoy. The roots shudder and the chamber starts over." })
			run:fx({ kind = "sound", name = "Rumble" })
			run:resetTo(R.Arrive, W(arena.hallAt))
			task.wait(1.6)
			return false
		end

		-- the right map: the roots begin to close
		phase = "escape"
		run:fx({ kind = "sound", name = "Chime" })
		run:fx({ kind = "shake", amount = 1 })
		run:say({ { "You", "The seal matches. The roots are moving. The fox is already running." } })
		local route = { rng:NextInteger(1, 3), rng:NextInteger(1, 3), rng:NextInteger(1, 3) }
		-- how far east the sealed part reaches: nobody may be west of it (local X) once it is shut
		local sealX: number? = nil
		local function closeOthers(k: number)
			for o, gate in arena.walls[k] do
				if o ~= route[k] then
					Stage3.close(run, gate, ok, 2)
				end
			end
			run:fx({ kind = "sound", name = "Rumble" })
		end
		task.spawn(function()
			local started = os.clock()
			local function at(t: number): boolean
				while ok() and os.clock() - started < t do
					task.wait(0.1)
				end
				return ok()
			end
			if not at(0.3) then
				return
			end
			Stage3.close(run, arena.door, ok, 2)
			sealX = g.pos(4, 5).X
			closeOthers(1)
			if not at(4) then
				return
			end
			closeOthers(2)
			if not at(8) then
				return
			end
			closeOthers(3)
			for k = 1, 3 do
				if not at(11 + 7 * (k - 1)) then
					return
				end
				-- the last opening of this wall seals; anyone still on the near side is shut in
				Stage3.close(run, arena.walls[k][route[k]], ok, 2)
				sealX = arena.wallX[k]
				run:fx({ kind = "shake", amount = 0.8 })
			end
		end)

		-- the fox's glow runs ahead through the openings that stay
		local rows = arena.openRows
		local fox = run:companion(W(g.pos(11, rows[route[1]])), "Guide fox")
		run:objective("The roots are closing! Follow the fox's glow through the openings.", W(g.pos(13, rows[route[1]])))
		task.spawn(function()
			local legs = {
				g.pos(13, rows[route[1]]), g.pos(16, rows[route[2]]), g.pos(19, rows[route[2]]),
				g.pos(22, rows[route[3]]), g.pos(25, rows[route[3]]), g.pos(28, 5), g.pos(31, 5),
			}
			for _, leg in legs do
				if not ok() or not fox.root.Parent then
					return
				end
				fox.walkTo(W(leg), 14)
				run:fx({ kind = "burst", position = W(leg) + Vector3.new(0, 3, 0), color = AMBER })
				-- it waits at each opening until you are close behind
				run:waitUntil(function()
					return not ok() or run:near(fox.at(), 14)
				end)
			end
		end)

		-- success: someone at the arch. Trapped: someone is west of the roots that have sealed (this
		-- also catches a member who respawned at the chamber door after it shut)
		local function shutIn(): boolean
			return sealX ~= nil and Stage3.anyone(run, function(l)
				return l.X < (sealX :: number) - 2
			end)
		end
		run:waitUntil(function()
			return run:near(W(arena.archAt), 9) or shutIn()
		end)
		local trapped = shutIn() and not run:near(W(arena.archAt), 9)
		attemptId += 1 -- stops the timers
		fox.root:Destroy()
		if trapped then
			phase = "reset"
			run:fx({ kind = "toast", text = "The roots seal behind you. The chamber draws you back to its door." })
			run:fx({ kind = "sound", name = "Rumble" })
			run:resetTo(R.Arrive, W(arena.hallAt))
			task.wait(1.6)
			return false
		end
		return true
	end

	repeat
	until attempt()

	arena.arch(true)
	run:fx({ kind = "sound", name = "Chime" })
	run:fx({ kind = "burst", position = W(arena.archAt) + Vector3.new(0, 6, 0), color = AMBER })
	run:say({ { "You", "The far arch, and the map still in my hand. A ranger's chart of ward stones, drawn in green ink." } })
	task.wait(1.2)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "A ranger's chart of the ward stones. You woke those wards yourself, so its road is already awake." },
		{ "Captain Mira", "Follow it to the Rootvault, under the old roots. The Ruin Stagguard keeps the door." },
	})
end
