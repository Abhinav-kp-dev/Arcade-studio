--!strict
-- Player profile. PROTOTYPE: in memory only, resets on rejoin.
-- TODO (weeks 4-5): versioned DataStore profile, session lock (ProfileStore), never overwrite
-- after a failed load. Owner: backend.

local Players = game:GetService("Players")

local PlayerData = {}

local profiles: { [Player]: { Coin: number, Reputation: number } } = {}

local function setup(player: Player)
	if profiles[player] then
		return
	end
	profiles[player] = { Coin = 0, Reputation = 0 }

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local coin = Instance.new("IntValue")
	coin.Name = "Coin"
	coin.Parent = leaderstats
	local rep = Instance.new("IntValue")
	rep.Name = "Reputation"
	rep.Parent = leaderstats
	leaderstats.Parent = player
end

local function sync(player: Player)
	local profile = profiles[player]
	local stats = player:FindFirstChild("leaderstats")
	if not profile or not stats then
		return
	end
	local coin = stats:FindFirstChild("Coin") :: IntValue
	local rep = stats:FindFirstChild("Reputation") :: IntValue
	coin.Value = profile.Coin
	rep.Value = profile.Reputation
end

function PlayerData.give(player: Player, coin: number, reputation: number)
	local profile = profiles[player]
	if not profile then
		return
	end
	profile.Coin += coin
	profile.Reputation += reputation
	sync(player)
end

function PlayerData.start()
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do
		setup(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		profiles[player] = nil
	end)
	print("[PlayerData] started (in memory)")
end

return PlayerData
