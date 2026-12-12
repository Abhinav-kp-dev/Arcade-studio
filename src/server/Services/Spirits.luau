--!strict
-- Flicker: a follow-offset part. The server owns every gameplay outcome; this module only
-- moves the spirit and forwards validated-shape commands to the Missions handler.
-- Owner: backend.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Config = require(Shared.Config.OldBridge)
local World = require(script.Parent.PrototypeWorld)

type Flicker = { part: Part, hold: Vector3? }

local Spirits = {}

local flickers: { [Player]: Flicker } = {}
local lastCommand: { [Player]: number } = {}
local commandHandler: ((Player, string) -> ())? = nil

function Spirits.setCommandHandler(handler: (Player, string) -> ())
	commandHandler = handler
end

function Spirits.spawn(player: Player)
	Spirits.despawn(player)

	local part = Instance.new("Part")
	part.Name = "Flicker_" .. player.Name
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(1.5, 1.5, 1.5)
	part.Color = Color3.fromRGB(255, 160, 60)
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	local light = Instance.new("PointLight")
	light.Range = 12
	light.Color = Color3.fromRGB(255, 170, 80)
	light.Parent = part
	part.Parent = World.Folder

	flickers[player] = { part = part, hold = nil }
end

function Spirits.despawn(player: Player)
	local flicker = flickers[player]
	if flicker then
		flickers[player] = nil
		flicker.part:Destroy()
	end
end

-- Send Flicker to rest at a world position (nil = follow the player again).
function Spirits.holdAt(player: Player, position: Vector3?)
	local flicker = flickers[player]
	if flicker then
		flicker.hold = position
	end
end

local function handleCommand(player: Player, socketId: unknown)
	if typeof(socketId) ~= "string" or #socketId > 32 then
		return
	end
	local now = os.clock()
	if now - (lastCommand[player] or 0) < Config.SpiritCommandCooldown then
		return
	end
	lastCommand[player] = now

	if commandHandler then
		commandHandler(player, socketId)
	end
end

function Spirits.start()
	Remotes.get("SpiritCommand").OnServerEvent:Connect(handleCommand)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastCommand[player] = nil
		Spirits.despawn(player)
	end)

	RunService.Heartbeat:Connect(function(dt: number)
		for player, flicker in flickers do
			local target: Vector3
			if flicker.hold then
				target = flicker.hold
			else
				local character = player.Character
				local root = if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
				if not root then
					continue
				end
				target = root.Position + Vector3.new(3, 3, 3)
			end
			target += Vector3.new(0, math.sin(os.clock() * 3) * 0.4, 0)
			flicker.part.Position = flicker.part.Position:Lerp(target, math.min(1, dt * 6))
		end
	end)

	print("[Spirits] started")
end

return Spirits
