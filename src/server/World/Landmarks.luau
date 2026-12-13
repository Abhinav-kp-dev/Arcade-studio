-- The three dungeon doors out in the valley: the crypt's bell arch up in the Heights, the sunken
-- archive at the end of its boardwalk, and the rootvault under the oldest tree in Rainwood.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Kit)
local Scenery = require(script.Parent.Scenery)
local Ground = require(script.Parent.Ground)
local Stonework = require(script.Parent.Stonework)

local Landmarks = {}

local H, at = Layout.H, Layout.at
local C = Color3.fromRGB
local V = Vector3.new
local STONE, DARK, WOOD = C(132, 128, 142), C(64, 48, 40), C(120, 86, 56)
local GOLD = C(212, 168, 86)
local MAT = Enum.Material
local A = CFrame.Angles
-- which way a door or banner looks
local EAST, SOUTH, NORTH = A(0, -math.pi / 2, 0), A(0, math.pi, 0), CFrame.identity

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
-- A great round door cut into a cliff: rune stones, blue banners, a waterfall and an old
-- aqueduct behind.
local function crypt(root: Instance, rng: Random): ProximityPrompt
	local f = group(root, "CryptEntrance")
	local s = Stonework.new(f, Stonework.Themes.crypt, rng)
	local look = s.theme
	local base = Layout.Heights.height
	local top = base + 6
	local function on(x: number, y: number, z: number, face: CFrame?): CFrame
		return CFrame.new(at(x, y, z)) * (face or CFrame.identity)
	end
	-- Stairs up to the landing, one stud a step.
	for i = 1, 6 do
		part(f, V(30, i, 3), on(0, base + i / 2, -932 - (i - 1) * 3 - 1.5), look.stone, MAT.Cobblestone)
		trim(f, V(30.4, 0.2, 0.6), on(0, base + i + 0.05, -932 - (i - 1) * 3 - 0.3), look.light, MAT.Slate)
	end
	part(f, V(48, 6, 46), on(0, base + 3, -973), look.dark, MAT.Cobblestone)
	-- flagstones over the landing and along the way in
	for x = -18, 18, 7.4 do
		for z = -953, -968, -7.4 do
			trim(f, V(6.8, 0.14, 6.8), on(x, top + 0.05 + rng:NextNumber(0, 0.03), z), s.shade(look.stone, 0.12), MAT.Slate)
		end
	end
	for z = -904, -929, -6.2 do
		for _, x in { -4.6, 0, 4.6 } do
			trim(f, V(4.1, 0.16, 5.6), on(x + rng:NextNumber(-0.3, 0.3), base + 0.08, z) * A(0, rng:NextNumber(-0.08, 0.08), 0), s.shade(look.light, 0.12), MAT.Slate)
		end
	end
	for _, side in { -1, 1 } do
		for i = 0, 5 do
			part(f, V(2.4, 4 + i, 2.4), on(side * 16.4, base + (4 + i) / 2, -934 - i * 3.6), look.stone, MAT.Slate)
		end
		s.pedestal(on(side * 19, base, -931))
		s.pedestal(on(side * 21, top, -954))
		s.fence(at(side * 23.4, top, -951), at(side * 23.4, top, -966), true)
		s.fence(at(side * 24, base, -928), at(side * 40, base, -922), true)
	end

	-- The cliff the door is cut into: courses of great blocks, broken along the top.
	for x = -33, 33, 6 do
		local high = 27 + rng:NextInteger(-3, 3) * 2 - math.max(0, math.abs(x) - 20) * 0.6
		local open = math.abs(x) < 11
		local y = if open then 21 else (if math.abs(x) > 23 then -6 else 0)
		while y < high do
			local tall = math.min(rng:NextNumber(4, 7), high - y + 1)
			local proud = rng:NextNumber(0, 1.6)
			part(f, V(6.2, tall, 6 + proud), on(x, top + y + tall / 2, -982 + proud / 2), s.shade(look.stone, 0.16), if rng:NextNumber() < 0.5 then MAT.Cobblestone else MAT.Slate)
			y += tall
		end
		if not open and rng:NextNumber() < 0.55 then
			s.glow(V(0.45, rng:NextNumber(1.6, 2.6), 0.2), on(x + rng:NextNumber(-1, 1), top + rng:NextNumber(4, 16), -977.3), look.glow)
		end
		trim(f, V(6.4, 0.8, 7), on(x, top + high + 0.4, -982), look.moss, MAT.Grass)
		s.ivy(on(x, top + high, -977.6, SOUTH), 6, 9, 14)
	end

	-- The door itself
	s.arch(on(0, top, -977.5, SOUTH), 17, 11, 4, true)
	trim(f, V(26, 23, 1), on(0, top + 11.5, -983), look.dark:Lerp(C(0, 0, 0), 0.45), MAT.Cobblestone)
	local way = trim(f, V(10, 13, 0.3), on(0, top + 6.5, -980.2), look.glow, MAT.ForceField)
	Kit.light(way, look.glow, 36, 2)
	s.door(on(0, top, -979.9, SOUTH), 10, 10)
	s.emblem(on(0, top + 24.6, -977, SOUTH), 8)
	Kit.light(trim(f, V(1, 1, 1), on(0, top + 24, -975), look.glow, MAT.Neon), look.glow, 26, 1.6)
	for _, side in { -1, 1 } do
		s.runestone(on(side * 13.6, top, -970, SOUTH), 10, C(86, 178, 255), true)
		s.banner(on(side * 19.5, top + 20, -977, SOUTH), 4.6, 10)
		s.brazier(on(side * 9.6, top, -973))
	end

	-- A waterfall off the cliff's left shoulder into a stone pool.
	s.waterfall(on(-30, top + 19, -976.4, SOUTH), 7, 24)
	part(f, V(14, 1, 10), on(-31, base + 0.5, -971), look.dark, MAT.Slate)
	local pool = trim(f, V(12, 0.3, 8), on(-31, base + 1.2, -971), C(80, 180, 214), MAT.Glass)
	pool.Transparency = 0.25
	for _, v in { { -31, -966.2, 14, 1 }, { -37.6, -971, 1, 10 }, { -24.4, -971, 1, 10 } } do
		part(f, V(v[3], 1.8, v[4]), on(v[1], base + 0.9, v[2]), look.stone, MAT.Cobblestone)
	end

	-- The old aqueduct behind it all
	local deck = top + 34
	for x = -54, 54, 18 do
		part(f, V(4, deck - base + 4, 4), on(x, (deck + base - 4) / 2, -996), look.dark, MAT.Cobblestone)
		trim(f, V(5, 1, 5), on(x, deck - 9, -996), look.light, MAT.Slate)
		if x < 54 then
			s.arch(on(x + 9, deck - 10, -996, SOUTH), 14, 0.5, 3, false)
		end
	end
	part(f, V(116, 2.4, 6), on(0, deck, -996), look.stone, MAT.Slate)
	for x = -56, 56, 5.6 do
		trim(f, V(2.6, 1.8, 0.8), on(x, deck + 2, -993.4), s.shade(look.light, 0.1), MAT.Slate)
	end
	for _, x in { -45, 45 } do
		s.banner(on(x, deck - 1, -992.6, SOUTH), 5, 12)
	end

	-- The mountain behind, and rock shelves either side of the climb.
	for i = -3, 3 do
		Ground.mountain(at(i * 34, base - 10 - math.abs(i) * 2, -1052 - rng:NextNumber(0, 16)), rng:NextNumber(38, 52), rng)
	end
	for _, side in { -1, 1 } do
		for i = 1, 4 do
			local x = side * (60 + i * 34)
			Ground.fill(math.min(x - 18, x + 18), math.max(x - 18, x + 18), H + base - 4, H + base + i * 7, -1024, -988 + i * 6, MAT.Rock)
		end
	end
	for _, v in { { -44, -936 }, { -52, -958 }, { -46, -982 }, { 40, -934 }, { 50, -952 }, { 42, -976 }, { 56, -986 } } do
		Scenery.pine(f, at(v[1], base, v[2]), rng:NextNumber(0.9, 1.25), rng)
	end
	Scenery.barrel(f, at(20, top, -963), rng)
	Scenery.barrel(f, at(21.6, top, -960.4), rng)
	Scenery.crate(f, at(18.4, top, -959), rng)
	s.flowers(at(-21, base, -924), 3, 16)
	s.flowers(at(22, base, -922), 3, 14)
	s.crystals(on(27, base, -950), 1.2, true)
	s.signpost(on(-19, base, -915, SOUTH), "BELLKEEPER'S CRYPT", "Rank E")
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
	local s = Stonework.new(f, Stonework.Themes.archive, rng)
	local function on(x: number, y: number, z: number, face: CFrame?): CFrame
		return CFrame.new(at(x, y, z)) * (face or CFrame.identity)
	end
	s.emblem(on(0, 21.5, 978, NORTH), 5.5)
	Kit.light(trim(f, V(0.8, 0.8, 0.8), on(0, 21.5, 976), s.theme.glow, MAT.Neon), s.theme.glow, 22, 1.4)
	for _, side in { -1, 1 } do
		s.brazier(on(side * 9, 1.2, 972))
		s.runestone(on(side * 13, 1.2, 956, NORTH), 8, s.theme.glow, true)
		s.banner(on(side * 26, 15, 976.4, NORTH), 4.4, 8)
		s.crystals(on(side * 22, 1.2, 938), 1, true)
	end
	s.signpost(on(21, 1.2, 934, NORTH * A(0, -0.35, 0)), "DROWNED LANTERN ARCHIVE", "Rank D")
	return door(f, Layout.Gates.archive.position, "Drowned Lantern Archive  (rank D)")
