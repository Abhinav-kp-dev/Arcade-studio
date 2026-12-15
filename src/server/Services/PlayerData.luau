-- One versioned profile per player. Saves to a DataStore when available; if a load fails the
-- session runs from memory and is never written, so existing progress cannot be overwritten.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Outfits = require(Shared.Config.Outfits)
local Swords = require(Shared.Config.Swords)
local Den = require(Shared.Config.Den)
local Remotes = require(Shared.Remotes)
local Grants = require(script.Parent.Parent.Grants)

local PlayerData = {}

local store: DataStore? = nil
local profiles: { [Player]: any } = {}
local readyCallbacks: { (Player) -> () } = {}
local changeCallbacks: { (Player, any) -> () } = {}

local function default()
	local owned = {}
	for id, item in Den.Items do
		if item.Price == 0 then
			owned[id] = true
		end
	end
	return {
		version = 3, revision = 0, rank = "E", reputation = 0, coin = 0, spirit = false,
		completed = {}, trophies = {}, routes = {}, lanterns = {}, hearts = 0, lastMail = 0,
		swords = { oath = true }, sword = "oath", vest = false, tonics = 0, treats = 0, bond = 0, owned = owned, den = {},
		materials = {}, forging = "",
		fish = {}, -- heaviest catch of each kind, by id
		maps = {}, -- dungeon maps bought, by dungeon id
		mapRoutes = {}, -- checkpoints reached on each map's route (MapRoutes.key), so a map remembers how far you got
		bounties = { active = {}, ready = {} }, -- guild bounties held, and when each comes back
		outfits = { rags = 30 }, outfit = "rags", -- durability left of each outfit owned, and the one worn
		trail = true, -- whether the costume trail is shown
	}
end

-- The four swords sold before the fifteen-sword ladder, and what each became.
local RENAMED = { iron = "forged", moonsteel = "steel", lantern = "guild" }

local function migrate(data, savedVersion: number)
	if savedVersion >= 3 then
		return
	end
	local swords = {}
	for id, has in data.swords do
		swords[RENAMED[id] or id] = has
	end
	swords.oath = true
	data.swords = swords
	data.sword = RENAMED[data.sword] or data.sword
end

local function copy(t)
	return HttpService:JSONDecode(HttpService:JSONEncode(t))
end

function PlayerData.get(player: Player)
	return profiles[player]
end

function PlayerData.onReady(callback: (Player) -> ())
	table.insert(readyCallbacks, callback)
	for player in profiles do
		task.spawn(callback, player)
	end
end

function PlayerData.onChange(callback: (Player, any) -> ())
	table.insert(changeCallbacks, callback)
end

function PlayerData.push(player: Player)
	local entry = profiles[player]
	if not entry then
		return
	end
	local data = entry.data
	Remotes.get("Profile"):FireClient(player, {
		rank = data.rank, reputation = data.reputation, coin = data.coin, spirit = data.spirit,
		completed = data.completed, trophies = data.trophies, routes = data.routes,
		spiritKind = data.spiritKind, spiritName = data.spiritName, lanterns = data.lanterns,
		owned = data.owned, den = data.den, saving = entry.canSave,
		maps = data.maps, mapRoutes = data.mapRoutes, outfits = data.outfits, outfit = data.outfit, trail = data.trail, materials = data.materials, forging = data.forging, passes = entry.passes, trial = entry.trial,
		swords = PlayerData.swords(player), sword = data.sword, vest = data.vest, tonics = data.tonics, treats = data.treats, bond = data.bond,
	})
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		local rank = stats:FindFirstChild("Rank") :: StringValue
		local coin = stats:FindFirstChild("Coin") :: IntValue
		rank.Value = data.rank
		player:SetAttribute("Rank", data.rank) -- name tags read this
		player:SetAttribute("Power", Outfits.power(data, Swords.get(data.sword).damage))
		coin.Value = data.coin
	end
end

