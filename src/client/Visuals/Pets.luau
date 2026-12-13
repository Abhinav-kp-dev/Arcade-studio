-- The five spirit companions, built from soft rounded shapes, and how each one moves.
-- Rig space: origin at the middle of the body, facing -Z. Spirits.luau lifts that point clear
-- of the ground by the same amount the legs reach below it.
local Pets = {}

local V = Vector3.new
local C = Color3.fromRGB
local A, CF = CFrame.Angles, CFrame.new
local sin, cos, abs = math.sin, math.cos, math.abs

local SMOOTH, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon
local WOOD = Enum.Material.Wood

local function J(name, parent, pivot, parts)
	return { name = name, parent = parent, pivot = pivot, parts = parts }
end

-- A rounded shape; `offset` may be a Vector3 or a CFrame.
local function E(size, offset, color, material, extra)
	local spec = extra or {}
	spec.size, spec.offset, spec.color, spec.mat, spec.round = size, offset, color, material or SMOOTH, true
	return spec
end

local function B(size, offset, color, material)
	return { size = size, offset = offset, color = color, mat = material or SMOOTH }
end

local function add(list, ...)
	for _, item in { ... } do
		table.insert(list, item)
	end
	return list
end

-- A big bright eye: white rim, iris, pupil and a glint.
local function eyes(list, x: number, y: number, z: number, iris: Color3, s: number?)
	local k = s or 1
	for _, side in { -1, 1 } do
		add(list,
			E(V(0.34, 0.4, 0.14) * k, V(side * x, y, z), C(250, 244, 236)),
			E(V(0.28, 0.35, 0.1) * k, V(side * x, y - 0.01 * k, z - 0.05 * k), iris),
			E(V(0.16, 0.22, 0.08) * k, V(side * x, y - 0.02 * k, z - 0.09 * k), C(30, 20, 24)),
			E(V(0.09, 0.09, 0.05) * k, V(side * x + 0.06 * k, y + 0.08 * k, z - 0.13 * k), C(255, 255, 255), NEON)
		)
	end
	return list
end

-- Four legs under a body, each its own joint so it can trot.
local function legs(rig, x: number, y: number, front: number, back: number, parts)
	for _, v in { { "legFL", -x, front }, { "legFR", x, front }, { "legBL", -x, back }, { "legBR", x, back } } do
		table.insert(rig, J(v[1], "body", V(v[2], y, v[3]), parts()))
	end
end

local specs = {}

