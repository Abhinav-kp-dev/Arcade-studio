-- The crypt's six helpers, built from parts, and how each one moves. An uploaded mesh named
-- after the kind would replace these. Rig space: feet at y = 0, facing -Z.
local CryptMonsters = {}

local V = Vector3.new
local C = Color3.fromRGB
local A, CF = CFrame.Angles, CFrame.new
local sin, cos, abs, clamp, pi = math.sin, math.cos, math.abs, math.clamp, math.pi

local NEON, METAL, SLATE, GRASS, FABRIC, SMOOTH = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Slate, Enum.Material.Grass, Enum.Material.Fabric, Enum.Material.SmoothPlastic

local ROCK, ROCK_LIGHT, ROCK_DARK = C(118, 104, 138), C(150, 136, 168), C(84, 72, 104)
local AMBER, BRIGHT, DIM = C(255, 164, 44), C(255, 216, 110), C(214, 122, 30)
local LAVENDER, MOSS = C(196, 162, 255), C(112, 150, 72)
local BRONZE, GOLD, CLOTH, VOID = C(150, 108, 66), C(220, 170, 80), C(92, 58, 132), C(30, 20, 44)
local DIAMOND = A(0, 0, pi / 4)
-- turns a cube so that one corner points straight up
local CORNER = A(-math.atan(1 / math.sqrt(2)), 0, 0) * A(0, 0, pi / 4)

local function J(name, parent, pivot, parts)
	return { name = name, parent = parent, pivot = pivot, parts = parts }
end

local function B(size, offset, color, material)
	return { size = size, offset = offset, color = color, mat = material or SLATE }
end

local function E(size, offset, color, material, extra)
	local spec = extra or {}
	spec.size, spec.offset, spec.color, spec.mat, spec.round = size, offset, color, material or SLATE, true
	return spec
end

local function add(list, ...)
	for _, item in { ... } do
		table.insert(list, item)
	end
	return list
end

-- A pointed crystal standing on `at`, leaning the way `at` leans.
local function spike(list, at: CFrame, width: number, height: number, color: Color3, material)
	add(list,
		B(V(width, height, width), at * CF(0, height / 2, 0) * A(0, pi / 4, 0), color, material),
		B(V(width * 0.66, width * 0.66, width * 0.66), at * CF(0, height, 0) * CORNER, color:Lerp(Color3.new(1, 1, 1), 0.3), material)
	)
end

local specs = {}

---------------------------------------------------------------- Arena 1
function specs.sprite()
	local core = {
		B(V(1.6, 1.6, 1.6), CORNER, AMBER, NEON),
		B(V(1.95, 1.95, 1.95), CORNER, BRIGHT, Enum.Material.Glass),
		-- the V of its face
		B(V(0.62, 0.17, 0.12), CF(-0.21, 0.02, -1.12) * A(0, 0, -0.75), C(255, 246, 205), NEON),
		B(V(0.62, 0.17, 0.12), CF(0.21, 0.02, -1.12) * A(0, 0, 0.75), C(255, 246, 205), NEON),
		B(V(0.2, 0.2, 0.12), CF(-0.42, 0.45, -1.02) * DIAMOND, C(255, 246, 205), NEON),
		B(V(0.2, 0.2, 0.12), CF(0.42, 0.45, -1.02) * DIAMOND, C(255, 246, 205), NEON),
	}
	core[2].alpha = 0.6
	local ring = {}
	for i = 0, 15 do
		if i < 13 then -- a broken ring, like a crescent
			local a = i / 16 * pi * 2
			table.insert(ring, B(V(0.86, 0.12, if i % 6 == 0 then 0.34 else 0.2), CF(cos(a) * 2.1, 0, sin(a) * 2.1) * A(0, -a - pi / 2, 0), LAVENDER, NEON))
		end
	end
	local rocks = {}
	for i = 0, 4 do
		local a = i / 5 * pi * 2
		local s = 0.62 - (i % 3) * 0.1
		add(rocks,
			B(V(s, s * 0.8, s), CF(cos(a) * 2.45, sin(a * 2) * 0.6, sin(a) * 2.45) * A(a, a * 2, a * 0.7), ROCK),
			B(V(s * 0.6, s * 0.6, s * 0.6), CF(cos(a) * 2.45, sin(a * 2) * 0.6 + s * 0.35, sin(a) * 2.45) * A(a * 3, 0.6, a), ROCK_LIGHT)
		)
	end
	return {
		J("core", nil, V(0, 3.9, 0), core),
		J("ring", "core", V(0, -0.1, 0), ring),
		J("orbit", "core", V(0, 0.1, 0), rocks),
	}
