-- The insides of the three dungeons. Each is a private copy with the same floor plan running +X
-- (see Layout.Crypt): entry hall, a broken way the spirit raises, second hall, boss chamber.
-- Everything is built in the air over a long drop, so a fall returns you to the last door.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Kit)

local Dungeons = {}

local H = Layout.H
local C = Color3.fromRGB
local V = Vector3.new
local MAT = Enum.Material

-- Each dungeon's materials and colours.
local THEMES = {
	crypt = {
		floor = C(128, 118, 140), floorMat = MAT.Cobblestone, trim = C(168, 156, 178), wall = C(94, 84, 112), wallMat = MAT.Cobblestone,
		wood = C(92, 62, 48), lamp = C(255, 184, 100), glow = C(176, 112, 255), cloth = C(96, 60, 132), metal = C(212, 168, 86),
		below = C(120, 80, 190), chest = C(84, 78, 100), band = C(196, 156, 92), leaf = C(178, 170, 80),
	},
	archive = {
		floor = C(122, 84, 54), floorMat = MAT.WoodPlanks, trim = C(176, 138, 92), wall = C(68, 98, 108), wallMat = MAT.Cobblestone,
		wood = C(86, 58, 40), lamp = C(255, 190, 96), glow = C(80, 232, 220), cloth = C(58, 128, 122), metal = C(212, 172, 92),
		below = C(36, 150, 156), chest = C(70, 138, 132), band = C(212, 172, 92), leaf = C(88, 148, 90),
	},
	rootvault = {
		floor = C(126, 120, 108), floorMat = MAT.Slate, trim = C(168, 160, 136), wall = C(112, 108, 96), wallMat = MAT.Cobblestone,
		wood = C(104, 76, 52), lamp = C(255, 188, 96), glow = C(130, 244, 140), cloth = C(86, 128, 60), metal = C(198, 160, 82),
		below = C(70, 196, 220), chest = C(116, 80, 52), band = C(198, 160, 82), leaf = C(96, 140, 66),
	},
}

