-- Contract engine. A contract is a script (src/server/Contracts/) that runs as a thread and
-- waits on objectives. The engine owns runs, the board, rewards, checkpoints and cleanup.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared.Config.Contracts)
local Outfits = require(Shared.Config.Outfits)
local Swords = require(Shared.Config.Swords)
local GameConfig = require(Shared.Config.GameConfig)
local Layout = require(Shared.Layout)
local Ranks = require(Shared.Config.Ranks)
local Maps = require(Shared.Config.Maps)
local Remotes = require(Shared.Remotes)

local Services = script.Parent
local World = require(Services.WorldService)
local Actors = require(Services.Actors)
local Spirits = require(Services.Spirits)
local Parties = require(Services.Parties)
local PlayerData = require(Services.PlayerData)
local Bounties = require(script.Parent.Bounties)
local Combat = require(Services.Combat)
local Kit = require(Services.Parent.World.Kit)

local Missions = {}

local runs: { [string]: any } = {} -- run id -> run. Every run has its own arena.
local scripts: { [string]: (any) -> () } = {}

local Run = {}
Run.__index = Run

local function runOf(player: Player)
	for _, run in runs do
		if run.roster[player.UserId] then
			return run
		end
	end
	return nil
end

function Run:members(): { Player }
	local list = {}
	for userId in self.roster do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			table.insert(list, player)
		end
	end
	return list
end

function Run:fx(data)
	for _, player in self:members() do
		Remotes.get("Fx"):FireClient(player, data)
	end
end

function Run:say(lines: { { string } })
	self:fx({ kind = "dialogue", lines = lines })
end

function Run:sendState(player: Player)
	Remotes.get("MissionState"):FireClient(player, {
		active = true, contract = self.id, runId = self.runId, title = Contracts[self.id].Title,
		text = self.text, marker = self.marker, progress = self.progress, socket = self.socketPos,
		inside = self.inside[player.UserId] == true,
	})
end

function Run:broadcast()
	for _, player in self:members() do
		self:sendState(player)
	end
end

-- A world position from coordinates local to this run's arena.
function Run:at(x: number, y: number, z: number): Vector3
	return Layout.at(x, y, z) + self.arena.origin
end

-- This arena's copy of Layout.Rain / Marker / Warden, in world coordinates.
function Run:layout(name: string): any
	return Layout.shift((Layout :: any)[name], self.arena.origin)
end

function Run:localPos(position: Vector3): Vector3
	return position - self.arena.origin
end

local function toTown(player: Player, run)
	run.inside[player.UserId] = nil
	player:SetAttribute("Area", "town")
	World.travel(player, Layout.Spawn, Layout.Board)
	if run.arena.model.Parent then
		run.arena.model:RemovePersistentPlayer(player)
	end
end

local function enterArena(player: Player, run, position: Vector3, look: Vector3?)
	run.inside[player.UserId] = true
	run.arena.model:AddPersistentPlayer(player)
	player:SetAttribute("Area", run.id)
	World.travel(player, position, look)
	if runs[run.runId] == run then
		run:sendState(player)
		if run.hasSpirit then
			Spirits.ensure(player)
		end
	end
end

-- Waits until the first member walks through the town gate for this contract.
function Run:waitArrival()
	local gate = Layout.Gates[self.id]
	self:objective(`Walk out to the {gate.label} gate.`, gate.position)
	self:waitUntil(function()
		return next(self.inside) ~= nil
	end)
end

function Run:returnHome()
	for _, player in self:members() do
		if self.inside[player.UserId] then
			task.spawn(toTown, player, self)
		end
	end
end

function Run:objective(text: string, marker: Vector3?)
	self.text, self.marker, self.progress = text, marker, nil
	self:broadcast()
end

function Run:checkpoint(position: Vector3)
	self.respawn = position
end

function Run:onCleanup(fn: () -> ())
	table.insert(self.cleanups, fn)
end

function Run:waitUntil(predicate: () -> boolean)
	while not predicate() do
		task.wait(0.15)
	end
end

