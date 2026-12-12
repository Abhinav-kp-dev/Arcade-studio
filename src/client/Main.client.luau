--!strict
-- Client entry point. Each controller lives in Controllers/ and exposes start().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Remotes = require(Shared.Remotes)

local UIController = require(script.Parent.Controllers.UIController)

UIController.start()

Remotes.get("Ping"):FireServer()

print(`[{GameConfig.GameName}] client started`)