local function builder(folder: Instance, origin: Vector3, theme, rng: Random)
	local b = {}
	function b.p(x: number, y: number, z: number): Vector3
		return Vector3.new(origin.X + x, H + y, origin.Z + z)
	end
	function b.part(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, collide: boolean?): Part
		return Kit.part(folder, { size = size, cf = cf, color = color, mat = mat, collide = collide })
	end
	function b.trim(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
		local part = b.part(size, cf, color, mat, false)
		part.CanQuery = false
		return part
	end
	function b.ball(size: Vector3, position: Vector3, color: Color3, mat: Enum.Material?): Part
		local part = b.trim(size, CFrame.new(position), color, mat)
		part.Shape = Enum.PartType.Ball
		return part
	end

	-- A walkable slab with its top at y = 0, from x0 to x1.
	function b.floor(x0: number, x1: number, z0: number, z1: number): Part
		local slab = b.part(V(x1 - x0, 2, z1 - z0), CFrame.new(b.p((x0 + x1) / 2, -1, (z0 + z1) / 2)), theme.floor, theme.floorMat)
		-- a kerb round the edge and a paved strip down the middle
		for _, z in { z0 + 0.6, z1 - 0.6 } do
			b.trim(V(x1 - x0, 0.3, 1.2), CFrame.new(b.p((x0 + x1) / 2, 0.02, z)), theme.trim, MAT.Slate)
		end
		for x = x0 + 4, x1 - 4, 8 do
			b.trim(V(5, 0.1, 7), CFrame.new(b.p(x, 0.04, 0)) * CFrame.Angles(0, rng:NextNumber(-0.06, 0.06), 0), theme.floor:Lerp(theme.trim, 0.5), theme.floorMat)
		end
		return slab
	end

	-- A wall from one point to another: a low parapet you can see, and an unseen one above it
	-- so nobody is knocked over the edge.
	function b.wall(x0: number, z0: number, x1: number, z1: number, height: number)
		local from, to = b.p(x0, 0, z0), b.p(x1, 0, z1)
		local length = (to - from).Magnitude
		local cf = CFrame.lookAt((from + to) / 2, to)
		b.part(V(2, height, length), cf * CFrame.new(0, height / 2, 0), theme.wall, theme.wallMat)
		b.trim(V(2.6, 0.6, length), cf * CFrame.new(0, height + 0.3, 0), theme.trim, MAT.Slate)
		local stop = b.part(V(1, 30, length), cf * CFrame.new(0, 15, 0), theme.wall)
		stop.Name = "Stop"
		stop.Transparency = 1
		stop.CanQuery = false
		stop.CastShadow = false
	end

	function b.lantern(x: number, z: number, y: number?)
		local base = b.p(x, y or 0, z)
		b.part(V(1.4, 3.4, 1.4), CFrame.new(base + V(0, 1.7, 0)), theme.wall, theme.wallMat)
		local glass = b.trim(V(1.2, 1.6, 1.2), CFrame.new(base + V(0, 4.3, 0)), theme.lamp, MAT.Neon)
		for _, dx in { -0.7, 0.7 } do
			for _, dz in { -0.7, 0.7 } do
				b.trim(V(0.18, 1.8, 0.18), CFrame.new(base + V(dx, 4.3, dz)), theme.wood, MAT.Metal)
			end
		end
		b.trim(V(1.9, 0.35, 1.9), CFrame.new(base + V(0, 5.3, 0)), theme.wood, MAT.Metal)
		Kit.light(glass, theme.lamp, 22, 1.4)
	end

	function b.column(x: number, z: number, height: number)
		b.part(V(4.4, height, 4.4), CFrame.new(b.p(x, height / 2, z)), theme.wall, theme.wallMat)
		b.trim(V(5.4, 1.2, 5.4), CFrame.new(b.p(x, 0.6, z)), theme.trim, MAT.Slate)
		b.trim(V(5.4, 1.2, 5.4), CFrame.new(b.p(x, height, z)), theme.trim, MAT.Slate)
	end

	-- A round arch spanning the way at x, high enough to walk and jump under.
	function b.arch(x: number, half: number, rise: number)
		for _, s in { -1, 1 } do
			b.column(x, s * half, rise)
		end
		for i = 0, 10 do
			local a = math.pi * i / 10
			b.trim(V(3.6, 2.6, math.pi * half / 10 + 1), CFrame.new(b.p(x, rise + math.sin(a) * half * 0.45, math.cos(a) * half)) * CFrame.Angles(math.atan2(math.cos(a) * 0.45, math.sin(a)), 0, 0), theme.wall, theme.wallMat)
		end
	end

	function b.banner(x: number, y: number, z: number)
		local cf = CFrame.new(b.p(x, y, z))
		b.trim(V(3.6, 0.3, 0.4), cf * CFrame.new(0, 3.6, 0), theme.wood, MAT.Wood)
		b.trim(V(3, 6.4, 0.2), cf, theme.cloth, MAT.Fabric)
		b.trim(V(1.2, 1.2, 0.3), cf * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.pi / 4), theme.metal, MAT.Metal)
		for _, dx in { -0.9, 0.9 } do
			b.trim(V(1.1, 1.1, 0.2), cf * CFrame.new(dx, -3.2, 0) * CFrame.Angles(0, 0, math.pi / 4), theme.cloth, MAT.Fabric)
		end
	end

	return b
end

---------------------------------------------------------------- dressing
local dress = {}

