-- The dungeon guardians and their bosses, built from parts, and how each one moves and winds up.
-- Rig space: feet at y = 0, facing -Z.
local Monsters = {}

local V = Vector3.new
local C = Color3.fromRGB
local A, CF = CFrame.Angles, CFrame.new
local sin, abs, clamp = math.sin, math.abs, math.clamp

local SMOOTH, NEON, METAL = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Metal
local SLATE, WOOD, FABRIC, GRASS = Enum.Material.Slate, Enum.Material.Wood, Enum.Material.Fabric, Enum.Material.Grass

local function J(name, parent, pivot, parts)
	return { name = name, parent = parent, pivot = pivot, parts = parts }
end

local function B(size, offset, color, material)
	return { size = size, offset = offset, color = color, mat = material or SMOOTH }
end

local function E(size, offset, color, material, extra)
	local spec = extra or {}
	spec.size, spec.offset, spec.color, spec.mat, spec.round = size, offset, color, material or SMOOTH, true
	return spec
end

-- An upright drum.
local function D(height: number, width: number, offset: Vector3, color: Color3, material: Enum.Material?)
	return { size = V(height, width, width), offset = CF(offset) * A(0, 0, math.pi / 2), color = color, mat = material or SMOOTH, shape = Enum.PartType.Cylinder }
end

local function add(list, ...)
	for _, item in { ... } do
		table.insert(list, item)
	end
	return list
end

local specs = {}

---------------------------------------------------------------- Bellkeeper's Crypt
function specs.bellbat()
	local hide, inner, bronze, glow = C(78, 62, 104), C(150, 100, 140), C(184, 134, 64), C(236, 150, 255)
	local body = {
		E(V(1.5, 1.5, 1.3), V(0, 0.2, 0), hide),
		E(V(0.3, 0.36, 0.12), V(-0.3, 0.34, -0.62), glow, NEON),
		E(V(0.3, 0.36, 0.12), V(0.3, 0.34, -0.62), glow, NEON),
		E(V(0.2, 0.12, 0.1), V(0, 0.02, -0.66), C(40, 28, 52)),
		-- the bell it carries
		D(0.9, 1.2, V(0, -0.85, 0), bronze, METAL),
		E(V(1.2, 0.8, 1.2), V(0, -0.45, 0), bronze, METAL),
		D(0.22, 1.6, V(0, -1.35, 0), C(214, 170, 90), METAL),
		E(V(0.4, 0.4, 0.4), V(0, -1.65, 0), C(214, 170, 90), METAL),
	}
	for _, s in { -1, 1 } do
		local ear = CF(s * 0.62, 1.15, 0) * A(0, 0, -s * 0.45)
		add(body, E(V(0.7, 1.15, 0.24), ear, hide), E(V(0.42, 0.72, 0.1), ear * CF(0, -0.05, -0.12), inner))
	end
	local rig = { J("body", nil, V(0, 4.2, 0), body) }
	for _, v in { { "wingL", -1 }, { "wingR", 1 } } do
		local s = v[2]
		local parts = {
			B(V(1.9, 0.16, 0.18), CF(s * 0.95, 0.12, -0.3) * A(0, 0, s * 0.16), hide),
			B(V(1.7, 0.08, 0.9), CF(s * 0.9, 0.02, 0.1) * A(0, 0, s * 0.12), C(104, 74, 128), FABRIC),
		}
		for i = 0, 2 do
			add(parts, E(V(0.55, 0.08, 0.7), V(s * (0.45 + i * 0.6), -0.04 + i * 0.1, 0.52), C(104, 74, 128), FABRIC))
		end
		table.insert(rig, J(v[1], "body", V(s * 0.65, 0.3, 0), parts))
	end
	return rig
end

