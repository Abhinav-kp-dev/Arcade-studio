-- Real Roblox terrain for ground, cliffs, water and hills. Boxes are aligned to the 4-stud
-- voxel grid so walkable edges land where the layout says they are.
local Workspace = game:GetService("Workspace")

local Ground = {}
local terrain = Workspace.Terrain

local function box(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number): (CFrame, Vector3)
	return CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), Vector3.new(x1 - x0, y1 - y0, z1 - z0)
end

function Ground.fill(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, material: Enum.Material)
	local cf, size = box(x0, x1, y0, y1, z0, z1)
	terrain:FillBlock(cf, size, material)
end

-- Smooth terrain renders 2 studs above the height a fill reaches, so walkable fills stop short
-- by that much and the surface lands exactly on `top`.
local LIFT = 2

-- A walkable plateau: grass on top, rock underneath. `top` is the walking height.
function Ground.plateau(x0: number, x1: number, top: number, z0: number, z1: number, material: Enum.Material?)
	local fill = top - LIFT
	Ground.fill(x0, x1, fill - 28, fill - 4, z0, z1, Enum.Material.Rock)
	Ground.fill(x0, x1, fill - 4, fill, z0, z1, material or Enum.Material.Grass)
end

-- Repaints the top layer (roads, yards, sand).
function Ground.surface(x0: number, x1: number, top: number, z0: number, z1: number, material: Enum.Material)
	Ground.fill(x0, x1, top - LIFT - 4, top - LIFT, z0, z1, material)
end

-- Large areas are filled in tiles, which the terrain engine handles more reliably.
function Ground.tiles(x0: number, x1: number, top: number, z0: number, z1: number)
	for x = x0, x1 - 1, 256 do
		for z = z0, z1 - 1, 256 do
			Ground.plateau(x, math.min(x + 256, x1), top, z, math.min(z + 256, z1))
		end
	end
end

-- A walkable slope. Height rises from `low` at z0 to `high` at z1.
function Ground.ramp(x0: number, x1: number, low: number, high: number, z0: number, z1: number, material: Enum.Material)
	local run, rise = math.abs(z1 - z0), high - low
	local cf = CFrame.new((x0 + x1) / 2, (low + high) / 2 - LIFT, (z0 + z1) / 2) * CFrame.Angles(0, if z1 < z0 then math.pi else 0, 0)
	terrain:FillWedge(cf, Vector3.new(x1 - x0, rise, run), material)
end

function Ground.ball(center: Vector3, radius: number, material: Enum.Material)
	terrain:FillBall(center, radius, material)
end

-- A lumpy hill or mountain made of overlapping balls, rock with a grass cap.
function Ground.mountain(base: Vector3, radius: number, rng: Random)
	terrain:FillBall(base, radius, Enum.Material.Rock)
	for _ = 1, 3 do
		local offset = Vector3.new(rng:NextNumber(-0.6, 0.6), rng:NextNumber(0.3, 0.9), rng:NextNumber(-0.6, 0.6)) * radius
		local size = radius * rng:NextNumber(0.45, 0.7)
		terrain:FillBall(base + offset, size, Enum.Material.Rock)
		terrain:FillBall(base + offset + Vector3.new(0, size * 0.35, 0), size * 0.8, if rng:NextNumber() < 0.6 then Enum.Material.Grass else Enum.Material.Slate)
	end
end

function Ground.clear(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number)
	local cf, size = box(x0, x1, y0, y1, z0, z1)
	terrain:FillBlock(cf, size, Enum.Material.Air)
end

-- True if there is dry ground at height `top` here: something solid just below, nothing above.
-- Reads voxels, so it works in the same frame the terrain was written.
function Ground.level(x: number, z: number, top: number): boolean
	-- Look well above too: a mountain can overhang open ground.
	local region = Region3.new(Vector3.new(x - 1, top - 6, z - 1), Vector3.new(x + 1, top + 64, z + 1)):ExpandToGrid(4)
	local materials, occupancy = terrain:ReadVoxels(region, 4)
	local size = materials.Size
	local low = region.CFrame.Position.Y - region.Size.Y / 2
	for i = 1, size.X do
		for k = 1, size.Z do
			for j = 1, size.Y do
				local bottom = low + (j - 1) * 4
				local material, amount = materials[i][j][k], occupancy[i][j][k]
				if material == Enum.Material.Water and bottom < top + 4 and bottom + 4 > top - 4 and amount > 0.05 then
					return false
				end
				if bottom >= top and amount > 0.2 and material ~= Enum.Material.Air then
					return false -- buried: a hill or cliff stands here
				end
				if bottom + 4 == top and (amount < 0.3 or material == Enum.Material.Air) then
					return false -- nothing underneath
				end
			end
		end
	end
	return true
end

-- Ground or shallow water at `top`: somewhere a reed could grow.
function Ground.standable(x: number, z: number, top: number): boolean
	local region = Region3.new(Vector3.new(x - 1, top + 2, z - 1), Vector3.new(x + 1, top + 10, z + 1)):ExpandToGrid(4)
	local materials, occupancy = terrain:ReadVoxels(region, 4)
	for i = 1, materials.Size.X do
		for j = 1, materials.Size.Y do
			for k = 1, materials.Size.Z do
				if occupancy[i][j][k] > 0.2 and materials[i][j][k] ~= Enum.Material.Air then
					return false
				end
			end
		end
	end
	return true
end

function Ground.style()
	terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(86, 126, 66))
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(84, 112, 56))
	terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(108, 104, 112))
	terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(132, 108, 80))
	terrain:SetMaterialColor(Enum.Material.Cobblestone, Color3.fromRGB(142, 136, 132))
	terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(184, 164, 122))
	terrain:SetMaterialColor(Enum.Material.Sandstone, Color3.fromRGB(166, 138, 108)) -- the training grounds' packed earth
	-- Shorter blades, so props and feet stay visible. Older engines do not have the property.
	pcall(function()
		(terrain :: any).GrassLength = 0.15
	end)
	terrain.WaterColor = Color3.fromRGB(52, 108, 128)
	terrain.WaterTransparency = 0.45
	terrain.WaterReflectance = 0.6
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8
end

return Ground
