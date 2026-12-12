-- Flicker, the companion. The server moves it and owns every command outcome; the client
-- draws the fox. Missions open "sockets"; a command succeeds only near an open one.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)
local World = require(script.Parent.WorldService)

local Spirits = {}

local flickers: { [Player]: { root: Part, hold: Vector3? } } = {}
local lastCommand: { [Player]: number } = {}
local commandHandler: ((Player) -> ())? = nil

function Spirits.setCommandHandler(handler: (Player) -> ())
	commandHandler = handler
end

function Spirits.ensure(player: Player, at: Vector3?)
	if flickers[player] then
		return
	end
	local root = Instance.new("Part")
	root.Name = "flicker"
	root.Size = Vector3.one
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	root.Position = at or (if hrp then (hrp :: BasePart).Position else Layout.Spawn)
	root:SetAttribute("Kind", "flicker")
	root:SetAttribute("Owner", player.UserId)
	root:SetAttribute("State", "idle")
	root.Parent = World.Actors
	flickers[player] = { root = root, hold = nil }
end

function Spirits.despawn(player: Player)
	local flicker = flickers[player]
	if flicker then
		flickers[player] = nil
		flicker.root:Destroy()
	end
end

function Spirits.holdAt(player: Player, position: Vector3?)
	local flicker = flickers[player]
	if flicker then
		flicker.hold = position
		flicker.root:SetAttribute("State", if position then "hold" else "idle")
	end
end

function Spirits.start()
	Remotes.get("SpiritCommand").OnServerEvent:Connect(function(player)
		local t = os.clock()
		if not flickers[player] or t - (lastCommand[player] or 0) < Balance.Spirit.Cooldown then
			return
		end
		lastCommand[player] = t
		if commandHandler then
			commandHandler(player)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastCommand[player] = nil
		Spirits.despawn(player)
	end)

	RunService.Heartbeat:Connect(function(dt)
		for player, flicker in flickers do
			local character = player.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local goal = flicker.hold
			local look: Vector3
			if goal then
				look = goal + Vector3.new(0, 0, -1)
			else
				if not hrp then
					continue
				end
				goal = (hrp.CFrame * CFrame.new(3.2, -1.6, 2.5)).Position
				look = (goal :: Vector3) + hrp.CFrame.LookVector
			end
			local pos = flicker.root.Position:Lerp(goal :: Vector3, math.min(1, dt * 5))
			if (pos - (goal :: Vector3)).Magnitude > 60 then
				pos = goal :: Vector3
			end
			local flatLook = Vector3.new(look.X, pos.Y, look.Z)
			flicker.root.CFrame = if (flatLook - pos).Magnitude > 0.1 then CFrame.lookAt(pos, flatLook) else CFrame.new(pos)
		end
	end)
	print("[Spirits] started")
end

return Spirits