end

function specs.pebble()
	local body = {
		E(V(3.4, 3.1, 3), V(0, 0.4, 0), ROCK),
		E(V(2.9, 1.9, 2.6), V(0, 1.35, 0.15), ROCK_LIGHT),
		B(V(1.6, 1.1, 0.6), CF(-0.75, 0.9, -1.15) * A(0.25, 0.35, 0.2), ROCK_LIGHT),
		B(V(1.4, 1.2, 0.6), CF(0.9, 0.55, -1.18) * A(0.1, -0.4, -0.25), ROCK),
		B(V(1.9, 1.4, 0.7), CF(0, 0.3, 1.3) * A(-0.1, 0, 0.35), ROCK_DARK),
		-- oval eyes and a small mouth
		E(V(0.42, 0.62, 0.18), V(-0.52, 0.9, -1.5), BRIGHT, NEON, { light = true }),
		E(V(0.42, 0.62, 0.18), V(0.52, 0.9, -1.5), BRIGHT, NEON),
		E(V(0.5, 0.34, 0.2), V(0, 0.24, -1.56), DIM, NEON),
		-- moss on its shoulders
		E(V(1.5, 0.3, 1.3), CF(-0.95, 1.95, 0.3) * A(0, 0, 0.35), MOSS, GRASS),
		E(V(0.9, 0.24, 0.8), CF(1.05, 1.9, -0.2) * A(0, 0, -0.4), MOSS, GRASS),
	}
	spike(body, CF(0.1, 2.05, 0) * A(-0.12, 0, -0.1), 0.62, 1.1, AMBER, NEON)
	spike(body, CF(-0.45, 1.95, 0.25) * A(0, 0, 0.45), 0.34, 0.6, AMBER, NEON)
	local rig = { J("body", nil, V(0, 2.3, 0), body) }
	for _, v in { { "armL", -1 }, { "armR", 1 } } do
		local s = v[2]
		table.insert(rig, J(v[1], "body", V(s * 1.75, 0.75, 0), {
			E(V(1.3, 1.3, 1.3), V(s * 0.25, -0.1, 0), ROCK_LIGHT),
			B(V(0.8, 1, 0.8), CF(s * 0.6, -0.85, -0.1) * A(0, 0, s * 0.4), ROCK_DARK),
			E(V(1.75, 1.85, 1.75), V(s * 0.85, -1.85, -0.25), ROCK),
			B(V(1.2, 0.7, 0.7), CF(s * 0.85, -2.2, -0.95) * A(0.3, s * 0.2, 0), ROCK_DARK),
		}))
	end
	for _, v in { { "legL", -1 }, { "legR", 1 } } do
		local s = v[2]
		table.insert(rig, J(v[1], "body", V(s * 0.8, -0.85, 0), {
			B(V(0.95, 0.8, 1), V(s * 0.05, -0.55, 0), ROCK_DARK),
			E(V(1.35, 0.85, 1.55), V(s * 0.1, -1.05, -0.15), ROCK),
		}))
	end
	return rig
end