function specs.fox()
	local fur, deep, cream, dark = C(214, 112, 48), C(184, 82, 36), C(252, 232, 204), C(72, 44, 36)
	local body = {
		E(V(1.1, 1.02, 1.55), V(0, -0.05, 0.12), fur),
		E(V(0.86, 0.9, 0.56), V(0, -0.08, -0.48), cream),
		E(V(0.5, 0.42, 0.34), V(0, 0.22, -0.66), cream),
		E(V(0.7, 0.5, 1.1), V(0, 0.3, 0.2), deep),
	}
	local head = {
		E(V(1.36, 1.16, 1.12), V(0, 0.4, -0.05), fur),
		E(V(1.06, 0.6, 0.66), V(0, 0.14, -0.3), cream),
		E(V(0.46, 0.32, 0.46), V(0, 0.2, -0.64), cream),
		E(V(0.18, 0.13, 0.12), V(0, 0.3, -0.86), dark),
		E(V(0.16, 0.06, 0.06), V(0, 0.1, -0.84), C(170, 74, 74)),
		E(V(0.34, 0.5, 0.24), CF(0.06, 0.98, -0.18) * A(-0.4, 0, -0.5), deep),
		E(V(0.3, 0.42, 0.2), CF(-0.16, 0.96, -0.2) * A(-0.3, 0, 0.4), fur),
	}
	for _, s in { -1, 1 } do
		local ear = CF(s * 0.56, 1.04, 0.02) * A(0, 0, -s * 0.42)
		add(head,
			E(V(0.58, 1.0, 0.24), ear, fur),
			E(V(0.36, 0.68, 0.1), ear * CF(0, -0.04, -0.11), cream),
			E(V(0.34, 0.42, 0.26), ear * CF(0, 0.38, 0), dark),
			E(V(0.46, 0.26, 0.3), CF(s * 0.62, 0.2, -0.22) * A(0, 0, s * 0.5), cream)
		)
	end
	eyes(head, 0.31, 0.46, -0.54, C(150, 82, 34))
	local rig = {
		J("body", nil, V(0, 0, 0), body),
		J("head", "body", V(0, 0.46, -0.56), head),
		J("tail", "body", V(0, 0.05, 0.82), { E(V(0.56, 0.56, 0.9), V(0, 0.16, 0.26), fur) }),
		J("tail2", "tail", V(0, 0.34, 0.56), {
			E(V(0.92, 0.92, 1.05), V(0, 0.24, 0.3), deep),
			E(V(0.74, 0.74, 0.8), V(0, 0.55, 0.58), C(255, 150, 50)),
			E(V(0.5, 0.56, 0.52), V(0, 0.82, 0.76), C(255, 196, 80), NEON, { light = true }),
			E(V(0.24, 0.44, 0.24), V(0, 1.12, 0.84), C(255, 232, 140), NEON),
		}),
	}
	legs(rig, 0.34, -0.36, -0.36, 0.56, function()
		return { E(V(0.36, 0.66, 0.4), V(0, -0.24, 0), fur), E(V(0.34, 0.36, 0.36), V(0, -0.45, 0), dark), E(V(0.4, 0.26, 0.5), V(0, -0.56, -0.07), dark) }
	end)
	return rig
end

-- The sprout rabbit (saved as "hare").
function specs.hare()
	local fur, pale, cream, pink = C(146, 170, 108), C(170, 192, 130), C(240, 234, 212), C(226, 164, 150)
	local body = {
		E(V(1.18, 1.06, 1.28), V(0, -0.1, 0.14), fur),
		E(V(0.9, 0.86, 0.56), V(0, -0.1, -0.36), cream),
		E(V(0.44, 0.34, 0.26), V(0, 0.2, -0.58), cream),
	}
	for _, s in { -1, 1 } do
		add(body, E(V(0.62, 0.78, 0.84), V(s * 0.4, -0.3, 0.36), fur))
	end
	local head = {
		E(V(1.28, 1.06, 1.06), V(0, 0.36, -0.02), fur),
		E(V(0.66, 0.44, 0.4), V(0, 0.14, -0.45), cream),
		E(V(0.14, 0.1, 0.08), V(0, 0.26, -0.66), pink),
		E(V(0.16, 0.12, 0.08), V(0, 0.05, -0.62), C(150, 80, 80)),
		B(V(0.07, 0.5, 0.07), V(0, 1.05, -0.12), C(100, 150, 60)),
		E(V(0.5, 0.12, 0.28), CF(-0.22, 1.36, -0.12) * A(0, 0, -0.5), C(122, 190, 66)),
		E(V(0.56, 0.12, 0.3), CF(0.24, 1.4, -0.12) * A(0, 0, 0.42), C(146, 208, 78)),
	}
	for _, s in { -1, 1 } do
		add(head, E(V(0.46, 0.34, 0.3), CF(s * 0.56, 0.16, -0.22) * A(0, 0, s * 0.35), cream))
	end
	eyes(head, 0.3, 0.45, -0.49, C(84, 140, 62))
	local ears = {}
	for _, s in { -1, 1 } do
		local ear = CF(s * 0.36, 0.5, 0) * A(0, 0, -s * 0.3)
		add(ears, E(V(0.44, 1.3, 0.22), ear, fur), E(V(0.26, 0.96, 0.1), ear * CF(0, -0.02, -0.1), pink))
	end
	local rig = {
		J("body", nil, V(0, 0, 0), body),
		J("head", "body", V(0, 0.36, -0.36), head),
		J("ears", "head", V(0, 0.74, 0.06), ears),
		J("tail", "body", V(0, -0.1, 0.78), {
			E(V(0.6, 0.6, 0.55), V(0, 0, 0.14), C(116, 150, 72), Enum.Material.Grass),
			E(V(0.36, 0.36, 0.34), V(0.16, 0.24, 0.2), pale, Enum.Material.Grass),
			E(V(0.34, 0.34, 0.32), V(-0.2, 0.14, 0.28), C(132, 168, 82), Enum.Material.Grass),
			E(V(0.3, 0.3, 0.3), V(0.04, -0.18, 0.34), pale, Enum.Material.Grass),
		}),
	}
	for _, v in { { "legFL", -0.3, -0.46, -0.36 }, { "legFR", 0.3, -0.46, -0.36 } } do
		table.insert(rig, J(v[1], "body", V(v[2], v[3], v[4]), { E(V(0.34, 0.5, 0.38), V(0, -0.14, 0), cream), E(V(0.4, 0.24, 0.48), V(0, -0.32, -0.08), cream) }))
	end
	for _, v in { { "legBL", -0.46, -0.62, 0.28 }, { "legBR", 0.46, -0.62, 0.28 } } do
		table.insert(rig, J(v[1], "body", V(v[2], v[3], v[4]), { E(V(0.44, 0.3, 0.8), V(0, -0.14, -0.14), cream) }))
	end
	return rig