function Run:near(position: Vector3, radius: number): boolean
	for _, player in self:members() do
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if hrp and ((hrp :: BasePart).Position - position).Magnitude <= radius then
			return true
		end
	end
	return false
end

function Run:waitNear(position: Vector3, radius: number)
	self:waitUntil(function()
		return self:near(position, radius)
	end)
end

-- True once any member's position satisfies the test (e.g. has passed a line).
function Run:waitPast(test: (Vector3) -> boolean)
	self:waitUntil(function()
		for _, player in self:members() do
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if hrp and test((hrp :: BasePart).Position) then
				return true
			end
		end
		return false
	end)
end

function Run:spawn(kind: string, position: Vector3, bounds)
	local actor = Actors.spawn(kind, position, {
		scale = self.scale, bounds = bounds, runId = self.runId,
		targets = function()
			-- Only members who have actually arrived can be attacked.
			local list = {}
			for _, player in self:members() do
				if self.inside[player.UserId] then
					table.insert(list, player)
				end
			end
			return list
		end,
	})
	self.actors[actor] = true
	return actor
end

function Run:waitDefeated(list)
	self:waitUntil(function()
		for _, actor in list do
			if actor.alive then
				return false
			end
		end
		return true
	end)
end

function Run:giveSpirits(at: Vector3?)
	self.hasSpirit = true
	for _, player in self:members() do
		Spirits.ensure(player, at)
	end
end

-- Opens a spirit socket and waits for a member to command Flicker there.
function Run:socket(position: Vector3, radius: number?): Player
	local socket = { position = position, radius = radius or 22, by = nil }
	self.sockets[socket] = true
	self.socketPos = position
	self:broadcast()
	self:waitUntil(function()
		return socket.by ~= nil
	end)
	self.sockets[socket] = nil
	self.socketPos = nil
	Spirits.holdAt(socket.by, position + Vector3.new(0, 3, 0))
	self:fx({ kind = "sound", name = "Shimmer" })
	self:fx({ kind = "burst", position = position + Vector3.new(0, 3, 0), color = Color3.fromRGB(255, 180, 90) })
	return socket.by
end

-- A prompt that any member may trigger. Returns when one does.
function Run:prompt(part: BasePart, action: string, object: string): Player
	local prompt = Kit.prompt(part, action, object, 0.4)
	local by = nil
	prompt.Triggered:Connect(function(player)
		if self.roster[player.UserId] then
			by = player
		end
	end)
	self:onCleanup(function()
		prompt:Destroy()
	end)
	self:waitUntil(function()
		return by ~= nil
	end)
	prompt:Destroy()
	return by :: any
end

local function finish(run, abandoned: boolean)
	if runs[run.runId] ~= run then
		return
	end
	runs[run.runId] = nil
	for actor in run.actors do
		Actors.remove(actor)
	end
	for _, fn in run.cleanups do
		task.spawn(fn)
	end
	for _, player in run:members() do
		Spirits.holdAt(player, nil)
		local entry = PlayerData.get(player)
		if not (entry and entry.data.spirit) then
			Spirits.despawn(player)
		end
		Remotes.get("MissionState"):FireClient(player, { active = false })
		if run.inside[player.UserId] then
			task.spawn(toTown, player, run)
		end
		if abandoned then
			Remotes.get("Fx"):FireClient(player, { kind = "toast", text = "Contract abandoned." })
		end
	end
	-- Let everyone leave before the ground goes.
	task.delay(4, World.releaseArena, run.arena)
end

local function abort(run)
	if run.thread and coroutine.status(run.thread) ~= "dead" then
		task.cancel(run.thread)
	end
	finish(run, true)
end

