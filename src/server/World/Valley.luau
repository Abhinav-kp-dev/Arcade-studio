-- The open valley around Wickrest: its ground, the four regions, the roads and the great
-- lanterns. The town is painted on top afterwards.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Kit)
local Scenery = require(script.Parent.Scenery)
local Ground = require(script.Parent.Ground)

local Valley = {}

local H, at = Layout.H, Layout.at
local C = Color3.fromRGB
local WOOD, DARK, STONE = C(128, 92, 60), C(70, 48, 36), C(132, 130, 140)
local MAT = Enum.Material

-- The roads stop where their own region does. Nothing leads to a dungeon: see Config/Maps.
local NORTH_END = -836 -- just over the top of the Heights ramp
local SOUTH_END = 420 -- just past the marsh lantern

local function group(root: Instance, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = root
	return folder
end

---------------------------------------------------------------- where not to plant things
local function clearSpot(x: number, z: number): boolean
	-- the town
	if math.abs(x) < Layout.TownMax.X + 14 and math.abs(z) < Layout.TownMax.Z + 14 then
		return false
	end
	-- the gardens are laid out by their own builder
	if x > Layout.GardensMin.X - 12 and x < Layout.GardensMax.X + 12 and z > Layout.GardensMin.Z - 12 and z < Layout.GardensMax.Z + 12 then
		return false
	end
	-- the four roads
	if (math.abs(z) < 14 and x > -640 and x < 520) or (math.abs(z + 64) < 12 and x > 0 and x < 520)
		or (math.abs(x) < 14 and z < 0 and z > NORTH_END) or (math.abs(x + 44) < 12 and z > 0 and z < SOUTH_END) then
		return false
	end
	if x > Layout.Ravine[1] - 14 and x < Layout.Ravine[2] + 10 then
		return false
	end
	-- the far shore is planted by the town builder
	if x > Layout.FarShoreMin.X - 12 and x < Layout.FarShoreMax.X + 12 and z > Layout.FarShoreMin.Z - 12 and z < Layout.FarShoreMax.Z + 12 then
		return false
	end
	-- the ramps up to the terrace and the Heights, and their edges
	for _, t in { Layout.Terrace, Layout.Heights } do
		if math.abs(x) < t.maxX + 8 and z < t.rampSouth + 8 and z > t.south - 8 then
			return false
		end
	end
	-- only the ground each dungeon door stands on; the woods come right up to it
	if (math.abs(x) < 46 and z < -925 and z > -1040) -- the crypt stairs
		or (math.abs(x) < 54 and z > 916 and z < 1030) -- the archive landing
		or (x < -686 and x > -780 and z > -240 and z < -144) then -- the rootvault door
		return false
	end
	for _, camp in Layout.Camps do
		if math.abs(x - camp[1]) < 20 and math.abs(z - camp[2]) < 20 then
			return false
		end
	end
	for _, item in Layout.Gather do
		if math.abs(x - item[1]) < 6 and math.abs(z - item[2]) < 6 then
			return false
		end
	end
	for _, p in Layout.LostSpirits do
		if math.abs(x - p.X) < 11 and math.abs(z - p.Z) < 11 then
			return false
		end
	end
	for _, lantern in Layout.Lanterns do
		if math.abs(x - lantern.position.X) < 18 and math.abs(z - lantern.position.Z) < 18 then
			return false
		end
	end
	for _, gate in Layout.Gates do
		if math.abs(x - gate.position.X) < 24 and math.abs(z - gate.position.Z) < 24 then
			return false
		end
	end
	return true
end

-- Ground height at a point (the northern terrace and the Heights are raised).
local heightAt = Layout.heightAt

-- Things already planted, in 40-stud cells, so trunks and crowns never pile into each other.
local planted: { [string]: { { number } } } = {}

local function roomFor(x: number, z: number, radius: number): boolean
	local cx, cz = math.floor(x / 40), math.floor(z / 40)
	for i = cx - 1, cx + 1 do
		for k = cz - 1, cz + 1 do
			for _, other in planted[`{i},{k}`] or {} do
				local need = radius + other[3]
				if (x - other[1]) ^ 2 + (z - other[2]) ^ 2 < need * need then
					return false
				end
			end
		end
	end
	return true
end

local function claim(x: number, z: number, radius: number)
	local key = `{math.floor(x / 40)},{math.floor(z / 40)}`
	planted[key] = planted[key] or {}
	table.insert(planted[key], { x, z, radius })
end

-- Kinds that keep their distance from their own sort, wherever they were planted.
local spaced: { [string]: { [string]: { { number } } } } = {}

local function alone(kind: string, x: number, z: number, apart: number): boolean
	local cells = spaced[kind] or {}
	local cx, cz = math.floor(x / 40), math.floor(z / 40)
	for i = cx - 1, cx + 1 do
		for k = cz - 1, cz + 1 do
			for _, other in cells[`{i},{k}`] or {} do
				if (x - other[1]) ^ 2 + (z - other[2]) ^ 2 < apart * apart then
					return false
				end
			end
		end
	end
	return true
end

local function mark(kind: string, x: number, z: number)
	spaced[kind] = spaced[kind] or {}
	local key = `{math.floor(x / 40)},{math.floor(z / 40)}`
	spaced[kind][key] = spaced[kind][key] or {}
	table.insert(spaced[kind][key], { x, z })
end

-- Places up to `count` things on dry, open, level ground. `radius` is each one's footprint;
-- `kind` and `apart` keep things of one sort further from each other than that. The whole
-- footprint must be on the same ground, never in water, a cliff or a hill.
local function scatter(rng: Random, x0: number, x1: number, z0: number, z1: number, count: number, radius: number, place: (Vector3) -> (), kind: string?, apart: number?)
	local placed, tries = 0, 0
	local foot = math.min(radius * 0.8, 6)
	while placed < count and tries < count * 10 do
		tries += 1
		local x, z = rng:NextNumber(x0, x1), rng:NextNumber(z0, z1)
		if clearSpot(x, z) and roomFor(x, z, radius) and (not kind or alone(kind, x, z, apart :: number)) then
			local y = H + heightAt(x, z)
			if Ground.level(x, z, y) and Ground.level(x - foot, z, y) and Ground.level(x + foot, z, y)
				and Ground.level(x, z - foot, y) and Ground.level(x, z + foot, y) then
				placed += 1
				claim(x, z, radius)
				if kind then
					mark(kind, x, z)
				end
				place(at(x, heightAt(x, z), z))
			end
		end
	end
end

---------------------------------------------------------------- ground
local function terrain(rng: Random)
	local lo, hi = Layout.ValleyMin, Layout.ValleyMax
	Ground.tiles(lo.X, hi.X, H, lo.Z, hi.Z)

	-- Mountains all round, just beyond each edge
	local function ridge(x0: number, z0: number, x1: number, z1: number, out: Vector3)
		local count = math.ceil((Vector2.new(x1 - x0, z1 - z0)).Magnitude / 110)
		for i = 0, count - 1 do
			local k = (i + rng:NextNumber(-0.2, 0.2)) / count
			local position = Vector3.new(x0 + (x1 - x0) * k, H - 24, z0 + (z1 - z0) * k) + out * rng:NextNumber(70, 120)
			Ground.mountain(position, rng:NextNumber(62, 100), rng)
		end
	end
	ridge(lo.X, lo.Z, hi.X, lo.Z, -Vector3.zAxis)
	ridge(hi.X, lo.Z, hi.X, hi.Z, Vector3.xAxis)
	ridge(hi.X, hi.Z, lo.X, hi.Z, Vector3.zAxis)
	ridge(lo.X, hi.Z, lo.X, lo.Z, -Vector3.xAxis)

	-- Leaf-littered floor under the deep woods, with bare earth showing through
	Ground.surface(-864, -212, H, -268, 268, MAT.LeafyGrass)
	Ground.surface(212, 508, H, -296, 296, MAT.LeafyGrass)
	for _ = 1, 90 do
		local x, z = rng:NextInteger(-180, -56) * 4, rng:NextInteger(-64, 60) * 4
		Ground.surface(x, x + rng:NextInteger(2, 5) * 4, H, z, z + rng:NextInteger(2, 5) * 4, MAT.Ground)
	end

	-- Forest floor in Rainwood, stony ground in the highlands, mud in the marsh
	for _ = 1, 34 do
		local x, z = rng:NextInteger(-180, -50) * 4, rng:NextInteger(-58, 58) * 4
		Ground.surface(x, x + rng:NextInteger(5, 12) * 4, H, z, z + rng:NextInteger(5, 12) * 4, MAT.LeafyGrass)
	end
	for _ = 1, 30 do
		local x, z = rng:NextInteger(-100, 96) * 4, rng:NextInteger(-92, -46) * 4
		Ground.surface(x, x + rng:NextInteger(4, 9) * 4, H, z, z + rng:NextInteger(4, 9) * 4, MAT.Rock)
	end
	for _ = 1, 30 do
		local x, z = rng:NextInteger(-100, 92) * 4, rng:NextInteger(44, 164) * 4
		Ground.surface(x, x + rng:NextInteger(4, 10) * 4, H, z, z + rng:NextInteger(4, 10) * 4, MAT.Mud)
	end

	-- The northern terrace and its ramp
	local t = Layout.Terrace
	Ground.fill(-t.maxX, t.maxX, H - 4, H + t.height - 2, lo.Z, t.south, MAT.Rock)
	Ground.fill(-t.maxX, t.maxX, H + t.height - 6, H + t.height - 2, lo.Z, t.south, MAT.Grass)
	Ground.ramp(-t.maxX, t.maxX, H, H + t.height, t.rampSouth, t.south, MAT.Grass)
	-- and Bellkeeper's Heights above it
	local u = Layout.Heights
	Ground.fill(-u.maxX, u.maxX, H + t.height - 4, H + u.height - 2, lo.Z, u.south, MAT.Rock)
	Ground.fill(-u.maxX, u.maxX, H + u.height - 6, H + u.height - 2, lo.Z, u.south, MAT.Grass)
	Ground.ramp(-u.maxX, u.maxX, H + t.height, H + u.height, u.rampSouth, u.south, MAT.Grass)
	for _ = 1, 40 do
		local x, z = rng:NextInteger(-52, 44) * 4, rng:NextInteger(-266, -212) * 4
		Ground.surface(x, x + rng:NextInteger(3, 8) * 4, H + u.height, z, z + rng:NextInteger(3, 8) * 4, MAT.Rock)
	end

	-- A shallow stream through Rainwood, and marsh pools: wade, do not swim.
	local function shallow(x0, x1, z0, z1)
		Ground.clear(x0, x1, H - 4, H + 4, z0, z1)
		Ground.fill(x0, x1, H - 4, H - 2.4, z0, z1, MAT.Water)
	end
	for z = -260, 240, 20 do
		local x = -248 + math.floor(math.sin(z / 55) * 4) * 4
		shallow(x - 8, x + 8, z, z + 20)
	end
	for _ = 1, 70 do
		local x, z = rng:NextInteger(-100, 90) * 4, rng:NextInteger(48, 164) * 4
		local w, d = rng:NextInteger(4, 9) * 4, rng:NextInteger(4, 9) * 4
		if clearSpot(x + w / 2, z + d / 2) and clearSpot(x, z) and clearSpot(x + w, z + d) then
			shallow(x, x + w, z, z + d)
		end
	end

	-- The drowned lands in the far south: shallow water all over, deepest round the archive
	Ground.surface(-860, 500, H, 724, 1096, MAT.Mud)
	shallow(-196, 148, 740, 1064)
	for _ = 1, 90 do
		local x, z = rng:NextInteger(-150, 108) * 4, rng:NextInteger(182, 262) * 4
		local w, d = rng:NextInteger(5, 12) * 4, rng:NextInteger(5, 12) * 4
		shallow(x, math.min(x + w, 500), z, math.min(z + d, 1096))
	end
	-- grass islands standing out of the water
	for _ = 1, 26 do
		local x, z = rng:NextInteger(-46, 34) * 4, rng:NextInteger(188, 228) * 4
		if clearSpot(x, z) and clearSpot(x + 16, z + 16) then
			Ground.fill(x, x + rng:NextInteger(3, 6) * 4, H - 4, H - 2, z, z + rng:NextInteger(3, 6) * 4, MAT.Grass)
		end
	end

	-- The ravine before the Far Shore
	local r0, r1 = Layout.Ravine[1], Layout.Ravine[2]
	Ground.clear(r0, r1, H - 36, H + 40, lo.Z, hi.Z)
	Ground.fill(r0, r1, H - 36, H - 26, lo.Z, hi.Z, MAT.Water)

	-- Roads
	Ground.surface(-636, 516, H, -8, 8, MAT.Ground)
	Ground.surface(8, 516, H, -68, -60, MAT.Ground)
	Ground.surface(-8, 8, H, t.rampSouth, 0, MAT.Ground)
	Ground.surface(-8, 8, H + t.height, u.rampSouth, t.south, MAT.Ground)
	Ground.ramp(-8, 8, H + t.height, H + u.height, u.rampSouth, u.south, MAT.Ground)
	Ground.surface(-8, 8, H + u.height, NORTH_END, u.south, MAT.Ground)
	Ground.surface(-48, -40, H, 0, SOUTH_END, MAT.Ground)
	Ground.surface(580, 660, H, -68, -60, MAT.Ground)
end

---------------------------------------------------------------- little mountains and big rocks
-- Hills that hide the dungeon doors from whoever arrives: {x, z, radius}.
local SCREENS = {
	{ 4, -880, 16 }, { -54, -916, 14 }, { 56, -902, 14 }, { -82, -858, 11 }, { 86, -852, 12 }, -- the crypt
	{ -644, -188, 15 }, { -664, -138, 12 }, { -662, -246, 12 }, { -618, -222, 10 }, -- the rootvault
	{ 2, 878, 15 }, { -58, 908, 13 }, { 58, 904, 13 }, -- the archive
}

-- {west, east, north, south, little mountains, boulder clusters}
local WILDS = {
	{ -860, -270, -268, 268, 9, 16 }, { -225, -205, -268, 268, 0, 2 }, -- Rainwood
	{ -560, 520, -720, -180, 8, 16 }, -- highlands
	{ 214, 500, -296, 296, 3, 9 }, -- gorge
	{ -500, 500, 300, 680, 4, 10 }, -- marsh
	{ -500, 500, 730, 1070, 4, 8 }, -- drowned lands
	{ -215, 215, -1080, -840, 2, 8 }, -- the Heights
	{ -868, -740, -1040, 1040, 5, 10 }, { 740, 868, -1040, 1040, 5, 10 }, { -740, -250, -700, -280, 3, 6 }, { -740, -250, 280, 700, 3, 6 },
}

-- Places people or things stand, and how much room each wants from a hill.
local function crowded(x: number, z: number, r: number): boolean
	local function near(px: number, pz: number, want: number): boolean
		return (x - px) ^ 2 + (z - pz) ^ 2 < (r + want) ^ 2
	end
	for _, camp in Layout.Camps do
		if near(camp[1], camp[2], 26) then
			return true
		end
	end
	for _, item in Layout.Gather do
		if near(item[1], item[2], 8) then
			return true
		end
	end
	for _, p in Layout.LostSpirits do
		if near(p.X, p.Z, 14) then
			return true
		end
	end
	for _, lantern in Layout.Lanterns do
		if near(lantern.position.X, lantern.position.Z, 22) then
			return true
		end
	end
	for _, gate in Layout.Gates do
		if near(gate.position.X, gate.position.Z, 36) then
			return true
		end
	end
	for _, front in Layout.NightFronts do
		if near(front.position.X, front.position.Z, 60) then
			return true
		end
	end
	-- the stream, the marsh plank walk and the ruined arches along the gorge road
	return (math.abs(x + 248) < r + 18 and math.abs(z) < 280)
		or (x > -50 - r and x < 80 + r and math.abs(z - 330) < r + 8)
		or (x > 250 - r and x < 450 + r and math.abs(z + 64) < r + 30)
end

-- Open, level, unclaimed ground for something `r` studs across.
local function roomy(x: number, z: number, r: number): boolean
	if not clearSpot(x, z) or crowded(x, z, r) or not roomFor(x, z, r) then
		return false
	end
	for i = 0, 7 do
		local a = i * math.pi / 4
		local px, pz = x + math.cos(a) * (r + 3), z + math.sin(a) * (r + 3)
		if not clearSpot(px, pz) or heightAt(px, pz) ~= heightAt(x, z) then
			return false
		end
	end
	return true
end

-- One great rock: a few tilted blocks of stone terrain run together, so it has flat faces and edges.
local function outcrop(rng: Random, x: number, z: number, size: number)
	local y = heightAt(x, z)
	local material = if rng:NextNumber() < 0.7 then MAT.Rock else MAT.Slate
	for i = 1, 3 do
		local s = size * (if i == 1 then 1 else rng:NextNumber(0.45, 0.7))
		local off = if i == 1 then Vector3.zero else Vector3.new(rng:NextNumber(-0.6, 0.6), rng:NextNumber(-0.2, 0.15), rng:NextNumber(-0.6, 0.6)) * size
		local cf = CFrame.new(at(x, y - 2 + size * 0.2, z) + off)
			* CFrame.Angles(rng:NextNumber(-0.45, 0.45), rng:NextNumber(0, math.pi), rng:NextNumber(-0.45, 0.45))
		workspace.Terrain:FillBlock(cf, Vector3.new(s, s * rng:NextNumber(0.7, 1.15), s * rng:NextNumber(0.6, 0.95)), material)
	end
end

local function hill(rng: Random, x: number, z: number, r: number)
	local y = heightAt(x, z)
	Ground.mountain(at(x, y - 2 - r * 0.35, z), r, rng)
	claim(x, z, r * 1.25)
	-- bare crags round its foot
	for _ = 1, 3 do
		local a = rng:NextNumber(0, math.pi * 2)
		outcrop(rng, x + math.cos(a) * r * 0.9, z + math.sin(a) * r * 0.9, rng:NextNumber(5, 8))
	end
end

local function boulders(folder: Instance, rng: Random, x: number, z: number)
	local size = rng:NextNumber(10, 17)
	outcrop(rng, x, z, size)
	-- loose stones that have broken off it
	for _ = 1, rng:NextInteger(1, 3) do
		local a = rng:NextNumber(0, math.pi * 2)
		local px, pz = x + math.cos(a) * size * 0.95, z + math.sin(a) * size * 0.95
		Scenery.rock(folder, at(px, heightAt(px, pz) - 0.3, pz), rng:NextNumber(0.6, 1.3), rng)
	end
	claim(x, z, size)
end

local function crags(root: Instance)
	local folder = group(root, "Crags")
	local rng = Random.new(5252)
	for _, v in SCREENS do
		hill(rng, v[1], v[2], v[3])
	end
	for _, w in WILDS do
		local placed, tries = 0, 0
		while placed < w[5] and tries < 300 do
			tries += 1
			local x, z, r = rng:NextNumber(w[1], w[2]), rng:NextNumber(w[3], w[4]), rng:NextNumber(10, 18)
			if roomy(x, z, r * 1.25) then
				hill(rng, x, z, r)
				placed += 1
			end
		end
		placed, tries = 0, 0
		while placed < w[6] and tries < 300 do
			tries += 1
			local x, z = rng:NextNumber(w[1], w[2]), rng:NextNumber(w[3], w[4])
			if roomy(x, z, 14) then
				boulders(folder, rng, x, z)
				placed += 1
			end
		end
	end
end

---------------------------------------------------------------- the four regions
-- Which way the nearest path lies, for trees close enough to one to carry a lantern.
local function toPath(pos: Vector3): Vector3?
	if math.abs(pos.Z) < 42 and pos.X > -640 and pos.X < 520 then
		return Vector3.new(0, 0, -math.sign(pos.Z))
	elseif math.abs(pos.X) < 42 and pos.Z < 0 and pos.Z > NORTH_END then
		return Vector3.new(-math.sign(pos.X), 0, 0)
	elseif math.abs(pos.X + 44) < 42 and pos.Z > 0 and pos.Z < SOUTH_END then
		return Vector3.new(-math.sign(pos.X + 44), 0, 0)
	end
	return nil
end

-- A forest: old trees first, young ones in the gaps, then everything that grows on the floor.
-- Only now and then does a path-side tree carry a lantern.
local function forest(folder, rng: Random, x0, x1, z0, z1, trees: number, spacing: number, low: number, high: number)
	local beside = 0
	scatter(rng, x0, x1, z0, z1, trees, 4, function(pos)
		local hang = toPath(pos)
		if hang then
			beside += 1
			if beside % 8 ~= 1 then
				hang = nil
			end
		end
		-- Trees you never walk close to carry fewer clumps, which keeps the forest affordable.
		local deep = math.abs(pos.Z) > 70 and math.abs(pos.X) > 70
		local scale = rng:NextNumber(low, high)
		if hang then
			-- Keep saplings from growing into the lantern.
			claim(pos.X + hang.X * 8 * scale, pos.Z + hang.Z * 8 * scale, 8)
		end
		Scenery.greatTree(folder, pos, scale, rng, hang, deep)
	end, "tree", spacing)
end

local function saplings(folder, rng: Random, x0, x1, z0, z1, count: number)
	scatter(rng, x0, x1, z0, z1, count, 2, function(pos)
		Scenery.youngTree(folder, pos, rng:NextNumber(0.6, 1.1), rng)
	end, "sapling", 7.5)
end

local function deadwood(folder, rng: Random, x0, x1, z0, z1, stumps: number, logs: number)
	scatter(rng, x0, x1, z0, z1, logs, 5, function(pos)
		Scenery.fallenLog(folder, pos, rng:NextNumber(0.9, 1.5), rng)
	end)
	scatter(rng, x0, x1, z0, z1, stumps, 3, function(pos)
		Scenery.stump(folder, pos, rng:NextNumber(0.8, 1.4), rng)
	end)
end

local function ferns(folder, rng: Random, x0, x1, z0, z1, count: number)
	scatter(rng, x0, x1, z0, z1, count, 1.5, function(pos)
		Scenery.fern(folder, pos, rng:NextNumber(0.8, 1.7), rng)
	end)
end

local function undergrowth(folder, rng: Random, x0, x1, z0, z1, mushrooms: number, flowers: number, rocks: number, bushes: number)
	scatter(rng, x0, x1, z0, z1, rocks, 4, function(pos)
		Scenery.rock(folder, pos, rng:NextNumber(0.8, 2), rng)
	end)
	scatter(rng, x0, x1, z0, z1, mushrooms, 2, function(pos)
		Scenery.mushrooms(folder, pos, rng)
	end)
	scatter(rng, x0, x1, z0, z1, bushes, 2.5, function(pos)
		Scenery.bush(folder, pos, rng:NextNumber(0.7, 1.4), rng)
	end)
	scatter(rng, x0, x1, z0, z1, flowers, 1.5, function(pos)
		Scenery.flowers(folder, pos, rng)
	end)
end

-- Little glowing things drifting in the air, seen in clearings.
local function drifters(folder, rng: Random, x0, x1, z0, z1, count: number, color: Color3, size: number)
	for _ = 1, count do
		local air = Kit.part(folder, { size = Vector3.new(30, 6, 30), pos = at(rng:NextNumber(x0, x1), 4, rng:NextNumber(z0, z1)), alpha = 1, collide = false, shadow = false })
		air.CanQuery = false
		local motes = Instance.new("ParticleEmitter")
		motes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		motes.Color = ColorSequence.new(color)
		motes.LightEmission = 1
		motes.Size = NumberSequence.new(size)
		motes.Lifetime = NumberRange.new(3, 6)
		motes.Rate = 2
		motes.Speed = NumberRange.new(0.4, 1.4)
		motes.SpreadAngle = Vector2.new(180, 180)
		motes.Shape = Enum.ParticleEmitterShape.Box
		motes.Parent = air
	end
end

-- Round stones along both banks of the stream.
local function banks(folder, rng: Random)
	for z = -250, 230, 14 do
		local x = -248 + math.floor(math.sin(z / 55) * 4) * 4
		for _, side in { -1, 1 } do
			if math.abs(z) > 16 and rng:NextNumber() < 0.7 then
				local bx = x + side * rng:NextNumber(9.5, 12)
				local bz = z + rng:NextNumber(-5, 5)
				-- Dry stones sit on the bank; the rest sit down in the stream bed.
				local y = if Ground.level(bx, bz, H) then 0 else -2.4
				Scenery.rock(folder, at(bx, y, bz), rng:NextNumber(0.5, 1.1), rng)
				claim(bx, bz, 3)
			end
		end
	end
end

local function rainwood(root: Instance, rng: Random)
	local folder = group(root, "Rainwood")
	banks(folder, rng)
	-- A plank walk over the stream on the road
	for i = -3, 3 do
		Kit.part(folder, { size = Vector3.new(3.6, 0.4, 14), pos = at(-248 + i * 3.7, 0.15, 0), color = WOOD, mat = MAT.WoodPlanks })
	end
	for _, z in { -7, 7 } do
		Scenery.fence(folder, at(-262, 0.2, z), at(-234, 0.2, z))
	end
	for _, x in { -222, -340, -540 } do
		Scenery.lantern(folder, at(x, 0, 11), true, true)
		claim(x, 11, 4)
	end
	forest(folder, rng, -742, -214, -268, 268, 700, 15.5, 0.75, 1.15)
	deadwood(folder, rng, -730, -214, -262, 262, 45, 40)
	saplings(folder, rng, -742, -214, -268, 268, 580)
	undergrowth(folder, rng, -730, -214, -262, 262, 120, 90, 60, 170)
	ferns(folder, rng, -730, -214, -262, 262, 650)
	drifters(folder, rng, -620, -270, -200, 200, 18, C(130, 200, 255), 0.45)
	drifters(folder, rng, -620, -270, -200, 200, 10, C(255, 230, 150), 0.25)
end

local function highlands(root: Instance, rng: Random)
	local folder = group(root, "Highlands")
	-- Old survey posts, each with a torn guild flag
	for _, v in { { -150, -240 }, { 180, -350 }, { -200, -560 }, { 160, -620 }, { -60, -330 } } do
		local pos = at(v[1], heightAt(v[1], v[2]), v[2])
		Kit.pillar(folder, pos + Vector3.new(0, 5, 0), 10, 0.6, DARK, MAT.Wood)
		Kit.part(folder, { size = Vector3.new(3.4, 2, 0.15), pos = pos + Vector3.new(1.9, 8.8, 0), color = C(120, 40, 60), mat = MAT.Fabric, collide = false })
		Kit.part(folder, { size = Vector3.new(3, 1.2, 3), pos = pos + Vector3.new(0, 0.6, 0), color = STONE, mat = MAT.Cobblestone })
		claim(v[1], v[2], 6)
	end
	for _, z in { -200, -300, -460, -540 } do
		Scenery.lantern(folder, at(12, heightAt(12, z), z), true, true)
		claim(12, z, 4)
	end
	forest(folder, rng, -560, 500, -684, -178, 140, 22, 0.65, 0.95)
	saplings(folder, rng, -560, 500, -684, -178, 110)
	undergrowth(folder, rng, -520, 480, -670, -180, 25, 60, 70, 60)
	ferns(folder, rng, -520, 480, -670, -180, 160)
end

local function gorge(root: Instance, rng: Random)
	local folder = group(root, "Gorge")
	-- Ruined watch arches along the old road
	for _, x in { 260, 340, 440 } do
		for _, z in { -88, -40 } do
			Kit.part(folder, { size = Vector3.new(4, if x == 340 then 9 else 13, 4), pos = at(x, if x == 340 then 4.5 else 6.5, z), color = STONE, mat = MAT.Cobblestone })
			claim(x, z, 6)
		end
		if x ~= 340 then
			Kit.part(folder, { size = Vector3.new(4.6, 2.4, 53), pos = at(x, 14, -64), color = STONE, mat = MAT.Cobblestone })
		end
	end
	for _, x in { 232, 300, 400, 470 } do
		Scenery.lantern(folder, at(x, 0, 11), true, true)
		claim(x, 11, 4)
	end
	forest(folder, rng, 214, 505, -296, 296, 250, 15.5, 0.75, 1.05)
	deadwood(folder, rng, 214, 505, -296, 296, 18, 14)
	saplings(folder, rng, 214, 505, -296, 296, 210)
	undergrowth(folder, rng, 214, 505, -300, 300, 35, 50, 60, 60)
	ferns(folder, rng, 214, 505, -296, 296, 220)
end

-- A willow: a bent trunk under a drooping crown.
local function willow(folder: Instance, rng: Random, pos: Vector3, red: number, blue: number)
	local lean = rng:NextNumber(-0.18, 0.18)
	Kit.part(folder, { size = Vector3.new(1.7, 9.8, 1.7), cf = CFrame.new(pos + Vector3.new(0, 4.5, 0)) * CFrame.Angles(0, 0, lean), color = C(92, 74, 58), mat = MAT.Wood })
	local top = pos + Vector3.new(-math.sin(lean) * 9.4, 10.3, 0)
	local green = C(red + rng:NextInteger(0, 24), 140, blue)
	for _, o in { Vector3.new(0, 0, 0), Vector3.new(3, -1.4, 1), Vector3.new(-3, -1.6, -1), Vector3.new(0.5, -1.8, 3), Vector3.new(-0.5, -1.2, -3) } do
		local leaves = Kit.part(folder, { shape = Enum.PartType.Ball, size = Vector3.one * rng:NextNumber(4.5, 6.5), pos = top + o, color = green, mat = MAT.Grass, collide = false })
		leaves:AddTag("Foliage")
	end
	for i = 1, 4 do
		local a = i * 1.57 + lean
		Kit.part(folder, { size = Vector3.new(0.35, 5.5, 0.35), pos = top + Vector3.new(math.cos(a) * 4.4, -4, math.sin(a) * 4.4), color = green, mat = MAT.Grass, collide = false, shadow = false })
	end
end

local function reedClump(folder: Instance, rng: Random, pos: Vector3)
	for _ = 1, 3 do
		local h = rng:NextNumber(2, 4.2)
		local offset = Vector3.new(rng:NextNumber(-1.2, 1.2), 0, rng:NextNumber(-1.2, 1.2))
		Kit.part(folder, { size = Vector3.new(0.18, h, 0.18), pos = pos + offset + Vector3.new(0, h / 2, 0), color = C(146, 156, 86), mat = MAT.Grass, collide = false, shadow = false })
		Kit.part(folder, { size = Vector3.new(0.36, 0.9, 0.36), pos = pos + offset + Vector3.new(0, h, 0), color = C(112, 76, 50), mat = MAT.Fabric, collide = false, shadow = false })
	end
end

local function marsh(root: Instance, rng: Random)
	local folder = group(root, "Marsh")
	-- A boardwalk off the south road
	for i = 0, 30 do
		Kit.part(folder, { size = Vector3.new(3.4, 0.4, 7), pos = at(-38 + i * 3.6, 0.15, 330), color = WOOD, mat = MAT.WoodPlanks })
		claim(-38 + i * 3.6, 330, 6)
	end
	for _, z in { 210, 280, 380 } do
		Scenery.lantern(folder, at(-57, 0, z), true, true)
		claim(-57, z, 4)
	end
	scatter(rng, -440, 440, 190, 660, 55, 12, function(pos)
		willow(folder, rng, pos, 104, 88)
	end)
	-- Reeds may stand in the shallows, so they skip the dry-ground test.
	local reeds, tries = 0, 0
	while reeds < 110 and tries < 600 do
		tries += 1
		local x, z = rng:NextNumber(-420, 400), rng:NextNumber(190, 650)
		if clearSpot(x, z) and roomFor(x, z, 2) and Ground.standable(x, z, H) then
			reeds += 1
			claim(x, z, 2)
			reedClump(folder, rng, at(x, -0.3, z))
		end
	end
	undergrowth(folder, rng, -430, 420, 180, 650, 30, 90, 30, 30)
	drifters(folder, rng, -380, 360, 190, 640, 26, C(220, 255, 150), 0.3)
end

-- Bellkeeper's Heights: bare crags, thin woods and old bell posts.
local function heights(root: Instance, rng: Random)
	local folder = group(root, "Heights")
	Scenery.lantern(folder, at(12, heightAt(12, -790), -790), true, true)
	claim(12, -790, 4)
	-- old posts that once carried bells along the road
	for _, v in { { -70, -826 }, { 76, -876 }, { -120, -940 }, { 130, -960 }, { -60, -720 }, { 64, -690 } } do
		local pos = at(v[1], heightAt(v[1], v[2]), v[2])
		for _, x in { -3, 3 } do
			Kit.pillar(folder, pos + Vector3.new(x, 4, 0), 8, 0.8, DARK, Enum.Material.Wood)
		end
		Kit.part(folder, { size = Vector3.new(8, 0.7, 0.7), pos = pos + Vector3.new(0, 8, 0), color = DARK, mat = MAT.Wood })
		Kit.pillar(folder, pos + Vector3.new(0, 6.4, 0), 2, 2, C(168, 118, 58), MAT.Metal).CanCollide = false
		claim(v[1], v[2], 6)
	end
	forest(folder, rng, -520, 500, -1084, -752, 90, 24, 0.55, 0.8)
	saplings(folder, rng, -520, 500, -1084, -752, 70)
	undergrowth(folder, rng, -480, 480, -1060, -756, 14, 40, 110, 30)
	drifters(folder, rng, -200, 200, -1000, -760, 14, C(200, 150, 255), 0.3)
end

local function drowned(root: Instance, rng: Random)
	local folder = group(root, "Drowned")
	-- willows leaning out over the water
	scatter(rng, -560, 480, 730, 1080, 45, 12, function(pos)
		willow(folder, rng, pos, 84, 96)
	end)
	undergrowth(folder, rng, -520, 460, 730, 1080, 20, 50, 20, 20)
	drifters(folder, rng, -360, 340, 730, 1070, 24, C(120, 240, 230), 0.32)
end

-- Woods in the corners between the regions, so nowhere feels like an empty field.
local function corners(root: Instance, rng: Random)
	local folder = group(root, "Woods")
	for _, box in { { -740, -440, -640, -274 }, { 280, 500, -640, -312 }, { -740, -440, 274, 640 }, { 440, 500, 312, 640 }, { -430, -220, -372, -268 }, { -430, -220, 268, 420 } } do
		local area = (box[2] - box[1]) * (box[4] - box[3])
		forest(folder, rng, box[1], box[2], box[3], box[4], math.floor(area / 1100), 17, 0.8, 1.1)
		saplings(folder, rng, box[1], box[2], box[3], box[4], math.floor(area / 2000))
		ferns(folder, rng, box[1], box[2], box[3], box[4], math.floor(area / 1500))
	end
	forest(folder, rng, 604, 740, -1060, 1060, 130, 19, 0.7, 1)
	-- the newer woods along the valley's widened west and east sides
	for _, box in { { -868, -748, -1060, 1060 }, { 752, 868, -1060, 1060 } } do
		forest(folder, rng, box[1], box[2], box[3], box[4], 80, 22, 0.75, 1.05)
		ferns(folder, rng, box[1], box[2], box[3], box[4], 90)
	end
end

-- Where the trails to the dungeon doors used to run, each region's own growth has taken over.
local function overgrow(root: Instance, rng: Random)
	local folder = group(root, "Overgrown")
	-- north of the Heights ramp, toward the crypt: spread wide and thin, so the wood marks no spot
	forest(folder, rng, -80, 80, -930, -838, 30, 14, 0.55, 0.8)
	saplings(folder, rng, -70, 70, -930, -838, 18)
	ferns(folder, rng, -70, 70, -930, -838, 40)
	-- north of the west road, toward the rootvault
	forest(folder, rng, -656, -622, -240, -18, 46, 11, 0.7, 1)
	saplings(folder, rng, -656, -622, -180, -18, 30)
	ferns(folder, rng, -656, -622, -180, -18, 46)
	-- south of the marsh lantern, toward the archive: a loose wood of willows, reeds and grassy islets
	local n = 0
	for gz = 430, 890, 26 do
		for gx = -124, 68, 32 do
			local x, z = gx + rng:NextNumber(-14, 14), gz + rng:NextNumber(-12, 12)
			if rng:NextNumber() < 0.45 or not clearSpot(x, z) or crowded(x, z, 4) then
				continue
			end
			n += 1
			if z > 724 and n % 2 == 0 then
				Ground.fill(x - rng:NextInteger(4, 9), x + rng:NextInteger(4, 9), H - 4, H - 2, z - rng:NextInteger(4, 9), z + rng:NextInteger(4, 9), MAT.Grass)
			end
			willow(folder, rng, at(x, -0.2, z), 88, 92)
			reedClump(folder, rng, at(x + rng:NextNumber(-9, 9), -0.3, z + rng:NextNumber(-9, 9)))
		end
	end
end

---------------------------------------------------------------- landmarks
-- The great lanterns start dark. Each player's screen lights the ones they have relit.
local function greatLantern(root: Instance, id: string, info): Model
	local model = Instance.new("Model")
	model.Name = "GreatLantern_" .. id
	local base = info.position
	Kit.pillar(model, base + Vector3.new(0, 0.6, 0), 1.2, 14, STONE, MAT.Cobblestone)
	Kit.pillar(model, base + Vector3.new(0, 1.6, 0), 1, 9, STONE, MAT.Slate)
	Kit.pillar(model, base + Vector3.new(0, 7, 0), 10, 2.2, DARK, MAT.Wood)
	for _, x in { -2.6, 2.6 } do
		for _, z in { -2.6, 2.6 } do
			Kit.part(model, { size = Vector3.new(0.5, 6.4, 0.5), pos = base + Vector3.new(x, 15.2, z), color = DARK, mat = MAT.Metal })
		end
	end
	Kit.part(model, { size = Vector3.new(6.4, 0.6, 6.4), pos = base + Vector3.new(0, 12, 0), color = DARK, mat = MAT.Metal })
	Kit.part(model, { size = Vector3.new(7.2, 0.8, 7.2), pos = base + Vector3.new(0, 18.6, 0), color = DARK, mat = MAT.Slate })
	Kit.part(model, { size = Vector3.new(4, 1.4, 4), pos = base + Vector3.new(0, 19.6, 0), color = DARK, mat = MAT.Slate })
	local glass = Kit.part(model, { name = "Glass", size = Vector3.new(4, 5.4, 4), pos = base + Vector3.new(0, 15.1, 0), color = C(74, 80, 104), mat = MAT.Glass, alpha = 0.25, collide = false })
	local light = Kit.light(glass, C(255, 190, 100), 60, 2.4)
	light.Enabled = false
	glass:SetAttribute("Lantern", id)
	CollectionService:AddTag(glass, "GreatLantern")
	local plate = Kit.part(model, { size = Vector3.new(7, 1.6, 0.4), pos = base + Vector3.new(0, 4.4, -1.4), color = DARK, mat = MAT.Wood, collide = false })
	Kit.sign(plate, string.upper(info.name), Enum.NormalId.Front)
	model.Parent = root
	return model
end

local function signposts(root: Instance)
	local function post(position: Vector3, text: string, face: Vector3)
		local cf = CFrame.lookAt(position, position + face)
		Kit.pillar(root, position + Vector3.new(0, 3, 0), 6, 0.6, DARK, MAT.Wood)
		local board = Kit.part(root, { size = Vector3.new(9, 1.8, 0.4), cf = cf * CFrame.new(0, 6, 0), color = WOOD, mat = MAT.WoodPlanks, collide = false })
		Kit.sign(board, text, Enum.NormalId.Front)
		Kit.sign(board, text, Enum.NormalId.Back)
	end
	local lo, hi = Layout.TownMin, Layout.TownMax
	post(at(lo.X - 10, 0, -12), "RAINWOOD", Vector3.new(1, 0, 0))
	post(at(hi.X + 10, 0, 12), "OLD BRIDGE GORGE", Vector3.new(-1, 0, 0))
	post(at(13, 0, lo.Z - 12), "HIGHLANDS", Vector3.new(0, 0, 1))
	post(at(-58, 0, hi.Z + 12), "LANTERN MARSH", Vector3.new(0, 0, -1))
end

-- Invisible walls, so nobody climbs out of the valley.
local function walls(root: Instance)
	local lo, hi = Layout.ValleyMin, Layout.ValleyMax
	for _, v in {
		{ Vector3.new(4, 300, hi.Z - lo.Z), at(lo.X, 100, 0) }, { Vector3.new(4, 300, hi.Z - lo.Z), at(hi.X, 100, 0) },
		{ Vector3.new(hi.X - lo.X, 300, 4), at(0, 100, lo.Z) }, { Vector3.new(hi.X - lo.X, 300, 4), at(0, 100, hi.Z) },
	} do
		local wall = Kit.part(root, { name = "Boundary", size = v[1], pos = v[2], alpha = 1, shadow = false })
		wall.CanQuery = false
	end
end

-- Returns the great lantern models by id.
function Valley.build(parent: Instance): { [string]: Model }
	local rng = Random.new(2121) -- fixed seed: the same valley every time
	table.clear(planted)
	table.clear(spaced)
	terrain(rng)
	crags(parent)
	rainwood(parent, rng)
	highlands(parent, rng)
	gorge(parent, rng)
	marsh(parent, rng)
	corners(parent, rng)
	heights(parent, rng)
	drowned(parent, rng)
	overgrow(parent, rng)
	signposts(parent)
	walls(parent)
	local lanterns = {}
	for id, info in Layout.Lanterns do
		lanterns[id] = greatLantern(parent, id, info)
	end
	return lanterns
end

return Valley
