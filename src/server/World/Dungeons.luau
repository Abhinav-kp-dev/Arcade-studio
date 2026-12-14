-- The insides of the three dungeons. Each is a private copy with the same floor plan running +X
-- (see Layout.Crypt): entry hall, a broken way the spirit raises, second hall, boss chamber.
-- Everything is built in the air over a long drop, so a fall returns you to the last door.
-- The stonework is shared with the doors out in the valley (World/Stonework).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Kit)
local Scenery = require(script.Parent.Scenery)
local Stonework = require(script.Parent.Stonework)
local Charm = require(script.Parent.Charm)

local Dungeons = {}

local H = Layout.H
local C = Color3.fromRGB
local V = Vector3.new
local CF, A = CFrame.new, CFrame.Angles
local MAT = Enum.Material

-- What each dungeon needs on top of its stonework: the floor, the chest and the glimmer below.
local THEMES = {
	crypt = {
		floor = C(122, 116, 118), floorMat = MAT.Slate, chest = C(92, 74, 66), band = C(216, 172, 84),
		below = C(52, 110, 170),
	},
	archive = {
		floor = C(122, 84, 54), floorMat = MAT.WoodPlanks, chest = C(70, 138, 132), band = C(212, 172, 92),
		below = C(36, 150, 156),
	},
	rootvault = {
		floor = C(122, 116, 102), floorMat = MAT.Slate, chest = C(116, 80, 52), band = C(214, 170, 80),
		below = C(96, 70, 180),
	},
}

local FIRE = "rbxasset://textures/particles/fire_main.dds"

-- Faces: which way a wall, door or banner looks.
local EAST, WEST = A(0, -math.pi / 2, 0), A(0, math.pi / 2, 0) -- +X, -X
local SOUTH, NORTH = A(0, math.pi, 0), A(0, 0, 0) -- +Z, -Z