function specs.stoneling()
	local stone, pale, band, glow = C(112, 104, 128), C(140, 132, 156), C(196, 156, 92), C(190, 120, 255)
	local rig = {
		J("hips", nil, V(0, 1.4, 0), { B(V(1.8, 0.7, 1.3), V(0, 0, 0), stone, SLATE) }),
		J("torso", "hips", V(0, 0.3, 0), {
			B(V(2.5, 1.8, 1.8), V(0, 0.9, 0), pale, SLATE),
			B(V(2.62, 0.3, 1.92), V(0, 0.2, 0), band, METAL),
			B(V(1.1, 0.9, 0.2), CF(0, 1, -0.96) * A(0, 0, math.pi / 4), band, METAL),
		}),
		J("head", "torso", V(0, 1.85, -0.15), {
			B(V(1.6, 0.6, 1.4), V(0, 0.28, 0), stone, SLATE),
			B(V(1.2, 0.34, 1.15), V(0, 0.72, 0.06), pale, SLATE),
			B(V(0.75, 0.34, 1.0), CF(0.06, 1.04, 0.12) * A(0, 0.4, 0.12), stone, SLATE),
			B(V(0.24, 0.66, 0.12), V(0, 0.34, -0.72), glow, NEON),
		}),
	}
	for _, v in { { "armL", -1 }, { "armR", 1 } } do
		local s = v[2]
		table.insert(rig, J(v[1], "torso", V(s * 1.55, 1.5, 0), {
			B(V(1.1, 0.8, 1.2), V(s * 0.1, 0, 0), stone, SLATE),
			B(V(0.7, 1.1, 0.75), V(s * 0.15, -0.8, 0), pale, SLATE),
			B(V(1.05, 0.95, 1.15), V(s * 0.2, -1.75, -0.1), stone, SLATE),
			B(V(1.12, 0.22, 1.22), V(s * 0.2, -1.35, -0.1), band, METAL),
		}))
	end
	for _, v in { { "legL", -1 }, { "legR", 1 } } do
		local s = v[2]
		table.insert(rig, J(v[1], "hips", V(s * 0.6, -0.2, 0), {
			B(V(0.8, 0.9, 0.9), V(0, -0.45, 0), pale, SLATE),
			B(V(1.0, 0.45, 1.3), V(0, -0.98, -0.15), stone, SLATE),
		}))
	end
	return rig
end

function specs.bellkeeper()
	local stone, pale, bronze, gold, cloth, glow = C(108, 100, 128), C(140, 130, 156), C(164, 112, 56), C(212, 168, 86), C(94, 54, 130), C(188, 110, 255)
	local torso = {
		-- the cracked bell that is its body
		D(1.3, 7.4, V(0, 0.8, 0), gold, METAL),
		D(3.4, 6.6, V(0, 3, 0), bronze, METAL),
		E(V(6.6, 4.2, 6.6), V(0, 4.6, 0), bronze, METAL),
		D(0.5, 6.9, V(0, 4.3, 0), gold, METAL),
		D(0.6, 2.4, V(0, 6.8, 0), gold, METAL),
		E(V(6, 2, 6), V(0, 0.2, 0), glow, Enum.Material.ForceField),
		E(V(2.4, 0.8, 0.5), V(0, 0.55, -3.6), glow, NEON, { light = true }),
		B(V(0.26, 2.4, 0.3), CF(-0.6, 4.6, -3.18) * A(-0.2, 0, 0.45), C(40, 24, 56), SLATE),
		B(V(0.26, 1.7, 0.3), CF(-0.25, 3.0, -3.34) * A(0, 0, -0.5), C(40, 24, 56), SLATE),
		B(V(0.2, 1.2, 0.3), CF(-0.62, 2.0, -3.34) * A(0, 0, 0.3), glow, NEON),
		B(V(1.5, 1.5, 0.3), CF(1.3, 3.2, -3.2) * A(0, -0.38, math.pi / 4), gold, METAL),
		B(V(0.5, 1.9, 0.34), CF(1.34, 3.2, -3.28) * A(0, -0.38, 0), gold, METAL),
	}
	local rig = {
		J("hips", nil, V(0, 4, 0), { B(V(3.6, 1.2, 2.6), V(0, 0, 0), stone, SLATE), D(0.9, 2.2, V(0, 0.7, 0), pale, SLATE) }),
		J("torso", "hips", V(0, 0.5, 0), torso),
		J("head", "torso", V(0, 7.2, 0), {
			B(V(0.5, 1.6, 0.6), V(-0.8, 0.7, 0), bronze, METAL),
			B(V(0.5, 1.6, 0.6), V(0.8, 0.7, 0), bronze, METAL),
			B(V(2.1, 0.55, 0.6), V(0, 1.55, 0), bronze, METAL),
		}),
	}
	for _, v in { { "armL", -1 }, { "armR", 1 } } do
		local s = v[2]
		table.insert(rig, J(v[1], "torso", V(s * 3.8, 4.2, 0), {
			B(V(2.6, 2, 3), CF(s * 0.4, 0.5, 0) * A(0, 0, -s * 0.25), pale, SLATE),
			B(V(2.75, 0.4, 3.15), CF(s * 0.4, -0.45, 0) * A(0, 0, -s * 0.25), gold, METAL),
			B(V(0.2, 3.4, 1.9), V(s * 1.75, -1.4, 0), cloth, FABRIC),
			B(V(0.25, 0.9, 0.9), CF(s * 1.82, -1.2, 0) * A(math.pi / 4, 0, 0), gold, METAL),
			B(V(1.2, 2.2, 1.4), V(s * 0.3, -1.6, 0), stone, SLATE),
			B(V(2.1, 2, 2.3), V(s * 0.4, -3.4, -0.2), pale, SLATE),
			B(V(2.25, 0.4, 2.45), V(s * 0.4, -2.6, -0.2), gold, METAL),
		}))
	end
	for _, v in { { "legL", -1 }, { "legR", 1 } } do
		local s = v[2]
		table.insert(rig, J(v[1], "hips", V(s * 1.6, -0.4, 0), {
			B(V(1.5, 1.8, 1.7), V(0, -0.9, 0), stone, SLATE),
			D(0.8, 1.8, V(0, -1.9, 0), gold, METAL),
			B(V(2.3, 1.6, 2.9), V(0, -2.8, -0.2), pale, SLATE),
			B(V(2.45, 0.35, 3.05), V(0, -3.4, -0.2), gold, METAL),
		}))
	end
	return rig