end

function specs.otter()
	local fur, deep, cream, glow = C(94, 120, 156), C(68, 90, 126), C(228, 230, 226), C(120, 244, 236)
	local body = {
		E(V(0.98, 0.88, 1.66), V(0, -0.1, 0.24), fur),
		E(V(0.78, 0.82, 0.62), V(0, -0.04, -0.4), cream),
		E(V(0.5, 0.36, 1.1), V(0, -0.42, 0.16), cream),
		E(V(0.2, 0.22, 0.12), V(0, -0.02, -0.74), glow, NEON, { light = true }),
		E(V(0.1, 0.18, 0.08), V(0, 0.13, -0.73), glow, NEON),
	}
	for _, s in { -1, 1 } do
		for i = 0, 2 do
			add(body, E(V(0.08, 0.13, 0.6 - i * 0.08), CF(s * 0.47, -0.04 - i * 0.17, 0.4 + i * 0.1) * A(0.3, s * 0.1, 0), C(150, 176, 204)))
		end
	end
	local head = {
		E(V(1.14, 0.98, 0.98), V(0, 0.4, -0.05), fur),
		E(V(0.9, 0.52, 0.48), V(0, 0.18, -0.4), cream),
		E(V(0.24, 0.16, 0.14), V(0, 0.36, -0.64), C(34, 34, 48)),
		E(V(0.22, 0.1, 0.1), V(0, 0.06, -0.6), C(168, 84, 92)),
		E(V(0.3, 0.12, 0.2), CF(-0.26, 0.78, -0.34) * A(0, 0, 0.2), C(170, 192, 214)),
		E(V(0.3, 0.12, 0.2), CF(0.26, 0.78, -0.34) * A(0, 0, -0.2), C(170, 192, 214)),
	}
	for _, s in { -1, 1 } do
		add(head, E(V(0.3, 0.3, 0.18), V(s * 0.52, 0.72, 0.08), fur), E(V(0.14, 0.14, 0.08), V(s * 0.53, 0.72, -0.02), deep))
		for i = -1, 1 do
			add(head, B(V(0.55, 0.018, 0.018), CF(s * 0.56, 0.22 + i * 0.08, -0.52) * A(0, s * 0.25, s * i * 0.22), C(250, 250, 250)))
		end
	end
	eyes(head, 0.29, 0.5, -0.48, C(70, 130, 180), 0.95)
	local rig = {
		J("body", nil, V(0, 0, 0), body),
		J("head", "body", V(0, 0.34, -0.52), head),
		J("tail", "body", V(0, -0.22, 0.98), { E(V(0.48, 0.46, 0.8), V(0, 0, 0.24), fur) }),
		J("tail2", "tail", V(0, 0.06, 0.54), { E(V(0.38, 0.42, 0.66), CF(0, 0.16, 0.18) * A(-0.6, 0, 0), fur) }),
		J("tail3", "tail2", V(0, 0.4, 0.34), { E(V(0.3, 0.62, 0.3), V(0, 0.18, 0.02), fur), E(V(0.24, 0.28, 0.46), CF(0, 0.5, -0.12) * A(0.3, 0, 0), deep) }),
	}
	legs(rig, 0.34, -0.36, -0.36, 0.72, function()
		return { E(V(0.36, 0.5, 0.4), V(0, -0.16, 0), deep), E(V(0.42, 0.24, 0.52), V(0, -0.34, -0.09), deep) }
	end)
	return rig