---------------------------------------------------------------- Arena 2
function specs.stalker()
	local body = {
		B(V(2.3, 1.45, 3.4), V(0, 0, 0), ROCK),
		B(V(2.7, 1.1, 1.6), CF(0, 0.15, -1.1) * A(0.12, 0, 0), ROCK_LIGHT),
		B(V(2.1, 1.2, 1.5), CF(0, 0, 1.3) * A(-0.1, 0, 0), ROCK_DARK),
		B(V(1.5, 0.2, 2.8), V(0, -0.72, 0), ROCK_DARK),
		B(V(0.16, 0.5, 2.2), CF(1.18, 0.1, -0.2) * A(0.2, 0, 0), AMBER, NEON),
		B(V(0.16, 0.5, 2.2), CF(-1.18, 0.1, -0.2) * A(0.2, 0, 0), AMBER, NEON),
	}
	for i = 0, 3 do
		local z = -1.45 + i * 0.95
		local h = 1.25 - abs(i - 1) * 0.22
		for _, s in { -1, 0, 1 } do
			local tall = if s == 0 then h else h * 0.66
			local at = CF(s * 0.75, 0.6 - abs(s) * 0.12, z) * A(0.5, 0, -s * 0.55)
			add(body, B(V(0.46, tall, 0.46), at * CF(0, tall / 2, 0) * A(0, pi / 4, 0), ROCK_DARK))
			spike(body, at * CF(0, tall * 0.85, 0), 0.24, tall * 0.4, AMBER, NEON)
		end
	end
	local head = {
		B(V(1.5, 0.95, 1.6), V(0, 0.1, -0.75), ROCK_LIGHT),
		B(V(1.1, 0.6, 1), CF(0, -0.05, -1.85) * A(-0.1, 0, 0), ROCK),
		B(V(1, 0.28, 1.5), CF(0, -0.5, -1.25) * A(-0.15, 0, 0), ROCK_DARK),
		B(V(0.4, 0.2, 0.12), CF(-0.5, 0.3, -1.6) * A(0, 0.3, -0.35), BRIGHT, NEON),
		B(V(0.4, 0.2, 0.12), CF(0.5, 0.3, -1.6) * A(0, -0.3, 0.35), BRIGHT, NEON),
	}
	spike(head, CF(-0.55, 0.45, -0.35) * A(0.7, 0, 0.5), 0.3, 0.9, ROCK_DARK, SLATE)
	spike(head, CF(0.55, 0.45, -0.35) * A(0.7, 0, -0.5), 0.3, 0.9, ROCK_DARK, SLATE)
	local tail = {
		B(V(1.25, 0.9, 1.9), V(0, 0, 0.9), ROCK),
		B(V(0.9, 0.7, 1.7), CF(0, 0.2, 2.5) * A(0.2, 0, 0), ROCK_DARK),
	}
	spike(tail, CF(0, 0.45, 0.8) * A(0.55, 0, 0), 0.3, 0.6, AMBER, NEON)
	local tip = {
		B(V(0.55, 0.55, 1.5), CF(0, 0.15, 0.6) * A(0.25, 0, 0), ROCK),
		-- the blade at the end
		B(V(0.18, 1.15, 1.7), CF(0, 0.55, 1.9) * A(0.3, 0, 0), AMBER, NEON),
		B(V(0.2, 0.8, 0.8), CF(0, 0.95, 2.75) * A(0.3 + pi / 4, 0, 0), BRIGHT, NEON),
	}
	local rig = {
		J("body", nil, V(0, 1.95, 0), body),
		J("head", "body", V(0, 0.2, -1.8), head),
		J("tail", "body", V(0, 0.15, 1.8), tail),
		J("tail2", "tail", V(0, 0.4, 3.2), tip),
	}
	for _, v in { { "legFL", -1, -1.2 }, { "legFR", 1, -1.2 }, { "legBL", -1, 1.2 }, { "legBR", 1, 1.2 } } do
		local s = v[2]
		local parts = {
			B(V(1.1, 0.8, 1), CF(s * 0.35, -0.1, 0) * A(0, 0, s * 0.5), ROCK_LIGHT),
			B(V(0.65, 1.3, 0.75), CF(s * 0.8, -0.85, 0) * A(0, 0, -s * 0.15), ROCK),
			B(V(0.85, 0.45, 1.2), V(s * 0.85, -1.65, -0.25), ROCK_DARK),
		}
		for i = -1, 1 do
			add(parts, B(V(0.16, 0.18, 0.5), CF(s * 0.85 + i * 0.28, -1.75, -0.98) * A(-0.35, 0, 0), AMBER, NEON))
		end
		table.insert(rig, J(v[1], "body", V(s * 1.05, -0.2, v[3]), parts))
	end
	return rig
