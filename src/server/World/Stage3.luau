-- World 1, stage 3 (Rainwood Rootvault, hard): the four private arenas of its missions, each a maze
-- of thicket walls drawn from a grid of cells. Walls are 18 studs tall, so nobody can jump or walk
-- round a root gate: every gate fills its corridor's full width. The step-by-step flow of each
-- mission is in src/server/Contracts/ (Grove, Wards, Stag, Rootmap).
--
-- Everything is built in the arena's own local coordinates (x east, z south, y up from the ground)
-- and lives under `folder`, so the arena cleans up as one. The contracts reach the pieces through
-- the arena object (arena.forks, arena.wards, arena.yards, arena.alcoves, ...).
local Kit = require(script.Parent.Kit)
local Scenery = require(script.Parent.Scenery)

local C = Color3.fromRGB
local STONE, DARK, ROOT = C(132, 130, 140), C(70, 48, 36), C(84, 60, 42)
local AMBER = C(255, 190, 90)
local LEAVES = { C(46, 78, 44), C(58, 92, 48), C(40, 68, 48), C(70, 98, 52) }

local CELL, WALL_H, GATE_H = 7, 18, 16

local Stage3 = {}
Stage3.Builders = {}
local builders = Stage3.Builders

-- Local bounding boxes {minX, maxX, minZ, maxZ}, used to clear each arena's terrain afterwards.
Stage3.Extent = {
	grove = { -150, 150, -75, 75 },
	wards = { -140, 140, -105, 105 },
	stag = { -155, 155, -80, 80 },
	rootmap = { -140, 140, -75, 75 },
}

-- The seals the wards and the maps carry: a word, and the colour it glows in.
Stage3.Seals = {
	{ name = "MOON", color = C(160, 200, 255) },
	{ name = "STAG", color = C(255, 196, 90) },
	{ name = "FERN", color = C(110, 220, 130) },
}

---------------------------------------------------------------------------- helpers for contracts

-- A world position from a local one (the arena builders hand out local positions).
function Stage3.world(run, v: Vector3): Vector3
	return run:at(v.X, v.Y, v.Z)
end

-- True if any member who is inside is standing where `test` (given a local position) says.
function Stage3.anyone(run, test: (Vector3) -> boolean): boolean
	for _, player in run:members() do
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp and run.inside[player.UserId] and test(run:localPos(hrp.Position)) then
			return true
		end
	end
	return false
end

-- Raises a gate's roots once nobody stands in their way (or `grace` seconds have gone by, so a
-- gate can never be held open for ever). `live` says whether the run is still going.
function Stage3.close(run, gate, live: (() -> boolean)?, grace: number?)
	local deadline = os.clock() + (grace or 3)
	run:waitUntil(function()
		return (live ~= nil and not live()) or os.clock() > deadline or not run:near(gate.centre, 8)
	end)
	if live == nil or live() then
		gate.reveal(0.04)
	end
end

---------------------------------------------------------------------------- the grid

local function newGrid(cols: number, rows: number)
	local g = { cols = cols, rows = rows, open = {} }
	for r = 0, rows - 1 do
		g.open[r] = {}
	end
	function g.carve(c0: number, c1: number, r0: number, r1: number)
		for r = r0, r1 do
			for c = c0, c1 do
				g.open[r][c] = true
			end
		end
	end
	-- the local ground position at the middle of a cell (fractions are fine)
	function g.pos(c: number, r: number): Vector3
		return Vector3.new((c + 0.5 - cols / 2) * CELL, 0, (r + 0.5 - rows / 2) * CELL)
	end
	function g.isOpen(c: number, r: number): boolean
		return g.open[r] ~= nil and g.open[r][c] == true
	end
	return g
end

-- One gnarled root: a leaning post, `base` being local ground.
local function root(folder: Instance, p, rng: Random, base: Vector3, height: number, thick: number)
	Kit.part(folder, {
		name = "Root", shape = Enum.PartType.Cylinder, size = Vector3.new(height, thick, thick),
		cf = CFrame.new(p(base.X, height / 2 - 0.3, base.Z)) * CFrame.Angles(rng:NextNumber(-0.16, 0.16), rng:NextNumber(0, 6), math.rad(90) + rng:NextNumber(-0.16, 0.16)),
		color = ROOT:Lerp(DARK, rng:NextNumber(0, 0.6)), mat = Enum.Material.Wood, collide = false, shadow = false,
	})