end

---------------------------------------------------------------- Drowned Lantern Archive
function specs.wisp()
	local gold, amber, teal = C(186, 140, 66), C(255, 196, 96), C(110, 240, 232)
	local body = {
		D(1.3, 1.5, V(0, 0, 0), amber, NEON),
		E(V(1.9, 0.8, 1.9), V(0, 0.72, 0), gold, METAL),
		E(V(1.6, 0.7, 1.6), V(0, -0.72, 0), gold, METAL),
		D(0.4, 0.5, V(0, 1.2, 0), gold, METAL),
		E(V(0.5, 0.6, 0.5), V(0, -1.25, 0), gold, METAL),
		E(V(0.25, 0.3, 0.1), V(-0.3, 0.05, -0.76), C(40, 26, 30)),
		E(V(0.25, 0.3, 0.1), V(0.3, 0.05, -0.76), C(40, 26, 30)),
		E(V(0.9, 0.9, 0.9), V(0, 1.75, 0), teal, NEON, { light = true }),
		E(V(0.5, 1.1, 0.5), CF(0.2, 2.45, 0) * A(0, 0, -0.5), teal, NEON),
		E(V(0.3, 0.7, 0.3), CF(0.05, 3.0, 0) * A(0, 0, 0.5), teal, NEON),
	}
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		add(body, B(V(0.14, 1.4, 0.14), V(math.cos(a) * 0.76, 0, math.sin(a) * 0.76), gold, METAL))
	end
	local rig = { J("body", nil, V(0, 3.6, 0), body) }
	for _, v in { { "wingL", -1 }, { "wingR", 1 } } do
		local s = v[2]
		table.insert(rig, J(v[1], "body", V(s * 0.85, 0.2, 0), {
			E(V(0.5, 1.7, 0.1), CF(s * 0.3, -0.7, 0) * A(0, 0, s * 0.35), C(84, 190, 190), FABRIC),
			E(V(0.34, 1.0, 0.08), CF(s * 0.75, -1.7, 0) * A(0, 0, s * 0.65), teal, NEON),
		}))
	end
	return rig
end

function specs.jarcrab()
	local ceramic, wave, shell, rope, eye = C(216, 214, 200), C(84, 140, 150), C(96, 108, 78), C(140, 96, 62), C(255, 196, 70)
	local body = {
		E(V(3.8, 2.6, 3.6), V(0, 0.8, 0.1), ceramic),
		D(0.35, 3.9, V(0, 0.6, 0.1), wave),
		D(0.5, 2.2, V(0, 2.1, 0.1), ceramic),
		D(0.3, 2.5, V(0, 2.42, 0.1), rope, FABRIC),
		E(V(2.8, 1.2, 2.6), V(0, -0.45, -0.3), shell),
		E(V(0.46, 0.46, 0.3), V(-0.55, -0.3, -1.6), eye, NEON),
		E(V(0.46, 0.46, 0.3), V(0.55, -0.3, -1.6), eye, NEON),
		B(V(0.2, 1.8, 0.2), CF(0.95, 1.6, -1.45) * A(-0.3, 0, -0.5), rope, FABRIC),
	}
	for i, v in { { -0.5, 3.4, 0.25 }, { 0.3, 3.8, -0.1 }, { 0.8, 3.1, -0.35 } } do
		add(body,
			B(V(0.12, 2, 0.12), CF(v[1], v[2] - 0.3, 0.3) * A(0, 0, v[3]), C(120, 150, 80), GRASS),
			E(V(0.36, 0.9, 0.36), CF(v[1] - v[3], v[2] + 0.7, 0.3) * A(0, 0, v[3]), C(120, 80, 50), FABRIC)
		)
	end
	for i = -2, 2 do
		add(body, E(V(0.7, 0.5, 0.2), V(i * 0.7, 1.1 + (i % 2) * 0.2, -1.62 + abs(i) * 0.22), wave))
	end
	local rig = { J("body", nil, V(0, 2, 0), body) }
	for _, v in { { "armL", -1 }, { "armR", 1 } } do
		local s = v[2]
		table.insert(rig, J(v[1], "body", V(s * 1.3, -0.5, -1), {
			B(V(0.4, 0.4, 1.2), CF(s * 0.35, -0.1, -0.5) * A(0, -s * 0.5, 0), shell, SLATE),
			E(V(0.9, 0.7, 1.1), V(s * 0.75, -0.2, -1.25), C(122, 134, 90), SLATE),
			E(V(0.3, 0.3, 0.8), V(s * 0.55, -0.45, -1.8), C(164, 170, 110), SLATE),
		}))
	end
	for i, v in { { -1, -0.4 }, { -1, 0.55 }, { -1, 1.4 }, { 1, -0.4 }, { 1, 0.55 }, { 1, 1.4 } } do
		local s = v[1]
		table.insert(rig, J("leg" .. i, "body", V(s * 1.25, -0.6, v[2]), {
			B(V(1.2, 0.4, 0.45), CF(s * 0.55, -0.15, 0) * A(0, 0, -s * 0.4), shell, SLATE),
			B(V(0.38, 1.3, 0.4), CF(s * 1.15, -0.8, 0) * A(0, 0, s * 0.18), C(72, 82, 60), SLATE),
		}))
	end
	return rig
