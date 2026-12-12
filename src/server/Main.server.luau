--!strict
-- Server entry point. Each system lives in Services/ and exposes start().

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Parent.Services.DataService)

DataService.start()

-- Example remote: always validate client input on the server.
Remotes.get("Ping").OnServerEvent:Connect(function(player: Player)
	print(`[{GameConfig.GameName}] ping from {player.Name}`)
end)

Players.PlayerAdded:Connect(function(player: Player)
	print(`[{GameConfig.GameName}] {player.Name} joined`)
end)

print(`[{GameConfig.GameName}] server started`)