end

-- Every wall cell of the grid, merged into runs along each row: a block of thicket with a crown
-- of leaves and roots down the faces that can be seen.
local function thickets(folder: Instance, p, rng: Random, g)
	for r = 0, g.rows - 1 do
		local c = 0
		while c < g.cols do
			if g.isOpen(c, r) then
				c += 1
				continue
			end
			local c0 = c
			while c < g.cols and not g.isOpen(c, r) do
				c += 1
			end
			local c1 = c - 1
			local len = (c1 - c0 + 1) * CELL
			local mid = g.pos((c0 + c1) / 2, r)
			Kit.part(folder, { name = "Thicket", size = Vector3.new(len, WALL_H, CELL), pos = p(mid.X, WALL_H / 2, mid.Z), color = C(40, 56, 36), mat = Enum.Material.Grass })

			-- which sides can be seen from an open cell
			local north, south = false, false
			for cc = c0, c1 do
				north = north or g.isOpen(cc, r - 1)
				south = south or g.isOpen(cc, r + 1)
			end
			local west, east = g.isOpen(c0 - 1, r), g.isOpen(c1 + 1, r)
			if north or south or west or east then
				for i = 1, math.max(1, math.floor(len / 9)) do
					local size = rng:NextNumber(9, 12)
					Kit.part(folder, {
						name = "Crown", shape = Enum.PartType.Ball, size = Vector3.new(size, size * 0.7, size),
						pos = p(mid.X - len / 2 + (i - 0.5) * len / math.max(1, math.floor(len / 9)), WALL_H - 0.5 + rng:NextNumber(-1, 1.5), mid.Z + rng:NextNumber(-1, 1)),
						color = LEAVES[rng:NextInteger(1, #LEAVES)], mat = Enum.Material.Grass, collide = false, shadow = false,
					})
				end
			end
			for _, face in { { north, -1 }, { south, 1 } } do
				if face[1] then
					for _ = 1, math.max(1, math.floor(len / 10)) do
						root(folder, p, rng, Vector3.new(mid.X + rng:NextNumber(-len / 2 + 1, len / 2 - 1), 0, mid.Z + face[2] * (CELL / 2 + 0.2)), rng:NextNumber(11, 17), rng:NextNumber(1, 1.8))
					end
				end
			end
			for _, face in { { west, -1 }, { east, 1 } } do
				if face[1] then
					root(folder, p, rng, Vector3.new(mid.X + face[2] * (len / 2 + 0.2), 0, mid.Z + rng:NextNumber(-2, 2)), rng:NextNumber(11, 17), rng:NextNumber(1, 1.8))
				end
			end
		end
	end
end

-- A wall of living roots across a corridor: `span` studs across, its long side along `axis`
-- ("x" or "z"). It is a group that sinks away (collapse), rises (reveal) or snaps (hide / restore),
-- and its invisible slab spans the corridor so it cannot be passed or jumped.
local function rootGate(arena, folder: Instance, p, rng: Random, at: Vector3, span: number, axis: string, spacing: number?)
	local thick = 3.4
	local gap = spacing or 2.4
	local base = CFrame.new(p(at.X, 0, at.Z)) * (if axis == "z" then CFrame.Angles(0, math.rad(90), 0) else CFrame.identity)
	local parts = {}
	table.insert(parts, Kit.part(folder, { name = "RootGate", size = Vector3.new(span, GATE_H + 2, thick), cf = base * CFrame.new(0, (GATE_H + 2) / 2, 0), alpha = 1, shadow = false }))
	local n = math.ceil(span / gap)
	for i = 1, n do
		local x = -span / 2 + (i - 0.5) * span / n
		local h = GATE_H + rng:NextNumber(-1.5, 2.5)
		local d = gap * rng:NextNumber(0.6, 0.85)
		table.insert(parts, Kit.part(folder, {
			name = "Root", shape = Enum.PartType.Cylinder, size = Vector3.new(h, d, d),
			cf = base * CFrame.new(x, h / 2 - 0.4, rng:NextNumber(-0.5, 0.5)) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), 0, math.rad(90) + rng:NextNumber(-0.07, 0.07)),
			color = ROOT:Lerp(DARK, rng:NextNumber(0, 0.7)), mat = Enum.Material.Wood, collide = false,
		}))
	end
	for _, y in { 4.5, 10.5 } do
		table.insert(parts, Kit.part(folder, {
			name = "Brace", shape = Enum.PartType.Cylinder, size = Vector3.new(span + 0.6, 1.2, 1.2),
			cf = base * CFrame.new(0, y, rng:NextNumber(-0.6, 0.6)) * CFrame.Angles(0, 0, rng:NextNumber(-0.04, 0.04)),
			color = DARK, mat = Enum.Material.Wood, collide = false,
		}))
	end
	for i = 1, 3 do
		local node = Kit.part(folder, {
			name = "Node", shape = Enum.PartType.Ball, size = Vector3.one * 1.1,
			cf = base * CFrame.new(rng:NextNumber(-span / 2 + 1, span / 2 - 1), rng:NextNumber(3, 13), 1.5 * (if i % 2 == 0 then 1 else -1)),
			color = C(150, 230, 140), mat = Enum.Material.Neon, collide = false, shadow = false,
		})
		node.CanQuery = false
		if i == 1 then
			Kit.light(node, C(150, 230, 140), 14, 1)
		end
		table.insert(parts, node)
	end
	local group = arena.segments(parts)
	group.centre = p(at.X, 2, at.Z)
	group.span = span
	return group