end

function specs.archivist()
	local skin, belly, deep, cream, gold, gem, glow = C(52, 108, 128), C(168, 206, 196), C(36, 76, 100), C(230, 220, 192), C(202, 160, 80), C(110, 248, 240), C(70, 220, 220)
	local torso = {
		E(V(4.6, 6, 4), V(0, 2.4, 0), skin),
		E(V(3, 4.4, 1.4), V(0, 2, -1.65), belly),
		-- the lantern heart in its chest
		B(V(1.8, 1.8, 0.5), CF(0, 3, -2.3) * A(0, 0, math.pi / 4), gold, METAL),
		E(V(1.5, 1.9, 0.8), V(0, 3, -2.45), gem, NEON, { light = true }),
		D(0.35, 4.3, V(0, 4.9, 0), gold, METAL),
	}
	for _, s in { -1, 1 } do
		add(torso,
			B(V(2, 4.2, 0.3), CF(s * 2.1, 2.6, -1.3) * A(0, s * 0.5, s * 0.2), cream, FABRIC),
			B(V(2.05, 0.5, 0.4), CF(s * 2.5, 0.75, -1.35) * A(0, s * 0.5, s * 0.2), gold, METAL),
			E(V(1.2, 1.2, 0.3), CF(s * 2.15, 2.7, -1.52) * A(0, s * 0.5, 0), deep),
			E(V(0.9, 0.9, 0.3), V(s * 1.5, 4.6, -1.75), C(150, 70, 56), WOOD),
			D(1.1, 0.55, V(s * 2.6, -0.1, -1.6), C(160, 100, 70), FABRIC)
		)
	end
	local head = {
		E(V(3.8, 2.7, 3.6), V(0, 1.2, -0.2), skin),
		E(V(3, 1.2, 2.2), V(0, 0.5, -1), belly),
		E(V(0.8, 0.8, 0.3), V(-1.05, 1.7, -1.75), glow, NEON),
		E(V(0.8, 0.8, 0.3), V(1.05, 1.7, -1.75), glow, NEON),
		E(V(0.22, 0.14, 0.1), V(-0.3, 1.05, -2.05), deep),
		E(V(0.22, 0.14, 0.1), V(0.3, 1.05, -2.05), deep),
		B(V(1.6, 0.14, 0.2), V(0, 0.45, -2.08), deep),
	}
	-- the headdress of scroll cases
	for i = -2, 2 do
		local cf = CF(0, 1.4, 0.4) * A(0, 0, -i * 0.66) * CF(0, 2.7, 0)
		add(head,
			B(V(1.25, 2.1, 0.9), cf, cream, SMOOTH),
			B(V(1.4, 0.4, 1.05), cf * CF(0, 1.1, 0), gold, METAL),
			B(V(1.4, 0.3, 1.05), cf * CF(0, -0.95, 0), gold, METAL),
			E(V(0.7, 0.9, 0.2), cf * CF(0, 0.1, -0.48), deep)
		)
	end
	for _, s in { -1, 1 } do
		add(head,
			B(V(0.12, 1.6, 0.12), V(s * 2.1, 0.8, -0.6), deep, FABRIC),
			D(0.9, 0.5, V(s * 2.1, -0.25, -0.6), C(160, 100, 70), FABRIC),
			E(V(0.3, 1.9, 0.3), CF(s * 1.5, 0.3, -1.2) * A(0, 0, s * 0.25), deep)
		)
	end
	local rig = {
		J("hips", nil, V(0, 2.4, 0), { E(V(4.2, 2.2, 3.8), V(0, 0.2, 0), skin) }),
		J("torso", "hips", V(0, 0.3, 0), torso),
		J("head", "torso", V(0, 5.2, -0.2), head),
		J("tail", "hips", V(0, -0.4, 1.6), { E(V(2.4, 1.8, 4), V(0, -0.2, 1.6), skin) }),
		J("tail2", "tail", V(0, 0, 3.4), { E(V(1.8, 1.6, 3.4), CF(0, 0.6, 1) * A(-0.55, 0, 0), deep) }),
		J("tail3", "tail2", V(0, 1.4, 2.2), { E(V(1.3, 3.2, 1.4), CF(0, 1.3, 0.3) * A(0.1, 0, 0), glow, Enum.Material.Glass), E(V(0.9, 1.5, 1.5), CF(0, 3.1, -0.3) * A(-0.8, 0, 0), gem, NEON) }),
	}
	for _, v in { { "armL", -1 }, { "armR", 1 } } do
		local s = v[2]
		table.insert(rig, J(v[1], "torso", V(s * 2.3, 3.6, -0.4), {
			E(V(1.4, 3.2, 1.4), CF(s * 0.3, -1.2, -0.1) * A(0.2, 0, s * 0.18), skin),
			E(V(1.1, 2.8, 1.1), V(s * 0.55, -3.3, -0.9), deep),
			E(V(1.9, 0.6, 2), V(s * 0.6, -4.7, -1.4), skin),
			B(V(1.5, 0.35, 1.5), V(s * 0.5, -3.9, -1), gold, METAL),
		}))
	end
	for _, v in { { "legL", -1 }, { "legR", 1 } } do
		local s = v[2]
		table.insert(rig, J(v[1], "hips", V(s * 1.8, 0, 0.2), {
			E(V(1.8, 2.6, 2.2), V(s * 0.3, -0.7, 0), skin),
			E(V(2.2, 0.7, 2.8), V(s * 0.4, -2.0, -0.7), deep),
		}))
	end
	return rig