-- Rewards are granted once per run, to every member still present.
local function reward(run)
	if run.paid then
		return
	end
	run.paid = true
	local info = Contracts[run.id]
	for _, player in run:members() do
		local entry = PlayerData.get(player)
		-- A dungeon pays those who fought in it, not those who never walked through the door.
		if not entry or (info.Dungeon and not run.inside[player.UserId]) then
			continue
		end
		local first = not entry.data.completed[run.id]
		local coin = if first then info.Coin else math.floor(info.Coin * 0.4)
		local rep = if first then info.Reputation else 2
		local promoted = nil
		PlayerData.update(player, function(data)
			data.coin += coin
			data.reputation += rep
			data.completed[run.id] = (data.completed[run.id] or 0) + 1
			data.trophies[info.Trophy] = true
			for material, count in info.Loot or {} do
				data.materials[material] = (data.materials[material] or 0) + count
			end
			if run.hasSpirit then
				data.spirit = true
			end
			if run.id == "warden" then
				data.routes.oldBridge = true
			end
			promoted = Ranks.promote(data)
		end)
		Bounties.record(player, "clear", run.id)
		Remotes.get("Fx"):FireClient(player, {
			kind = "reward", title = info.Title, coin = coin, reputation = rep,
			trophy = if first then info.Trophy else nil, promoted = promoted, dungeon = info.Dungeon, loot = info.Loot,
		})
		if entry.data.spirit then
			Spirits.ensure(player)
		end
	end
end

local function unlocked(player: Player, id: string): (boolean, string?)
	local entry = PlayerData.get(player)
	if not entry then
		return false, "Your profile is still loading."
	end
	if Contracts[id].NeedsSpirit and not entry.data.spiritKind then
		return false, "First find your own spirit out in Rainwood."
	end
	local rank = Contracts[id].Rank
	if rank and not Ranks.atLeast(entry.data.rank, rank) then
		for _, need in Ranks.Ladder[entry.data.rank].needs do
			if not entry.data.completed[need] then
				return false, `This needs rank {rank}. Next: {Contracts[need].Title}`
			end
		end
		return false, `This needs rank {rank}.`
	end
	for _, need in Contracts[id].Requires do
		if not entry.data.completed[need] then
			return false, "First finish: " .. Contracts[need].Title
		end
	end
	return true, nil
end

local function toast(player: Player, text: string)
	Remotes.get("Fx"):FireClient(player, { kind = "toast", text = text })
end

local function accept(player: Player, id: string)
	if runOf(player) then
		toast(player, "Finish or abandon your current contract first.")
		return
	end
	if not Parties.isLeader(player) then
		toast(player, "Your party leader chooses the contract.")
		return
	end
	local ok, why = unlocked(player, id)
	if not ok then
		toast(player, why :: string)
		return
	end

	local dungeon = Contracts[id].Dungeon
	-- A dungeon's seal opens to whoever holds its map; their party walks in with them.
	if dungeon and not Maps.owned(id, PlayerData.get(player).data) then
		toast(player, "The seal does not stir. Buy the map to this place at Wickrest Goods first.")
		return
	end
	-- a word of warning, not a lock: you may still walk in underpowered
	local wanted = Contracts[id].Power
	if wanted then
		for _, member in Parties.members(player) do
			local entry = PlayerData.get(member)
			local mine = entry and Outfits.power(entry.data, Swords.get(entry.data.sword).damage)
			if mine and mine < wanted then
				toast(member, `This wants power {wanted}; yours is {mine}. Brann and Lumi can help.`)
			end
		end
	end
	local roster, count = {}, 0
	for _, member in Parties.members(player) do
		if not PlayerData.get(member) or runOf(member) then
			continue
		end
		local mayJoin, reason = true, nil
		if dungeon then
			-- Dungeons are rank trials: each member must have earned this one.
			mayJoin, reason = unlocked(member, id)
		elseif Contracts[id].NeedsSpirit and not PlayerData.get(member).data.spiritKind then
			mayJoin, reason = false, "Find your own spirit before joining a contract."
		end
		if mayJoin then
			roster[member.UserId] = true
			count += 1
		else
			toast(member, reason :: string)
		end
	end
	local arena = World.acquireArena(id)
	if not arena then
		toast(player, "No space for another squad right now. Try again soon.")
		return
	end
	if runOf(player) or not player.Parent then
		World.releaseArena(arena)
		return
	end
	local run = setmetatable({
		id = id, runId = HttpService:GenerateGUID(false), roster = roster, arena = arena,
		scale = GameConfig.PartyHealthScale[math.clamp(count, 1, 4)],
		actors = {}, cleanups = {}, sockets = {}, inside = {}, text = "",
		respawn = Layout.shift((Layout :: any)[id:sub(1, 1):upper() .. id:sub(2)], arena.origin).Arrive,
		paid = false, hasSpirit = false, emptySince = nil,
	}, Run)
	runs[run.runId] = run

	for _, member in run:members() do
		if PlayerData.get(member).data.spirit then
			Spirits.ensure(member)
		end
	end
	-- Those already at the dungeon door go straight in; the rest walk up to it.
	if dungeon then
		local gate = Layout.Gates[id]
		for _, member in run:members() do
			local hrp = member.Character and member.Character:FindFirstChild("HumanoidRootPart")
			if member == player or (hrp and ((hrp :: BasePart).Position - gate.position).Magnitude < 45) then
				run.inside[member.UserId] = true
				task.spawn(enterArena, member, run, run.respawn)
			end
		end
	end

	run.thread = task.spawn(function()
		local success, err = pcall(scripts[id], run)
		if success then
			reward(run)
			finish(run, false)
		else
			warn(`[Missions] {id} failed: {err}`)
			finish(run, true)
		end
	end)