end

-- A stone hollow where the fox waits: a ring that glows when lit.
local function hollow(folder: Instance, p, at: Vector3): (boolean) -> ()
	Kit.pillar(folder, p(at.X, 0.6, at.Z), 1.2, 6.4, STONE, Enum.Material.Slate)
	local ring = Kit.pillar(folder, p(at.X, 1.28, at.Z), 0.16, 5.2, C(120, 96, 64), Enum.Material.Neon)
	ring.CanCollide, ring.CanQuery = false, false
	local light = Kit.light(ring, AMBER, 20, 0)
	for _, s in { -1, 1 } do
		Kit.part(folder, {
			name = "Root", shape = Enum.PartType.Cylinder, size = Vector3.new(8, 1, 1),
			cf = CFrame.new(p(at.X + s * 3.4, 4, at.Z)) * CFrame.Angles(0, 0, math.rad(90) + s * 0.22),
			color = ROOT, mat = Enum.Material.Wood, collide = false, shadow = false,
		})
	end
	return function(on: boolean)
		ring.Color = if on then AMBER else C(120, 96, 64)
		light.Brightness = if on then 2.4 else 0
	end
end

-- A stone arch across a corridor that runs east. Returns a function that lights its doorway.
local function archway(folder: Instance, p, at: Vector3): (boolean) -> ()
	for _, s in { -1, 1 } do
		Kit.pillar(folder, p(at.X, 7, at.Z + s * 4.6), 14, 2.8, STONE, Enum.Material.Cobblestone)
		Kit.part(folder, { size = Vector3.new(3.6, 1, 3.6), pos = p(at.X, 0.5, at.Z + s * 4.6), color = C(110, 108, 122), mat = Enum.Material.Slate })
	end
	Kit.part(folder, { name = "Lintel", size = Vector3.new(3.2, 2.2, 13.6), pos = p(at.X, 14.8, at.Z), color = STONE, mat = Enum.Material.Cobblestone })
	local glow = Kit.part(folder, { name = "ArchGlow", size = Vector3.new(0.3, 13.4, 7.4), pos = p(at.X, 6.7, at.Z), color = AMBER, mat = Enum.Material.Neon, alpha = 0.92, collide = false, shadow = false })
	glow.CanQuery = false
	local light = Kit.light(glow, AMBER, 26, 0)
	return function(on: boolean)
		glow.Transparency = if on then 0.45 else 0.92
		light.Brightness = if on then 2.4 else 0
	end
end

-- A stone slab with writing on it that can be changed. Faces along `face` (a flat vector).
local function tablet(folder: Instance, p, at: Vector3, face: Vector3, size: Vector3, text: string, color: Color3?, lift: number?): (string, Color3?) -> ()
	local pos = p(at.X, (lift or 0) + size.Y / 2, at.Z)
	local part = Kit.part(folder, { name = "Tablet", size = size, cf = CFrame.lookAt(pos, pos + face), color = C(112, 108, 120), mat = Enum.Material.Slate })
	Kit.sign(part, text, Enum.NormalId.Front)
	local label = part:FindFirstChildOfClass("SurfaceGui"):FindFirstChildOfClass("TextLabel") :: TextLabel
	label.TextColor3 = color or C(255, 230, 180)
	return function(words: string, tint: Color3?)
		label.Text = words
		if tint then
			label.TextColor3 = tint
		end
	end
