--!strict
-- Server entry point. Each system lives in Services/ and exposes start().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
require(Shared.Remotes) -- creates the RemoteEvents before anything else needs them

local Services = script.Parent.Services

-- Order matters: data and world first, Missions last (it wires the others together).
for _, name in { "PlayerData", "PrototypeWorld", "Combat", "Spirits", "Missions", "Parties" } do
	require(Services[name]).start()
end

print(`[{GameConfig.GameName}] server started`)