local function builder(folder: Instance, origin: Vector3, theme, stonework, rng: Random)
	local b = {}
	local look = stonework.theme
	function b.p(x: number, y: number, z: number): Vector3
		return Vector3.new(origin.X + x, H + y, origin.Z + z)
	end
	function b.at(x: number, y: number, z: number, face: CFrame?): CFrame
		return CF(b.p(x, y, z)) * (face or CFrame.identity)
	end
	function b.part(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, collide: boolean?): Part
		return Kit.part(folder, { size = size, cf = cf, color = color, mat = mat, collide = collide })
	end
	function b.trim(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
		return stonework.part(size, cf, color, mat)
	end
	function b.ball(size: Vector3, position: Vector3, color: Color3, mat: Enum.Material?): Part
		return stonework.part(size, CF(position), color, mat, Enum.PartType.Ball)
	end

	-- A walkable slab with its top at y = 0, laid with flagstones.
	function b.floor(x0: number, x1: number, z0: number, z1: number): Part
		local slab = b.part(V(x1 - x0, 2, z1 - z0), b.at((x0 + x1) / 2, -1, (z0 + z1) / 2), theme.floor:Lerp(Color3.new(0, 0, 0), 0.3), MAT.Cobblestone)
		for _, z in { z0 + 0.6, z1 - 0.6 } do
			b.trim(V(x1 - x0, 0.3, 1.2), b.at((x0 + x1) / 2, 0.02, z), look.light, MAT.Slate)
		end
		local across = math.max(1, math.floor((z1 - z0 - 2.4) / 7.6 + 0.5))
		local along = math.max(1, math.floor((x1 - x0) / 7.6 + 0.5))
		local w, d = (x1 - x0) / along, (z1 - z0 - 2.4) / across
		for i = 0, along - 1 do
			for k = 0, across - 1 do
				-- each stone a little smaller or larger than its neighbour, and a hair higher or lower
				local gap = rng:NextNumber(0.3, 0.6)
				b.trim(V(w - gap, 0.12, d - gap), b.at(x0 + (i + 0.5) * w, 0.02 + rng:NextNumber(0, 0.03), z0 + 1.2 + (k + 0.5) * d), stonework.shade(theme.floor, 0.13), theme.floorMat)
			end
		end
		return slab
	end

	-- A wall from one point to another: a low parapet you can see, and an unseen one above it
	-- so nobody is knocked over the edge. The tall walls behind are only for the eyes.
	function b.wall(x0: number, z0: number, x1: number, z1: number, height: number)
		local from, to = b.p(x0, 0, z0), b.p(x1, 0, z1)
		local length = (to - from).Magnitude
		local cf = CFrame.lookAt((from + to) / 2, to)
		b.part(V(2, height, length), cf * CF(0, height / 2, 0), look.stone, MAT.Cobblestone)
		b.trim(V(2.6, 0.6, length), cf * CF(0, height + 0.3, 0), look.light, MAT.Slate)
		local stop = b.part(V(1, 30, length), cf * CF(0, 15, 0), look.stone)
		stop.Name = "Stop"
		stop.Transparency = 1
		stop.CanQuery = false
		stop.CastShadow = false
	end

	return b
end

---------------------------------------------------------------- the hall itself
local BEAM = 20 -- height of the roof beams

-- Tall walls, timber frame, banners, lanterns, braziers, water and stores: what all three share.
local function hall(b, s, theme, rng: Random)
	local look = s.theme
	-- the long walls, set just behind the parapets
	for _, side in { -1, 1 } do
		local face = if side < 0 then SOUTH else NORTH
		s.wall(b.at(30, 0, side * 30.2, face), 84, BEAM + 1)
		s.wall(b.at(132, 0, side * 30.2, face), 60, BEAM + 1)
		s.wall(b.at(208, 0, side * 40.2, face), 86, BEAM + 3)
		-- over the chasm the walls stand back and run down into the dark
		s.wall(b.at(87, -26, side * 21, face), 38, BEAM + 26)
		s.wall(b.at(160.6, 0, side * 20, WEST), 20, BEAM)
		s.wall(b.at(165.4, 0, side * 27, EAST), 26, BEAM + 3)
	end
	s.wall(b.at(-12, 0, 0, EAST), 62, BEAM)
	s.wall(b.at(249.6, 0, 0, WEST), 82, BEAM + 6)
	s.door(b.at(-11.6, 0, 0, EAST), 9, 9)

	-- arches over the way through
	for _, v in { { 0, 24, 11 }, { 68, 22, 11 }, { 106, 22, 11 }, { 162, 24, 12 } } do
		s.arch(b.at(v[1], 0, 0, WEST), v[2], v[3], 3.2, true)
		s.emblem(b.at(v[1] - 2.2, v[3] + v[2] / 2, 0, WEST), 3)
	end

	-- posts and roof beams, open to the sky, with lanterns and hanging green
	local beams = { { 16, 30 }, { 40, 30 }, { 62, 30 }, { 118, 30 }, { 142, 30 }, { 178, 40 }, { 204, 40 }, { 230, 40 } }
	for i, v in beams do
		local x, half = v[1], v[2]
		for _, side in { -1, 1 } do
			s.post(b.at(x, 0, side * (half - 0.6)), BEAM)
			s.beam(b.p(x, BEAM - 5, side * (half - 0.8)), b.p(x, BEAM - 0.3, side * (half - 6)), 0.8)
		end
		s.beam(b.p(x, BEAM, -half), b.p(x, BEAM, half), 1.4)
		local side = if i % 2 == 0 then 1 else -1
		s.hanging(b.p(x, BEAM - 0.6, side * (half - 12)), 4, true)
		s.hanging(b.p(x, BEAM - 0.6, -side * (half - 9)), 3, false)
		s.vines(b.p(x, BEAM - 0.6, rng:NextNumber(-half + 6, half - 6)), 3.5, 3, 6)
		s.vines(b.p(x, BEAM + 0.6, -side * (half - 1.5)), 3, 3, 9)
	end

	-- banners between the posts
	for _, v in { { 28, 30 }, { 52, 30 }, { 130, 30 }, { 153, 30 }, { 191, 40 }, { 217, 40 } } do
		for _, side in { -1, 1 } do
			local face = if side < 0 then SOUTH else NORTH
			s.banner(b.at(v[1], 18.6, side * (v[2] - 0.9), face), 4.4, 7.4)
			s.ivy(b.at(v[1] + 6, BEAM, side * (v[2] - 0.6), face), 7, 9, 12)
		end
	end
	for _, z in { -17, 17 } do
		s.banner(b.at(159.4, 15, z, WEST), 4, 8)
	end

	-- fire bowls
	for _, v in { { 9, 21.5 }, { 58, 21.5 }, { 112, 21.5 }, { 154, 21.5 }, { 174, 34 }, { 236, 34 } } do
		for _, side in { -1, 1 } do
			s.brazier(b.at(v[1], 0, side * v[2]))
		end
	end

	-- a trough of water behind a wooden fence, fed from the wall: one side, then the other
	for _, v in { { 36, -1, 36 }, { 133, 1, 30 } } do
		local x, side, length = v[1], v[2], v[3]
		s.trough(b.at(x, 0, side * 26), length, 4.6)
		s.fence(b.p(x - length / 2, 0, side * 22.9), b.p(x + length / 2, 0, side * 22.9), true)
		s.waterfall(b.at(x - length / 2 + 5, 8, side * 29.4, if side < 0 then SOUTH else NORTH), 4, 7)
	end

	-- stores stacked against the other side
	for _, v in { { 24, 26 }, { 48, 26 }, { 124, -26 }, { 148, -26 }, { 182, 36 }, { 226, -36 } } do
		local x, z = v[1], v[2]
		Scenery.barrel(s.folder, b.p(x, 0, z), rng)
		Scenery.barrel(s.folder, b.p(x + 2.8, 0, z + 0.6), rng)
		Scenery.crate(s.folder, b.p(x - 3, 0, z + 0.2), rng)
		Scenery.crate(s.folder, b.p(x - 2.6, 2.3, z + 0.4), rng)
	end

	-- crystals growing in the corners
	for _, v in { { -6, 24 }, { 65, 25 }, { 110, 25 }, { 170, 35 }, { 240, 35 } } do
		for _, side in { -1, 1 } do
			s.crystals(b.at(v[1], 0, side * v[2]), rng:NextNumber(0.8, 1.2), side == 1 and (v[1] == 240 or v[1] == -6))
		end
	end

	-- falling water on either side of the chasm
	for _, side in { -1, 1 } do
		s.waterfall(b.at(87 + side * 6, 15, side * 20.2, if side < 0 then SOUTH else NORTH), 7, 40)
		s.vines(b.p(87, BEAM, side * 19), 14, 10, 12)
	end

	-- the far end: a flight of steps under a floor medallion's gaze
	for i = 1, 4 do
		b.part(V(2.2, i, 30 - i * 3), b.at(239.6 + i * 2, i / 2, 0), s.shade(look.stone, 0.06), MAT.Slate)
		b.trim(V(0.5, 0.25, 30 - i * 3), b.at(238.7 + i * 2, i + 0.05, 0), look.light, MAT.Slate)
	end
	for i, d in { 26, 22, 12 } do
		b.trim(V(0.1, d, d), b.at(204, 0.1 + i * 0.02, 0) * A(0, 0, math.pi / 2), if i == 2 then theme.floor else look.gold, if i == 2 then theme.floorMat else MAT.SmoothPlastic).Shape = Enum.PartType.Cylinder
	end
	for i = 0, 7 do
		local angle = i / 8 * math.pi * 2
		b.trim(V(1.2, 0.14, 1.2), b.at(204 + math.cos(angle) * 8.6, 0.18, math.sin(angle) * 8.6) * A(0, -angle + math.pi / 4, 0), look.glow, MAT.Neon)
	end
	for _, z in { -24, 24 } do
		s.waterfall(b.at(248.6, 20, z, WEST), 7, 20)
		s.banner(b.at(248.4, 21, z * 0.55, WEST), 5.4, 11)
	end
	for _, side in { -1, 1 } do
		local face = if side < 0 then SOUTH else NORTH
		s.balcony(b.at(204, 0, side * 39.6, face), 22, 11)
		s.ladder(b.at(194, 0, side * 36, face), 11.5)
	end
end

---------------------------------------------------------------- what is each dungeon's own
local dress = {}

-- The bell over the door the Bellkeeper guards, and the gallery in the first hall.
function dress.crypt(b, s, theme, rng: Random)
	local look = s.theme
	s.door(b.at(248, 4, 0, WEST), 10, 9)
	local bronze = C(176, 124, 60)
	local hang = b.p(245, 25, 0)
	b.trim(V(0.4, 3, 0.4), CF(hang + V(0, 2, 0)), look.wood, MAT.Metal)
	b.trim(V(3.4, 4, 4), CF(hang - V(0, 1.6, 0)) * A(0, 0, math.pi / 2), bronze, MAT.Metal).Shape = Enum.PartType.Cylinder
	b.ball(V(4, 4, 4), hang, bronze, MAT.Metal)
	b.trim(V(0.7, 5, 5), CF(hang - V(0, 3.4, 0)) * A(0, 0, math.pi / 2), look.gold, MAT.Metal).Shape = Enum.PartType.Cylinder
	s.balcony(b.at(36, 0, 29.8, NORTH), 24, 6)
	s.ladder(b.at(26, 0, 27, NORTH), 6.5)
	s.balcony(b.at(132, 0, -29.8, SOUTH), 24, 6)
	s.ladder(b.at(142, 0, -27, SOUTH), 6.5)
	for _, v in { { 64, -28 }, { 116, 28 }, { 200, -38 }, { 210, 38 } } do
		s.runestone(b.at(v[1], 0, v[2], if v[2] < 0 then SOUTH else NORTH), 8, C(86, 178, 255), false)
	end

	-- bells that hang on nothing, turning slowly
	for i, v in { { 46, 17, -19 }, { 58, 19, 20 }, { 87, 13, -13 }, { 87, 15, 13 }, { 132, 17, -19 }, { 146, 19, 20 }, { 184, 15, -30 }, { 184, 16, 30 }, { 224, 18, -31 }, { 224, 17, 31 } } do
		local at = b.p(v[1], v[2], v[3])
		local lip = b.trim(V(0.6, 3.8, 3.8), CF(at - V(0, 1.7, 0)) * A(0, 0, math.pi / 2), look.gold, MAT.Metal)
		lip.Shape = Enum.PartType.Cylinder
		local body = b.trim(V(2.4, 3, 3), CF(at - V(0, 0.5, 0)) * A(0, 0, math.pi / 2), bronze, MAT.Metal)
		body.Shape = Enum.PartType.Cylinder
		local dome = b.ball(V(3, 3, 3), at + V(0, 0.7, 0), bronze, MAT.Metal)
		local knob = b.ball(V(0.9, 0.9, 0.9), at + V(0, 2.5, 0), look.gold, MAT.Metal)
		local tongue = b.ball(V(1, 1, 1), at - V(0, 2.3, 0), look.glow, MAT.Neon)
		tongue.CastShadow = false
		Charm.float({ lip, body, dome, knob, tongue }, at, 0.8, 1 + (i % 3) * 0.2, i * 1.3, if i % 2 == 0 then 0.25 else -0.25)
	end

	-- blue soul fire along the floor's edges
	for _, v in { { 2, -24 }, { 2, 24 }, { 64, -24 }, { 64, 24 }, { 110, -24 }, { 110, 24 }, { 154, -24 }, { 154, 24 }, { 172, -34 }, { 172, 34 }, { 244, -34 }, { 244, 34 } } do
		Charm.motes(s.folder, b.p(v[1], 0.6, v[2]), V(2.5, 1, 2.5), C(96, 184, 255), 7, 3.5, 1.8, 1.5, FIRE)
	end
	Charm.motes(s.folder, b.p(206, 1, 0), V(70, 1, 66), C(150, 200, 255), 14, 2, 5, 0.45)

	-- the moon window above the last door: gold tracery over night glass
	local function disc(size: number, x: number, y: number, z: number, color: Color3, mat: Enum.Material)
		local part = b.trim(V(0.25, size, size), b.at(x, y, z), color, mat)
		part.Shape = Enum.PartType.Cylinder
		part.CastShadow = false
		return part
	end
	disc(17, 248.9, 21, 0, look.gold, MAT.Metal)
	disc(15.8, 248.7, 21, 0, C(46, 62, 150), MAT.Neon).Transparency = 0.25
	disc(7, 248.45, 21.6, -0.6, C(232, 244, 255), MAT.Neon)
	disc(6, 248.2, 22.4, 0.7, C(46, 62, 150), MAT.Neon)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		b.trim(V(0.3, 0.3, 4.2), b.at(248.3, 21 + math.sin(a) * 5.8, math.cos(a) * 5.8) * A(-a, 0, 0), look.gold, MAT.Metal)
		disc(0.9, 248.2, 21 + math.sin(a + 0.26) * 6.6, math.cos(a + 0.26) * 6.6, if i % 2 == 0 then look.glow else C(180, 150, 255), MAT.Neon)
	end

	-- a ring of runes turning round the Bellkeeper's ground
	local heart = b.p(204, 0.3, 0)
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local rune = b.trim(V(if i % 2 == 0 then 2.4 else 1, 0.14, 0.7), CF(heart + V(math.cos(a) * 14, 0, math.sin(a) * 14)) * A(0, -a, 0), look.glow, MAT.Neon)
		rune.CanCollide = false
		Charm.float({ rune }, heart, 0.04, 2, i, 0.22)
	end
end

-- Shelves of record jars, lily pads, the moon and the great lantern.
function dress.archive(b, s, theme, rng: Random)
	local look = s.theme
	local function shelves(x: number, z: number)
		for level = 0, 2 do
			b.trim(V(12, 0.5, 2.6), b.at(x, 2 + level * 3.4, z), look.wood, MAT.Wood)
			for i = -2, 2 do
				local jar = b.p(x + i * 2.3 + rng:NextNumber(-0.2, 0.2), 3.3 + level * 3.4, z)
				b.ball(V(1.7, 1.7, 1.7), jar, C(220, 214, 196), MAT.Limestone)
				b.trim(V(0.9, 0.7, 0.9), CF(jar + V(0, 1, 0)), look.gold, MAT.Metal)
			end
		end
		for _, dx in { -6, 6 } do
			b.trim(V(0.9, 12, 2.8), b.at(x + dx, 6, z), look.wood, MAT.Wood)
		end
	end
	shelves(36, 28.4)
	shelves(52, 28.4)
	shelves(124, -28.4)
	shelves(142, -28.4)
	for _ = 1, 60 do
		local x = rng:NextNumber(72, 102)
		local z = rng:NextNumber(10, 19) * (if rng:NextNumber() < 0.5 then -1 else 1)
		local d = rng:NextNumber(2, 4)
		b.trim(V(0.16, d, d), b.at(x, -6.9, z) * A(0, 0, math.pi / 2), look.moss, MAT.Grass).Shape = Enum.PartType.Cylinder
		if rng:NextNumber() < 0.25 then
			b.ball(V(1.1, 1.1, 1.1), b.p(x, -6.4, z), C(250, 240, 236), MAT.SmoothPlastic)
		end
	end
	-- the great lantern on its lotus dais
	b.part(V(8, 2, 16), b.at(246, 5, 0), look.stone, MAT.Cobblestone)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		b.trim(V(2.4, 0.5, 4.4), b.at(246, 6.6, 0) * A(0, a, 0) * CF(0, 0.6, -4) * A(0.6, 0, 0), C(200, 226, 214), MAT.SmoothPlastic)
	end
	local core = b.ball(V(6, 6, 6), b.p(246, 11, 0), look.glow, MAT.Neon)
	Kit.light(core, look.glow, 48, 2.6)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		b.trim(V(0.35, 9, 0.35), b.at(246 + math.cos(a) * 3.8, 11.4, math.sin(a) * 3.8), look.gold, MAT.Metal)
	end
	b.trim(V(9, 1, 9), b.at(246, 16.4, 0), look.gold, MAT.Metal)
	-- a moon over the hall
	b.ball(V(26, 26, 26), b.p(330, 90, 0), C(214, 244, 255), MAT.Neon)

	-- record books that have slipped their shelves and float about, pages lit
	local covers = { C(150, 62, 70), C(62, 108, 140), C(196, 150, 70), C(84, 120, 84) }
	local spots = { { 20, 14, -22 }, { 34, 11, 23 }, { 50, 16, -18 }, { 66, 12, 20 }, { 78, 9, -12 }, { 84, 13, 10 }, { 92, 8, 14 }, { 98, 15, -14 }, { 118, 13, 22 }, { 134, 16, -22 }, { 150, 11, 20 }, { 172, 9, -28 }, { 178, 15, 30 }, { 196, 19, -30 }, { 212, 18, 30 }, { 228, 12, -30 }, { 236, 16, 26 } }
	for i, v in spots do
		local at = b.p(v[1], v[2], v[3])
		local tilt = CF(at) * A(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3))
		local parts = {}
		for _, half in { -1, 1 } do
			local leaf = tilt * CF(half * 0.82, 0, 0) * A(0, 0, half * 0.32)
			table.insert(parts, b.trim(V(1.7, 0.22, 2.2), leaf * CF(0, -0.14, 0), covers[i % 4 + 1], MAT.Fabric))
			table.insert(parts, b.trim(V(1.55, 0.16, 2), leaf * CF(0, 0.04, 0), C(250, 246, 226), MAT.SmoothPlastic))
		end
		table.insert(parts, b.trim(V(0.2, 0.06, 1.4), tilt * CF(0, 0.3, 0), look.glow, MAT.Neon))
		Charm.float(parts, at, 0.9, 0.8 + (i % 4) * 0.15, i * 0.9, if i % 2 == 0 then 0.35 else -0.35)
	end

	-- great paper lanterns drifting under the beams
	for i, v in { { 28, 15, -12 }, { 56, 17, 12 }, { 124, 16, -13 }, { 150, 15, 13 }, { 184, 17, -22 }, { 184, 17, 22 }, { 226, 18, -22 }, { 226, 18, 22 } } do
		local lamp = Instance.new("Folder")
		lamp.Name = "PaperLantern"
		lamp.Parent = s.folder
		local at = b.p(v[1], v[2], v[3])
		local glass = Scenery.paperLantern(lamp, CF(at), 2.6)
		glass.Color = if i % 2 == 0 then C(120, 214, 220) else C(238, 158, 90)
		if i % 2 == 1 then
			Kit.light(glass, glass.Color, 24, 0.7)
		end
		Charm.float(lamp:GetChildren(), at, 0.7, 0.7, i * 1.7, 0.12)
	end

	-- bubbles rising as though the hall were still under water
	for _, v in { { 20, -18 }, { 44, 16 }, { 80, -14 }, { 96, 14 }, { 130, 18 }, { 150, -18 }, { 186, -28 }, { 196, 28 }, { 230, -28 }, { 236, 28 } } do
		Charm.motes(s.folder, b.p(v[1], 0.5, v[2]), V(9, 0.6, 9), C(170, 240, 240), 3, 3, 6, 0.55)
	end
