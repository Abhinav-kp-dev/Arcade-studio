-- Things that matter once a server is full: players do not block each other, everyone's health
-- and rank are visible for name tags and party frames, and the server reports its size.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.GameConfig)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local World = require(script.Parent.WorldService)

local Presence = {}

local GROUP = "Adventurers"

local function group(part: Instance)
	if part:IsA("BasePart") then
		part.CollisionGroup = GROUP
	end
end

local function watchCharacter(player: Player, character: Model)
	for _, part in character:GetDescendants() do
		group(part)
	end
	character.DescendantAdded:Connect(group)

	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	local function publish()
		player:SetAttribute("Health", math.ceil(humanoid.Health))
		player:SetAttribute("MaxHealth", humanoid.MaxHealth)
	end
	humanoid.HealthChanged:Connect(publish)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(publish)
	publish()
end

-- The board in the guild hall lists who is in town.
local function writeRoll()
	local board = World.RollOfHonour
	if not board then
		return
	end
	local lines = { "ROLL OF HONOUR", "" }
	for _, player in Players:GetPlayers() do
		table.insert(lines, `[{player:GetAttribute("Rank") or "E"}]  {player.DisplayName}`)
	end
	board.Text = table.concat(lines, "\n")
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("Rank"):Connect(writeRoll)
	writeRoll()
	player.CharacterAdded:Connect(function(character)
		watchCharacter(player, character)
	end)
	if player.Character then
		task.spawn(watchCharacter, player, player.Character)
	end
end

function Presence.start()
	PhysicsService:RegisterCollisionGroup(GROUP)
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false)
	World.PartyPrompt.Triggered:Connect(function(player)
		Remotes.get("Fx"):FireClient(player, { kind = "party" })
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(writeRoll)
	end)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	if Players.MaxPlayers ~= GameConfig.MaxPlayers then
		warn(`[Presence] server size is {Players.MaxPlayers}; set it to {GameConfig.MaxPlayers} in the experience's settings`)
	end
	print("[Presence] started")
end

return Presence