end

function specs.sentry()
	local core = {
		B(V(1.8, 1.8, 1.8), CORNER, ROCK),
		B(V(1.5, 1.5, 0.5), CF(0, 0, -1.25) * DIAMOND, ROCK_DARK),
		B(V(0.95, 0.95, 0.16), CF(0, 0, -1.55) * DIAMOND, DIM, NEON),
		-- the rune
		B(V(0.14, 0.9, 0.1), V(0, 0, -1.66), C(255, 236, 170), NEON),
		B(V(0.5, 0.13, 0.1), CF(0.18, 0.18, -1.66) * A(0, 0, -0.6), C(255, 236, 170), NEON),
		B(V(0.5, 0.13, 0.1), CF(-0.18, -0.12, -1.66) * A(0, 0, -0.6), C(255, 236, 170), NEON),
	}
	local ring = {}
	for i = 0, 5 do
		local a = i / 6 * pi * 2
		local at = CF(cos(a) * 2.6, sin(a) * 2.6, 0.2) * A(0, 0, a - pi / 2)
		add(ring,
			B(V(1.55, 0.85, 0.95), at, ROCK),
			B(V(0.9, 0.55, 1), at * CF(0, 0.55, 0), ROCK_LIGHT),
			B(V(0.75, 0.16, 0.12), at * CF(0, -0.05, -0.52), AMBER, NEON)
		)
		spike(ring, at * CF(0, 0.7, 0), 0.34, 0.6, ROCK_DARK, SLATE)
	end
	local shard = {}
	spike(shard, CF(0, 0.35, 0) * A(pi, 0, 0), 0.8, 1.7, ROCK_DARK, SLATE)
	add(shard, B(V(0.24, 0.24, 0.1), CF(0, -0.5, -0.45) * DIAMOND, AMBER, NEON))
	return {
		J("core", nil, V(0, 4.6, 0), core),
		J("ring", "core", V(0, 0, 0), ring),
		J("shard", "core", V(0, -2.2, 0), shard),
	}
end