end

function specs.owl()
	local feather, deep, face, gold = C(118, 94, 136), C(86, 68, 108), C(230, 214, 216), C(255, 214, 110)
	local body = {
		E(V(1.28, 1.36, 1.14), V(0, 0, 0), feather),
		E(V(0.94, 1.02, 0.52), V(0, -0.14, -0.38), face),
	}
	for row, v in { { 0.04, 3 }, { -0.2, 4 }, { -0.42, 3 } } do
		for i = 1, v[2] do
			add(body, E(V(0.2, 0.24, 0.08), V((i - (v[2] + 1) / 2) * 0.2, v[1], -0.63 + row * 0.01), C(188, 166, 188)))
		end
	end
	for _, s in { -1, 1 } do
		add(body, E(V(0.3, 0.16, 0.36), V(s * 0.26, -0.68, -0.16), C(120, 84, 62)))
		for i = -1, 1 do
			add(body, E(V(0.08, 0.1, 0.18), V(s * 0.26 + i * 0.09, -0.72, -0.34), C(96, 66, 48)))
		end
	end
	add(body, E(V(0.6, 0.2, 0.55), CF(0, -0.45, 0.55) * A(0.4, 0, 0), deep))
	local head = {
		E(V(1.38, 1.08, 1.12), V(0, 0.3, 0), feather),
		E(V(0.18, 0.3, 0.2), V(0, 0.08, -0.62), C(104, 78, 70)),
		E(V(0.32, 0.32, 0.1), V(0, 0.68, -0.47), gold, NEON, { light = true }),
		E(V(0.27, 0.27, 0.12), V(0.1, 0.72, -0.5), feather),
	}
	for _, s in { -1, 1 } do
		add(head,
			E(V(0.68, 0.68, 0.22), V(s * 0.29, 0.24, -0.45), face),
			E(V(0.26, 0.62, 0.16), CF(s * 0.54, 0.82, -0.02) * A(0, 0, -s * 0.55), feather),
			E(V(0.18, 0.4, 0.12), CF(s * 0.68, 0.96, -0.02) * A(0, 0, -s * 0.7), deep),
			E(V(0.3, 0.12, 0.14), CF(s * 0.3, 0.6, -0.54) * A(0, 0, s * 0.25), deep)
		)
	end
	eyes(head, 0.29, 0.25, -0.57, C(168, 96, 44), 1.05)
	local rig = {
		J("body", nil, V(0, 0, 0), body),
		J("head", "body", V(0, 0.56, 0), head),
	}
	for _, v in { { "wingL", -1 }, { "wingR", 1 } } do
		local s = v[2]
		table.insert(rig, J(v[1], "body", V(s * 0.58, 0.18, 0), {
			E(V(0.34, 1.04, 0.78), V(s * 0.08, -0.34, 0.06), deep),
			E(V(0.24, 0.7, 0.56), V(s * 0.18, -0.62, 0.16), feather),
			E(V(0.16, 0.42, 0.36), V(s * 0.2, -0.86, 0.26), face),
		}))
	end
	return rig
