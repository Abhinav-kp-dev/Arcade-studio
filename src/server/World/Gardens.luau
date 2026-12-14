-- Lantern Gardens, the park south of the village (docs/GARDENS.md): a pond with a bridge and a
-- jetty, a pavilion, a campfire, picnic blankets, swings and seats everywhere. Returns the
-- fishing spots, the wish dock and the catch board for Services/Fishing.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Kit)
local Scenery = require(script.Parent.Scenery)
local Ground = require(script.Parent.Ground)
local Stonework = require(script.Parent.Stonework)
local Charm = require(script.Parent.Charm)

local Gardens = {}

local H = Layout.H
local SURFACE = Layout.PondSurface
local C = Color3.fromRGB
local V = Vector3.new
local CF, A = CFrame.new, CFrame.Angles
local MAT = Enum.Material
local VERMILION, VERMILION_DARK = C(206, 62, 44), C(150, 38, 34)

local function at(x: number, y: number, z: number): Vector3
	return V(x, H + y, z)
end

-- The pond is three overlapping rounds: {x, z, radius}.
local POND = { { 118, 232, 34 }, { 96, 240, 24 }, { 142, 224, 22 } }
local BRIDGE_X, BRIDGE_FROM, BRIDGE_TO, BRIDGE_RISE = 118, 190, 274, 5.5

local function inPond(x: number, z: number, margin: number): boolean
	for _, disc in POND do
		if (x - disc[1]) ^ 2 + (z - disc[2]) ^ 2 < (disc[3] + margin) ^ 2 then
			return true
		end
	end
	return false
end

---------------------------------------------------------------- ground and water
local function terrain()
	local land = Workspace.Terrain
	local lo, hi = Layout.GardensMin, Layout.GardensMax
	-- level lawn over whatever the marsh left there
	Ground.clear(lo.X - 4, hi.X + 4, H, H + 24, lo.Z, hi.Z + 2)
	Ground.plateau(lo.X - 4, hi.X + 4, H, lo.Z - 4, hi.Z + 2, MAT.Grass)

	local function disc(d, bottom: number, top: number, material: Enum.Material, trim: number?)
		land:FillCylinder(CF(d[1], (bottom + top) / 2, d[2]), top - bottom, d[3] - (trim or 0), material)
	end
	for _, d in POND do
		disc(d, H - 12, H + 4, MAT.Air)
	end
	-- a sandy shelf you can wade out from, and a deeper middle
	for _, d in POND do
		disc(d, H - 12, H - 6, MAT.Sand)
		disc(d, H - 6, H - 2, MAT.Water)
	end
	for _, d in POND do
		disc(d, H - 12, H - 6, MAT.Water, 7)
		disc(d, H - 16, H - 12, MAT.Sand, 5)
	end

	-- paths
	local function path(x0: number, x1: number, z0: number, z1: number)
		Ground.surface(x0, x1, H, z0, z1, MAT.Cobblestone)
	end
	path(68, 76, 156, 188) -- from the gate
	path(52, 188, 180, 188) -- along the north
	path(52, 60, 188, 280) -- down the west side
	path(60, 68, 236, 244) -- to the jetty
	path(52, 188, 276, 284) -- along the south
	path(180, 188, 188, 276) -- down the east side
	path(20, 52, 204, 212) -- to the pavilion
	path(20, 52, 252, 260) -- to the fire
	Ground.surface(114, 122, H, 184, BRIDGE_FROM, MAT.Cobblestone)
	Ground.surface(114, 122, H, BRIDGE_TO, 280, MAT.Cobblestone)
end

---------------------------------------------------------------- pieces
local function seat(folder: Instance, cf: CFrame, size: Vector3, color: Color3, material: Enum.Material): Seat
	local part = Instance.new("Seat")
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.Parent = folder
	return part
end

-- A seat on the ground at `position`, facing `toward`.
local function facing(position: Vector3, toward: Vector3): CFrame
	return CFrame.lookAt(position, V(toward.X, position.Y, toward.Z))
end

