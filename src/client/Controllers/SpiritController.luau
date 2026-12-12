-- Your lost spirit's hiding place. It is built only on your own screen, so every recruit
-- searches for their own and nobody waits in line.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Theme = require(script.Parent.Parent:WaitForChild("UI").Theme)

local SpiritController = {}

local player = Players.LocalPlayer
local nest: Model? = nil
local wisp: BasePart? = nil
local home = Vector3.zero

local GLOW = Color3.fromRGB(150, 220, 255)

local function part(parent: Instance, shape: Enum.PartType, size: Vector3, position: Vector3, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Shape = shape
	p.Size = size
	p.Position = position
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Parent = parent
	return p
end

local function build(at: Vector3)
	local model = Instance.new("Model")
	model.Name = "LostSpiritNest"
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2
		part(model, Enum.PartType.Ball, Vector3.one * 1.4, at + Vector3.new(math.cos(a) * 3.6, 0.4, math.sin(a) * 3.6), Color3.fromRGB(128, 126, 140), Enum.Material.Slate)
	end
	local glow = part(model, Enum.PartType.Ball, Vector3.one * 1.3, at + Vector3.new(0, 2.4, 0), GLOW, Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = GLOW, 24, 2
	light.Parent = glow
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(GLOW)
	sparks.Size = NumberSequence.new(0.6, 0)
	sparks.Lifetime = NumberRange.new(1, 2)
	sparks.Rate = 14
	sparks.Speed = NumberRange.new(1, 3)
	sparks.LightEmission = 1
	sparks.Parent = glow
	-- A thin beam of light, visible over the trees.
	local beam = part(model, Enum.PartType.Block, Vector3.new(0.5, 60, 0.5), at + Vector3.new(0, 33, 0), GLOW, Enum.Material.Neon)
	beam.Transparency = 0.6

	local gui = Theme.make("BillboardGui", { Size = UDim2.fromOffset(160, 24), StudsOffsetWorldSpace = Vector3.new(0, 2, 0), MaxDistance = 90, AlwaysOnTop = true, Adornee = glow, Parent = glow })
	Theme.text({ Text = "Your lost spirit", Font = Theme.Bold, TextSize = 15, TextColor3 = GLOW, TextStrokeTransparency = 0.3, Size = UDim2.fromScale(1, 1), Parent = gui })

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Rescue"
	prompt.ObjectText = "Your spirit"
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = glow
	prompt.Triggered:Connect(function()
		Remotes.get("Spirit"):FireServer("rescue")
	end)

	model.Parent = Workspace
	nest, wisp, home = model, glow, at + Vector3.new(0, 2.4, 0)
end

local function refresh()
	if nest then
		nest:Destroy()
		nest, wisp = nil, nil
	end
	local at = player:GetAttribute("LostSpirit")
	if at then
		build(at)
	end
end

function SpiritController.start()
	player:GetAttributeChangedSignal("LostSpirit"):Connect(refresh)
	refresh()
	RunService.RenderStepped:Connect(function()
		if wisp then
			local t = os.clock()
			wisp.Position = home + Vector3.new(math.sin(t * 1.3) * 0.8, math.sin(t * 2.7) * 0.4, math.cos(t * 1.7) * 0.8)
		end
	end)
end

return SpiritController