end

function specs.deer()
	local fur, cream, dark, gold = C(202, 142, 86), C(248, 232, 204), C(92, 60, 42), C(255, 206, 84)
	local body = {
		E(V(0.94, 0.9, 1.5), V(0, 0, 0.16), fur),
		E(V(0.68, 0.8, 0.5), V(0, -0.02, -0.46), cream),
		E(V(0.56, 0.4, 1.0), V(0, -0.3, 0.14), cream),
	}
	for _, v in { { -0.46, 0.14, 0.2 }, { -0.45, 0.2, 0.55 }, { -0.4, -0.02, 0.45 }, { -0.3, 0.34, 0.36 }, { 0.46, 0.14, 0.3 }, { 0.45, 0.2, 0.62 }, { 0.4, -0.02, 0.5 }, { 0.3, 0.34, 0.2 } } do
		add(body, E(V(0.13, 0.15, 0.15), V(v[1], v[2], v[3]), cream))
	end
	local head = {
		E(V(0.44, 0.76, 0.46), CF(0, 0.2, -0.04) * A(-0.2, 0, 0), fur),
		E(V(0.98, 0.88, 0.88), V(0, 0.72, -0.14), fur),
		E(V(0.5, 0.38, 0.48), V(0, 0.52, -0.5), cream),
		E(V(0.18, 0.12, 0.1), V(0, 0.6, -0.74), dark),
		E(V(0.3, 0.34, 0.2), CF(0.04, 1.14, -0.3) * A(-0.3, 0, -0.4), C(222, 166, 100)),
		-- the collar and its little lantern
		E(V(0.58, 0.12, 0.6), CF(0, 0.12, -0.04) * A(-0.2, 0, 0), C(116, 74, 46)),
		B(V(0.04, 0.16, 0.04), V(0, 0.02, -0.34), dark, WOOD),
		B(V(0.24, 0.26, 0.2), V(0, -0.16, -0.36), C(255, 198, 90), NEON),
		B(V(0.32, 0.07, 0.28), V(0, -0.01, -0.36), dark, WOOD),
		B(V(0.3, 0.06, 0.26), V(0, -0.31, -0.36), dark, WOOD),
		E(V(0.1, 0.1, 0.1), V(0, -0.17, -0.45), C(255, 246, 180), NEON, { light = true }),
	}
	for _, s in { -1, 1 } do
		local ear = CF(s * 0.66, 0.96, -0.02) * A(0, 0, s * 0.36)
		add(head, E(V(0.68, 0.4, 0.16), ear, fur), E(V(0.46, 0.24, 0.08), ear * CF(0, 0, -0.07), C(236, 190, 160)))
		add(head,
			E(V(0.13, 0.66, 0.13), CF(s * 0.26, 1.36, -0.08) * A(0, 0, -s * 0.22), gold, NEON),
			E(V(0.11, 0.4, 0.11), CF(s * 0.44, 1.46, -0.08) * A(0, 0, -s * 0.9), gold, NEON),
			E(V(0.1, 0.32, 0.1), CF(s * 0.2, 1.62, -0.08) * A(0, 0, s * 0.55), gold, NEON)
		)
	end
	eyes(head, 0.27, 0.78, -0.5, C(120, 70, 36), 0.95)
	local rig = {
		J("body", nil, V(0, 0, 0), body),
		J("head", "body", V(0, 0.3, -0.52), head),
		J("tail", "body", V(0, 0.22, 0.86), { E(V(0.32, 0.54, 0.26), CF(0, 0.12, 0.06) * A(0.5, 0, 0), fur), E(V(0.24, 0.4, 0.14), CF(0, 0.12, 0.18) * A(0.5, 0, 0), cream) }),
	}
	legs(rig, 0.28, -0.26, -0.36, 0.6, function()
		return {
			E(V(0.3, 0.64, 0.34), V(0, -0.22, 0), fur),
			E(V(0.2, 0.6, 0.22), V(0, -0.64, 0), cream),
			E(V(0.26, 0.22, 0.32), V(0, -0.93, -0.03), dark),
		}
	end)
	return rig