end

local function sendBoard(player: Player)
	local list = {}
	for _, id in Contracts.Order do
		local info = Contracts[id]
		local ok, why = unlocked(player, id)
		local entry = PlayerData.get(player)
		table.insert(list, {
			id = id, title = info.Title, kind = info.Type, summary = info.Summary,
			coin = info.Coin, reputation = info.Reputation,
			locked = not ok, why = why,
			done = entry ~= nil and entry.data.completed[id] ~= nil,
		})
	end
	Remotes.get("Fx"):FireClient(player, { kind = "board", contracts = list, bounties = Bounties.board(player) })
end

local function nearBoard(player: Player): boolean
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and ((hrp :: BasePart).Position - Layout.Board).Magnitude <= 18
end

-- The nearest open ground just outside a warded land, on whichever of its edges is closest and
-- does not lead into another ward. With none, back to the village.
local function outside(land, position: Vector3, profile: any): Vector3
	local box = land.box
	local best, bestDistance = Layout.Spawn, math.huge
	for _, edge in {
		{ position.X - box[1], box[1] - 8, position.Z, box[1] > Layout.ValleyMin.X },
		{ box[2] - position.X, box[2] + 8, position.Z, box[2] < Layout.ValleyMax.X },
		{ position.Z - box[3], position.X, box[3] - 8, box[3] > Layout.ValleyMin.Z },
		{ box[4] - position.Z, position.X, box[4] + 8, box[4] < Layout.ValleyMax.Z },
	} do
		local beyond = Ranks.landAt(edge[2], edge[3])
		if edge[4] and edge[1] < bestDistance and (not beyond or Ranks.open(beyond, profile)) then
			bestDistance = edge[1]
			best = Layout.at(edge[2], Layout.heightAt(edge[2], edge[3]), edge[3])
		end
	end
	return best
end