end

---------------------------------------------------------------- Rainwood Rootvault
function specs.sporeling()
	local stem, cap, spot, root, eye = C(232, 220, 194), C(170, 122, 182), C(248, 236, 244), C(116, 84, 58), C(255, 214, 90)
	local body = {
		E(V(2.2, 2.2, 1.9), V(0, 0, 0), stem),
		E(V(0.34, 0.56, 0.16), V(-0.42, 0.14, -0.96), eye, NEON),
		E(V(0.34, 0.56, 0.16), V(0.42, 0.14, -0.96), eye, NEON),
		E(V(4, 2.2, 4), V(0, 1.45, 0), cap),
		E(V(3.6, 0.6, 3.6), V(0, 0.9, 0), C(220, 196, 200)),
		B(V(0.12, 0.6, 0.12), V(0, 2.75, 0), C(100, 150, 60)),
		E(V(0.7, 0.16, 0.36), CF(-0.32, 3.05, 0) * A(0, 0, -0.5), C(130, 196, 70)),
		E(V(0.7, 0.16, 0.36), CF(0.32, 3.05, 0) * A(0, 0, 0.5), C(130, 196, 70)),
	}
	for _, v in { { -1.1, 2.1, -0.95 }, { 0.5, 2.45, -0.7 }, { 1.45, 1.75, -0.6 }, { -0.3, 2.3, 0.95 }, { 1.0, 2.1, 0.9 }, { -1.5, 1.8, 0.4 } } do
		add(body, E(V(0.6, 0.3, 0.6), V(v[1], v[2], v[3]), spot))
	end
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		add(body, E(V(0.3, 0.9, 0.3), CF(math.cos(a) * 0.8, -0.9, math.sin(a) * 0.7) * A(math.sin(a) * -0.4, 0, math.cos(a) * 0.4), C(210, 206, 170), GRASS))
	end
	local rig = { J("body", nil, V(0, 2, 0), body) }
	for _, v in { { "legL", -1 }, { "legR", 1 } } do
		table.insert(rig, J(v[1], "body", V(v[2] * 0.62, -0.9, 0), {
			E(V(0.75, 1.0, 0.8), V(0, -0.45, 0), root, WOOD),
			E(V(0.95, 0.4, 1.2), V(0, -0.9, -0.2), root, WOOD),
		}))
	end
	return rig
end