end

Pets.specs = specs

-- Diagonal legs move together.
local function trot(angles, stride: number, walk: number, reach: number)
	local swing = sin(stride) * walk * reach
	angles.legFL, angles.legBR = A(swing, 0, 0), A(swing, 0, 0)
	angles.legFR, angles.legBL = A(-swing, 0, 0), A(-swing, 0, 0)
end

-- `m`: t, seed, walk (0..1), stride, turn.
function Pets.pose(species: string, m): (CFrame, { [string]: CFrame })
	local angles: { [string]: CFrame } = {}
	local offset = CFrame.identity
	local t, walk, stride = m.t + m.seed, m.walk, m.stride
	local still = 1 - walk
	angles.head = A(sin(t * 1.7) * 0.06 * still, sin(t * 0.9) * 0.32 * still, sin(t * 0.55) * 0.08 * still)

	if species == "owl" then
		offset = CF(0, sin(t * 2.4) * 0.28, 0) * A(-0.3 * walk, 0, math.clamp(m.turn * 0.12, -0.5, 0.5))
		local flap = 0.55 + sin(t * (8 + walk * 7)) * (0.42 + walk * 0.4)
		angles.wingL, angles.wingR = A(0, 0, -flap), A(0, 0, flap)
	elseif species == "hare" then
		-- A hop: nose up on the way off the ground, down coming in.
		local hop = abs(sin(stride * 0.8)) * walk
		local tip = cos(stride * 0.8) * (if sin(stride * 0.8) >= 0 then 1 else -1)
		offset = CF(0, hop * 1.2 + sin(t * 2.2) * 0.02 * still, 0) * A(tip * 0.28 * walk, 0, 0)
		angles.ears = A(walk * 0.7 + sin(t * 1.3) * 0.1 * still, 0, sin(t * 2.1) * 0.06)
		angles.tail = A(0, sin(t * 5) * 0.2, 0)
		local kick = sin(stride * 1.6) * walk
		angles.legFL, angles.legFR = A(hop * 0.9, 0, 0), A(hop * 0.9, 0, 0)
		angles.legBL, angles.legBR = A(-hop * 0.8 + kick * 0.2, 0, 0), A(-hop * 0.8 + kick * 0.2, 0, 0)
	else
		local quick = if species == "otter" then 1.25 else 1
		offset = CF(0, abs(sin(stride * quick)) * walk * (if species == "otter" then 0.16 else 0.24) + sin(t * 2.2) * 0.015 * still, 0)
			* A(sin(stride * quick * 2) * 0.07 * walk, 0, sin(stride * quick) * 0.04 * walk)
		trot(angles, stride * quick, walk, if species == "deer" then 0.6 else 0.7)
		if species == "fox" then
			angles.tail = A(-0.12 + sin(t * 2.5) * 0.08 + walk * 0.2, sin(t * 3 + stride * walk) * (0.3 + walk * 0.25), 0)
			angles.tail2 = A(-0.1, sin(t * 3 - 1 + stride * walk) * 0.35, 0)
		elseif species == "otter" then
			angles.tail = A(0, sin(t * 2.6 + stride * walk) * 0.45, 0)
			angles.tail2 = A(0, sin(t * 2.6 - 1 + stride * walk) * 0.35, 0)
			angles.tail3 = A(0, 0, sin(t * 2.6 - 2) * 0.2)
		else
			angles.tail = A(0, sin(t * 7) * 0.2 * (0.3 + walk), 0)
		end
	end
	return offset, angles
end

return Pets