-- Swords you forged plus the ones your game passes give you. Pass swords are never written
-- to the save: Roblox is asked again each time you join.
function PlayerData.swords(player: Player): { [string]: boolean }
	local entry = profiles[player]
	local all = {}
	if entry then
		for id, has in entry.data.swords do
			all[id] = has
		end
		for id in entry.passes do
			all[id] = true
		end
	end
	return all
end

-- All profile changes go through here so the client and leaderboard stay in step.
function PlayerData.update(player: Player, change: (any) -> ())
	local entry = profiles[player]
	if not entry then
		return
	end
	change(entry.data)
	entry.dirty = true
	PlayerData.push(player)
	for _, callback in changeCallbacks do
		task.spawn(callback, player, entry.data)
	end
end

local function save(player: Player)
	local entry = profiles[player]
	if not entry or not entry.canSave or not entry.dirty or not store then
		return
	end
	local snapshot = copy(entry.data)
	snapshot.revision += 1
	local wrote = false
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync("u" .. player.UserId, function(old)
			-- Another server saved something newer: keep theirs.
			if old and (old.revision or 0) >= snapshot.revision then
				wrote = false
				return nil
			end
			wrote = true
			return snapshot
		end)
	end)
	if ok and wrote then
		entry.data.revision = snapshot.revision
		entry.dirty = false
	elseif ok then
		-- The stored profile is newer than ours. Never write over it again this session.
		entry.canSave = false
		warn("[PlayerData] newer save found; saving disabled for this session")
		PlayerData.push(player)
	else
		warn("[PlayerData] save failed:", err)
	end
end

local function setup(player: Player)
	if profiles[player] then
		return
	end
	-- Shift is the dodge key, so it must not also toggle mouse lock.
	player.DevEnableMouseLock = false
	local data, canSave = default(), false
	local savedVersion = 3
	if store then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return (store :: DataStore):GetAsync("u" .. player.UserId)
			end)
			if ok then
				canSave = true
				if result then
					savedVersion = result.version or 1
					for key, value in result do
						data[key] = value
					end
				end
				break
			end
			warn(`[PlayerData] load attempt {attempt} failed: {result}`)
			if string.find(tostring(result), "not allowed") then
				break -- Studio API access is off; retrying cannot help
			end
			task.wait(attempt)
		end
	end
	if not player.Parent then
		return
	end
	-- Version 1 saves had one spirit, the fox from the first contract.
	if data.spirit and not data.spiritKind then
		data.spiritKind, data.spiritName = "fox", "Flicker"
	end
	migrate(data, savedVersion)
	data.version = 3
	data.mapRoutes = data.mapRoutes or {} -- saves from before the route maps
	local granted = Grants.apply(player.UserId, data)

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local rank = Instance.new("StringValue")
	rank.Name = "Rank"
	rank.Parent = stats
	local coin = Instance.new("IntValue")
	coin.Name = "Coin"
	coin.Parent = stats
	stats.Parent = player

	profiles[player] = { data = data, canSave = canSave, dirty = granted, passes = {}, trial = nil }
	PlayerData.push(player)
	if granted then
		task.spawn(save, player) -- keep a gift straight away, not at the next autosave
	end
	if not canSave then
		Remotes.get("Fx"):FireClient(player, { kind = "toast", text = "Progress will not be saved this session." })
	end
	for _, callback in readyCallbacks do
		task.spawn(callback, player)
	end
end

function PlayerData.start()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(GameConfig.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[PlayerData] DataStore unavailable:", result)
	end

	Players.PlayerAdded:Connect(setup)
	local asked: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
	Remotes.get("Ready").OnServerEvent:Connect(function(player)
		if os.clock() - (asked[player] or 0) > 2 then
			asked[player] = os.clock()
			PlayerData.push(player)
		end
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(setup, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		profiles[player] = nil
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			save(player)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(90)
			for _, player in Players:GetPlayers() do
				save(player)
				task.wait(1)
			end
		end
	end)
	print("[PlayerData] started")
end

return PlayerData