---------------------------------------------------------------- the last arena
function specs.warden()
	local body = {
		B(V(3.8, 2.9, 3.6), V(0, 0.2, -0.8), ROCK),
		B(V(3.2, 2.4, 2.8), V(0, 0, 1.9), ROCK_DARK),
		B(V(4.2, 1.2, 2.2), CF(0, 1.55, -1.1) * A(0.18, 0, 0), ROCK_LIGHT),
		B(V(3.4, 0.9, 1.8), CF(0, 1.35, 1.7) * A(-0.2, 0, 0), ROCK),
		E(V(2.2, 0.35, 1.8), V(0.5, 2.15, 0.4), MOSS, GRASS),
	}
	-- glowing cracks
	for _, s in { -1, 1 } do
		add(body,
			B(V(0.14, 1.6, 0.24), CF(s * 1.93, 0.3, -1.3) * A(0.6, 0, 0), AMBER, NEON),
			B(V(0.14, 1.1, 0.2), CF(s * 1.93, -0.1, -0.3) * A(-0.5, 0, 0), AMBER, NEON),
			B(V(0.14, 1.3, 0.2), CF(s * 1.63, 0.2, 2.2) * A(0.4, 0, 0), DIM, NEON)
		)
	end
	for i = 0, 3 do
		spike(body, CF(0, 1.9 - i * 0.12, -0.9 + i * 0.95) * A(0.45, 0, 0), 0.62 - i * 0.07, 1.7 - i * 0.26, AMBER, NEON)
		for _, s in { -1, 1 } do
			spike(body, CF(s * 1.15, 1.6 - i * 0.1, -0.6 + i * 0.9) * A(0.4, 0, -s * 0.5), 0.4, 1 - i * 0.12, AMBER, NEON)
		end
	end
	local head = {
		B(V(2.4, 1.9, 2), V(0, 0, -1), ROCK_LIGHT),
		B(V(2.6, 0.55, 1.2), CF(0, 0.85, -1.6) * A(-0.2, 0, 0), ROCK_DARK),
		B(V(1.5, 0.8, 1), V(0, -0.15, -2.35), ROCK),
		B(V(0.5, 0.24, 0.14), CF(-0.65, 0.35, -2.05) * A(0, 0, -0.4), BRIGHT, NEON),
		B(V(0.5, 0.24, 0.14), CF(0.65, 0.35, -2.05) * A(0, 0, 0.4), BRIGHT, NEON),
		B(V(1.2, 0.25, 0.7), V(0, -0.55, -2.35), DIM, NEON),
	}
	for _, x in { -0.5, 0.5 } do
		add(head, B(V(0.2, 0.45, 0.2), V(x, -0.68, -2.75), C(236, 224, 200)))
	end
	-- the mane of pointed stone feathers
	for i = 0, 10 do
		local a = pi * (-0.22 + i * 0.144)
		local long = 2.1 + (i % 2) * 0.5
		local at = CF(cos(a) * 1.25, sin(a) * 1.05, -0.45) * A(0, 0, a - pi / 2) * A(0.75, 0, 0)
		add(head, B(V(0.82, long, 0.4), at * CF(0, long / 2, 0), if i % 2 == 0 then ROCK else ROCK_DARK))
		add(head, B(V(0.55, 0.55, 0.36), at * CF(0, long, 0) * DIAMOND, ROCK_LIGHT))
	end
	for _, s in { -1, 1 } do
		spike(head, CF(s * 0.7, 1.1, -1.1) * A(0.6, 0, -s * 0.35), 0.45, 1.25, AMBER, NEON)
	end
	local jaw = {
		B(V(1.6, 0.55, 1.6), V(0, -0.3, -0.7), ROCK_DARK),
		B(V(1.1, 0.14, 1), V(0, 0, -0.9), DIM, NEON),
		B(V(0.2, 0.4, 0.2), V(-0.55, 0.15, -1.38), C(236, 224, 200)),
		B(V(0.2, 0.4, 0.2), V(0.55, 0.15, -1.38), C(236, 224, 200)),
	}
	local tail = {
		B(V(0.9, 0.9, 2), CF(0, 0.2, 0.9) * A(-0.25, 0, 0), ROCK_DARK),
		B(V(0.65, 0.65, 1.7), CF(0, 0.95, 2.4) * A(-0.6, 0, 0), ROCK),
	}
	spike(tail, CF(0, 1.4, 3) * A(0.9, 0, 0), 0.75, 1.3, AMBER, NEON)
	local rig = {
		J("body", nil, V(0, 4, 0), body),
		J("head", "body", V(0, 0.8, -2.4), head),
		J("jaw", "head", V(0, -0.8, -0.7), jaw),
		J("tail", "body", V(0, 0.4, 3.1), tail),
	}
	for _, v in { { "legFL", -1, -1.6, 1.5 }, { "legFR", 1, -1.6, 1.5 }, { "legBL", -1, 2.3, 1.1 }, { "legBR", 1, 2.3, 1.1 } } do
		local s, big = v[2], v[4]
		local parts = {
			B(V(big, 2, big * 1.2), CF(s * 0.3, -0.5, 0) * A(0, 0, s * 0.18), ROCK_LIGHT),
			B(V(big * 0.8, 2, big * 0.9), V(s * 0.55, -2.2, -0.1), ROCK),
			B(V(big * 1.15, 0.8, big * 1.4), V(s * 0.6, -3.55, -0.35), ROCK_DARK),
			B(V(0.14, 1.1, 0.16), CF(s * (0.55 + big * 0.41), -2.1, -0.1) * A(0.4, 0, 0), AMBER, NEON),
		}
		for i = -1, 1 do
			add(parts, B(V(0.24, 0.3, 0.75), CF(s * 0.6 + i * big * 0.34, -3.75, -0.35 - big * 0.7) * A(-0.4, 0, 0), BRIGHT, NEON))
		end
		table.insert(rig, J(v[1], "body", V(s * 1.7, -0.3, v[3]), parts))
	end
	return rig