local function bench(s, folder: Instance, position: Vector3, toward: Vector3)
	local look = s.theme
	local cf = facing(position + V(0, 1.5, 0), toward)
	seat(folder, cf, V(6, 0.6, 2), look.wood, MAT.WoodPlanks)
	s.part(V(6, 0.6, 0.35), cf * CF(0, 1.6, 1.05) * A(-0.12, 0, 0), look.wood, MAT.WoodPlanks)
	s.part(V(6, 0.5, 0.35), cf * CF(0, 0.85, 1) * A(-0.12, 0, 0), look.wood, MAT.WoodPlanks)
	for _, x in { -2.7, 2.7 } do
		s.part(V(0.45, 1.4, 1.9), cf * CF(x, -0.95, 0), look.dark, MAT.Metal)
		s.part(V(0.4, 2.6, 0.3), cf * CF(x, 0.6, 1.1) * A(-0.12, 0, 0), look.dark, MAT.Metal)
		s.part(V(0.5, 0.3, 2.2), cf * CF(x, 0.9, -0.1), look.dark, MAT.Metal)
	end
end

-- A flowering tree: one of the forest's own leaf meshes, small and coloured pink.
local function blossom(s, folder: Instance, position: Vector3, scale: number, rng: Random)
	local kind = if rng:NextNumber() < 0.5 then "greatoak" else "greatoak2"
	local turn = CF(position - V(0, 0.2, 0)) * A(0, rng:NextNumber(0, math.pi * 2), 0)
	local model = Scenery.prop(folder, kind, turn, 0.42 * scale)
	if model then
		local shades = { C(244, 164, 192), C(255, 202, 220) }
		local i = 0
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				if part.Name == "canopy" then
					i += 1
					part.Color = shades[(i - 1) % #shades + 1]
					part.Material = MAT.Grass
					part:AddTag("Foliage")
					part.CanQuery = true
				else
					part.Color = C(104, 76, 64)
				end
			end
		end
	end
	Scenery.solid(folder, CF(position + V(0, 3, 0) * scale), V(2, 6, 2) * scale)
	Charm.motes(folder, position + V(0, 9, 0) * scale, V(9, 2, 9) * scale, C(255, 186, 214), 3, -1.8, 8, 0.34)
	for _ = 1, 22 do
		local petal = position + V(rng:NextNumber(-6, 6), 0.06, rng:NextNumber(-6, 6)) * scale
		if not inPond(petal.X, petal.Z, 0) then
			s.part(V(0.4, 0.05, 0.3), CF(petal) * A(0, rng:NextNumber(0, 3), 0), C(250, 186, 208), MAT.SmoothPlastic)
		end
	end
end

local function flowerbed(s, position: Vector3, rng: Random)
	local look = s.theme
	s.part(V(7, 0.5, 2.8), CF(position + V(0, 0.25, 0)), C(92, 66, 48), MAT.Ground)
	for _, z in { -1.55, 1.55 } do
		s.part(V(7.4, 0.7, 0.35), CF(position + V(0, 0.35, z)), look.stone, MAT.Cobblestone)
	end
	local colors = { C(236, 96, 110), C(250, 196, 70), C(160, 122, 226), C(250, 246, 240) }
	for _ = 1, 14 do
		local spot = position + V(rng:NextNumber(-3.2, 3.2), 0.5, rng:NextNumber(-1.1, 1.1))
		local tall = rng:NextNumber(0.5, 1.1)
		s.part(V(0.1, tall, 0.1), CF(spot + V(0, tall / 2, 0)), look.moss, MAT.Grass)
		s.part(V(1, 1, 1) * rng:NextNumber(0.4, 0.65), CF(spot + V(0, tall + 0.15, 0)), colors[rng:NextInteger(1, #colors)], MAT.SmoothPlastic, Enum.PartType.Ball)
	end
end

---------------------------------------------------------------- the pond
local function bridge(s, folder: Instance)
	local look = s.theme
	local N = 28
	local function point(i: number, x: number, up: number): Vector3
		local t = i / N
		return at(x, math.sin(math.pi * t) * BRIDGE_RISE + up, BRIDGE_FROM + (BRIDGE_TO - BRIDGE_FROM) * t)
	end
	for i = 0, N - 1 do
		local a, b = point(i, BRIDGE_X, 0), point(i + 1, BRIDGE_X, 0)
		local run = CFrame.lookAt((a + b) / 2, b)
		local length = (b - a).Magnitude
		s.solid(V(8, 0.6, length + 0.12), run * CF(0, -0.25, 0), s.shade(look.wood, 0.1), MAT.WoodPlanks)
		for _, side in { -4.15, 4.15 } do
			-- the beam under the edge, the handrail, and an unseen rail to lean on
			s.part(V(0.5, 1.3, length + 0.15), run * CF(side, -0.6, 0), VERMILION_DARK, MAT.Wood)
			s.part(V(0.45, 0.4, length + 0.15), run * CF(side, 3.1, 0), VERMILION, MAT.SmoothPlastic)
			s.part(V(0.2, 0.2, length + 0.15), run * CF(side, 1.6, 0), VERMILION, MAT.SmoothPlastic)
			local stop = s.solid(V(0.4, 3, length), run * CF(side, 1.6, 0), look.wood)
			stop.Transparency = 1
			stop.CastShadow = false
		end
	end
	for i = 0, N, 2 do
		for _, side in { -4.15, 4.15 } do
			s.part(V(0.55, 3.6, 0.55), CF(point(i, BRIDGE_X + side, 1.5)), VERMILION, MAT.SmoothPlastic)
			s.part(V(0.8, 0.35, 0.8), CF(point(i, BRIDGE_X + side, 3.45)), look.gold, MAT.Metal)
		end
	end
	-- stone piers down to the bed of the pond
	for _, i in { 8, 20 } do
		local top = point(i, BRIDGE_X, -0.8)
		local bottom = H - 13
		s.solid(V(9.4, top.Y - bottom, 3), CF(BRIDGE_X, (top.Y + bottom) / 2, top.Z), look.stone, MAT.Cobblestone)
		s.part(V(10.2, 0.6, 3.8), CF(BRIDGE_X, SURFACE + 0.3, top.Z), look.light, MAT.Slate)
	end
	for _, z in { BRIDGE_FROM, BRIDGE_TO } do
		for _, side in { -5.6, 5.6 } do
			s.pedestal(CF(at(BRIDGE_X + side, 0, z)))
		end
	end
end

local function jetty(s, folder: Instance)
	local look = s.theme
	for x = 64, 90, 2.4 do
		s.solid(V(2.3, 0.5, 8), CF(at(x + 0.6, 0.1 + (x % 4.8) * 0.006, 240)), s.shade(look.wood, 0.12), MAT.WoodPlanks)
	end
	for _, x in { 66, 74, 82, 91 } do
		for _, z in { 236.4, 243.6 } do
			s.part(V(0.9, 13, 0.9), CF(at(x, -5.4, z)), look.dark, MAT.Wood)
			s.part(V(1.2, 0.3, 1.2), CF(at(x, 1.25, z)), look.wood, MAT.Wood)
		end
	end
	s.pedestal(CF(at(62, 0, 234.5)))
end

local function pondlife(s, folder: Instance, rng: Random)
	local look = s.theme
	-- stones round the edge, reeds and lily pads
	for _, d in POND do
		for i = 0, math.floor(d[3] * 0.9) do
			local a = i / math.floor(d[3] * 0.9) * math.pi * 2 + rng:NextNumber(-0.05, 0.05)
			local x, z = d[1] + math.cos(a) * (d[3] + 1), d[2] + math.sin(a) * (d[3] + 1)
			if not inPond(x, z, 0.4) and not (math.abs(x - BRIDGE_X) < 7 and (z < 204 or z > 260)) and not (x < 76 and math.abs(z - 240) < 6) then
				local size = rng:NextNumber(1.4, 3)
				s.part(V(size, size * 0.6, size * rng:NextNumber(0.8, 1.4)), CF(at(x, 0.05, z)) * A(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 3), rng:NextNumber(-0.2, 0.2)), s.shade(look.stone, 0.16), MAT.Slate)
				if i % 5 == 0 then
					for _ = 1, 5 do
						local h = rng:NextNumber(2, 4)
						local spot = at(x + rng:NextNumber(-1.5, 1.5), 0, z + rng:NextNumber(-1.5, 1.5))
						s.part(V(0.16, h, 0.16), CF(spot + V(0, h / 2, 0)) * A(rng:NextNumber(-0.1, 0.1), 0, rng:NextNumber(-0.1, 0.1)), C(128, 154, 82), MAT.Grass)
						s.part(V(0.34, 0.9, 0.34), CF(spot + V(0, h, 0)), C(116, 76, 48), MAT.Fabric)
					end
				end
			end
		end
	end
	local pads = 0
	while pads < 40 do
		local x, z = rng:NextNumber(74, 162), rng:NextNumber(200, 264)
		if inPond(x, z, -4) and math.abs(x - BRIDGE_X) > 7 then
			pads += 1
			local d = rng:NextNumber(1.6, 3.4)
			local pad = s.part(V(0.12, d, d), CF(x, SURFACE + 0.06, z) * A(0, 0, math.pi / 2), s.shade(C(74, 140, 74), 0.15), MAT.Grass, Enum.PartType.Cylinder)
			pad.CastShadow = false
			if pads % 5 == 0 then
				for i = 0, 5 do
					s.part(V(0.35, 0.18, 0.9), CF(x, SURFACE + 0.25, z) * A(0, i * 1.047, 0) * CF(0, 0, -0.45) * A(0.45, 0, 0), C(250, 214, 226), MAT.SmoothPlastic)
				end
				s.glow(V(0.35, 0.35, 0.35), CF(x, SURFACE + 0.45, z), C(255, 208, 90))
			end
		end
	end

	-- ducks and koi: the client swims them (Controllers/GardenController)
	local function swimmer(name: string, tag: string, home: Vector3, radius: number, speed: number, phase: number, build: (Model) -> BasePart)
		local model = Instance.new("Model")
		model.Name = name
		model.PrimaryPart = build(model)
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		model:PivotTo(CF(home + V(radius, 0, 0)))
		model:SetAttribute("Home", home)
		model:SetAttribute("Radius", radius)
		model:SetAttribute("Speed", speed)
		model:SetAttribute("Phase", phase)
		model.Parent = folder
		CollectionService:AddTag(model, tag)
	end
	-- built facing -Z around the origin
	local function piece(model: Model, size: Vector3, offset: Vector3, color: Color3, round: boolean?): Part
		local part = Kit.part(model, { size = size, cf = CF(offset), color = color, collide = false, shadow = false })
		part.CanQuery = false
		if round then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		return part
	end
	for i, v in { { 100, 222, 5 }, { 101, 224, 7 }, { 138, 244, 6 }, { 136, 218, 5 }, { 98, 252, 5 } } do
		swimmer("Duck", "GardenDuck", V(v[1], SURFACE + 0.35, v[2]), v[3], 0.18 + i * 0.015, i * 1.7, function(model)
			local white = if i % 2 == 0 then C(232, 220, 196) else C(248, 246, 240)
			local body = piece(model, V(1.5, 1, 2.2), V(0, 0, 0), white, true)
			piece(model, V(0.6, 0.7, 0.9), V(0, 0.35, 1.05), white, true)
			piece(model, V(0.55, 1, 0.55), V(0, 0.55, -0.75), white, true)
			piece(model, V(0.85, 0.8, 0.9), V(0, 1.15, -0.9), if i % 2 == 0 then C(70, 120, 92) else white, true)
			piece(model, V(0.5, 0.18, 0.55), V(0, 1.05, -1.45), C(244, 156, 46))
			for _, x in { -0.3, 0.3 } do
				piece(model, V(0.14, 0.14, 0.14), V(x, 1.3, -1.22), C(30, 26, 30), true)
			end
			return body
		end)
	end
	for i, v in { { 104, 234, 8 }, { 130, 236, 7 }, { 128, 214, 6 }, { 108, 250, 6 }, { 148, 228, 6 }, { 92, 238, 7 } } do
		swimmer("Koi", "GardenKoi", V(v[1], SURFACE - 0.9, v[2]), v[3], 0.32 + (i % 3) * 0.08, i * 2.3, function(model)
			local orange = if i % 3 == 0 then C(248, 244, 236) else C(240, 116, 40)
			local body = piece(model, V(0.55, 0.45, 1.8), V(0, 0, 0), orange, true)
			piece(model, V(0.6, 0.3, 0.6), V(0, 0.16, -0.25), if i % 2 == 0 then C(248, 244, 236) else C(224, 70, 40), true)
			piece(model, V(0.1, 0.55, 0.6), V(0, 0, 1.1), orange, true)
			return body
		end)
	end

	-- fireflies over the water's edge
	for _, v in { { 84, 214 }, { 150, 252 }, { 164, 208 }, { 84, 266 }, { 40, 232 } } do
		local mote = s.part(V(10, 3, 10), CF(at(v[1], 3, v[2])), look.lamp)
		mote.Transparency = 1
		local flies = Instance.new("ParticleEmitter")
		flies.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		flies.Color = ColorSequence.new(C(220, 255, 150))
		flies.Size = NumberSequence.new(0.28)
		flies.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(1, 1) })
		flies.Lifetime = NumberRange.new(3, 5)
		flies.Rate = 3
		flies.Speed = NumberRange.new(0.3, 0.9)
		flies.SpreadAngle = Vector2.new(180, 180)
		flies.LightEmission = 1
		flies.Parent = mote
	end
end

---------------------------------------------------------------- places to sit
local function pavilion(s, folder: Instance)
	local look = s.theme
	local centre = at(34, 0, 210)
	local function disc(y: number, tall: number, width: number, color: Color3, material: Enum.Material, collide: boolean?): Part
		local part = (if collide then s.solid else s.part)(V(tall, width, width), CF(centre + V(0, y, 0)) * A(0, 0, math.pi / 2), color, material)
		part.Shape = Enum.PartType.Cylinder
		return part
	end
	disc(0.25, 0.5, 28, look.light, MAT.Slate, true)
	disc(0.54, 0.1, 18, look.stone, MAT.Cobblestone)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + math.pi / 8
		local foot = centre + V(math.cos(a) * 12.4, 0.5, math.sin(a) * 12.4)
		s.solid(V(1.1, 10, 1.1), CF(foot + V(0, 5, 0)), look.wood, MAT.Wood)
		s.part(V(1.8, 0.8, 1.8), CF(foot + V(0, 0.4, 0)), look.dark, MAT.Slate)
		local next = a + math.pi / 4
		local other = centre + V(math.cos(next) * 12.4, 10.2, math.sin(next) * 12.4)
		s.beam(foot + V(0, 9.7, 0), other, 0.7)
		s.beam(foot + V(0, 7.6, 0), foot:Lerp(centre + V(0, 0.5, 0), 0.18) + V(0, 9.7, 0), 0.4)
		s.hanging(foot:Lerp(other - V(0, 9.7, 0), 0.5) + V(0, 9.6, 0), 0.5, i % 2 == 0)
	end
	-- a tiled roof in steps
	for i, v in { { 30, 0.8 }, { 24, 1 }, { 18, 1.1 }, { 11.5, 1.2 }, { 5, 1.2 } } do
		disc(10.4 + i * 1.05, v[2], v[1], s.shade(look.cloth, 0.08), MAT.Slate)
	end
	s.part(V(1.4, 2.4, 1.4), CF(centre + V(0, 17.2, 0)), look.gold, MAT.Metal)
	s.part(V(1.8, 1.8, 1.8), CF(centre + V(0, 18.6, 0)), look.gold, MAT.Metal, Enum.PartType.Ball)
	-- benches round a table, open toward the path
	for i = 1, 6 do
		local a = i / 6 * math.pi * 1.55 + math.pi * 0.42
		bench(s, folder, centre + V(math.cos(a) * 9.4, 0.5, math.sin(a) * 9.4), centre)
	end
	disc(2.4, 0.35, 5, look.wood, MAT.WoodPlanks, true)
	disc(1.4, 1.8, 1, look.dark, MAT.Wood)
end

local function campfire(s, folder: Instance, rng: Random)
	local look = s.theme
	local centre = at(34, 0, 262)
	local ring = s.part(V(0.12, 24, 24), CF(centre + V(0, 0.07, 0)) * A(0, 0, math.pi / 2), C(134, 104, 74), MAT.Ground, Enum.PartType.Cylinder)
	ring.CastShadow = false
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		s.solid(V(1.4, 1, 1.1), CF(centre + V(math.cos(a) * 2.6, 0.5, math.sin(a) * 2.6)) * A(0, -a, 0), s.shade(look.stone, 0.15), MAT.Slate)
	end
	for i = 0, 3 do
		s.part(V(0.6, 0.6, 3.6), CF(centre + V(0, 0.9, 0)) * A(0, i * 0.8, 0) * A(0.35, 0, 0), C(86, 58, 40), MAT.Wood)
	end
	s.flame(centre + V(0, 1.7, 0), 1.8, 30)
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2 + 0.2
		local position = centre + V(math.cos(a) * 8.4, 0.9, math.sin(a) * 8.4)
		local cf = facing(position, centre)
		-- a log to sit on
		local log = seat(folder, cf, V(4.6, 0.5, 1.6), C(150, 110, 72), MAT.Wood)
		log.Transparency = 1
		local trunk = s.part(V(5, 1.8, 1.8), cf * CF(0, -0.15, 0), C(112, 78, 52), MAT.Wood, Enum.PartType.Cylinder)
		trunk.CastShadow = true
		for _, x in { -2.55, 2.55 } do
			s.part(V(0.1, 1.5, 1.5), cf * CF(x, -0.15, 0), C(198, 162, 112), MAT.WoodPlanks, Enum.PartType.Cylinder)
		end
	end
	Scenery.barrel(folder, centre + V(-13, 0, 4), rng)
	Scenery.crate(folder, centre + V(-12.4, 0, 7), rng)
end

local function picnic(s, folder: Instance, x: number, z: number, cloth: Color3, turn: number)
	local centre = CF(at(x, 0, z)) * A(0, turn, 0)
	s.part(V(9, 0.14, 9), centre * CF(0, 0.08, 0), cloth, MAT.Fabric)
	for i = -1, 1 do
		s.part(V(9.1, 0.15, 0.7), centre * CF(0, 0.085, i * 2.8), C(244, 236, 216), MAT.Fabric)
		s.part(V(0.7, 0.155, 9.1), centre * CF(i * 2.8, 0.085, 0), C(244, 236, 216), MAT.Fabric)
	end
	for _, v in { { 0, -3 }, { 0, 3 }, { -3, 0 }, { 3, 0 } } do
		local position = (centre * CF(v[1], 0.35, v[2])).Position
		seat(folder, facing(position, centre.Position), V(2, 0.4, 2), C(92, 120, 170), MAT.Fabric)
	end
	-- the basket and what spilled out of it
	s.part(V(2, 1.1, 1.4), centre * CF(0.3, 0.7, 0.2), C(176, 130, 78), MAT.WoodPlanks)
	s.part(V(2.1, 0.2, 1.5), centre * CF(0.3, 1.35, 0.2), C(134, 96, 58), MAT.Wood)
	for _, v in { { -0.9, -0.6, C(214, 60, 52) }, { -1.2, 0.2, C(214, 60, 52) }, { 1.6, -0.7, C(244, 190, 70) } } do
		s.part(V(0.55, 0.55, 0.55), centre * CF(v[1], 0.45, v[2]), v[3], MAT.SmoothPlastic, Enum.PartType.Ball)
	end
end

-- A frame with two swings that sway when someone sits (Controllers/GardenController).
local function swings(s, folder: Instance)
	local look = s.theme
	local z, top = 266, 10.5
	for _, x in { 156, 176 } do
		for _, side in { -1, 1 } do
			s.beam(at(x, -0.3, z + side * 4), at(x, top, z), 0.9)
		end
		Scenery.solid(folder, CF(at(x, 3, z)), V(1.2, 6, 2))
	end
	s.beam(at(154.6, top, z), at(177.4, top, z), 0.9, look.dark)
	for _, x in { 161, 171 } do
		local model = Instance.new("Model")
		model.Name = "Swing"
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		for _, dx in { -1.6, 1.6 } do
			local rope = Kit.part(model, { size = V(0.16, 8.3, 0.16), pos = at(x + dx, top - 4.15, z), color = C(196, 164, 110), mat = MAT.Fabric, collide = false, shadow = false })
			rope.CanQuery = false
		end
		-- the seat looks north, over the pond
		local board = seat(model, CF(at(x, 2.1, z)), V(3.6, 0.4, 1.8), look.wood, MAT.WoodPlanks)
		model.PrimaryPart = board
		model:SetAttribute("Pivot", at(x, top, z))
		model.Parent = folder
		CollectionService:AddTag(model, "GardenSwing")
	end
end

---------------------------------------------------------------- the whole park
function Gardens.build(parent: Instance): any
	local folder = Instance.new("Folder")
	folder.Name = "Gardens"
	folder.Parent = parent
	local rng = Random.new(5150) -- fixed seed: the same park every time
	local s = Stonework.new(folder, Stonework.Themes.gardens, rng)
	local look = s.theme
	terrain()

	-- the gate from the village: a tall red gate whose top beam lifts at the ends
	for _, x in { 63, 81 } do
		s.solid(V(3.2, 1.4, 3.2), CF(at(x, 0.7, 162)), look.stone, MAT.Cobblestone)
		local post = s.solid(V(13, 1.7, 1.7), CF(at(x, 7.5, 162)) * A(0, 0, math.pi / 2), VERMILION, MAT.SmoothPlastic)
		post.Shape = Enum.PartType.Cylinder
		s.part(V(2.2, 0.7, 2.2), CF(at(x, 1.7, 162)), C(46, 40, 48), MAT.Slate)
		Charm.motes(folder, at(x, 1, 162), V(3, 1, 3), C(255, 214, 140), 2, 1.5, 4, 0.3)
	end
	s.part(V(23, 1, 1), CF(at(72, 11.2, 162)), VERMILION, MAT.SmoothPlastic)
	s.part(V(20, 1.1, 1.5), CF(at(72, 14, 162)), VERMILION, MAT.SmoothPlastic)
	s.part(V(20.6, 0.6, 2), CF(at(72, 14.85, 162)), C(46, 40, 48), MAT.Slate)
	for _, side in { -1, 1 } do
		local tip = CF(at(72 + side * 11.6, 14.5, 162)) * A(0, 0, side * 0.26)
		s.part(V(4.2, 1.1, 1.5), tip, VERMILION, MAT.SmoothPlastic)
		s.part(V(4.6, 0.6, 2), tip * CF(0, 0.85, 0), C(46, 40, 48), MAT.Slate)
	end
	local board = s.part(V(11, 2, 0.6), CF(at(72, 12.6, 161.3)), C(46, 40, 48), MAT.WoodPlanks)
	Kit.sign(board, "LANTERN GARDENS", Enum.NormalId.Front)
	for _, x in { 66, 78 } do
		s.part(V(0.1, 0.9, 0.1), CF(at(x, 10.3, 162)), C(46, 40, 48), MAT.Fabric)
		Scenery.paperLantern(folder, CF(at(x, 8.6, 162)), 1.1)
	end

	bridge(s, folder)
	jetty(s, folder)
	pondlife(s, folder, rng)
	pavilion(s, folder)
	campfire(s, folder, rng)
	picnic(s, folder, 165, 201, C(188, 66, 60), 0.3)
	picnic(s, folder, 34, 184, C(74, 108, 160), -0.2)
	picnic(s, folder, 138, 290, C(96, 138, 76), 0.1)
	swings(s, folder)

	for _, v in { { 118, 232 }, { 96, 242 }, { 142, 222 }, { 34, 236 }, { 150, 286 } } do
		Charm.motes(folder, at(v[1], 3, v[2]), V(34, 5, 34), C(214, 255, 140), 4, 0.5, 6, 0.3)
	end

	-- benches looking over the water
	local middle = at(118, 0, 232)
	for _, v in { { 66, 212 }, { 66, 266 }, { 96, 272 }, { 140, 272 }, { 174, 244 }, { 174, 214 }, { 98, 193 }, { 160, 190 } } do
		bench(s, folder, at(v[1], 0, v[2]), middle)
	end

	for _, v in { { 14, 176 }, { 16, 236 }, { 44, 170 }, { 92, 172 }, { 134, 170 }, { 192, 178 }, { 193, 240 }, { 192, 292 }, { 110, 292 }, { 62, 290 }, { 14, 288 } } do
		blossom(s, folder, at(v[1], 0, v[2]), rng:NextNumber(0.85, 1.2), rng)
	end
	for _, v in { { 84, 176 }, { 108, 176 }, { 150, 176 }, { 44, 196 }, { 44, 226 }, { 44, 246 }, { 82, 288 }, { 160, 290 } } do
		flowerbed(s, at(v[1], 0, v[2]), rng)
	end
	for _, v in { { 64, 192 }, { 64, 228 }, { 64, 272 }, { 104, 186 }, { 134, 186 }, { 178, 186 }, { 178, 230 }, { 178, 280 }, { 90, 280 }, { 148, 280 }, { 46, 214 }, { 46, 250 } } do
		Scenery.stoneLantern(folder, at(v[1], 0, v[2]))
	end
	for _ = 1, 260 do
		local x, z = rng:NextNumber(8, 192), rng:NextNumber(168, 294)
		if not inPond(x, z, 4) and not (x > 50 and x < 62) and not (z > 179 and z < 189) and not (z > 275 and z < 285) and not (x > 179 and x < 189) and (x - 34) ^ 2 + (z - 210) ^ 2 > 250 and (x - 34) ^ 2 + (z - 262) ^ 2 > 180 then
			if rng:NextNumber() < 0.3 then
				Scenery.flowers(folder, at(x, 0, z), rng)
			else
				Scenery.tuft(folder, at(x, 0, z), rng)
			end
		end
	end

	-- a white picket fence round the three open sides, with a way in from the south road
	for _, seg in { { 4, 166, 4, 224 }, { 4, 240, 4, 297 }, { 4, 297, 196, 297 }, { 196, 166, 196, 297 } } do
		Scenery.fence(folder, at(seg[1], 0, seg[2]), at(seg[3], 0, seg[4]))
	end
	for _, v in { { 5.4, 222 }, { 5.4, 242 } } do
		s.pedestal(CF(at(v[1], 0, v[2])))
	end

	-- where to fish: {stand x, y, z, cast x, z}
	local spots = {}
	for _, v in {
		{ 89.6, 0.4, 240, 100, 240 }, { 80, 0.4, 237.4, 86, 229 }, { 80, 0.4, 242.6, 86, 251 },
		{ BRIDGE_X - 3, BRIDGE_RISE - 0.1, 232, 107, 232 }, { BRIDGE_X + 3, BRIDGE_RISE - 0.1, 232, 129, 232 },
		{ 166.5, 0, 224, 156, 224 }, { 134, 0, 267.5, 131, 256 },
	} do
		local mark = Kit.part(folder, { name = "FishSpot", size = V(1, 1, 1), pos = at(v[1], v[2] + 1.5, v[3]), alpha = 1, collide = false, shadow = false })
		mark.CanQuery = false
		local prompt = Kit.prompt(mark, "Cast", "Fishing spot", 0)
		prompt.MaxActivationDistance = 6
		table.insert(spots, { part = mark, prompt = prompt, stand = mark.Position, cast = V(v[4], SURFACE, v[5]) })
		-- a creel to mark the place
		s.part(V(0.9, 0.8, 0.7), CF(at(v[1], v[2] + 0.4, v[3] + 1.4)), C(176, 134, 82), MAT.WoodPlanks)
	end

	-- the wish dock on the north bank
	for x = 134, 143, 2.4 do
		s.solid(V(2.3, 0.5, 9), CF(at(x + 0.6, 0.1, 204)), s.shade(look.wood, 0.12), MAT.WoodPlanks)
	end
	local stand = s.solid(V(2, 2.6, 2), CF(at(135, 1.5, 201)), look.stone, MAT.Cobblestone)
	s.glow(V(1.1, 1.4, 1.1), CF(at(135, 3.6, 201)), look.lamp)
	local wish = Kit.prompt(stand, "Set a lantern afloat", "Wish dock", 0.4)
	wish.MaxActivationDistance = 8
	s.pedestal(CF(at(144.5, 0, 200)))

	-- the board of the biggest catches
	local face = CF(at(61, 0, 252)) * A(0, -math.pi / 2, 0)
	for _, x in { -5, 5 } do
		s.solid(V(0.9, 8, 0.9), face * CF(x, 4, 0), look.wood, MAT.Wood)
	end
	local slate = s.part(V(10, 5.6, 0.4), face * CF(0, 4.8, 0), C(44, 48, 52), MAT.Slate)
	s.gable(face * CF(0, 8, 0), 12, 2, 0.8)
	Kit.sign(slate, "TODAY'S BIGGEST CATCH\nNobody yet. Cast a line!", Enum.NormalId.Front)
	local label = slate:FindFirstChildWhichIsA("SurfaceGui"):FindFirstChildWhichIsA("TextLabel")

	return { spots = spots, wish = { prompt = wish, from = V(139, SURFACE, 211) }, board = label }
end

return Gardens