-- Hanging bells on timber beams, violet light and ivy.
function dress.crypt(b, theme, rng: Random)
	local function bell(position: Vector3, s: number)
		b.trim(V(0.3, 2.4, 0.3) * s, CFrame.new(position + V(0, 2.6, 0) * s), theme.wood, MAT.Metal)
		b.trim(V(2.2, 2.4, 2.4) * s, CFrame.new(position + V(0, 0.2, 0) * s) * CFrame.Angles(0, 0, math.pi / 2), C(168, 118, 58), MAT.Metal).Shape = Enum.PartType.Cylinder
		b.ball(V(2.4, 2.4, 2.4) * s, position + V(0, 1.2, 0) * s, C(168, 118, 58), MAT.Metal)
		b.trim(V(0.45, 3.2, 3.2) * s, CFrame.new(position + V(0, -1, 0) * s) * CFrame.Angles(0, 0, math.pi / 2), theme.metal, MAT.Metal).Shape = Enum.PartType.Cylinder
		b.ball(V(0.8, 0.8, 0.8) * s, position + V(0, -1.7, 0) * s, theme.metal, MAT.Metal)
	end
	for _, x in { 26, 52, 122, 148 } do
		for _, s in { -1, 1 } do
			b.trim(V(1, 1, 10), CFrame.new(b.p(x, 14, s * 24)), theme.wood, MAT.Wood)
			b.column(x, s * 30, 15)
			bell(b.p(x, 10.4, s * 21), rng:NextNumber(0.9, 1.4))
		end
	end
	for _, x in { 12, 40, 66, 112, 140 } do
		b.banner(x, 5, -28.6)
		b.banner(x, 5, 28.6)
	end
	for _ = 1, 60 do
		local x, side = rng:NextNumber(0, 244), if rng:NextNumber() < 0.5 then -1 else 1
		local z = side * (if x > 164 then 36.6 elseif x > 70 and x < 106 then 9 else 26.8)
		b.trim(V(rng:NextNumber(0.8, 1.6), rng:NextNumber(1.5, 4), 0.2), CFrame.new(b.p(x, rng:NextNumber(1, 4), z)), theme.leaf, MAT.Grass)
	end
	-- and more round the chamber where the Bellkeeper waits
	for _, x in { 178, 204, 230 } do
		for _, s in { -1, 1 } do
			b.banner(x, 6, s * 37.6)
		end
	end
	for _, x in { 186, 222 } do
		for _, s in { -1, 1 } do
			b.column(x, s * 43, 20)
			b.trim(V(1.2, 1.2, 12), CFrame.new(b.p(x, 19, s * 37)), theme.wood, MAT.Wood)
			bell(b.p(x, 14.6, s * 32), 1.6)
		end
	end
	-- the shrine bell behind the boss
	for i = 1, 4 do
		b.part(V(3, i, 26 - i * 3), CFrame.new(b.p(240 + i * 2.6, i / 2, 0)), theme.floor, theme.floorMat)
	end
	bell(b.p(249, 13, 0), 3)
	local shard = b.trim(V(2, 5, 2), CFrame.new(b.p(249, 7, 0)) * CFrame.Angles(0, math.pi / 4, 0), theme.glow, MAT.Neon)
	Kit.light(shard, theme.glow, 40, 2.4)
	-- the floor medallion
	for i, d in { 26, 22, 12 } do
		b.trim(V(0.1, d, d), CFrame.new(b.p(204, 0.05 + i * 0.02, 0)) * CFrame.Angles(0, 0, math.pi / 2), if i == 2 then theme.floor else theme.metal, if i == 2 then theme.floorMat else MAT.Metal).Shape = Enum.PartType.Cylinder
	end
end