end

-- The common ground of every arena: a plateau a little bigger than the maze, the maze, and forest
-- beyond its north and south walls.
local function base(folder: Instance, origin: Vector3, rng: Random, arena, g, extent)
	local p, ground = arena.helpers(origin)
	local hx, hz = g.cols * CELL / 2, g.rows * CELL / 2
	ground(-hx - 14, hx + 14, -hz - 36, hz + 36)
	thickets(folder, p, rng, g)
	arena.forest(folder, p, rng, -hx, hx, -hz - 32, -hz - 10, math.floor(hx / 6), 24)
	arena.forest(folder, p, rng, -hx, hx, hz + 10, hz + 32, math.floor(hx / 6), 24)
	return p
end

-- Ferns and tufts in the open cells, kept off the cells in `skip` (a set of "c,r" keys).
local function scatter(folder: Instance, p, rng: Random, g, skip)
	for r = 0, g.rows - 1 do
		for c = 0, g.cols - 1 do
			if g.isOpen(c, r) and not skip[`{c},{r}`] and rng:NextNumber() < 0.3 then
				local at = g.pos(c, r) + Vector3.new(rng:NextNumber(-2.5, 2.5), 0, rng:NextNumber(-2.5, 2.5))
				if rng:NextNumber() < 0.5 then
					Scenery.fern(folder, p(at.X, 0, at.Z), rng:NextNumber(0.8, 1.3), rng)
				else
					Scenery.tuft(folder, p(at.X, 0, at.Z), rng)
				end
			end
		end
	end
end

---------------------------------------------------------------------------- The Walking Grove

-- Four clearings in a line. Between them: a root gate across a one-cell lane, a stretch where a
-- root swings across on a beat, a plaza, and a fork whose two lanes both reach the next clearing
-- but only one has an open end. The lit lantern marks the true lane; the other ends in a wall.
function builders.grove(folder: Instance, origin: Vector3, rng: Random, arena)
	local g = newGrid(36, 7)
	for k = 1, 3 do
		local c0 = 1 + 10 * (k - 1)
		g.carve(c0, c0 + 2, 1, 5) -- clearing
		g.carve(c0 + 3, c0 + 5, 3, 3) -- gate, lane, swinging root
		g.carve(c0 + 6, c0 + 7, 1, 5) -- plaza
		g.carve(c0 + 8, c0 + 9, 1, 1) -- north lane
		g.carve(c0 + 8, c0 + 9, 5, 5) -- south lane
	end
	g.carve(31, 34, 1, 5) -- the last clearing, with the arch
	local p = base(folder, origin, rng, arena, g, Stage3.Extent.grove)
	arena.grid = g

	arena.forks = {}
	arena.recalls = {}
	local skip = {}
	for k = 1, 3 do
		local c0 = 1 + 10 * (k - 1)
		local mouthRows = { north = 1, south = 5 }
		local fork = {
			rest = g.pos(c0, 3),
			hollow = g.pos(c0 + 2, 1),
			edge = g.pos(c0 + 10, 3).X - CELL / 2, -- the local X where the next clearing begins
			plaza = g.pos(c0 + 6.5, 3),
			gate = rootGate(arena, folder, p, rng, g.pos(c0 + 3, 3), CELL, "z"),
			sweeper = rootGate(arena, folder, p, rng, g.pos(c0 + 5, 3), CELL, "z"),
			ends = {}, trap = {}, lamps = {},
		}
		fork.setHollow = hollow(folder, p, fork.hollow)
		fork.sweeper.hide()
		for side, row in mouthRows do
			fork.ends[side] = rootGate(arena, folder, p, rng, g.pos(c0 + 9, row), CELL, "z")
			fork.trap[side] = g.pos(c0 + 9, row)
			local mouth = g.pos(c0 + 8, row)
			fork.lamps[side] = Scenery.lantern(folder, p(mouth.X - 1.5, 0, mouth.Z + (if side == "north" then -2.4 else 2.4)), false, true)
			skip[`{c0 + 8},{row}`], skip[`{c0 + 9},{row}`] = true, true
		end
		skip[`{c0 + 2},1`] = true
		arena.forks[k] = fork
	end
	-- a stone in each clearing after the first, where the fox is called back
	for k = 2, 4 do
		local at = g.pos(1 + 10 * (k - 1) + 1, 3)
		Kit.pillar(folder, p(at.X, 0.5, at.Z), 1, 6, STONE, Enum.Material.Slate)
		local stone = Kit.part(folder, { name = "RecallStone", size = Vector3.new(2.2, 3.2, 1.6), pos = p(at.X, 2.4, at.Z), color = C(120, 126, 142), mat = Enum.Material.Slate })
		local mark = Kit.part(folder, { size = Vector3.new(0.2, 1.4, 1.4), pos = p(at.X + 1.15, 2.8, at.Z), color = AMBER, mat = Enum.Material.Neon, collide = false, shadow = false })
		mark.CanQuery = false
		arena.recalls[k] = { part = stone, pos = at }
		skip[`{1 + 10 * (k - 1) + 1},3`] = true
	end
	arena.archAt = g.pos(33, 3)
	arena.arch = archway(folder, p, arena.archAt)
	scatter(folder, p, rng, g, skip)
	arena.surroundings(origin, rng, Stage3.Extent.grove)