function Missions.start(contractScripts)
	scripts = contractScripts

	Combat.setTargetRule(function(player, actor)
		local run = runOf(player)
		return run ~= nil and run.actors[actor] == true
	end)

	Spirits.addCommandHandler(function(player)
		local run = runOf(player)
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not run or not hrp then
			return false
		end
		for socket in run.sockets do
			if ((hrp :: BasePart).Position - socket.position).Magnitude <= socket.radius then
				socket.by = player
				return true
			end
		end
		return false
	end)

	World.BoardPrompt.Triggered:Connect(function(player)
		local run = runOf(player)
		if run and run.claimable then
			run.claimed = player
		else
			sendBoard(player)
		end
	end)

	for id, door in World.DungeonDoors do
		door.Triggered:Connect(function(player)
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if hrp and ((hrp :: BasePart).Position - Layout.Gates[id].position).Magnitude < 30 then
				accept(player, id)
			end
		end)
	end

	Remotes.get("Board").OnServerEvent:Connect(function(player, action: unknown, id: unknown)
		if action == "abandon" then
			local run = runOf(player)
			if run then
				run.roster[player.UserId] = nil
				Remotes.get("MissionState"):FireClient(player, { active = false })
				if run.inside[player.UserId] then
					task.spawn(toTown, player, run)
				end
				local entry = PlayerData.get(player)
				if not (entry and entry.data.spirit) then
					Spirits.despawn(player)
				else
					Spirits.holdAt(player, nil)
				end
				if #run:members() == 0 then
					abort(run)
				end
			end
		elseif action == "accept" and type(id) == "string" and table.find(Contracts.Order, id) and nearBoard(player) then
			accept(player, id)
		end
	end)

	-- Downed players rejoin at the checkpoint; completed objectives stay completed.
	local function watch(player: Player)
		player:SetAttribute("Area", "town")
		local function onCharacter(character: Model)
			local run = runOf(player)
			if run and run.inside[player.UserId] then
				local hrp = character:WaitForChild("HumanoidRootPart", 5)
				task.wait(0.2)
				if hrp and runOf(player) == run then
					enterArena(player, run, run.respawn)
				end
			end
		end
		player.CharacterAdded:Connect(onCharacter)
		local entry = PlayerData.get(player)
		if entry and entry.data.spirit then
			Spirits.ensure(player)
		end
		if player.Character then
			task.spawn(onCharacter, player.Character)
		end
	end
	PlayerData.onReady(watch)

	World.fallTarget = function(player: Player, from: Vector3): Vector3
		local run = runOf(player)
		if run and run.inside[player.UserId] then
			return run.respawn
		end
		-- A tumble into the ravine puts you back on the near bank, not all the way home.
		if from.X > Layout.Ravine[1] - 20 and from.X < Layout.Ravine[2] + 20 then
			return Layout.at(Layout.Ravine[1] - 30, 0, -64)
		end
		return Layout.Spawn
	end

	-- Gates into arenas, the warded lands, and the far shore, which only route holders may visit.
	local warned: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
	task.spawn(function()
		while true do
			task.wait(0.25)
			for _, player in Players:GetPlayers() do
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not hrp then
					continue
				end
				local position = hrp.Position
				local run = runOf(player)
				if run and not run.inside[player.UserId] then
					local gate = Layout.Gates[run.id]
					local flat = Vector3.new(position.X - gate.position.X, 0, position.Z - gate.position.Z)
					if flat.Magnitude < 7 then
						task.spawn(enterArena, player, run, run.respawn)
					end
				end
				local land = if player:GetAttribute("Area") == "town" then Ranks.landAt(position.X, position.Z) else nil
				local holder = PlayerData.get(player)
				if land and holder and not Ranks.open(land, holder.data) then
					task.spawn(World.travel, player, outside(land, position, holder.data))
					if os.clock() - (warned[player] or 0) > 4 then
						warned[player] = os.clock()
						toast(player, `The ward around {land.name} holds. {land.why} first.`)
					end
				end
				local lo, hi = Layout.FarShoreMin, Layout.FarShoreMax
				if position.X > lo.X and position.X < hi.X + 200 and math.abs(position.Z) < 760 then
					local entry = PlayerData.get(player)
					if not (entry and entry.data.routes.oldBridge) then
						task.spawn(World.travel, player, Layout.at(Layout.Ravine[1] - 30, 0, -64), Layout.Spawn)
					end
				end
			end
		end
	end)

	-- A run whose players have all gone is closed after a grace period for reconnects.
	task.spawn(function()
		while true do
			task.wait(2)
			for _, run in runs do
				if #run:members() == 0 then
					run.emptySince = run.emptySince or os.clock()
					if os.clock() - run.emptySince > 30 then
						abort(run)
					end
				else
					run.emptySince = nil
				end
			end
		end
	end)
	print("[Missions] started")
end

-- The final step of every contract: walk back and claim at the board.
function Run:claimAtBoard()
	self:returnHome()
	self.claimable = true
	self:checkpoint(Layout.Spawn)
	self:objective("Return to the guild board and claim your reward.", Layout.Board)
	self:waitUntil(function()
		return self.claimed ~= nil
	end)
end

return Missions