-- Shelves of record jars, gilded grates, lily pads and the great lantern.
function dress.archive(b, theme, rng: Random)
	local function shelves(x: number, z: number)
		for level = 0, 2 do
			b.trim(V(12, 0.5, 2.6), CFrame.new(b.p(x, 2 + level * 3.4, z)), theme.wood, MAT.Wood)
			for i = -2, 2 do
				local jar = b.p(x + i * 2.3 + rng:NextNumber(-0.2, 0.2), 3.3 + level * 3.4, z)
				b.ball(V(1.7, 1.7, 1.7), jar, C(220, 214, 196), MAT.Limestone)
				b.trim(V(0.9, 0.7, 0.9), CFrame.new(jar + V(0, 1, 0)), theme.metal, MAT.Metal)
			end
		end
		for _, dx in { -6, 6 } do
			b.trim(V(0.9, 12, 2.8), CFrame.new(b.p(x + dx, 6, z)), theme.wood, MAT.Wood)
		end
	end
	for _, x in { 24, 52, 122, 148 } do
		shelves(x, -30)
		shelves(x, 30)
	end
	for _, z in { -36, 36 } do
		for _, x in { 180, 226 } do
			for i = -4, 4 do
				b.trim(V(0.35, 11, 0.35), CFrame.new(b.p(x + i * 1.6, 5.5, z)), theme.metal, MAT.Metal)
			end
			for _, y in { 2, 9 } do
				b.trim(V(14, 0.4, 0.4), CFrame.new(b.p(x, y, z)), theme.metal, MAT.Metal)
			end
		end
	end
	for _, x in { 8, 38, 68, 108, 134, 160, 204 } do
		b.banner(x, 9, if x == 204 then -38 else -28.8)
		b.banner(x, 9, if x == 204 then 38 else 28.8)
	end
	for _ = 1, 90 do
		local x = rng:NextNumber(-20, 260)
		local z = rng:NextNumber(30, 62) * (if rng:NextNumber() < 0.5 then -1 else 1)
		local d = rng:NextNumber(2, 4)
		local pad = b.trim(V(0.16, d, d), CFrame.new(b.p(x, -6.9, z)) * CFrame.Angles(0, 0, math.pi / 2), theme.leaf, MAT.Grass)
		pad.Shape = Enum.PartType.Cylinder
		if rng:NextNumber() < 0.25 then
			b.ball(V(1.1, 1.1, 1.1), b.p(x, -6.4, z), C(250, 240, 236), MAT.SmoothPlastic)
		end
	end
	-- the great lantern on its lotus dais
	b.part(V(12, 2, 16), CFrame.new(b.p(247, 1, 0)), theme.wall, theme.wallMat)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		b.trim(V(2.4, 0.5, 4.4), CFrame.new(b.p(247, 2.6, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.6, -4) * CFrame.Angles(0.6, 0, 0), C(200, 226, 214), MAT.SmoothPlastic)
	end
	local core = b.ball(V(6, 6, 6), b.p(247, 7, 0), theme.glow, MAT.Neon)
	Kit.light(core, theme.glow, 48, 2.6)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		b.trim(V(0.35, 9, 0.35), CFrame.new(b.p(247 + math.cos(a) * 3.8, 7.4, math.sin(a) * 3.8)), theme.metal, MAT.Metal)
	end
	b.trim(V(9, 1, 9), CFrame.new(b.p(247, 12.4, 0)), theme.metal, MAT.Metal)
	-- a moon over the hall
	b.ball(V(26, 26, 26), b.p(330, 90, 0), C(214, 244, 255), MAT.Neon)
end

-- Great roots, moss, glowing blue mushrooms and the heart of the tree.
function dress.rootvault(b, theme, rng: Random)
	local function root(points: { Vector3 }, thick: number)
		for i = 1, #points - 1 do
			local from, to = points[i], points[i + 1]
			local d = thick * (1 - (i - 1) / #points * 0.6)
			local limb = b.trim(V(d, d, (to - from).Magnitude + d * 0.5), CFrame.lookAt((from + to) / 2, to), theme.wood, MAT.Wood)
			limb.CastShadow = i < 3
		end
	end
	for _, x in { 2, 30, 58, 116, 146, 176, 232 } do
		for _, s in { -1, 1 } do
			local edge = if x > 164 then 40 else 30
			root({ b.p(x, -14, s * (edge + 8)), b.p(x + rng:NextNumber(-3, 3), 5, s * (edge + 3)), b.p(x + rng:NextNumber(-6, 6), 15, s * (edge - 3)), b.p(x + rng:NextNumber(-9, 9), 21, s * (edge - 14)) }, rng:NextNumber(3.4, 5))
			for _ = 1, 3 do
				local at = b.p(x + rng:NextNumber(-5, 5), rng:NextNumber(15, 22), s * (edge - rng:NextNumber(3, 10)))
				b.ball(V(1, 1, 1) * rng:NextNumber(7, 11), at, theme.leaf, MAT.LeafyGrass).CastShadow = false
				b.trim(V(0.5, rng:NextNumber(3, 7), 0.5), CFrame.new(at - V(0, 6, 0)), theme.leaf, MAT.Grass)
			end
		end
	end
	for _ = 1, 110 do
		local x = rng:NextNumber(-4, 244)
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		local z = side * (if x > 164 then 36.8 elseif x > 70 and x < 106 then 9 else 26.8)
		b.trim(V(rng:NextNumber(1.5, 4), rng:NextNumber(0.6, 3), 0.4), CFrame.new(b.p(x, rng:NextNumber(0.3, 4), z)), theme.leaf, MAT.Grass)
	end
	for _ = 1, 40 do
		local x = rng:NextNumber(-2, 240)
		local z = rng:NextNumber(30, 44) * (if rng:NextNumber() < 0.5 then -1 else 1)
		local h = rng:NextNumber(1, 2.6)
		b.trim(V(0.4, h, 0.4), CFrame.new(b.p(x, h / 2 - 4, z)), C(206, 228, 232), MAT.SmoothPlastic)
		b.ball(V(h, h, h), b.p(x, h - 3.8, z), C(110, 224, 255), MAT.Neon).CastShadow = false
	end
	-- the heart of the vault: a ring of roots round a green light
	local centre = b.p(249, 9, 0)
	for i = 0, 11 do
		local a, n = i / 12 * math.pi * 2, (i + 1) / 12 * math.pi * 2
		root({ centre + V(0, math.sin(a) * 9, math.cos(a) * 9), centre + V(0, math.sin(n) * 9, math.cos(n) * 9) }, 3)
		root({ centre + V(1, math.sin(a) * 9, math.cos(a) * 9), b.p(244, 0.5, math.cos(a) * 15) }, 1.6)
	end
	for _, o in { V(0, 1.4, -1.5), V(0, 1.4, 1.5), V(0, -0.8, 0) } do
		local heart = b.ball(V(3.6, 3.6, 3.6), centre + o, theme.glow, MAT.Neon)
		Kit.light(heart, theme.glow, 34, 1.6)
	end
end

---------------------------------------------------------------- the dungeon
local function build(kind: string)
	return function(folder: Instance, origin: Vector3, rng: Random, arena)
		local theme = THEMES[kind]
		local b = builder(folder, origin, theme, rng)

		-- entry hall, second hall, last corridor and the boss chamber
		b.floor(-10, 70, -28, 28)
		b.floor(104, 160, -28, 28)
		b.floor(160, 166, -10, 10)
		b.floor(166, 244, -38, 38)
		b.wall(-10, -28, -10, 28, 7)
		for _, s in { -1, 1 } do
			b.wall(-10, s * 29, 70, s * 29, 3)
			b.wall(104, s * 29, 160, s * 29, 3)
			b.wall(70, s * 7, 70, s * 29, 3)
			b.wall(104, s * 7, 104, s * 29, 3)
			b.wall(160, s * 10, 160, s * 29, 9)
			b.wall(166, s * 10, 166, s * 39, 6)
			b.wall(166, s * 39, 244, s * 39, 4)
			b.wall(160, s * 10, 166, s * 10, 9)
		end
		b.wall(245, -39, 245, 39, 8)
		for _, x in { 4, 32, 60, 116, 146 } do
			b.lantern(x, -24)
			b.lantern(x, 24)
		end
		for _, x in { 172, 204, 236 } do
			b.lantern(x, -34)
			b.lantern(x, 34)
		end
		b.arch(0, 12, 11)
		b.arch(68, 11, 11)
		b.arch(106, 11, 11)

		-- the broken way: piers you can see, and the stones the spirit raises between them
		for _, x in { 78, 87, 96 } do
			b.trim(V(2.6, 26, 2.6), CFrame.new(b.p(x, -20, -7)), theme.wall, theme.wallMat)
			b.trim(V(2.6, 26, 2.6), CFrame.new(b.p(x, -20, 7)), theme.wall, theme.wallMat)
		end
		local stones = {}
		for i = 0, 6 do
			local x = 72.4 + i * 4.9
			table.insert(stones, b.part(V(5.2, 1.4, 12), CFrame.new(b.p(x, -0.7, (i % 2) * 0.6 - 0.3)), theme.trim, theme.floorMat))
			for _, s in { -1, 1 } do
				table.insert(stones, b.trim(V(4.6, 0.25, 0.3), CFrame.new(b.p(x, 0.1, s * 5.6)), theme.glow, MAT.Neon))
			end
		end
		for _, s in { -1, 1 } do
			-- unseen rails, so the stones are safe to cross
			local rail = b.part(V(36, 24, 1), CFrame.new(b.p(87, 12, s * 7)), theme.wall)
			rail.Transparency = 1
			rail.CanQuery = false
			rail.CastShadow = false
		end
		-- ...and an unseen stop across the gap until they have risen.
		local stop = b.part(V(1, 24, 14), CFrame.new(b.p(70.8, 12, 0)), theme.wall)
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

		local ring = b.trim(V(0.15, 9, 9), CFrame.new(b.p(Layout.Crypt.Socket.X, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2), theme.glow, MAT.Neon)
		ring.Shape = Enum.PartType.Cylinder
		ring.Transparency = 0.45
		arena.SocketRing = ring

		-- the last door: bars across the corridor
		local bars = {}
		for i = -4, 4 do
			table.insert(bars, b.part(V(0.8, 13, 0.8), CFrame.new(b.p(160, 6.5, i * 2.2)), theme.metal, MAT.Metal))
		end
		for _, y in { 3, 10 } do
			table.insert(bars, b.part(V(1, 0.9, 20), CFrame.new(b.p(160, y, 0)), theme.metal, MAT.Metal))
		end
		local shut = b.part(V(1, 26, 20), CFrame.new(b.p(160, 13, 0)), theme.wall)
		shut.Transparency = 1
		shut.CanQuery = false
		table.insert(bars, shut)
		arena.BossDoor = arena.segments(bars)
		b.arch(162, 12, 12)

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
		piece(V(0.6, 0.8, 0.2), V(0, 2.6, -2.3), theme.glow, MAT.Neon)
		arena.ChestPart = body
		arena.Chest = arena.segments(chest)
		arena.Chest.hide()

		dress[kind](b, theme, rng)

		-- what glimmers far below
		for _, v in { { 87, 44 }, { 30, 140 }, { 205, 120 } } do
			local sheet = b.trim(V(v[2], 0.4, 130), CFrame.new(b.p(v[1], if kind == "archive" then -7.4 else -34, 0)), theme.below, if kind == "crypt" then MAT.ForceField else MAT.Glass)
			sheet.Transparency = if kind == "crypt" then 0.2 else 0.35
			sheet.CastShadow = false
		end
	end
end

Dungeons.Builders = { crypt = build("crypt"), archive = build("archive"), rootvault = build("rootvault") }
Dungeons.Extent = { -30, 270, -70, 70 }

return Dungeons
