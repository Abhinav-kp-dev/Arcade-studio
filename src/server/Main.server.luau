--!strict
-- Server entry point. Add server systems (data, shop, combat...) as modules and start them here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)

Players.PlayerAdded:Connect(function(player: Player)
	print(`[{GameConfig.GameName}] {player.Name} joined`)
end)

print(`[{GameConfig.GameName}] server started`)
