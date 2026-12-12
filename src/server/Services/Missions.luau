-- Contract engine. A contract is a script (src/server/Contracts/) that runs as a thread and
-- waits on objectives. The engine owns runs, the board, rewards, checkpoints and cleanup.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared.Config.Contracts)
local GameConfig = require(Shared.Config.GameConfig)
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)

local Services = script.Parent
local World = require(Services.WorldService)
local Actors = require(Services.Actors)
local Spirits = require(Services.Spirits)
local Parties = require(Services.Parties)
local PlayerData = require(Services.PlayerData)
local Combat = require(Services.Combat)
local Kit = require(Services.Parent.World.Kit)

local Missions = {}

local runs: { [string]: any } = {} -- contract id -> run (one per area per server)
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
	})
end

function Run:broadcast()
	for _, player in self:members() do
		self:sendState(player)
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
		scale = self.scale, bounds = bounds,
		targets = function()
			return self:members()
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
	if runs[run.id] ~= run then
		return
	end
	runs[run.id] = nil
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
		if abandoned then
			Remotes.get("Fx"):FireClient(player, { kind = "toast", text = "Contract abandoned." })
		end
	end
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
		if not entry then
			continue
		end
		local first = not entry.data.completed[run.id]
		local coin = if first then info.Coin else math.floor(info.Coin * 0.4)
		local rep = if first then info.Reputation else 2
		local promoted = false
		PlayerData.update(player, function(data)
			data.coin += coin
			data.reputation += rep
			data.completed[run.id] = (data.completed[run.id] or 0) + 1
			data.trophies[info.Trophy] = true
			if run.hasSpirit then
				data.spirit = true
			end
			if run.id == "warden" then
				data.routes.oldBridge = true
				if data.rank == "E" and data.completed.rain and data.completed.marker then
					data.rank = "D"
					promoted = true
				end
			end
		end)
		Remotes.get("Fx"):FireClient(player, {
			kind = "reward", title = info.Title, coin = coin, reputation = rep,
			trophy = if first then info.Trophy else nil, promoted = promoted,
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
	if runs[id] then
		toast(player, "Another squad is on this contract. Try again soon.")
		return
	end
	local ok, why = unlocked(player, id)
	if not ok then
		toast(player, why :: string)
		return
	end

	local roster, count = {}, 0
	for _, member in Parties.members(player) do
		if PlayerData.get(member) and not runOf(member) then
			roster[member.UserId] = true
			count += 1
		end
	end
	local run = setmetatable({
		id = id, runId = HttpService:GenerateGUID(false), roster = roster,
		scale = GameConfig.PartyHealthScale[math.clamp(count, 1, 4)],
		actors = {}, cleanups = {}, sockets = {}, text = "", respawn = Layout.Spawn,
		paid = false, hasSpirit = false, emptySince = nil,
	}, Run)
	runs[id] = run

	for _, member in run:members() do
		if PlayerData.get(member).data.spirit then
			Spirits.ensure(member)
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
			locked = not ok, why = why, busy = runs[id] ~= nil,
			done = entry ~= nil and entry.data.completed[id] ~= nil,
		})
	end
	Remotes.get("Fx"):FireClient(player, { kind = "board", contracts = list })
end

local function nearBoard(player: Player): boolean
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and ((hrp :: BasePart).Position - Layout.Board).Magnitude <= 18
end

function Missions.start(contractScripts)
	scripts = contractScripts

	Combat.setTargetRule(function(player, actor)
		local run = runOf(player)
		return run ~= nil and run.actors[actor] == true
	end)

	Spirits.setCommandHandler(function(player)
		local run = runOf(player)
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not run or not hrp then
			return
		end
		for socket in run.sockets do
			if ((hrp :: BasePart).Position - socket.position).Magnitude <= socket.radius then
				socket.by = player
				return
			end
		end
		toast(player, "Flicker finds nothing to light here.")
	end)

	World.BoardPrompt.Triggered:Connect(function(player)
		local run = runOf(player)
		if run and run.claimable then
			run.claimed = player
		else
			sendBoard(player)
		end
	end)

	Remotes.get("Board").OnServerEvent:Connect(function(player, action: unknown, id: unknown)
		if action == "abandon" then
			local run = runOf(player)
			if run then
				run.roster[player.UserId] = nil
				Remotes.get("MissionState"):FireClient(player, { active = false })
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
		elseif action == "accept" and type(id) == "string" and scripts[id] and nearBoard(player) then
			accept(player, id)
		end
	end)

	-- Downed players rejoin at the checkpoint; completed objectives stay completed.
	local function watch(player: Player)
		-- An unlocked route is visible again on the next visit.
		local profile = PlayerData.get(player)
		if profile and profile.data.routes.oldBridge and not runs.warden then
			World.OldBridge.restore()
			World.NearLantern(true)
			World.FarLantern(true)
		end
		local function onCharacter(character: Model)
			local run = runOf(player)
			if run then
				local hrp = character:WaitForChild("HumanoidRootPart", 5)
				task.wait(0.2)
				if hrp and runOf(player) == run then
					character:PivotTo(CFrame.new(run.respawn + Vector3.new(0, 4, 0)))
					run:sendState(player)
					if run.hasSpirit then
						Spirits.ensure(player)
					end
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
	self.claimable = true
	self:checkpoint(Layout.Spawn)
	self:objective("Return to the guild board and claim your reward.", Layout.Board)
	self:waitUntil(function()
		return self.claimed ~= nil
	end)
end

return Missions