end

---------------------------------------------------------------- Rainwood Rootvault
-- A gabled stone door under the oldest tree in Rainwood, its roots veined violet.
local function rootvault(root: Instance, rng: Random): ProximityPrompt
	local f = group(root, "RootvaultEntrance")
	local s = Stonework.new(f, Stonework.Themes.rootvault, rng)
	local look = s.theme
	local function on(x: number, y: number, z: number, face: CFrame?): CFrame
		return CFrame.new(at(x, y, z)) * (face or CFrame.identity)
	end
	Ground.surface(-648, -632, H, -192, -4, MAT.Ground)
	Ground.surface(-706, -640, H, -200, -184, MAT.Cobblestone)
	-- The oldest tree in Rainwood: several great trunks grown into one.
	for _, v in { { -738, -192, 2.6 }, { -730, -208, 1.9 }, { -732, -174, 2.1 } } do
		Scenery.greatTree(f, at(v[1], 0, v[2]), v[3], rng)
	end
	local bark = C(104, 78, 56)
	Kit.pillar(f, at(-733, 17, -192), 34, 12, bark, MAT.Wood)
	for _ = 1, 34 do
		local a, far = rng:NextNumber(0, math.pi * 2), rng:NextNumber(4, 24)
		local position = at(-733 + math.cos(a) * far, rng:NextNumber(42, 62), -192 + math.sin(a) * far)
		local size = rng:NextNumber(11, 18)
		round(f, V(size, size * 0.6, size), position, C(84 + rng:NextInteger(0, 30), 124 + rng:NextInteger(0, 24), 52), MAT.LeafyGrass):AddTag("Foliage")
		if rng:NextNumber() < 0.5 then
			trim(f, V(0.5, rng:NextNumber(5, 11), 0.5), CFrame.new(position - V(0, size * 0.55, 0)), C(104, 142, 62), MAT.Grass).CastShadow = false
		end
	end
	-- Huge roots pour from high on the trunk, over the door and down into the ground: a curve of
	-- many tapering, knotted lengths, cracked here and there with violet light.
	local function root(a: Vector3, b: Vector3, c: Vector3, d: Vector3, thick: number)
		local function point(t: number): Vector3
			local u = 1 - t
			return a * u ^ 3 + b * (3 * u * u * t) + c * (3 * u * t * t) + d * t ^ 3
		end
		local last = a
		for i = 1, 11 do
			local to = point(i / 11) + if i < 11 then V(rng:NextNumber(-0.7, 0.7), rng:NextNumber(-0.6, 0.6), rng:NextNumber(-0.7, 0.7)) else Vector3.zero
			local width = thick * (1 - i / 11 * 0.55)
			local turn = CFrame.lookAt((last + to) / 2, to)
			local shade = bark:Lerp(C(0, 0, 0), rng:NextNumber(0.05, 0.3))
			local limb = part(f, V((to - last).Magnitude + width * 0.62, width, width), turn * A(0, math.pi / 2, 0), shade, MAT.Wood, false)
			limb.Shape = Enum.PartType.Cylinder
			trim(f, V(1, 1, 1) * width * 0.94, CFrame.new(to), shade, MAT.Wood).Shape = Enum.PartType.Ball
			-- a ridge of bark along its back, so it does not read as a pipe
			trim(f, V(width * 0.42, width * 0.42, (to - last).Magnitude), turn * CFrame.new(rng:NextNumber(-0.3, 0.3) * width, width * 0.34, 0) * A(0, 0, math.pi / 4), bark, MAT.Wood)
			if i > 2 and rng:NextNumber() < 0.55 then
				s.glow(V(0.22, 0.22, rng:NextNumber(1, 2.6)), turn * CFrame.new(width * 0.5, rng:NextNumber(-0.2, 0.5) * width, 0) * A(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.3, 0.3), 0), look.glow)
			end
			last = to
		end
	end
	for _, v in { { -1, 22, 17 }, { 1, 22, 17 }, { -1, 10, 26 }, { 1, 10, 26 }, { -1, 30, 37 }, { 1, 30, 37 } } do
		local side, high, spread = v[1], v[2], v[3]
		root(
			at(-731, high + 8, -192 + side * 3),
			at(-712, high + 12, -192 + side * spread * 0.3),
			at(-703, high * 0.5, -192 + side * spread * 1.05),
			at(-697 - rng:NextNumber(0, 5), -1.5, -192 + side * spread),
			rng:NextNumber(4.4, 5.6)
		)
	end

	-- The door: a round arch under two great sloped stones
	part(f, V(3, 24, 22), on(-713, 11, -192), look.dark, MAT.Cobblestone)
	trim(f, V(0.6, 12, 9), on(-711.2, 6, -192), C(20, 14, 26), MAT.Slate)
	s.arch(on(-708.5, 0, -192, EAST), 13, 9, 3.6, true)
	s.door(on(-710.6, 0, -192, EAST), 8, 8.5)
	local way = trim(f, V(0.3, 11, 9), on(-709.6, 5.5, -192), look.glow, MAT.ForceField)
	Kit.light(way, look.glow, 32, 2)
	s.gable(on(-708.5, 15.5, -192, EAST), 23, 10, 3.6)
	s.emblem(on(-706.2, 20, -192, EAST), 6.5)
	Kit.light(trim(f, V(0.6, 0.6, 0.6), on(-704, 20, -192), GOLD, MAT.Neon), GOLD, 18, 1.2)
	for i = 0, 1 do
		part(f, V(3, 0.5 * (2 - i), 18 - i * 3), on(-702.5 - i * 3, 0.25 * (2 - i) - 0.5 + i * 0.5, -192), look.light, MAT.Slate)
	end
	for _, side in { -1, 1 } do
		s.wall(on(-709.5, 0, -192 + side * 14.5, EAST), 10, 12, true)
		s.wall(on(-708, 0, -192 + side * 23, EAST * A(0, side * 0.25, 0)), 9, 8, true)
		s.banner(on(-707, 11.4, -192 + side * 14.5, EAST), 4.4, 8)
		s.brazier(on(-701, 0, -192 + side * 11))
		s.pedestal(on(-690, 0, -192 + side * 12.5))
		s.pedestal(on(-654, 0, -192 + side * 12.5))
		s.fence(at(-687, 0, -192 + side * 10), at(-658, 0, -192 + side * 10), true)
		s.waterfall(on(-722, 20, -192 + side * 34, EAST), 7, 20)
		part(f, V(6, 21, 11), on(-726, 10.5, -192 + side * 34), look.dark, MAT.Slate)
		local pool = trim(f, V(10, 0.35, 12), on(-716, 0.35, -192 + side * 34), C(80, 180, 214), MAT.Glass)
		pool.Transparency = 0.3
		for _, v in { { -710.6, 0, 1, 13 }, { -716, 6.6, 11, 1 }, { -716, -6.6, 11, 1 } } do
			part(f, V(v[3], 1.2, v[4]), on(v[1], 0.6, -192 + side * 34 + v[2]), look.stone, MAT.Cobblestone)
		end
		s.crystals(on(-702, 0, -192 + side * 21), 1.3, true)
		s.crystals(on(-694, 0, -192 + side * 30), 0.9, false)
		s.flowers(at(-690, 0, -192 + side * 18), 4, 18)
	end

	-- The old aqueduct through the trees behind, hung with red
	for z = -246, -138, 18 do
		part(f, V(4, 36, 4), on(-774, 14, z), look.dark, MAT.Cobblestone)
		trim(f, V(5, 1, 5), on(-774, 23, z), look.light, MAT.Slate)
		if z < -138 then
			s.arch(on(-774, 22, z + 9, EAST), 14, 0.5, 3, false)
		end
	end
	part(f, V(6, 2.4, 116), on(-774, 32, -192), look.stone, MAT.Slate)
	for _, z in { -228, -156 } do
		s.banner(on(-770.4, 31, z, EAST), 5, 12)
	end

	Scenery.barrel(f, at(-697, 0, -178.5), rng)
	Scenery.barrel(f, at(-694.4, 0, -177.6), rng)
	Scenery.crate(f, at(-697.6, 0, -205.5), rng)
	Scenery.crate(f, at(-694.8, 0, -206.2), rng)
	s.signpost(on(-650, 0, -204, SOUTH), "RAINWOOD ROOTVAULT", "Rank C")
	Scenery.lantern(f, at(-628, 0, -96), true)
	for _ = 1, 22 do
		local x, z = rng:NextNumber(-744, -640), rng:NextNumber(-256, -128)
		if math.abs(z + 192) < 40 and x < -690 or math.abs(z + 192) < 13 then
			continue
		end
		local h = rng:NextNumber(0.7, 2)
		trim(f, V(0.3, h, 0.3), CFrame.new(at(x, h / 2, z)), C(200, 224, 230), MAT.SmoothPlastic)
		round(f, V(h * 1.3, h * 0.8, h * 1.3), at(x, h, z), look.crystal, MAT.Neon)
	end
	for _ = 1, 16 do
		local x, z = rng:NextNumber(-752, -636), rng:NextNumber(-258, -126)
		if math.abs(z + 192) > 46 then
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