end

---------------------------------------------------------------------------- The Three Broken Wards

-- An entrance chamber with three stone markers, a hub with a spoke to each of three ward chambers,
-- and three longer lanes round the outside (ward to ward) that stay shut until the roots shift.
function builders.wards(folder: Instance, origin: Vector3, rng: Random, arena)
	local g = newGrid(33, 19)
	g.carve(1, 3, 7, 11) -- entrance chamber
	g.carve(4, 12, 9, 9) -- entrance lane
	g.carve(13, 17, 7, 11) -- hub
	g.carve(15, 15, 5, 6) -- north spoke
	g.carve(12, 18, 1, 4) -- ward A
	g.carve(15, 15, 12, 13) -- south spoke
	g.carve(12, 18, 14, 17) -- ward C
	g.carve(18, 21, 9, 9) -- east spoke
	g.carve(22, 28, 6, 12) -- ward B
	g.carve(29, 31, 9, 9) -- the way out, and its arch
	g.carve(19, 25, 2, 2) -- ring A to B
	g.carve(25, 25, 2, 5)
	g.carve(25, 25, 13, 16) -- ring B to C
	g.carve(19, 25, 16, 16)
	g.carve(5, 11, 16, 16) -- ring C to A
	g.carve(5, 5, 2, 16)
	g.carve(5, 11, 2, 2)
	local p = base(folder, origin, rng, arena, g, Stage3.Extent.wards)
	arena.grid = g

	arena.gates = {
		spoke = {
			rootGate(arena, folder, p, rng, g.pos(15, 6), CELL, "x"),
			rootGate(arena, folder, p, rng, g.pos(19, 9), CELL, "z"),
			rootGate(arena, folder, p, rng, g.pos(15, 12), CELL, "x"),
		},
		-- a ring lane joins ward i to ward i % 3 + 1: A-B, B-C, C-A
		ring = {
			rootGate(arena, folder, p, rng, g.pos(22, 2), CELL, "z"),
			rootGate(arena, folder, p, rng, g.pos(22, 16), CELL, "z"),
			rootGate(arena, folder, p, rng, g.pos(5, 5), CELL, "x"),
		},
		exit = rootGate(arena, folder, p, rng, g.pos(29, 9), CELL, "z"),
	}

	-- the three markers, on the entrance chamber's north wall
	arena.steles = {}
	for i = 1, 3 do
		local at = g.pos(i, 7) + Vector3.new(0, 0, -2.2)
		arena.steles[i] = tablet(folder, p, at, Vector3.new(0, 0, 1), Vector3.new(5, 7, 1.2), ({ "I", "II", "III" })[i], AMBER)
	end

	-- the wards: a square pedestal with writing on every face, and a crystal broken into shards
	arena.wards = {}
	local spots = { g.pos(15, 2.5), g.pos(25, 9), g.pos(15, 15.5) }
	for i, at in spots do
		local pedestal = Kit.part(folder, { name = "WardPedestal", size = Vector3.new(4.6, 2.6, 4.6), pos = p(at.X, 1.3, at.Z), color = C(112, 108, 120), mat = Enum.Material.Slate })
		local labels = {}
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
			Kit.sign(pedestal, "?", face)
		end
		for _, gui in pedestal:GetChildren() do
			if gui:IsA("SurfaceGui") then
				table.insert(labels, gui:FindFirstChildOfClass("TextLabel"))
			end
		end
		local shards, sizes = {}, {}
		for s = 1, 3 do
			local shard = Kit.part(folder, {
				name = "Shard", size = Vector3.new(1, 3.4 - s * 0.5, 1),
				cf = CFrame.new(p(at.X + (s - 2) * 1.1, 4.2 - s * 0.2, at.Z + (s - 2) * 0.4)) * CFrame.Angles(0.3 * (s - 2), s, 0.35 * (2 - s)),
				color = C(86, 88, 100), mat = Enum.Material.Slate, collide = false, shadow = false,
			})
			shard.CanQuery = false
			table.insert(shards, shard)
			sizes[shard] = shard.Size
		end
		local beam = Kit.part(folder, { name = "WardBeam", size = Vector3.new(40, 1.6, 1.6), cf = CFrame.new(p(at.X, 22, at.Z)) * CFrame.Angles(0, 0, math.rad(90)), color = AMBER, mat = Enum.Material.Neon, alpha = 1, collide = false, shadow = false, shape = Enum.PartType.Cylinder })
		beam.CanQuery = false
		local light = Kit.light(beam, AMBER, 30, 0)
		local ward = { prompt = pedestal, pos = at, color = AMBER }
		function ward.name(word: string, color: Color3)
			ward.color = color
			for _, label in labels do
				label.Text = word
				label.TextColor3 = C(255, 230, 180)
			end
		end
		function ward.lit(on: boolean)
			for _, shard in shards do
				shard.Color = if on then ward.color else C(86, 88, 100)
				shard.Material = if on then Enum.Material.Neon else Enum.Material.Slate
				shard.Size = if on then Vector3.new(1.6, 4.8, 1.6) else sizes[shard]
			end
			beam.Color = ward.color
			beam.Transparency = if on then 0.45 else 1
			light.Color = ward.color
			light.Brightness = if on then 2.6 else 0
		end
		arena.wards[i] = ward
	end

	-- lamps along the lanes, so the dark corners read
	for _, at in { g.pos(8, 9), g.pos(14, 8), g.pos(16, 10), g.pos(20, 9) } do
		Scenery.lantern(folder, p(at.X, 0, at.Z + 2.5), true, true)
	end
	arena.exitAt = g.pos(31, 9)
	arena.arch = archway(folder, p, arena.exitAt)
	scatter(folder, p, rng, g, {})
	arena.surroundings(origin, rng, Stage3.Extent.wards)