end

function specs.ringer()
	-- the bell that serves it for a hood and head
	local head = {
		E(V(2.6, 1.9, 2.5), V(0, 1.5, 0), BRONZE, METAL),
		B(V(2.5, 1.4, 2.3), V(0, 0.8, 0), BRONZE, METAL),
		B(V(3.2, 0.34, 2.9), V(0, 0.06, 0), GOLD, METAL),
		B(V(2.75, 0.22, 2.55), V(0, 1.42, 0), GOLD, METAL),
		B(V(0.5, 0.7, 0.5), V(0, 2.65, 0), GOLD, METAL),
		B(V(0.9, 0.22, 0.3), V(0, 3, 0), GOLD, METAL),
		-- the dark face under it
		E(V(1.9, 1.5, 1.4), V(0, -0.5, -0.3), VOID, SMOOTH),
		B(V(0.46, 0.22, 0.12), CF(-0.38, -0.42, -1.02) * A(0, 0, -0.4), BRIGHT, NEON),
		B(V(0.46, 0.22, 0.12), CF(0.38, -0.42, -1.02) * A(0, 0, 0.4), BRIGHT, NEON),
		-- the mark on its brow
		E(V(0.6, 0.6, 0.12), V(0, 0.98, -1.2), BRIGHT, NEON, { light = true }),
		B(V(0.6, 0.36, 0.12), V(0, 0.76, -1.2), BRIGHT, NEON),
		B(V(0.84, 0.12, 0.12), V(0, 0.56, -1.2), BRIGHT, NEON),
	}
	local body = {
		B(V(2.3, 1.6, 1.5), V(0, 0.3, 0), CLOTH, FABRIC),
		B(V(2.7, 0.3, 1.8), V(0, 1.05, 0), GOLD, METAL),
		B(V(0.75, 0.75, 0.2), CF(0, 0.45, -0.85) * DIAMOND, GOLD, METAL),
		B(V(0.4, 0.4, 0.12), CF(0, 0.45, -0.98) * DIAMOND, BRIGHT, NEON),
	}
	-- ragged layers, tapering to a point
	for layer, v in { { -0.7, 2.5 }, { -1.7, 1.85 }, { -2.6, 1.15 } } do
		local y, wide = v[1], v[2]
		add(body, B(V(wide, 1.1, wide * 0.6), V(0, y, 0), CLOTH:Lerp(VOID, layer * 0.2), FABRIC))
		for i = -1, 1 do
			add(body,
				B(V(wide * 0.3, wide * 0.3, 0.16), CF(i * wide * 0.34, y - 0.55, -wide * 0.3) * DIAMOND, CLOTH:Lerp(VOID, layer * 0.2), FABRIC),
				B(V(wide * 0.3, wide * 0.3, 0.16), CF(i * wide * 0.34, y - 0.55, wide * 0.3) * DIAMOND, CLOTH:Lerp(VOID, layer * 0.24), FABRIC)
			)
		end
		add(body, B(V(wide + 0.1, 0.12, wide * 0.62), V(0, y + 0.55, 0), GOLD, METAL))
	end
	add(body, B(V(0.5, 1.1, 0.5), CF(0, -3.5, 0) * A(0, pi / 4, 0), VOID, FABRIC))
	local rig = {
		J("body", nil, V(0, 5, 0), body),
		J("head", "body", V(0, 1.9, 0), head),
	}
	for _, v in { { "armL", -1 }, { "armR", 1 } } do
		local s = v[2]
		-- a curved horn of an arm
		table.insert(rig, J(v[1], "body", V(s * 1.3, 0.7, 0), {
			B(V(1.3, 0.75, 0.9), CF(s * 0.55, 0.15, 0) * A(0, 0, s * 0.3), CLOTH, FABRIC),
			B(V(0.6, 1.5, 0.6), CF(s * 1.3, 0.75, 0) * A(0, 0, -s * 0.55), C(112, 70, 156), SLATE),
			B(V(0.42, 1.25, 0.42), CF(s * 1.75, 1.85, 0) * A(0, 0, -s * 0.12), C(128, 82, 172), SLATE),
			B(V(0.28, 0.8, 0.28), CF(s * 1.65, 2.75, 0) * A(0, 0, s * 0.45), GOLD, METAL),
		}))
		local chain = {}
		for i = 0, 5 do
			table.insert(chain, B(V(0.12, 0.3, 0.2 - (i % 2) * 0.12), V(0, -i * 0.34, 0), C(60, 50, 74), METAL))
		end
		for i, y in { -2.15, -3.4 } do
			local size = 1.05 - (i - 1) * 0.2
			add(chain,
				B(V(size * 0.7, size * 0.7, size * 0.7), V(0, y, 0), BRONZE, METAL),
				B(V(size, size * 0.2, size), V(0, y - size * 0.4, 0), GOLD, METAL),
				E(V(size * 0.34, size * 0.34, size * 0.34), V(0, y - size * 0.62, 0), BRIGHT, NEON)
			)
		end
		table.insert(rig, J(if s < 0 then "chainL" else "chainR", v[1], V(s * 1.5, 0.35, -0.1), chain))
	end
	return rig