end

-- Great roots bursting through the walls, veined violet, and the stag's door.
function dress.rootvault(b, s, theme, rng: Random)
	local look = s.theme
	s.door(b.at(248, 4, 0, WEST), 10, 9)
	s.gable(b.at(247.6, 18, 0, WEST), 18, 6, 1.6)
	local function root(points: { Vector3 }, thick: number)
		for i = 1, #points - 1 do
			local from, to = points[i], points[i + 1]
			local d = thick * (1 - (i - 1) / #points * 0.6)
			local limb = b.trim(V((to - from).Magnitude + d * 0.6, d, d), CFrame.lookAt((from + to) / 2, to) * A(0, math.pi / 2, 0), look.wood:Lerp(Color3.new(0, 0, 0), 0.18), MAT.Wood)
			limb.Shape = Enum.PartType.Cylinder
			limb.CastShadow = i < 3
			if i == 2 then
				-- a violet vein running through the bark
				b.trim(V(d * 0.16, d * 0.16, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to) * CF(0, -d * 0.48, 0), look.glow, MAT.Neon)
			end
		end
	end
	for _, v in { { 8, 30 }, { 46, 30 }, { 112, 30 }, { 148, 30 }, { 186, 40 }, { 224, 40 } } do
		local x, edge = v[1], v[2]
		for _, side in { -1, 1 } do
			root({ b.p(x, BEAM + 6, side * (edge + 1)), b.p(x + rng:NextNumber(-4, 4), 12, side * (edge - 1)), b.p(x + rng:NextNumber(-7, 7), 3, side * (edge - 2)), b.p(x + rng:NextNumber(-9, 9), -1, side * (edge - 5)) }, rng:NextNumber(2.4, 3.8))
		end
	end
	for _ = 1, 40 do
		local x = rng:NextNumber(72, 102)
		local z = rng:NextNumber(9, 18) * (if rng:NextNumber() < 0.5 then -1 else 1)
		local h = rng:NextNumber(1, 2.6)
		b.trim(V(0.4, h, 0.4), b.at(x, h / 2 - 9, z), C(206, 228, 232), MAT.SmoothPlastic)
		b.ball(V(h, h, h), b.p(x, h - 8.8, z), look.crystal, MAT.Neon).CastShadow = false
	end

	-- mushrooms as tall as a house, lit from under their caps
	local caps = { C(150, 90, 210), C(70, 170, 190), C(214, 96, 140) }
	local function mushroom(at: Vector3, tall: number, cap: Color3, lit: boolean)
		local stem = b.trim(V(tall, tall * 0.2, tall * 0.2), CF(at + V(0, tall / 2, 0)) * A(0, 0, math.pi / 2), C(226, 222, 206), MAT.SmoothPlastic)
		stem.Shape = Enum.PartType.Cylinder
		local dome = b.part(V(tall * 0.95, tall * 0.42, tall * 0.95), CF(at + V(0, tall + tall * 0.06, 0)), cap, MAT.SmoothPlastic, false)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = dome
		local gills = b.trim(V(0.25, tall * 0.72, tall * 0.72), CF(at + V(0, tall - 0.1, 0)) * A(0, 0, math.pi / 2), cap:Lerp(Color3.new(1, 1, 1), 0.45), MAT.Neon)
		gills.Shape = Enum.PartType.Cylinder
		gills.CastShadow = false
		for i = 1, 6 do
			local a = i * 1.1
			local r = tall * (0.16 + (i % 3) * 0.09)
			b.ball(V(1, 1, 1) * tall * 0.07, at + V(math.cos(a) * r, tall + tall * 0.25 - r * r / tall * 0.5, math.sin(a) * r), C(250, 246, 214), MAT.Neon).CastShadow = false
		end
		if lit then
			Kit.light(gills, cap:Lerp(Color3.new(1, 1, 1), 0.3), 22, 1.1)
		end
	end
	for i, v in { { -4, -23, 7 }, { 12, 23, 5 }, { 62, -23, 9 }, { 110, 23, 8 }, { 156, -23, 6 }, { 172, 33, 11 }, { 176, -33, 7 }, { 206, 34, 6 }, { 244, -32, 9 } } do
		mushroom(b.p(v[1], 0, v[2]), v[3], caps[i % 3 + 1], i % 2 == 0)
	end

	-- two spirit trees in blossom at the far end, shedding petals
	for _, side in { -1, 1 } do
		local foot = b.p(232, 0, side * 31)
		root({ foot, foot + V(-1, 7, -side * 1), foot + V(1, 13, -side * 3), foot + V(-2, 18, -side * 7) }, 3.4)
		local crown = foot + V(-2, 19, -side * 7)
		for i = 1, 16 do
			local a = i * 2.4
			local at = crown + V(math.cos(a) * (i % 5) * 1.5, math.sin(i * 1.7) * 2.2, math.sin(a) * (i % 4) * 1.7)
			local puff = b.ball(V(1, 1, 1) * (3 + (i % 3)), at, if i % 3 == 0 then C(255, 206, 232) elseif i % 3 == 1 then C(240, 160, 214) else C(196, 140, 240), MAT.SmoothPlastic)
			puff.CastShadow = false
		end
		local petals = Charm.motes(s.folder, crown, V(12, 3, 12), C(255, 190, 224), 9, -2.5, 7, 0.4)
		Kit.light(petals, C(236, 150, 230), 26, 1)
	end

	-- fireflies
	for _, v in { { 24, 0 }, { 56, 8 }, { 88, -6 }, { 132, -8 }, { 190, 0 }, { 220, -10 } } do
		Charm.motes(s.folder, b.p(v[1], 4, v[2]), V(26, 7, 40), C(214, 255, 140), 5, 0.6, 5, 0.32)
	end
end

---------------------------------------------------------------- the dungeon
local function build(kind: string)
	return function(folder: Instance, origin: Vector3, rng: Random, arena)
		local theme = THEMES[kind]
		local stonework = Stonework.new(folder, Stonework.Themes[kind], rng)
		local look = stonework.theme
		local b = builder(folder, origin, theme, stonework, rng)

		-- entry hall, second hall, last corridor and the boss chamber
		b.floor(-12, 70, -28, 28)
		b.floor(104, 160, -28, 28)
		b.floor(160, 166, -10, 10)
		b.floor(166, 250, -38, 38)
		b.wall(-10, -28, -10, 28, 1.5)
		for _, s in { -1, 1 } do
			b.wall(-10, s * 29, 70, s * 29, 1.6)
			b.wall(104, s * 29, 160, s * 29, 1.6)
			b.wall(70, s * 7, 70, s * 29, 3)
			b.wall(104, s * 7, 104, s * 29, 3)
			b.wall(160, s * 10, 160, s * 29, 3)
			b.wall(166, s * 10, 166, s * 39, 3)
			b.wall(166, s * 39, 249, s * 39, 1.6)
			b.wall(160, s * 10, 166, s * 10, 9)
		end
		b.wall(249.2, -39, 249.2, 39, 1.5)

		-- the broken way: piers you can see, and the stones the spirit raises between them
		for _, x in { 78, 87, 96 } do
			b.trim(V(2.6, 26, 2.6), CFrame.new(b.p(x, -20, -7)), look.stone, MAT.Cobblestone)
			b.trim(V(2.6, 26, 2.6), CFrame.new(b.p(x, -20, 7)), look.stone, MAT.Cobblestone)
		end
		local stones = {}
		for i = 0, 6 do
			local x = 72.4 + i * 4.9
			table.insert(stones, b.part(V(5.2, 1.4, 12), CFrame.new(b.p(x, -0.7, (i % 2) * 0.6 - 0.3)), look.light, theme.floorMat))
			for _, s in { -1, 1 } do
				table.insert(stones, b.trim(V(4.6, 0.25, 0.3), CFrame.new(b.p(x, 0.1, s * 5.6)), look.glow, MAT.Neon))
			end
		end
		for _, s in { -1, 1 } do
			-- unseen rails, so the stones are safe to cross
			local rail = b.part(V(36, 24, 1), CFrame.new(b.p(87, 12, s * 7)), look.stone)
			rail.Transparency = 1
			rail.CanQuery = false
			rail.CastShadow = false
		end
		-- ...and an unseen stop across the gap until they have risen.
		local stop = b.part(V(1, 24, 14), CFrame.new(b.p(70.8, 12, 0)), look.stone)
		stop.Transparency = 1
		stop.CanQuery = false
		arena.Crossing = arena.segments(stones)
		arena.Crossing.hide()
		local raise = arena.Crossing.reveal
		arena.Crossing.reveal = function(stagger: number?)
			raise(stagger)
			task.delay(#stones * (stagger or 0.12) + 0.6, function()
				stop.CanCollide = false
			end)
		end

		local ring = b.trim(V(0.15, 9, 9), CFrame.new(b.p(Layout.Crypt.Socket.X, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2), look.glow, MAT.Neon)
		ring.Shape = Enum.PartType.Cylinder
		ring.Transparency = 0.45
		arena.SocketRing = ring

		-- the last door: bars across the corridor
		local bars = {}
		for i = -4, 4 do
			table.insert(bars, b.part(V(0.8, 13, 0.8), CFrame.new(b.p(160, 6.5, i * 2.2)), look.gold, MAT.Metal))
		end
		for _, y in { 3, 10 } do
			table.insert(bars, b.part(V(1, 0.9, 20), CFrame.new(b.p(160, y, 0)), look.gold, MAT.Metal))
		end
		local shut = b.part(V(1, 26, 20), CFrame.new(b.p(160, 13, 0)), look.stone)
		shut.Transparency = 1
		shut.CanQuery = false
		table.insert(bars, shut)
		arena.BossDoor = arena.segments(bars)

		-- the chest, out of sight until the boss falls
		local base = CFrame.new(b.p(Layout.Crypt.Chest.X, 0, 0)) * CFrame.Angles(0, math.pi / 2, 0)
		local chest = {}
		local function piece(size: Vector3, offset: Vector3, color: Color3, mat: Enum.Material): Part
			local part = b.part(size, base * CFrame.new(offset), color, mat)
			table.insert(chest, part)
			return part
		end
		local body = piece(V(6, 3.2, 4), V(0, 1.6, 0), theme.chest, MAT.WoodPlanks)
		local lid = piece(V(6, 3.6, 3.6), V(0, 3.4, 0), theme.chest, MAT.WoodPlanks)
		lid.Shape = Enum.PartType.Cylinder
		for _, x in { -2.6, 2.6 } do
			piece(V(0.6, 3.4, 4.2), V(x, 1.6, 0), theme.band, MAT.Metal)
			piece(V(0.6, 3.9, 3.9), V(x, 3.4, 0), theme.band, MAT.Metal).Shape = Enum.PartType.Cylinder
		end
		piece(V(6.2, 0.5, 4.2), V(0, 3.1, 0), theme.band, MAT.Metal)
		piece(V(1.5, 1.8, 0.3), V(0, 2.7, -2.1), theme.band, MAT.Metal)
		piece(V(0.6, 0.8, 0.2), V(0, 2.6, -2.3), look.glow, MAT.Neon)
		arena.ChestPart = body
		arena.Chest = arena.segments(chest)
		arena.Chest.hide()

		hall(b, stonework, theme, rng)
		dress[kind](b, stonework, theme, rng)

		-- what glimmers far below
		for _, v in { { 87, 44 }, { 30, 140 }, { 205, 120 } } do
			local sheet = b.trim(V(v[2], 0.4, 130), CFrame.new(b.p(v[1], if kind == "archive" then -7.4 else -34, 0)), theme.below, MAT.Glass)
			sheet.Transparency = 0.35
			sheet.CastShadow = false
		end
	end
end

Dungeons.Builders = { crypt = build("crypt"), archive = build("archive"), rootvault = build("rootvault") }
Dungeons.Extent = { -30, 270, -70, 70 }

return Dungeons