end

---------------------------------------------------------------------------- The Stag's Wake

-- One long yard cut across by three root barriers, each a full wall of roots. The stag waits seven
-- cells behind each; the player stands on a mark two cells before it.
function builders.stag(folder: Instance, origin: Vector3, rng: Random, arena)
	local g = newGrid(38, 9)
	g.carve(1, 36, 1, 7)
	local p = base(folder, origin, rng, arena, g, Stage3.Extent.stag)
	arena.grid = g

	arena.yards = {}
	for i = 1, 3 do
		local col = 10 * i
		local mark = g.pos(col - 2, 4)
		local yard = {
			barrier = rootGate(arena, folder, p, rng, g.pos(col, 4), 7 * CELL, "z", 3.4),
			barrierX = g.pos(col, 4).X,
			mark = mark,
			stagStart = g.pos(col - 7, 4),
			safe = g.pos(col - 9, 4),
		}
		-- the mark the player stands on: a ring of light, and a post
		local ring = Kit.pillar(folder, p(mark.X, 0.08, mark.Z), 0.16, 9, AMBER, Enum.Material.Neon)
		ring.CanCollide, ring.CanQuery, ring.Transparency = false, false, 0.35
		Kit.pillar(folder, p(mark.X, 0.12, mark.Z), 0.2, 6, C(60, 46, 34), Enum.Material.Slate).CanCollide = false
		local light = Kit.light(ring, AMBER, 16, 1)
		function yard.markGlow(on: boolean)
			ring.Transparency = if on then 0.1 else 0.55
			light.Brightness = if on then 2.2 else 0.5
		end
		yard.markGlow(false)
		arena.yards[i] = yard
	end
	arena.archAt = g.pos(35, 4)
	arena.arch = archway(folder, p, arena.archAt)

	-- rocks and stumps along the two long walls, nothing in the lanes
	for _ = 1, 16 do
		local x = rng:NextNumber(-125, 125)
		local z = if rng:NextNumber() < 0.5 then rng:NextNumber(-27, -22) else rng:NextNumber(22, 27)
		if rng:NextNumber() < 0.5 then
			Scenery.rock(folder, p(x, 0, z), rng:NextNumber(0.7, 1.4), rng)
		else
			Scenery.stump(folder, p(x, 0, z), rng:NextNumber(0.8, 1.4), rng)
		end
	end
	arena.surroundings(origin, rng, Stage3.Extent.stag)