end

CryptMonsters.specs = specs

-- Height of the name label above each.
CryptMonsters.barHeight = { sprite = 6.8, pebble = 6, stalker = 5.4, sentry = 8.8, warden = 9.4, ringer = 10.6 }

-- `m`: t, seed, walk, stride. `state`, `pose` (the move being wound up), `progress`, `since`.
function CryptMonsters.pose(kind: string, m, state: string, pose: string?, progress: number, since: number): (CFrame, { [string]: CFrame })
	local angles: { [string]: CFrame } = {}
	local offset = CFrame.identity
	local t, walk, stride = m.t + m.seed, m.walk, m.stride
	local charge = if state == "windup" then clamp(progress * 1.4, 0, 1) else 0
	local strike = if state == "recover" then clamp(1 - (since - 0.3) * 1.8, 0, 1) else 0
	local shake = sin(t * 45) * 0.05 * charge
	local reeling = state == "staggered"
	local rock = if reeling then sin(t * 13) * 0.2 else 0

	if kind == "sprite" then
		offset = CF(0, sin(t * 2.4) * 0.35 + charge * 0.7 - strike * 0.5 - (if reeling then 1.8 else 0), 0)
		angles.core = A(-0.2 * walk - 0.3 * strike, sin(t * 1.3) * 0.2 * (1 - charge) + shake, rock)
		angles.ring = A(0.35 + sin(t * 1.1) * 0.12, t * (1.3 + charge * 7), 0.2)
		-- its stones draw in as it gathers, then fly wide
		angles.orbit = A(0, -t * (0.9 + charge * 5), sin(t * 0.8) * 0.15)

	elseif kind == "sentry" then
		offset = CF(0, sin(t * 1.7) * 0.3 + charge * 0.6 - (if reeling then 2 else 0), 0)
		angles.core = A(-0.15 * walk + shake, sin(t * 0.9) * 0.18 * (1 - charge), rock)
		angles.ring = CF(0, 0, -charge * 1.1 + strike * 0.6) * A(0, 0, t * (0.5 + charge * 4))
		angles.shard = CF(0, sin(t * 2.6) * 0.18 - charge * 0.5, 0) * A(0, t * 1.2, 0)

	elseif kind == "ringer" then
		local sway = sin(t * 1.6)
		offset = CF(0, sin(t * 2) * 0.35 + charge * 1.4 - strike * 0.9 - (if reeling then 1.6 else 0), 0)
		angles.body = A(-0.14 * walk + charge * 0.18 - strike * 0.3 + shake, sway * 0.08, rock)
		-- the bell tips back as it gathers, then tolls side to side
		angles.head = A(charge * 0.35, 0, sin(t * 17) * 0.3 * strike + shake)
		angles.armL = A(0, 0, -charge * 0.55 + strike * 0.3 + sway * 0.06)
		angles.armR = A(0, 0, charge * 0.55 - strike * 0.3 + sway * 0.06)
		angles.chainL = A(walk * 0.5 + sin(t * 2.3) * 0.18 + sin(t * 13) * 0.5 * strike, 0, -charge * 0.9 + sin(t * 1.9) * 0.1)
		angles.chainR = A(walk * 0.5 + sin(t * 2.3 + 1.7) * 0.18 - sin(t * 13) * 0.5 * strike, 0, charge * 0.9 - sin(t * 1.9) * 0.1)

	elseif kind == "pebble" then
		local step = sin(stride * 1.1) * walk
		offset = CF(0, abs(cos(stride * 1.1)) * 0.22 * walk - charge * 0.35 - (if reeling then 0.5 else 0), 0)
		angles.body = A(charge * 0.22 - strike * 0.4 + shake, 0, step * 0.12 + rock + sin(t * 1.8) * 0.025)
		-- both fists high, then down together
		local lift = charge * 2.75 - strike * 0.2 + (if state == "recover" then strike * 1.1 else 0)
		angles.armL = A(lift - step * 0.5, 0, -0.06 - sin(t * 2) * 0.04)
		angles.armR = A(lift + step * 0.5, 0, 0.06 + sin(t * 2) * 0.04)
		angles.legL, angles.legR = A(step * 0.6, 0, 0), A(-step * 0.6, 0, 0)

	elseif kind == "stalker" then
		local step = sin(stride * 1.3) * 0.6 * walk
		local lunge = if state == "recover" then clamp(1 - since * 3, 0, 1) else 0
		-- it flattens to the floor before it springs
		offset = CF(0, abs(sin(stride * 1.3)) * 0.12 * walk - charge * 0.45 - (if reeling then 0.6 else 0), 0)
		angles.body = A(charge * 0.14 - lunge * 0.2 + shake, sin(stride * 1.3) * 0.07 * walk, rock)
		angles.head = A(-charge * 0.2 + lunge * 0.35, sin(t * 0.9) * 0.2 * (1 - charge), 0)
		angles.tail = A(charge * 0.45 - lunge * 0.2, sin(t * 2.2 + stride) * (0.18 + 0.15 * walk) + shake * 3, 0)
		angles.tail2 = A(charge * 0.5, sin(t * 2.2 + stride - 1) * 0.3, 0)
		angles.legFL, angles.legBR = A(step - lunge * 0.9 + charge * 0.35, 0, 0), A(step + lunge * 0.9 - charge * 0.3, 0, 0)
		angles.legFR, angles.legBL = A(-step - lunge * 0.9 + charge * 0.35, 0, 0), A(-step + lunge * 0.9 - charge * 0.3, 0, 0)

	elseif kind == "warden" then
		local step = sin(stride * 0.6) * 0.5 * walk
		offset = CF(0, abs(cos(stride * 0.6)) * 0.2 * walk - (if reeling then 1 else 0), 0)
		-- winds its shoulders one way, rakes across the other
		local twist = -0.5 * charge + 0.55 * strike
		angles.body = A(charge * 0.08 - strike * 0.06, twist, rock * 0.6 + sin(t * 1.4) * 0.015)
		angles.head = A(sin(t * 1.2) * 0.05 - charge * 0.15 - (if reeling then 0.45 else 0), twist * 0.6 + sin(t * 0.7) * 0.15 * (1 - charge), 0)
		angles.jaw = A(-0.08 - charge * 0.5 - strike * 0.3 - sin(t * 2) * 0.04, 0, 0)
		angles.tail = A(0, sin(t * 1.7) * 0.3 - twist, 0)
		angles.legFL, angles.legBR = A(step, 0, 0), A(step, 0, 0)
		angles.legFR = A(-step + charge * 1.15 + strike * 0.3, -charge * 0.7 + strike * 1.1, charge * 0.25)
		angles.legBL = A(-step, 0, 0)
	end

	if state == "dead" then
		local e = clamp(since / 0.6, 0, 1)
		offset = CF(0, -e * 2.4, 0) * A(e * 0.5, 0, e * 0.6)
	end
	return offset, angles
end

return CryptMonsters
