-- The three dungeon doors out in the valley: the crypt's bell arch up in the Heights, the sunken
-- archive at the end of its boardwalk, and the rootvault under the oldest tree in Rainwood.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Kit)
local Scenery = require(script.Parent.Scenery)
local Ground = require(script.Parent.Ground)

local Landmarks = {}

local H, at = Layout.H, Layout.at
local C = Color3.fromRGB
local V = Vector3.new
local STONE, DARK, WOOD = C(132, 128, 142), C(64, 48, 40), C(120, 86, 56)
local BRONZE, GOLD = C(168, 118, 58), C(212, 168, 86)
local MAT = Enum.Material

local function group(root: Instance, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = root
	return folder
end

local function part(f: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, collide: boolean?): Part
	return Kit.part(f, { size = size, cf = cf, color = color, mat = mat, collide = collide })
end

local function trim(f: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
	local p = part(f, size, cf, color, mat, false)
	p.CanQuery = false
	return p
end

-- A round stone arch of blocks, standing across the X axis of `cf`.
local function arch(f: Instance, cf: CFrame, span: number, rise: number, thick: number, color: Color3)
	local r = span / 2
	for _, s in { -1, 1 } do
		part(f, V(thick, rise, thick), cf * CFrame.new(s * r, rise / 2, 0), color, MAT.Cobblestone)
		part(f, V(thick + 1.2, 1, thick + 1.2), cf * CFrame.new(s * r, 0.5, 0), color:Lerp(C(0, 0, 0), 0.2), MAT.Slate)
		part(f, V(thick + 1, 0.8, thick + 1), cf * CFrame.new(s * r, rise, 0), color:Lerp(C(255, 255, 255), 0.12), MAT.Slate)
	end
	for i = 0, 8 do
		local a = math.pi * i / 8
		trim(f, V(math.pi * r / 8 + 0.5, thick * 0.85, thick * 0.9), cf * CFrame.new(math.cos(a) * r, rise + math.sin(a) * r, 0) * CFrame.Angles(0, 0, a - math.pi / 2), color, MAT.Cobblestone)
	end
end

local function banner(f: Instance, cf: CFrame, cloth: Color3, emblem: Color3)
	trim(f, V(3, 0.3, 0.3), cf * CFrame.new(0, 3.2, 0), DARK, MAT.Wood)
	trim(f, V(2.4, 5.6, 0.15), cf * CFrame.new(0, 0.3, 0), cloth, MAT.Fabric)
	trim(f, V(1, 1.2, 0.2), cf * CFrame.new(0, 0.9, -0.05), emblem, MAT.Metal)
	trim(f, V(1.6, 0.35, 0.22), cf * CFrame.new(0, 0.2, -0.05), emblem, MAT.Metal)
	for _, x in { -0.7, 0.7 } do
		trim(f, V(0.9, 0.9, 0.15), cf * CFrame.new(x, -2.5, 0) * CFrame.Angles(0, 0, math.pi / 4), cloth, MAT.Fabric)
	end
end

local function bell(f: Instance, position: Vector3, s: number)
	trim(f, V(0.3, 2, 0.3) * s, CFrame.new(position + V(0, 2.4, 0) * s), DARK, MAT.Metal)
	Kit.pillar(f, position + V(0, 0.4, 0) * s, 2.2 * s, 2.4 * s, BRONZE, MAT.Metal).CanCollide = false
	trim(f, V(2.4, 1.6, 2.4) * s, CFrame.new(position + V(0, 1.5, 0) * s), BRONZE, MAT.Metal).Shape = Enum.PartType.Ball
	Kit.pillar(f, position + V(0, -0.85, 0) * s, 0.4 * s, 3.2 * s, GOLD, MAT.Metal).CanCollide = false
	trim(f, V(0.7, 0.7, 0.7) * s, CFrame.new(position + V(0, -1.5, 0) * s), GOLD, MAT.Metal).Shape = Enum.PartType.Ball
end

-- A rounded blob: caps, moss and leaf clumps.
local function round(f: Instance, size: Vector3, position: Vector3, color: Color3, mat: Enum.Material?): Part
	local p = trim(f, size, CFrame.new(position), color, mat)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.CastShadow = false
	return p
end

local function door(f: Instance, position: Vector3, label: string): ProximityPrompt
	local mark = part(f, V(2, 2, 2), CFrame.new(position + V(0, 3, 0)), C(0, 0, 0), nil, false)
	mark.Transparency = 1
	mark.CanQuery = false
	mark.Name = "DungeonDoor"
	local prompt = Kit.prompt(mark, "Enter", label, 0.6)
	prompt.MaxActivationDistance = 14
	return prompt
end

---------------------------------------------------------------- Bellkeeper's Crypt
local function crypt(root: Instance, rng: Random): ProximityPrompt
	local f = group(root, "CryptEntrance")
	local base = Layout.Heights.height
	-- Stairs up to the landing, one stud a step.
	for i = 1, 6 do
		part(f, V(30, i, 3), CFrame.new(at(0, base + i / 2, -932 - (i - 1) * 3 - 1.5)), STONE, MAT.Cobblestone)
		trim(f, V(30.4, 0.2, 0.6), CFrame.new(at(0, base + i + 0.05, -932 - (i - 1) * 3 - 0.3)), C(170, 164, 178), MAT.Slate)
	end
	local top = base + 6
	part(f, V(48, 6, 46), CFrame.new(at(0, base + 3, -973)), STONE, MAT.Cobblestone)
	for _, s in { -1, 1 } do
		for i = 0, 5 do
			local z = -934 - i * 3.6
			part(f, V(2.4, 4 + i, 2.4), CFrame.new(at(s * 16.4, base + (4 + i) / 2, z)), STONE, MAT.Slate)
		end
		for _, z in { -932, -954, -972 } do
			Scenery.lantern(f, at(s * 19, if z < -950 then top else base, z), true)
		end
	end
	-- The bell arch and the dark way in
	local gate = CFrame.new(at(0, top, -974))
	arch(f, gate, 18, 13, 4, C(150, 140, 150))
	bell(f, at(0, top + 16, -974), 1.7)
	trim(f, V(14, 17, 1), gate * CFrame.new(0, 8.5, -4), C(20, 14, 28), MAT.Slate)
	local glow = trim(f, V(8, 11, 0.3), gate * CFrame.new(0, 6, -3.4), C(150, 96, 220), MAT.ForceField)
	Kit.light(glow, C(170, 110, 240), 34, 2)
	for _, s in { -1, 1 } do
		banner(f, gate * CFrame.new(s * 14.5, 9, 1.5), C(88, 56, 120), GOLD)
		part(f, V(6, 22, 6), gate * CFrame.new(s * 20, 11, -4), C(118, 112, 126), MAT.Cobblestone)
		trim(f, V(7, 1.4, 7), gate * CFrame.new(s * 20, 22.6, -4), C(90, 86, 104), MAT.Slate)
	end
	-- The mountain the crypt is cut into, and rock shelves either side of the climb.
	for i = -3, 3 do
		Ground.mountain(at(i * 34, base - 10 - math.abs(i) * 2, -1052 - rng:NextNumber(0, 16)), rng:NextNumber(38, 52), rng)
	end
	for _, s in { -1, 1 } do
		for i = 1, 4 do
			local x = s * (60 + i * 34)
			Ground.fill(math.min(x - 18, x + 18), math.max(x - 18, x + 18), H + base - 4, H + base + i * 7, -1024, -988 + i * 6, MAT.Rock)
		end
	end
	return door(f, Layout.Gates.crypt.position, "Bellkeeper's Crypt  (rank E)")
end

---------------------------------------------------------------- Drowned Lantern Archive
local function lilies(f: Instance, rng: Random, x0: number, x1: number, z0: number, z1: number, count: number)
	for _ = 1, count do
		local x, z = rng:NextNumber(x0, x1), rng:NextNumber(z0, z1)
		if math.abs(x) < 34 and z > 920 then
			continue
		end
		local d = rng:NextNumber(2, 4)
		local pad = Kit.pillar(f, at(x, -0.25, z), 0.14, d, C(88, 146, 82), MAT.Grass)
		pad.CanCollide = false
		pad.CanQuery = false
		if rng:NextNumber() < 0.3 then
			for i = 0, 4 do
				trim(f, V(0.35, 0.2, 0.9), CFrame.new(at(x, -0.05, z)) * CFrame.Angles(0, i * 1.256, 0) * CFrame.new(0, 0, -0.4) * CFrame.Angles(0.45, 0, 0), C(248, 240, 236), MAT.SmoothPlastic)
			end
			trim(f, V(0.35, 0.35, 0.35), CFrame.new(at(x, 0.1, z)), C(255, 204, 90), MAT.Neon)
		end
	end
end

local function boardwalk(f: Instance)
	local path = Layout.Boardwalk
	for i = 1, #path - 1 do
		local a, b = V(path[i][1], H, path[i][2]), V(path[i + 1][1], H, path[i + 1][2])
		local length = (b - a).Magnitude
		local look = CFrame.lookAt(a, b)
		local planks = math.ceil(length / 3.2)
		for j = 0, planks do
			local along = math.min(length, j * length / planks)
			-- Neighbouring planks sit a hair apart in height, so joints at the bends do not flicker.
			part(f, V(9, 0.5, length / planks + 0.15), look * CFrame.new(0, 0.3 + (j % 2) * 0.02 + i * 0.004, -along), if j % 3 == 0 then C(128, 90, 60) else WOOD, MAT.WoodPlanks)
		end
		for j = 0, math.floor(length / 11) do
			local along = j * 11 + 4
			if along < length - 3 then
				for _, s in { -1, 1 } do
					part(f, V(0.8, 4.4, 0.8), look * CFrame.new(s * 4.7, 0.6, -along), DARK, MAT.Wood)
					if along + 11 < length - 3 then
						trim(f, V(0.22, 0.22, 11), look * CFrame.new(s * 4.7, 2.3, -along - 5.5), C(196, 164, 110), MAT.Fabric)
					end
				end
			end
		end
		if i > 1 then
			Scenery.lantern(f, V(a.X + 5.6, H + 0.5, a.Z), true)
		end
	end
end

local function archive(root: Instance, rng: Random): ProximityPrompt
	local f = group(root, "ArchiveRuins")
	boardwalk(f)
	-- The stone landing and the drowned hall's face
	part(f, V(56, 3, 72), CFrame.new(at(0, -0.3, 966)), C(128, 134, 140), MAT.Cobblestone)
	local face = CFrame.new(at(0, 1.2, 980))
	arch(f, face, 14, 10, 3.4, C(146, 148, 152))
	trim(f, V(10, 14, 0.8), face * CFrame.new(0, 7, 2.4), C(14, 30, 40), MAT.Slate)
	local glow = trim(f, V(7, 10, 0.3), face * CFrame.new(0, 5.4, 1.6), C(80, 220, 220), MAT.ForceField)
	Kit.light(glow, C(90, 220, 220), 36, 2)
	for _, s in { -1, 1 } do
		-- a ruined wall with a tall lit window on each side
		part(f, V(14, 12 + s, 3), face * CFrame.new(s * 17, (12 + s) / 2, 2), C(120, 124, 132), MAT.Cobblestone)
		arch(f, face * CFrame.new(s * 17, 3, -0.2), 7, 6, 1.4, C(160, 162, 166))
		local pane = trim(f, V(5.4, 8, 0.3), face * CFrame.new(s * 17, 7, 0.4), C(255, 196, 110), MAT.Neon)
		pane.Transparency = 0.25
		for _, x in { -1.6, 0, 1.6 } do
			trim(f, V(0.25, 9, 0.35), face * CFrame.new(s * 17 + x, 7, 0.2), DARK, MAT.Metal)
		end
		trim(f, V(15, 1.2, 3.6), face * CFrame.new(s * 17, 12.4 + s, 2), C(94, 128, 66), MAT.Grass)
		Scenery.lantern(f, at(s * 11, 1.2, 946), true)
		Scenery.lantern(f, at(s * 24, 1.2, 976), true)
	end
	-- the landing's paving, ivy and what the flood left behind
	for x = -22, 22, 11 do
		for z = 938, 970, 11 do
			trim(f, V(9.4, 0.12, 9.4), CFrame.new(at(x, 1.24, z)) * CFrame.Angles(0, rng:NextNumber(-0.05, 0.05), 0), C(146, 152, 156), MAT.Slate)
		end
	end
	for _, s in { -1, 1 } do
		-- side arches, half fallen
		local side = CFrame.new(at(s * 26, 1.2, 962)) * CFrame.Angles(0, math.pi / 2, 0)
		arch(f, side, 12, 8, 2.4, C(138, 142, 148))
		banner(f, CFrame.new(at(s * 26, 9, 952)) * CFrame.Angles(0, s * math.pi / 2, 0), C(58, 128, 122), GOLD)
		for _, z in { 934, 948, 990, 1000 } do
			local h = rng:NextNumber(4, 10)
			part(f, V(3, h, 3), CFrame.new(at(s * 26, 1.2 + h / 2, z)), C(128, 132, 140), MAT.Cobblestone)
			round(f, V(4.4, 1.6, 4.4), at(s * 26, 1.2 + h, z), C(94, 132, 66), MAT.Grass)
		end
		for _ = 1, 6 do
			round(f, V(2, 2.3, 2), at(s * rng:NextNumber(12, 22), 2.2, rng:NextNumber(968, 976)), C(220, 214, 196), MAT.Limestone)
		end
		for _ = 1, 14 do
			trim(f, V(rng:NextNumber(0.8, 2), rng:NextNumber(1.6, 5), 0.3), CFrame.new(at(s * rng:NextNumber(10, 24), rng:NextNumber(3, 11), 978.2)), C(86, 126, 66), MAT.Grass)
		end
	end
	-- Broken columns standing in the water
	for _, v in { { -62, 936, 13 }, { -44, 1010, 9 }, { 52, 930, 7 }, { 70, 990, 15 }, { 38, 1030, 11 }, { -84, 978, 6 }, { -20, 1040, 8 } } do
		part(f, V(4.4, v[3], 4.4), CFrame.new(at(v[1], v[3] / 2 - 2, v[2])) * CFrame.Angles(0, rng:NextNumber(0, 1), rng:NextNumber(-0.12, 0.12)), C(124, 128, 136), MAT.Cobblestone)
		trim(f, V(5, 0.9, 5), CFrame.new(at(v[1], v[3] - 1.8, v[2])), C(94, 128, 66), MAT.Grass)
	end
	lilies(f, rng, -190, 150, 730, 1060, 150)
	-- reeds in clumps
	for _ = 1, 110 do
		local x, z = rng:NextNumber(-240, 210), rng:NextNumber(730, 1076)
		if math.abs(x) < 40 and z > 920 or math.abs(x + 36) < 48 and z < 930 then
			continue
		end
		for _ = 1, 3 do
			local h = rng:NextNumber(2.4, 5)
			local offset = V(rng:NextNumber(-1.4, 1.4), 0, rng:NextNumber(-1.4, 1.4))
			trim(f, V(0.18, h, 0.18), CFrame.new(at(x, h / 2 - 1.4, z) + offset), C(146, 156, 86), MAT.Grass).CastShadow = false
			trim(f, V(0.38, 0.9, 0.38), CFrame.new(at(x, h - 1.4, z) + offset), C(112, 76, 50), MAT.Fabric).CastShadow = false
		end
	end
	return door(f, Layout.Gates.archive.position, "Drowned Lantern Archive  (rank D)")
end

---------------------------------------------------------------- Rainwood Rootvault
local function rootvault(root: Instance, rng: Random): ProximityPrompt
	local f = group(root, "RootvaultEntrance")
	Ground.surface(-648, -632, H, -192, -4, MAT.Ground)
	Ground.surface(-700, -640, H, -200, -184, MAT.Cobblestone)
	-- The oldest tree in Rainwood: several great trunks grown into one.
	for _, v in { { -736, -192, 2.6 }, { -728, -204, 1.9 }, { -730, -178, 2.1 } } do
		Scenery.greatTree(f, at(v[1], 0, v[2]), v[3], rng)
	end
	local bark = C(112, 86, 62)
	Kit.pillar(f, at(-731, 17, -192), 34, 11, bark, MAT.Wood)
	for _ = 1, 34 do
		local a, far = rng:NextNumber(0, math.pi * 2), rng:NextNumber(4, 24)
		local position = at(-731 + math.cos(a) * far, rng:NextNumber(42, 62), -192 + math.sin(a) * far)
		local size = rng:NextNumber(11, 18)
		round(f, V(size, size * 0.6, size), position, C(84 + rng:NextInteger(0, 30), 124 + rng:NextInteger(0, 24), 52), MAT.LeafyGrass):AddTag("Foliage")
		if rng:NextNumber() < 0.5 then
			trim(f, V(0.5, rng:NextNumber(5, 11), 0.5), CFrame.new(position - V(0, size * 0.55, 0)), C(104, 142, 62), MAT.Grass).CastShadow = false
		end
	end
	-- Roots arch from high on the trunk out over the ruins and down into the ground.
	local function root(points: { Vector3 }, thick: number)
		for i = 1, #points - 1 do
			local from, to = points[i], points[i + 1]
			local d = thick * (1 - (i - 1) * 0.22)
			part(f, V(d, d, (to - from).Magnitude + d * 0.6), CFrame.lookAt((from + to) / 2, to), bark, MAT.Wood, false)
		end
	end
	for _, v in { { -1, 16, 26 }, { 1, 16, 26 }, { -1, 9, 14 }, { 1, 9, 14 }, { -1, 22, 34 }, { 1, 22, 34 } } do
		local s, high, spread = v[1], v[2], v[3]
		root({ at(-729, high + 6, -192 + s * 3), at(-716, high + 3, -192 + s * spread * 0.45), at(-703, high * 0.55, -192 + s * spread * 0.8), at(-697, -1, -192 + s * spread) }, 3.6)
	end
	-- The ruined arch, facing east
	local face = CFrame.new(at(-708, 0, -192)) * CFrame.Angles(0, -math.pi / 2, 0)
	arch(f, face, 14, 9, 3.4, C(140, 140, 126))
	trim(f, V(10, 13, 0.8), face * CFrame.new(0, 6.5, 2.2), C(12, 24, 18), MAT.Slate)
	local glow = trim(f, V(7, 9, 0.3), face * CFrame.new(0, 4.8, 1.5), C(130, 240, 130), MAT.ForceField)
	Kit.light(glow, C(140, 240, 140), 32, 2)
	trim(f, V(9, 1.6, 4), face * CFrame.new(0, 16.4, 0), C(94, 130, 62), MAT.Grass)
	for _, s in { -1, 1 } do
		for i = 1, 4 do
			local h = rng:NextNumber(3, 9)
			part(f, V(4.4, h, 2.6), face * CFrame.new(s * (8 + i * 5), h / 2, i * 0.8), C(128, 128, 116), MAT.Cobblestone)
			trim(f, V(4.8, 0.8, 3), face * CFrame.new(s * (8 + i * 5), h + 0.3, i * 0.8), C(94, 130, 62), MAT.Grass)
		end
		Scenery.lantern(f, at(-694, 0, -192 + s * 11), true)
		Scenery.lantern(f, at(-652, 0, -192 + s * 13), true)
	end
	Scenery.lantern(f, at(-628, 0, -96), true)
	-- glowing blue mushrooms
	for _ = 1, 26 do
		local x, z = rng:NextNumber(-744, -640), rng:NextNumber(-250, -134)
		if math.abs(z + 192) < 12 then
			continue
		end
		local h = rng:NextNumber(0.7, 2)
		trim(f, V(0.3, h, 0.3), CFrame.new(at(x, h / 2, z)), C(200, 224, 230), MAT.SmoothPlastic)
		round(f, V(h * 1.3, h * 0.8, h * 1.3), at(x, h, z), C(110, 220, 255), MAT.Neon)
	end
	for _ = 1, 16 do
		local x, z = rng:NextNumber(-752, -636), rng:NextNumber(-254, -130)
		if math.abs(z + 192) > 22 then
			Scenery.fern(f, at(x, 0, z), rng:NextNumber(1, 1.8), rng)
		end
	end
	return door(f, Layout.Gates.rootvault.position, "Rainwood Rootvault  (rank C)")
end

-- Returns each dungeon's Enter prompt, by contract id.
function Landmarks.build(parent: Instance): { [string]: ProximityPrompt }
	local rng = Random.new(3131)
	return { crypt = crypt(parent, rng), archive = archive(parent, rng), rootvault = rootvault(parent, rng) }
end

return Landmarks
