--!strict
-- PLACEHOLDER HUD for the Old Bridge prototype. The frontend owner should replace this with
-- real UI. Contract with the server: see docs/REMOTES.md.
--   Attack:        FireServer()                (no payload)
--   SpiritCommand: FireServer(socketId: string)
--   MissionState:  OnClientEvent({ step, text, runId })
-- Keys: F = attack, Q = hold light. Buttons work on touch.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Config = require(Shared.Config.OldBridge)

local UIController = {}

local function makeButton(parent: ScreenGui, text: string, position: UDim2, onClick: () -> ()): TextButton
	local button = Instance.new("TextButton")
	button.Text = text
	button.Size = UDim2.fromOffset(160, 60)
	button.Position = position
	button.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextScaled = true
	button.Parent = parent
	button.Activated:Connect(onClick)
	return button
end

function UIController.start()
	local attackRemote = Remotes.get("Attack")
	local spiritRemote = Remotes.get("SpiritCommand")
	local stateRemote = Remotes.get("MissionState")

	local gui = Instance.new("ScreenGui")
	gui.Name = "PlaceholderHUD"
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.6, 0, 0, 50)
	label.Position = UDim2.new(0.2, 0, 0, 10)
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	label.BackgroundTransparency = 0.3
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Text = Config.Text.idle
	label.Parent = gui

	local function attack()
		attackRemote:FireServer()
	end
	local function holdLight()
		spiritRemote:FireServer(Config.SocketId)
	end

	makeButton(gui, "Attack (F)", UDim2.new(1, -180, 1, -160), attack)
	makeButton(gui, "Hold Light (Q)", UDim2.new(1, -180, 1, -230), holdLight)

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.F then
			attack()
		elseif input.KeyCode == Enum.KeyCode.Q then
			holdLight()
		end
	end)

	stateRemote.OnClientEvent:Connect(function(state: { text: string })
		label.Text = state.text
	end)
end

return UIController
