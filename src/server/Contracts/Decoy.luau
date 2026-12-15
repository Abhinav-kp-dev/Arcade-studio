-- World 1 · Drowned Archive · The Archivist's Decoy. The dock ledger names the seal the archive
-- pass is stamped with. Three couriers wait on three moored boats, each with a satchel bearing a
-- wax seal (a colour and an imprint). Speak to the one whose seal matches the ledger and take the
-- pass. Any other courier is a decoy: they give a hint, and the ledger can be read again.
-- Which three seals are out, which courier holds which, and which one is right, change every run.
local Services = script.Parent.Parent.Services
local Actors = require(Services.Actors)
local Kit = require(script.Parent.Parent.World.Kit)
local Stage2 = require(script.Parent.Parent.World.Stage2)

local function shuffle(rng: Random, list: { any }): { any }
	local copy = table.clone(list)
	for i = #copy, 2, -1 do
		local j = rng:NextInteger(1, i)
		copy[i], copy[j] = copy[j], copy[i]
	end
	return copy
end

return function(run)
	local R = run:layout("Decoy")
	local arena = run.arena
	local rng = Random.new()

	-- three of the five seals, dealt to the three satchels; one of the three is the right one
	local deal = shuffle(rng, Stage2.Seals)
	local right = rng:NextInteger(1, #arena.couriers)
	local wanted
	for i, courier in arena.couriers do
		arena.setSeal(i, deal[i])
		if i == right then
			wanted = deal[i]
		end
		-- the courier stands on the boat (the figure is drawn by the client)
		local npc = Actors.npc(courier.name, courier.feet, Vector3.new(0, 0, -1), courier.style)
		run:onCleanup(function()
			npc:Destroy()
		end)
	end

	run:checkpoint(R.Arrive)
	run:say({
		{ "Captain Mira", "Three couriers swear they carry the archive pass. Only one does. Check the dock ledger for the delivery seal before you speak to any of them." },
	})
	run:waitArrival()
	run:objective("Read the dock ledger at the end of the jetty.", arena.ledgerAt)

	local readLedger = false
	local done = false
	local wrongCount = 0

	local function tell(speaker: string, text: string)
		run:say({ { speaker, text } })
	end

	-- the ledger: can be read as often as you like
	local ledgerPrompt = Kit.prompt(arena.ledger, "Read", "Dock ledger", 0.3)
	ledgerPrompt.Triggered:Connect(function(player)
		if done or not run.roster[player.UserId] then
			return
		end
		readLedger = true
		tell("Dock ledger", `Parcel for the archive. Delivery seal: {wanted.name}. {wanted.colorName} wax, a {wanted.shapeName} pressed into it.`)
		run:objective(`Find the courier whose satchel bears the {wanted.name} seal.`, arena.boatsAt)
		run:note(`Seal to find: {wanted.name}`)
		run:broadcast()
	end)

	-- the couriers
	for i, courier in arena.couriers do
		local prompt = Kit.prompt(courier.talk, "Speak", courier.name, 0.3)
		prompt.Triggered:Connect(function(player)
			if done or not run.roster[player.UserId] then
				return
			end
			if not readLedger then
				tell(courier.name, "Looking for a parcel? The dock ledger says what the archive is expecting. Read it first.")
				return
			end
			if i == right then
				done = true
				prompt.Enabled = false
				ledgerPrompt.Enabled = false
				tell(courier.name, `Your {wanted.name} seal. I have been holding this for you. The archive pass is yours.`)
				run:fx({ kind = "sound", name = "Chime" })
				run:fx({ kind = "burst", position = courier.feet + Vector3.new(0, 5, 0), color = Color3.fromRGB(255, 220, 140) })
			else
				wrongCount += 1
				local mine = courier.symbol
				-- a hint about the right seal; the first points at its wax, the next at its imprint
				local hint = if wrongCount % 2 == 1
					then `The seal you want is pressed in {wanted.colorName} wax.`
					else `The seal you want has a {wanted.shapeName} pressed into it.`
				tell(courier.name, `Not me. My satchel is the {mine.name} seal. {hint} Read the ledger again if you have forgotten.`)
			end
		end)
	end

	run:waitUntil(function()
		return done
	end)

	run:objective("Take the archive pass back to the guild board.", arena.ledgerAt)
	task.wait(1.4)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "The pass is sealed in the Archivist's own wax. Whoever staged those decoys knew we would come asking." },
	})
end
