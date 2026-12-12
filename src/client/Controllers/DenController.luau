-- Draws your own den: the trophies you earned and the decorations you placed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)

local DenController = {}

local C = Color3.fromRGB
local folder: Folder

-- Decoration spots inside the hut, relative to its floor centre.
local SLOTS = {
	Vector3.new(0, 0.6, 0), Vector3.new(-4.5, 0.6, 3), Vector3.new(4.5, 0.6, 3),
	Vector3.new(-4.5, 0.6, -2), Vector3.new(4, 0.6, 0), Vector3.new(0, 0.6, 3.6),
}

local function part(size: Vector3, position: Vector3, color: Color3, material: Enum.Material?, shape: Enum.PartType?)
	local p = Instance.new("Part")
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.Position = position
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.Parent = folder
	return p
end

local V = Vector3.new
local WOOD, DARK, FABRIC = Enum.Material.Wood, Enum.Material.Metal, Enum.Material.Fabric

local builders = {
	rug = function(at)
		part(V(5, 0.12, 3.6), at + V(0, 0.1, 0), C(140, 50, 70), FABRIC)
		part(V(4, 0.14, 2.6), at + V(0, 0.11, 0), C(212, 168, 86), FABRIC)
		part(V(3, 0.16, 1.6), at + V(0, 0.12, 0), C(70, 56, 100), FABRIC)
	end,
	table = function(at)
		part(V(3, 0.3, 2), at + V(0, 1.2, 0), C(150, 108, 70), WOOD)
		for _, x in { -1.2, 1.2 } do
			part(V(0.3, 1.1, 1.6), at + V(x, 0.55, 0), C(100, 70, 46), WOOD)
		end
		part(V(0.5, 0.5, 0.5), at + V(0.4, 1.6, 0), C(220, 220, 230), nil)
	end,
	lamp = function(at)
		part(V(0.25, 2.4, 0.25), at + V(0, 1.2, 0), C(70, 48, 36), WOOD)
		local shade = part(V(1.3, 1.4, 1.3), at + V(0, 2.9, 0), C(255, 208, 140), Enum.Material.Neon, Enum.PartType.Ball)
		local light = Instance.new("PointLight")
		light.Color = C(255, 196, 120)
		light.Range = 9
		light.Brightness = 0.5
		light.Parent = shade
	end,
	plant = function(at)
		part(V(1, 1, 1), at + V(0, 0.5, 0), C(166, 90, 66), Enum.Material.Brick)
		for _, o in { V(0, 1.6, 0), V(0.5, 1.3, 0.2), V(-0.5, 1.4, -0.2), V(0, 2.1, 0.3) } do
			part(V(1, 1, 1), at + o, C(72, 140, 80), Enum.Material.Grass, Enum.PartType.Ball)
		end
	end,
	bedroll = function(at)
		part(V(2.2, 0.4, 3), at + V(0, 0.2, 0), C(80, 110, 150), FABRIC)
		part(V(1.6, 0.4, 0.8), at + V(0, 0.55, 1), C(236, 228, 210), FABRIC)
	end,
	bookshelf = function(at)
		part(V(3, 3.6, 0.8), at + V(0, 1.8, 0), C(100, 70, 46), WOOD)
		for row = 0, 2 do
			for i = 0, 5 do
				part(V(0.3, 0.8, 0.5), at + V(-1.1 + i * 0.44, 0.8 + row * 1.1, -0.25), Color3.fromHSV((i * 0.17 + row * 0.3) % 1, 0.45, 0.8), nil)
			end
		end
	end,
	banner = function(at)
		part(V(0.25, 4.6, 0.25), at + V(0, 2.3, 0), C(70, 48, 36), WOOD)
		part(V(2, 3, 0.15), at + V(1.1, 3, 0), C(120, 40, 60), FABRIC)
		part(V(0.7, 0.7, 0.2), at + V(1.1, 3.2, 0), C(255, 196, 100), Enum.Material.Neon)
	end,
	moonwell = function(at)
		part(V(2.6, 1, 2.6), at + V(0, 0.5, 0), C(130, 130, 150), Enum.Material.Marble)
		local water = part(V(2.1, 0.15, 2.1), at + V(0, 1.02, 0), C(130, 200, 255), Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color = C(150, 200, 255)
		light.Range = 12
		light.Parent = water
	end,
}

local trophies = {
	lantern = function(at)
		part(V(0.9, 1.2, 0.9), at, C(255, 170, 80), Enum.Material.Neon)
		part(V(1.2, 0.25, 1.2), at + V(0, 0.75, 0), C(70, 48, 36), DARK)
		part(V(1.2, 0.25, 1.2), at - V(0, 0.75, 0), C(70, 48, 36), DARK)
	end,
	sign = function(at)
		part(V(2.4, 1.2, 0.2), at, C(128, 92, 60), WOOD)
		part(V(1.4, 0.15, 0.1), at + V(0, 0.1, -0.15), C(40, 30, 30), nil)
		part(V(0.5, 0.5, 0.1), at + V(0.7, -0.25, -0.15), C(212, 168, 86), DARK)
	end,
	seal = function(at)
		part(V(0.3, 1.6, 1.6), at, C(212, 168, 86), DARK, Enum.PartType.Cylinder).CFrame = CFrame.new(at) * CFrame.Angles(0, math.rad(90), 0)
		part(V(0.6, 0.6, 0.15), at + V(0, 0, -0.2), C(130, 210, 255), Enum.Material.Neon)
	end,
}

local function render(profile)
	folder:ClearAllChildren()
	for i, id in { "lantern", "sign", "seal" } do
		if profile.trophies[id] then
			trophies[id](Layout.Den + V((i - 2) * 3.4, 5.9, 5))
		end
	end
	for slot, id in profile.den do
		local spot = SLOTS[tonumber(slot) or 0]
		if spot and builders[id] then
			builders[id](Layout.Den + spot)
		end
	end
end

function DenController.start()
	folder = Instance.new("Folder")
	folder.Name = "MyDen"
	folder.Parent = Workspace
	Remotes.get("Profile").OnClientEvent:Connect(render)
end

return DenController
