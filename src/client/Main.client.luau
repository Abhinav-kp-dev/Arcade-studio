--!strict
-- Client entry point. UI, input and effects start here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)

print(`[{GameConfig.GameName}] client started`)