end

---------------------------------------------------------------------------- Find the Rootvault Map

-- A door chamber with the carved seal, a hall with three map alcoves, then three walls of roots
-- (three openings each) with a room between them, and the far arch.
function builders.rootmap(folder: Instance, origin: Vector3, rng: Random, arena)
	local g = newGrid(33, 11)
	g.carve(1, 3, 4, 6) -- door chamber
	g.carve(4, 4, 5, 5) -- the door
	g.carve(5, 12, 2, 9) -- hall
	for _, c in { 6, 8, 10 } do
		g.carve(c, c, 1, 1) -- map alcoves
	end
	local openRows = { 2, 5, 8 }
	for k = 1, 3 do
		local wall = 13 + 6 * (k - 1)
		for _, r in openRows do
			g.carve(wall, wall, r, r)
		end
		g.carve(wall + 1, wall + 5, 1, 9) -- the room after it
	end
	g.carve(31, 31, 5, 5)
	local p = base(folder, origin, rng, arena, g, Stage3.Extent.rootmap)
	arena.grid = g
	arena.openRows = openRows

	arena.door = rootGate(arena, folder, p, rng, g.pos(4, 5), CELL, "z")
	arena.door.hide()
	arena.walls = {}
	arena.wallX = {}
	for k = 1, 3 do
		local wall = 13 + 6 * (k - 1)
		arena.wallX[k] = g.pos(wall, 5).X
		arena.walls[k] = {}
		for o, r in openRows do
			local gate = rootGate(arena, folder, p, rng, g.pos(wall, r), CELL, "z")
			gate.hide()
			arena.walls[k][o] = gate
		end
	end

	-- the seal, carved on a tablet beside the door chamber's north wall
	local sealAt = g.pos(2, 4) + Vector3.new(0, 0, -2.2)
	arena.setSeal = tablet(folder, p, sealAt, Vector3.new(0, 0, 1), Vector3.new(7, 7, 1.2), "SEAL", AMBER)

	-- the three alcoves: a pedestal, a rolled map, and the seal on a plate above it
	arena.alcoves = {}
	for i, col in { 6, 8, 10 } do
		local at = g.pos(col, 1)
		local pedestal = Kit.part(folder, { name = "MapStand", size = Vector3.new(3.4, 3, 3), pos = p(at.X, 1.5, at.Z - 1), color = C(112, 108, 120), mat = Enum.Material.Slate })
		local scroll = Kit.part(folder, {
			name = "Map", shape = Enum.PartType.Cylinder, size = Vector3.new(2.8, 0.8, 0.8),
			cf = CFrame.new(p(at.X, 3.5, at.Z - 1)) * CFrame.Angles(0, math.rad(20), 0),
			color = C(236, 214, 160), mat = Enum.Material.Fabric, collide = false,
		})
		local tag = tablet(folder, p, Vector3.new(at.X, 0, at.Z - 2.7), Vector3.new(0, 0, 1), Vector3.new(4.6, 2.4, 0.6), "?", AMBER, 3.4)
		arena.alcoves[i] = { prompt = pedestal, scroll = scroll, tag = tag, pos = at }
	end
	arena.archAt = g.pos(31, 5)
	arena.arch = archway(folder, p, arena.archAt)
	arena.hallAt = g.pos(10, 5)
	for _, at in { g.pos(8, 8), g.pos(11, 4), g.pos(2, 6) } do
		Scenery.lantern(folder, p(at.X, 0, at.Z), true, true)
	end
	scatter(folder, p, rng, g, { ["6,1"] = true, ["8,1"] = true, ["10,1"] = true })
	arena.surroundings(origin, rng, Stage3.Extent.rootmap)
end

return Stage3