function specs.rootling()
	local bark, pale, leaf, eye = C(122, 88, 62), C(160, 122, 86), C(118, 168, 74), C(255, 200, 80)
	local function branch(list, from: Vector3, to: Vector3, thick: number)
		add(list, B(V(thick, thick, (to - from).Magnitude + thick * 0.5), CFrame.lookAt((from + to) / 2, to), bark, WOOD))
	end
	local function leaves(list, at: Vector3, s: number)
		add(list,
			E(V(0.8, 0.18, 0.45) * s, CF(at + V(0.3, 0.1, 0)) * A(0, 0, 0.45), leaf, GRASS),
			E(V(0.8, 0.18, 0.45) * s, CF(at + V(-0.3, 0.05, 0)) * A(0, 0, -0.35), C(146, 194, 86), GRASS)
		)
	end
	local head = {
		E(V(2.2, 2, 1.9), V(0, 0.6, 0), pale, WOOD),
		D(0.4, 1.3, V(0, 0, 0), bark, WOOD),
		E(V(1.15, 1.15, 0.5), V(0, 0.65, -0.86), bark, WOOD),
		E(V(0.66, 0.66, 0.36), V(0, 0.65, -1.02), eye, NEON, { light = true }),
	}
	for _, s in { -1, 1 } do
		branch(head, V(s * 0.6, 1.3, 0), V(s * 1.2, 2.7, 0), 0.34)
		branch(head, V(s * 1.2, 2.7, 0), V(s * 1.05, 3.7, -0.2), 0.24)
		branch(head, V(s * 1.0, 2.2, 0), V(s * 2.1, 2.7, 0.2), 0.22)
		leaves(head, V(s * 1.05, 3.85, -0.2), 1.1)
		leaves(head, V(s * 2.2, 2.8, 0.2), 0.9)
	end
	local rig = {
		J("hips", nil, V(0, 2, 0), { E(V(1.6, 1.3, 1.5), V(0, 0, 0), bark, WOOD), E(V(1.7, 0.5, 1.6), V(0, -0.3, 0), leaf, GRASS) }),
		J("head", "hips", V(0, 0.6, 0), head),
	}
	for _, v in { { "armL", -1 }, { "armR", 1 } } do
		local s = v[2]
		local parts = {}
		branch(parts, V(0, 0, 0), V(s * 1.3, -0.4, -0.2), 0.34)
		branch(parts, V(s * 1.3, -0.4, -0.2), V(s * 1.7, -1.4, -0.7), 0.24)
		leaves(parts, V(s * 1.75, -1.5, -0.75), 0.7)
		table.insert(rig, J(v[1], "hips", V(s * 0.75, 0.4, 0), parts))
	end
	for _, v in { { "legFL", -1, -1 }, { "legFR", 1, -1 }, { "legBL", -1, 1 }, { "legBR", 1, 1 } } do
		local parts = {}
		branch(parts, V(0, 0, 0), V(v[2] * 0.9, -0.3, v[3] * 0.6), 0.45)
		branch(parts, V(v[2] * 0.9, -0.3, v[3] * 0.6), V(v[2] * 1.15, -1.95, v[3] * 0.85), 0.32)
		table.insert(rig, J(v[1], "hips", V(v[2] * 0.45, -0.1, v[3] * 0.4), parts))
	end
	return rig
end

function specs.stag()
	local bark, pale, moss, deep, glow, gold, stone = C(116, 86, 60), C(152, 118, 82), C(94, 136, 58), C(70, 104, 46), C(150, 255, 130), C(196, 160, 84), C(108, 100, 88)
	local function branch(list, from: Vector3, to: Vector3, thick: number, color: Color3?)
		add(list, B(V(thick, thick, (to - from).Magnitude + thick * 0.6), CFrame.lookAt((from + to) / 2, to), color or bark, WOOD))
	end
	local function clump(list, at: Vector3, s: number, color: Color3?)
		add(list, E(V(1.5, 0.9, 1.5) * s, at, color or moss, GRASS))
	end
	local body = {
		E(V(5.4, 5, 8.6), V(0, 0, 0.4), bark, WOOD),
		E(V(5.8, 5.4, 4), V(0, 0.4, -2.4), pale, WOOD),
		-- the heart crystal in its chest
		B(V(2.2, 2.2, 0.7), CF(0, -0.2, -4.3) * A(0, 0, math.pi / 4), gold, METAL),
		E(V(1.9, 2.4, 1.2), V(0, -0.2, -4.45), glow, NEON, { light = true }),
	}
	for _, v in { { 0, 2.9, -2.2, 2.6 }, { -1.6, 2.6, -0.8, 2 }, { 1.6, 2.5, 0, 2.2 }, { 0, 2.8, 1.6, 2.4 }, { -1.4, 2.2, 3, 1.8 }, { 1.2, 2.3, 3.4, 1.6 }, { -2.7, 1.2, -2.6, 1.6 }, { 2.7, 1.2, -2.6, 1.6 } } do
		clump(body, V(v[1], v[2], v[3]), v[4])
	end
	for i = 0, 11 do
		local s, z = if i % 2 == 0 then -1 else 1, -3.6 + (i // 2) * 1.5
		add(body, E(V(0.5, 1.8 + (i % 3) * 0.5, 0.8), CF(s * 2.75, 0.2, z) * A(0, 0, s * 0.2), deep, GRASS))
	end
	local head = {
		E(V(2.4, 4, 2.6), CF(0, 1.2, -0.3) * A(-0.5, 0, 0), bark, WOOD),
		E(V(2.6, 2.4, 3), V(0, 3, -1.6), pale, WOOD),
		E(V(1.5, 1.2, 2), V(0, 2.4, -3.1), bark, WOOD),
		E(V(0.6, 0.4, 0.4), V(0, 2.6, -4.05), C(48, 34, 26)),
		E(V(0.55, 0.34, 0.2), V(-0.95, 3.3, -2.95), glow, NEON),
		E(V(0.55, 0.34, 0.2), V(0.95, 3.3, -2.95), glow, NEON),
	}
	clump(head, V(0, 4.2, -1.4), 1.3)
	clump(head, V(0, 1.2, -1.4), 1.6, deep)
	for _, s in { -1, 1 } do
		add(head, E(V(1.7, 0.8, 0.4), CF(s * 1.9, 3.6, -0.8) * A(0, 0, s * 0.5), pale, WOOD))
		local root, mid, high, tip = V(s * 0.8, 4.1, -1.2), V(s * 2.6, 5.8, -0.8), V(s * 4.6, 6.6, -0.6), V(s * 5.8, 8.2, -0.9)
		branch(head, root, mid, 0.85)
		branch(head, mid, high, 0.65)
		branch(head, high, tip, 0.45)
		branch(head, mid, V(s * 2.4, 8.4, -0.6), 0.5)
		branch(head, V(s * 2.4, 8.4, -0.6), V(s * 3.4, 9.4, -0.9), 0.34)
		branch(head, high, V(s * 6.4, 6.4, -0.4), 0.4)
		branch(head, V(s * 1.5, 4.8, -1.1), V(s * 1.6, 6.4, -2.2), 0.4)
		for _, at in { V(s * 4.4, 6, -0.6), V(s * 6, 6, -0.4), V(s * 2.9, 5.4, -0.8) } do
			add(head, E(V(0.6, 2.2, 0.6), at - V(0, 0.9, 0), moss, GRASS))
		end
		clump(head, tip, 0.8)
		clump(head, V(s * 3.4, 9.4, -0.9), 0.7)
	end
	local rig = {
		J("body", nil, V(0, 7, 0), body),
		J("head", "body", V(0, 0.8, -3.6), head),
		J("tail", "body", V(0, 0.8, 4.4), { E(V(1.4, 2.2, 1.2), CF(0, 0.2, 0.3) * A(0.6, 0, 0), deep, GRASS) }),
	}
	for _, v in { { "legFL", -1, -2.4 }, { "legFR", 1, -2.4 }, { "legBL", -1, 3 }, { "legBR", 1, 3 } } do
		table.insert(rig, J(v[1], "body", V(v[2] * 2.1, -1.2, v[3]), {
			E(V(1.8, 3.4, 2.1), V(0, -1.2, 0), bark, WOOD),
			B(V(1.2, 2.8, 1.3), V(0, -3.6, 0.1), pale, WOOD),
			E(V(1.9, 1.3, 2), V(0, -4.5, 0), moss, GRASS),
			B(V(1.7, 0.8, 2), V(0, -5.4, -0.2), stone, SLATE),
		}))
	end
	return rig
end

Monsters.specs = specs

-- How high the health bar floats.
Monsters.barHeight = { bellbat = 7, stoneling = 5.6, wisp = 7.6, jarcrab = 7.4, sporeling = 6.2, rootling = 7.4 }

-- `m`: t, seed, walk, stride. `state`, `pose` (the move being wound up), `progress`, `since`.
function Monsters.pose(kind: string, m, state: string, pose: string?, progress: number, since: number): (CFrame, { [string]: CFrame })
	local angles: { [string]: CFrame } = {}
	local offset = CFrame.identity
	local t, walk, stride = m.t + m.seed, m.walk, m.stride
	local charge = if state == "windup" then clamp(progress * 1.4, 0, 1) else 0
	-- how hard it is still following through after a blow
	local strike = if state == "recover" then clamp(1 - (since - 0.3) * 1.8, 0, 1) else 0
	local shake = sin(t * 45) * 0.05 * charge
	local reeling = state == "staggered"

	if kind == "bellbat" or kind == "wisp" then
		offset = CF(0, sin(t * 2.6) * 0.45 + charge * 0.8 - strike * 1.2 - (if reeling then 2 else 0), 0)
		angles.body = A(-0.25 * walk - 0.3 * strike, shake, if reeling then sin(t * 14) * 0.25 else sin(t * 1.4) * 0.08)
		if kind == "bellbat" then
			local flap = sin(t * (9 + charge * 8)) * 0.55
			angles.wingL, angles.wingR = A(0, 0, -flap), A(0, 0, flap)
		else
			local sway = sin(t * 3) * 0.2 + walk * 0.5 + charge * 0.8
			angles.wingL, angles.wingR = A(walk * 0.5, 0, -sway), A(walk * 0.5, 0, sway)
		end

	elseif kind == "jarcrab" then
		offset = CF(0, abs(sin(stride * 1.6)) * 0.15 * walk - (if reeling then 0.6 else 0), 0)
		angles.body = A(shake, sin(stride * 0.8) * 0.08 * walk, if reeling then sin(t * 12) * 0.12 else 0)
		for i = 1, 6 do
			angles["leg" .. i] = A(sin(stride * 1.6 + i * 1.9) * 0.45 * walk, 0, sin(stride * 1.6 + i * 1.9) * 0.2 * walk)
		end
		local lift = charge * 1.1 - strike * 0.3
		angles.armL = A(lift + sin(t * 3) * 0.08, -charge * 0.5 + strike * 0.9, 0)
		angles.armR = A(lift - sin(t * 3) * 0.08, charge * 0.5 - strike * 0.9, 0)

	elseif kind == "sporeling" then
		local hop = abs(sin(stride * 0.9)) * walk
		-- It crouches as it swells, then bursts upward.
		offset = CF(0, hop * 0.9 - charge * 0.6 + strike * 1.3 - (if reeling then 0.7 else 0), 0)
		angles.body = A(-0.12 * walk + shake, 0, sin(stride * 0.9) * 0.1 * walk + (if reeling then sin(t * 12) * 0.2 else sin(t * 1.8) * 0.04))
		angles.legL, angles.legR = A(sin(stride * 0.9) * 0.7 * walk, 0, -charge * 0.3), A(-sin(stride * 0.9) * 0.7 * walk, 0, charge * 0.3)

	elseif kind == "rootling" then
		offset = CF(0, abs(sin(stride)) * 0.15 * walk - (if reeling then 0.8 else 0), 0)
		angles.head = A(charge * 0.3 - strike * 0.5 + shake, sin(t * 0.8) * 0.3 * (1 - charge), if reeling then sin(t * 9) * 0.25 else sin(t * 1.5) * 0.05)
		local raise = charge * 1.3 - strike * 0.5
		angles.armL = A(0, 0, -raise - sin(t * 2) * 0.08)
		angles.armR = A(0, 0, raise + sin(t * 2) * 0.08)
		local step = sin(stride * 1.4) * 0.5 * walk
		angles.legFL, angles.legBR = A(step, 0, 0), A(step, 0, 0)
		angles.legFR, angles.legBL = A(-step, 0, 0), A(-step, 0, 0)

	elseif kind == "stag" then
		local step = sin(stride * 0.45) * 0.55 * walk
		angles.legFL, angles.legBR = A(step, 0, 0), A(step, 0, 0)
		angles.legFR, angles.legBL = A(-step, 0, 0), A(-step, 0, 0)
		angles.tail = A(sin(t * 2) * 0.15, sin(t * 3) * 0.2, 0)
		local lift = abs(sin(stride * 0.45)) * 0.4 * walk
		local pitch, headPitch, headYaw, raise = 0, sin(t * 1.3) * 0.05, sin(t * 0.7) * 0.15 * (1 - charge), 0
		if pose == "sweep" then
			headYaw = -1.1 * charge + 1.3 * strike
			headPitch = -0.35 * charge - 0.3 * strike
		elseif pose == "charge" then
			pitch = -0.08 * charge
			headPitch = -0.75 * charge - 0.7 * strike
			if state == "windup" then
				angles.legFL = A(-0.6 * abs(sin(t * 9)) * charge, 0, 0)
			elseif strike > 0 then
				local gallop = sin(t * 18) * 0.8 * strike
				angles.legFL, angles.legFR = A(gallop, 0, 0), A(gallop, 0, 0)
				angles.legBL, angles.legBR = A(-gallop, 0, 0), A(-gallop, 0, 0)
			end
		elseif pose == "cast" or pose == "ring" then
			-- Rears up, then comes down hard.
			pitch = 0.45 * charge - 0.12 * strike
			headPitch = 0.3 * charge - 0.5 * strike
			raise = 1.6 * charge - 0.6 * strike
			if state == "windup" then
				angles.legFL, angles.legFR = A(0.7 * charge, 0, 0), A(1.0 * charge, 0, 0)
				angles.legBL, angles.legBR = A(-0.45 * charge, 0, 0), A(-0.45 * charge, 0, 0)
			end
		end
		offset = CF(0, lift + raise - (if reeling then 1.6 else 0), 0)
		angles.body = A(pitch + shake * 0.5, 0, if reeling then sin(t * 7) * 0.08 else 0)
		angles.head = A(headPitch - (if reeling then 0.6 else 0), headYaw, 0)
	end

	if state == "dead" then
		local e = clamp(since / 0.6, 0, 1)
		offset = CF(0, -e * 2, 0) * A(e * 0.6, 0, e * 0.5)
	end
	return offset, angles
end

return Monsters
