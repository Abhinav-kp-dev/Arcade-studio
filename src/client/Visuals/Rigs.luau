-- Creature and character rigs posed by joint angles. Generated mesh models are used when the
-- server's ArtKit has them; the part-built versions below are the fallback.
-- Rig space: feet at y = 0, facing -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Rigs = {}

local V = Vector3.new
local C = Color3.fromRGB

local function P(size, offset, color, material, extra)
	local spec = extra or {}
	spec.size, spec.offset, spec.color, spec.mat = size, offset, color, material
	return spec
end

local function J(name, parent, pivot, parts)
	return { name = name, parent = parent, pivot = pivot, parts = parts }
end

local NEON, METAL, FABRIC, WOOD, SLATE = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Fabric, Enum.Material.Wood, Enum.Material.Slate
local BALL = Enum.PartType.Ball

local function humanoid(skin, coat, trim, hair, trousers)
	return {
		J("hips", nil, V(0, 2, 0), { P(V(1.5, 0.5, 0.9), V(0, 0, 0), trousers, FABRIC) }),
		J("torso", "hips", V(0, 0.2, 0), {
			P(V(1.7, 1.7, 1), V(0, 0.9, 0), coat, FABRIC),
			P(V(1.76, 0.24, 1.06), V(0, 0.15, 0), trim, METAL),
			P(V(0.3, 1.5, 0.1), V(0, 0.95, -0.52), trim, FABRIC),
		}),
		J("head", "torso", V(0, 1.85, 0), {
			P(V(1.05, 1.05, 1), V(0, 0.55, 0), skin, Enum.Material.SmoothPlastic),
			P(V(1.2, 0.45, 1.15), V(0, 1.1, 0.02), hair, FABRIC),
			P(V(1.2, 0.8, 0.3), V(0, 0.65, 0.55), hair, FABRIC),
			P(V(0.14, 0.18, 0.05), V(-0.22, 0.62, -0.52), C(40, 34, 48), Enum.Material.SmoothPlastic),
			P(V(0.14, 0.18, 0.05), V(0.22, 0.62, -0.52), C(40, 34, 48), Enum.Material.SmoothPlastic),
		}),
		J("armL", "torso", V(-1.1, 1.55, 0), { P(V(0.5, 1.7, 0.6), V(0, -0.65, 0), coat, FABRIC), P(V(0.42, 0.4, 0.45), V(0, -1.65, 0), skin, Enum.Material.SmoothPlastic) }),
		J("armR", "torso", V(1.1, 1.55, 0), { P(V(0.5, 1.7, 0.6), V(0, -0.65, 0), coat, FABRIC), P(V(0.42, 0.4, 0.45), V(0, -1.65, 0), skin, Enum.Material.SmoothPlastic) }),
		J("legL", "hips", V(-0.42, -0.1, 0), { P(V(0.62, 1.9, 0.7), V(0, -0.95, 0), trousers, FABRIC), P(V(0.68, 0.45, 0.95), V(0, -1.7, -0.1), C(60, 44, 36), WOOD) }),
		J("legR", "hips", V(0.42, -0.1, 0), { P(V(0.62, 1.9, 0.7), V(0, -0.95, 0), trousers, FABRIC), P(V(0.68, 0.45, 0.95), V(0, -1.7, -0.1), C(60, 44, 36), WOOD) }),
	}
end

local function addParts(spec, joint, parts)
	for _, entry in spec do
		if entry.name == joint then
			for _, part in parts do
				table.insert(entry.parts, part)
			end
		end
	end
	return spec
end

local specs = {}

specs.husk = function()
	local bark, moss, glow = C(132, 100, 96), C(104, 142, 92), C(255, 70, 60)
	return {
		J("hips", nil, V(0, 2.1, 0), { P(V(1.6, 0.8, 1.1), V(0, 0, 0), bark, WOOD) }),
		J("torso", "hips", V(0, 0.3, 0), {
			P(V(2.4, 2.1, 1.5), V(0, 1, 0), bark, WOOD),
			P(V(2.5, 0.6, 1.6), V(0, 1.85, 0.1), moss, Enum.Material.Grass),
			P(V(0.35, 1.4, 0.35), CFrame.new(-0.8, 2.5, 0.5) * CFrame.Angles(0.4, 0, 0.5), bark, WOOD),
			P(V(0.3, 1.1, 0.3), CFrame.new(0.7, 2.4, 0.6) * CFrame.Angles(0.5, 0, -0.4), bark, WOOD),
			P(V(0.5, 0.9, 0.12), V(0, 1.1, -0.78), glow, NEON),
		}),
		J("head", "torso", V(0, 2, -0.6), {
			P(V(1.3, 1.1, 1.2), V(0, 0.4, -0.2), bark, WOOD),
			P(V(0.3, 0.16, 0.1), V(-0.28, 0.5, -0.82), glow, NEON),
			P(V(0.3, 0.16, 0.1), V(0.28, 0.5, -0.82), glow, NEON),
			P(V(0.2, 1, 0.2), CFrame.new(-0.55, 1.2, 0) * CFrame.Angles(0, 0, 0.55), bark, WOOD),
			P(V(0.2, 1, 0.2), CFrame.new(0.55, 1.2, 0) * CFrame.Angles(0, 0, -0.55), bark, WOOD),
		}),
		J("armL", "torso", V(-1.5, 1.6, 0), { P(V(0.6, 2.1, 0.7), V(0, -0.9, 0), bark, WOOD), P(V(0.8, 0.9, 0.9), V(0, -2.2, -0.1), moss, SLATE), P(V(0.15, 0.7, 0.15), V(-0.2, -2.8, -0.3), C(220, 200, 180), SLATE) }),
		J("armR", "torso", V(1.5, 1.6, 0), { P(V(0.6, 2.1, 0.7), V(0, -0.9, 0), bark, WOOD), P(V(0.8, 0.9, 0.9), V(0, -2.2, -0.1), moss, SLATE), P(V(0.15, 0.7, 0.15), V(0.2, -2.8, -0.3), C(220, 200, 180), SLATE) }),
		J("legL", "hips", V(-0.6, -0.1, 0), { P(V(0.7, 2.1, 0.8), V(0, -0.95, 0), bark, WOOD), P(V(0.9, 0.35, 1.2), V(0, -1.9, -0.2), bark, WOOD) }),
		J("legR", "hips", V(0.6, -0.1, 0), { P(V(0.7, 2.1, 0.8), V(0, -0.95, 0), bark, WOOD), P(V(0.9, 0.35, 1.2), V(0, -1.9, -0.2), bark, WOOD) }),
	}
end

specs.blot = function()
	local ink, paper, eye = C(52, 38, 84), C(230, 216, 180), C(110, 240, 255)
	local spec = {
		J("body", nil, V(0, 3.4, 0), {
			P(V(2.6, 2.6, 2.6), V(0, 0, 0), ink, Enum.Material.SmoothPlastic, { shape = BALL }),
			P(V(3.2, 3.2, 3.2), V(0, 0, 0), ink, Enum.Material.ForceField, { shape = BALL }),
			P(V(0.9, 0.9, 0.5), V(0, 0.2, -1.2), eye, NEON, { shape = BALL }),
			P(V(0.25, 0.4, 0.15), V(0, 0.2, -1.48), C(20, 14, 40), Enum.Material.SmoothPlastic),
			P(V(0.6, 1.1, 0.6), V(-0.5, -1.5, 0), ink, Enum.Material.SmoothPlastic, { shape = BALL }),
			P(V(0.4, 0.8, 0.4), V(0.6, -1.7, 0.2), ink, Enum.Material.SmoothPlastic, { shape = BALL }),
		}),
	}
	for i = 1, 4 do
		table.insert(spec, J("scrap" .. i, "body", V(0, 0, 0), { P(V(1, 0.7, 0.06), V(2.3, (i % 2) * 0.8 - 0.4, 0), paper, FABRIC), P(V(0.7, 0.07, 0.08), V(2.3, (i % 2) * 0.8 - 0.3, 0), C(150, 50, 60), FABRIC) }))
	end
	return spec
end

specs.orin = function()
	local armor, dark, gold, cloth, eye = C(116, 126, 148), C(58, 60, 78), C(212, 168, 86), C(96, 34, 58), C(130, 210, 255)
	local spec = {
		J("hips", nil, V(0, 4.2, 0), { P(V(2.8, 1, 1.9), V(0, 0, 0), dark, METAL), P(V(1.4, 2.4, 0.2), V(0, -1.3, -0.95), cloth, FABRIC) }),
		J("torso", "hips", V(0, 0.4, 0), {
			P(V(3.8, 3.2, 2.3), V(0, 1.6, 0), armor, METAL),
			P(V(4, 0.45, 2.5), V(0, 0.3, 0), gold, METAL),
			P(V(1.1, 1.6, 0.25), V(0, 2, -1.22), dark, METAL),
			P(V(0.6, 0.9, 0.2), V(0, 2, -1.34), eye, NEON),
			P(V(3.6, 5.2, 0.25), CFrame.new(0, 0.4, 1.5) * CFrame.Angles(0.14, 0, 0), cloth, FABRIC),
			P(V(1.2, 1.5, 1.2), V(1.1, 3.4, 1.6), dark, METAL),
			P(V(0.7, 0.9, 0.7), V(1.1, 3.4, 1.6), C(120, 120, 140), Enum.Material.Glass),
		}),
		J("head", "torso", V(0, 3.3, -0.1), {
			P(V(1.9, 1.9, 1.8), V(0, 0.9, 0), armor, METAL),
			P(V(1.5, 0.22, 0.1), V(0, 0.95, -0.93), eye, NEON),
			P(V(0.3, 2, 1.9), V(0, 1.6, 0.2), gold, METAL),
			P(V(2.1, 0.4, 2), V(0, 1.9, 0), dark, METAL),
			P(V(1.2, 1, 0.3), V(0, -0.1, -0.8), C(200, 200, 208), FABRIC),
		}),
		J("armL", "torso", V(-2.6, 2.6, 0), {
			P(V(1.9, 1.3, 2), V(-0.1, 0.3, 0), gold, METAL),
			P(V(1.1, 2.8, 1.2), V(0, -1.2, 0), armor, METAL),
			P(V(1.3, 1.4, 1.4), V(0, -2.9, 0), dark, METAL),
		}),
		J("armR", "torso", V(2.6, 2.6, 0), {
			P(V(1.9, 1.3, 2), V(0.1, 0.3, 0), gold, METAL),
			P(V(1.1, 2.8, 1.2), V(0, -1.2, 0), armor, METAL),
			P(V(1.3, 1.4, 1.4), V(0, -2.9, 0), dark, METAL),
			-- greatblade, pointing forward from the fist
			P(V(0.45, 0.45, 2), V(0, -3, -0.6), C(70, 44, 36), WOOD),
			P(V(2, 0.55, 0.45), V(0, -3, -1.7), gold, METAL),
			P(V(1.1, 0.3, 6.6), V(0, -3, -5.2), C(196, 206, 224), METAL),
			P(V(0.3, 0.34, 6), V(0, -3, -5), eye, NEON),
		}),
		J("legL", "hips", V(-0.9, -0.2, 0), { P(V(1.3, 3.6, 1.5), V(0, -1.9, 0), armor, METAL), P(V(1.6, 0.8, 2.1), V(0, -3.6, -0.25), dark, METAL), P(V(1.5, 0.6, 0.4), V(0, -1.8, -0.8), gold, METAL) }),
		J("legR", "hips", V(0.9, -0.2, 0), { P(V(1.3, 3.6, 1.5), V(0, -1.9, 0), armor, METAL), P(V(1.6, 0.8, 2.1), V(0, -3.6, -0.25), dark, METAL), P(V(1.5, 0.6, 0.4), V(0, -1.8, -0.8), gold, METAL) }),
	}
	return spec
end

specs.fox = function()
	local fur, cream, tip = C(240, 132, 52), C(255, 236, 204), C(255, 214, 120)
	return {
		J("body", nil, V(0, 0, 0), {
			P(V(0.9, 0.8, 1.4), V(0, 0, 0), fur, Enum.Material.SmoothPlastic),
			P(V(0.7, 0.35, 1.1), V(0, -0.33, -0.1), cream, Enum.Material.SmoothPlastic),
			P(V(0.22, 0.5, 0.26), V(-0.28, -0.5, -0.45), C(150, 76, 36), Enum.Material.SmoothPlastic),
			P(V(0.22, 0.5, 0.26), V(0.28, -0.5, -0.45), C(150, 76, 36), Enum.Material.SmoothPlastic),
			P(V(0.22, 0.5, 0.26), V(-0.28, -0.5, 0.45), C(150, 76, 36), Enum.Material.SmoothPlastic),
			P(V(0.22, 0.5, 0.26), V(0.28, -0.5, 0.45), C(150, 76, 36), Enum.Material.SmoothPlastic),
		}),
		J("head", "body", V(0, 0.45, -0.7), {
			P(V(1, 0.82, 0.8), V(0, 0.2, -0.1), fur, Enum.Material.SmoothPlastic),
			P(V(0.5, 0.32, 0.4), V(0, 0.03, -0.62), cream, Enum.Material.SmoothPlastic),
			P(V(0.14, 0.12, 0.1), V(0, 0.14, -0.84), C(50, 30, 30), Enum.Material.SmoothPlastic),
			P(V(0.14, 0.2, 0.06), V(-0.24, 0.3, -0.51), C(255, 250, 200), NEON),
			P(V(0.14, 0.2, 0.06), V(0.24, 0.3, -0.51), C(255, 250, 200), NEON),
			P(V(0.28, 0.66, 0.14), CFrame.new(-0.34, 0.84, 0) * CFrame.Angles(0, 0, 0.25), fur, Enum.Material.SmoothPlastic),
			P(V(0.28, 0.66, 0.14), CFrame.new(0.34, 0.84, 0) * CFrame.Angles(0, 0, -0.25), fur, Enum.Material.SmoothPlastic),
		}),
		J("tail", "body", V(0, 0.15, 0.65), { P(V(0.5, 0.5, 0.9), V(0, 0.15, 0.4), fur, Enum.Material.SmoothPlastic) }),
		J("tail2", "tail", V(0, 0.3, 0.75), {
			P(V(0.65, 0.65, 0.8), V(0, 0.15, 0.3), fur, Enum.Material.SmoothPlastic),
			P(V(0.55, 0.55, 0.55), V(0, 0.32, 0.78), tip, NEON, { shape = BALL, light = true }),
		}),
	}
end

local styles = {
	mira = function()
		return addParts(humanoid(C(214, 168, 132), C(56, 70, 112), C(214, 172, 90), C(206, 208, 218), C(48, 48, 66)), "torso", {
			P(V(0.25, 3, 0.12), CFrame.new(0.2, 1, 0.7) * CFrame.Angles(0, 0, 0.7), C(196, 206, 224), METAL),
			P(V(1.7, 2.4, 0.15), CFrame.new(0, 0.3, 0.62) * CFrame.Angles(0.08, 0, 0), C(120, 40, 60), FABRIC),
		})
	end,
	rook = function()
		return addParts(humanoid(C(190, 140, 108), C(62, 58, 66), C(200, 60, 60), C(34, 30, 38), C(76, 64, 54)), "torso", {
			P(V(1.2, 0.4, 1.15), V(0, 1.75, 0), C(220, 66, 58), FABRIC),
			P(V(0.4, 1.3, 0.12), CFrame.new(-0.4, 1.2, 0.6) * CFrame.Angles(0.3, 0, -0.2), C(220, 66, 58), FABRIC),
		})
	end,
	nera = function()
		return addParts(humanoid(C(232, 190, 150), C(60, 104, 90), C(228, 214, 176), C(140, 84, 50), C(60, 56, 70)), "head", {
			P(V(0.32, 0.26, 0.06), V(-0.24, 0.62, -0.55), C(150, 220, 240), Enum.Material.Glass, { alpha = 0.4 }),
			P(V(0.32, 0.26, 0.06), V(0.24, 0.62, -0.55), C(150, 220, 240), Enum.Material.Glass, { alpha = 0.4 }),
			P(V(0.6, 0.6, 0.6), V(0, 1.2, 0.6), C(140, 84, 50), FABRIC, { shape = BALL }),
		})
	end,
}

-- The two training grounds' dummies: a padded striking post, and a straw figure.
specs.padded = function()
	local wood, dark, white, red = C(112, 80, 54), C(84, 60, 42), C(232, 222, 200), C(132, 34, 42)
	local upright = CFrame.Angles(0, 0, math.pi / 2)
	local function drum(height: number, width: number, y: number, color: Color3, mat: Enum.Material)
		return P(V(height, width, width), CFrame.new(0, y, 0) * upright, color, mat, { shape = Enum.PartType.Cylinder })
	end
	return {
		J("base", nil, V(0, 0, 0), {
			P(V(4.2, 0.55, 0.8), V(0, 0.3, 0), dark, WOOD),
			P(V(0.8, 0.55, 4.2), V(0, 0.31, 0), dark, WOOD),
		}),
		J("body", nil, V(0, 0, 0), {
			P(V(0.75, 5.8, 0.75), V(0, 2.9, 0), wood, WOOD),
			drum(3.2, 1.8, 3.5, white, FABRIC),
			drum(0.85, 1.94, 3.4, red, FABRIC),
			drum(0.16, 1.9, 5.05, dark, WOOD),
			drum(0.16, 1.9, 1.95, dark, WOOD),
			P(V(1, 0.3, 0.3), V(1.3, 3.4, 0), red, FABRIC),
		}),
	}
end

specs.straw = function()
	local wood, straw, shade, belt = C(108, 78, 52), C(216, 176, 98), C(186, 146, 74), C(84, 58, 40)
	local upright = CFrame.Angles(0, 0, math.pi / 2)
	local function drum(height: number, width: number, y: number, color: Color3, mat: Enum.Material)
		return P(V(height, width, width), CFrame.new(0, y, 0) * upright, color, mat, { shape = Enum.PartType.Cylinder })
	end
	local body = {
		P(V(0.7, 2, 0.7), V(0, 1.3, 0), wood, WOOD),
		drum(1.9, 1.75, 3.2, straw, FABRIC),
		drum(0.35, 1.9, 2.75, belt, FABRIC),
		drum(1.1, 1.15, 4.8, straw, FABRIC),
		drum(0.2, 1.25, 4.3, belt, FABRIC),
		P(V(3.8, 0.62, 0.62), V(0, 3.6, 0), straw, FABRIC, { shape = Enum.PartType.Cylinder }),
	}
	-- the loose ends: a skirt, the cuffs and the tuft on its head
	for i = 0, 17 do
		local a = i / 18 * math.pi * 2
		local at = CFrame.new(math.cos(a) * 0.8, 2.15, math.sin(a) * 0.8) * CFrame.Angles(math.sin(a) * -0.3, 0, math.cos(a) * 0.3)
		table.insert(body, P(V(0.22, 0.85, 0.22), at, if i % 2 == 0 then straw else shade, FABRIC))
	end
	for _, s in { -1, 1 } do
		for i = -1, 1 do
			table.insert(body, P(V(0.5, 0.2, 0.2), CFrame.new(s * 2.05, 3.6 + i * 0.22, i * 0.1) * CFrame.Angles(0, 0, s * i * 0.35), shade, FABRIC))
		end
		table.insert(body, P(V(0.2, 0.72, 0.72), V(s * 1.55, 3.6, 0), belt, FABRIC, { shape = Enum.PartType.Cylinder }))
	end
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		table.insert(body, P(V(0.18, 0.75, 0.18), CFrame.new(math.cos(a) * 0.3, 5.55, math.sin(a) * 0.3) * CFrame.Angles(math.sin(a) * 0.45, 0, math.cos(a) * -0.45), straw, FABRIC))
	end
	return {
		J("base", nil, V(0, 0, 0), {
			P(V(2.4, 0.4, 2.4), V(0, 0.2, 0), belt, WOOD),
			P(V(2.4, 0.42, 2.4), CFrame.new(0, 0.2, 0) * CFrame.Angles(0, math.pi / 4, 0), belt, WOOD),
		}),
		J("body", nil, V(0, 0, 0), body),
	}
end

specs.dummy = function()
	local wood, straw, leather = C(104, 72, 48), C(206, 176, 110), C(120, 78, 50)
	return {
		J("body", nil, V(0, 0, 0), {
			P(V(0.6, 3, 0.6), V(0, 1.5, 0), wood, WOOD),
			P(V(1.9, 2, 1.2), V(0, 3.6, 0), leather, FABRIC),
			P(V(3.6, 0.5, 0.5), V(0, 4, 0), wood, WOOD),
			P(V(1.2, 1.2, 1.2), V(0, 5.3, 0), straw, FABRIC, { shape = BALL }),
			P(V(1, 1, 0.1), V(0, 3.7, -0.66), C(186, 60, 56), FABRIC),
		}),
	}
end

specs.owl = function()
	local feather, belly, dark, gold = C(122, 158, 200), C(236, 228, 208), C(74, 98, 140), C(255, 206, 90)
	local smooth = Enum.Material.SmoothPlastic
	return {
		J("body", nil, V(0, 0, 0), {
			P(V(1.1, 1.25, 1), V(0, 0, 0), feather, smooth, { shape = BALL }),
			P(V(0.8, 0.9, 0.3), V(0, -0.1, -0.38), belly, smooth),
			P(V(0.18, 0.25, 0.18), V(-0.22, -0.66, -0.1), gold, smooth),
			P(V(0.18, 0.25, 0.18), V(0.22, -0.66, -0.1), gold, smooth),
			P(V(0.5, 0.14, 0.5), V(0, -0.45, 0.55), dark, smooth),
		}),
		J("head", "body", V(0, 0.62, 0), {
			P(V(1.05, 1.05, 1.05), V(0, 0.24, 0), feather, smooth, { shape = BALL }),
			P(V(0.34, 0.34, 0.14), V(-0.22, 0.3, -0.46), gold, NEON, { shape = BALL, light = true }),
			P(V(0.34, 0.34, 0.14), V(0.22, 0.3, -0.46), gold, NEON, { shape = BALL }),
			P(V(0.14, 0.16, 0.08), V(-0.22, 0.3, -0.56), C(30, 24, 40), smooth),
			P(V(0.14, 0.16, 0.08), V(0.22, 0.3, -0.56), C(30, 24, 40), smooth),
			P(V(0.16, 0.2, 0.22), V(0, 0.08, -0.55), C(214, 150, 70), smooth),
			P(V(0.18, 0.4, 0.14), CFrame.new(-0.34, 0.76, 0) * CFrame.Angles(0, 0, 0.45), dark, smooth),
			P(V(0.18, 0.4, 0.14), CFrame.new(0.34, 0.76, 0) * CFrame.Angles(0, 0, -0.45), dark, smooth),
		}),
		J("wingL", "body", V(-0.5, 0.2, 0), { P(V(1.1, 0.14, 0.7), V(-0.5, 0, 0.05), dark, smooth) }),
		J("wingR", "body", V(0.5, 0.2, 0), { P(V(1.1, 0.14, 0.7), V(0.5, 0, 0.05), dark, smooth) }),
	}
end

specs.hare = function()
	local fur, cream, pink = C(214, 190, 150), C(248, 240, 224), C(240, 160, 170)
	local smooth = Enum.Material.SmoothPlastic
	return {
		J("body", nil, V(0, 0, 0), {
			P(V(0.95, 0.95, 1.3), V(0, 0, 0.1), fur, smooth),
			P(V(0.75, 0.45, 1), V(0, -0.3, -0.05), cream, smooth),
			P(V(0.26, 0.45, 0.3), V(-0.26, -0.55, -0.35), fur, smooth),
			P(V(0.26, 0.45, 0.3), V(0.26, -0.55, -0.35), fur, smooth),
			P(V(0.36, 0.3, 0.8), V(-0.4, -0.6, 0.45), cream, smooth),
			P(V(0.36, 0.3, 0.8), V(0.4, -0.6, 0.45), cream, smooth),
		}),
		J("head", "body", V(0, 0.5, -0.55), {
			P(V(0.85, 0.8, 0.8), V(0, 0.2, -0.1), fur, smooth),
			P(V(0.45, 0.3, 0.3), V(0, 0.05, -0.55), cream, smooth),
			P(V(0.12, 0.1, 0.08), V(0, 0.16, -0.72), pink, smooth),
			P(V(0.13, 0.18, 0.06), V(-0.22, 0.32, -0.51), C(120, 220, 255), NEON),
			P(V(0.13, 0.18, 0.06), V(0.22, 0.32, -0.51), C(120, 220, 255), NEON),
		}),
		J("ears", "head", V(0, 0.55, 0), {
			P(V(0.22, 1.1, 0.14), CFrame.new(-0.2, 0.5, 0) * CFrame.Angles(0, 0, 0.14), fur, smooth),
			P(V(0.1, 0.8, 0.05), CFrame.new(-0.2, 0.5, -0.09) * CFrame.Angles(0, 0, 0.14), pink, smooth),
			P(V(0.22, 1.1, 0.14), CFrame.new(0.2, 0.5, 0) * CFrame.Angles(0, 0, -0.14), fur, smooth),
			P(V(0.1, 0.8, 0.05), CFrame.new(0.2, 0.5, -0.09) * CFrame.Angles(0, 0, -0.14), pink, smooth),
		}),
		J("tail", "body", V(0, 0.15, 0.8), { P(V(0.55, 0.55, 0.55), V(0, 0, 0.12), cream, NEON, { shape = BALL, light = true }) }),
	}
end

-- Which generated model stands for each creature or character.
local MESHES = { husk = "husk", orin = "orin", mira = "captain", nera = "surveyor", rook = "rival", fox = "fox", owl = "owl", hare = "hare", dummy = "dummy" }
local SEGMENTS = { ["left wing"] = "wing", ["right wing"] = "wing", ["left arm"] = "arm", ["right arm"] = "arm", ["left leg"] = "leg", ["right leg"] = "leg" }

local function newRig(kind: string)
	local model = Instance.new("Model")
	model.Name = kind
	return { model = model, joints = {}, parts = {}, colors = {}, alphas = {}, mesh = false }
end

-- Builds a jointed rig from a template whose parts are named after body segments.
local function fromTemplate(kind: string, key: string, parent: Instance)
	local name = MESHES[key]
	local kit = name and ReplicatedStorage:FindFirstChild("ArtKit")
	local template = kit and kit:FindFirstChild(name)
	if not template then
		return nil
	end

	local turn = CFrame.Angles(0, math.rad(template:GetAttribute("Yaw") or 0), 0)
	local pieces = {}
	for _, part in template:GetChildren() do
		local cf = turn * part.CFrame
		-- `size` is measured along the rig's own axes, `own` along the part's.
		local world = cf.Rotation * part.Size
		table.insert(pieces, { source = part, name = part.Name, cf = cf, own = part.Size, size = V(math.abs(world.X), math.abs(world.Y), math.abs(world.Z)) })
	end
	local scale = template:GetAttribute("Fit") or 1

	local rig = newRig(kind)
	rig.mesh = true
	local joints: { [string]: any } = {}
	local function joint(name: string, parentName: string?, world: Vector3)
		local parentJoint = parentName and joints[parentName]
		local entry = { name = name, parent = parentName, pivot = world - (parentJoint and parentJoint.world or V(0, 0, 0)), world = world, built = {} }
		joints[name] = entry
		table.insert(rig.joints, entry)
		return entry
	end
	local function attach(entry, piece)
		local part = piece.source:Clone()
		part.Size = piece.own * scale
		part.Parent = rig.model
		local world = CFrame.new(piece.cf.Position * scale) * piece.cf.Rotation
		table.insert(entry.built, { part = part, offset = CFrame.new(-entry.world) * world })
		table.insert(rig.parts, part)
		rig.colors[part] = part.Color
		rig.alphas[part] = part.Transparency
		return part
	end

	-- Sort pieces into segments; for limbs the side is decided by where they sit.
	local found: { [string]: any } = {}
	for _, piece in pieces do
		local name = string.lower(piece.name)
		local limb = SEGMENTS[name]
		if limb then
			found[limb .. (if piece.cf.Position.X < 0 then "L" else "R")] = piece
		else
			found[name] = piece
		end
	end
	local function y(piece, edge: number): number
		return (piece.cf.Position.Y + piece.size.Y * edge) * scale
	end

	if found.torso and (found.legL or found.legR) then
		local leg = found.legL or found.legR
		local hipHeight = y(leg, 0.45)
		joint("hips", nil, V(0, hipHeight, 0))
		local torso = joint("torso", "hips", V(0, hipHeight + 0.05, 0))
		attach(torso, found.torso)
		if found.head then
			local head = joint("head", "torso", V(found.head.cf.Position.X * scale, y(found.head, -0.4), found.head.cf.Position.Z * scale))
			attach(head, found.head)
		end
		for _, side in { "L", "R" } do
			local sign = if side == "L" then -1 else 1
			local arm = found["arm" .. side]
			if arm then
				local entry = joint("arm" .. side, "torso", V((arm.cf.Position.X - sign * arm.size.X * 0.25) * scale, y(arm, 0.38), arm.cf.Position.Z * scale))
				attach(entry, arm)
			end
			local limb = found["leg" .. side]
			if limb then
				local entry = joint("leg" .. side, "hips", V(limb.cf.Position.X * scale, hipHeight, limb.cf.Position.Z * scale))
				attach(entry, limb)
			end
		end
		local sword = kind == "orin" and kit:FindFirstChild("greatsword")
		if sword and joints.armR and found.armR then
			local hand = V(found.armR.cf.Position.X * scale + 0.3, y(found.armR, -0.38), found.armR.cf.Position.Z * scale)
			for _, source in sword:GetChildren() do
				local part = source:Clone()
				local factor = 10.5 / source.Size.Y
				part.Size = source.Size * factor
				part.Parent = rig.model
				-- Held at the grip, blade forward.
				local world = CFrame.new(hand) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(0, part.Size.Y * 0.38, 0)
				table.insert(joints.armR.built, { part = part, offset = CFrame.new(-joints.armR.world) * world })
				table.insert(rig.parts, part)
				rig.colors[part] = part.Color
				rig.alphas[part] = 0
			end
		end
	elseif found.body and found.head then
		-- Four-legged spirit: origin at its middle, like the part-built one.
		local middle = V(0, found.body.cf.Position.Y * scale, 0)
		local body = joint("body", nil, V(0, 0, 0))
		body.world = middle
		attach(body, found.body)
		local head = joint("head", "body", found.head.cf.Position * scale + V(0, -found.head.size.Y * 0.25 * scale, found.head.size.Z * 0.3 * scale))
		head.pivot = head.world - middle
		attach(head, found.head)
		if found.tail then
			local tail = joint("tail", "body", found.tail.cf.Position * scale + V(0, -found.tail.size.Y * 0.25 * scale, -found.tail.size.Z * 0.35 * scale))
			tail.pivot = tail.world - middle
			attach(tail, found.tail)
		end
		-- Wings hinge at their inner edge.
		for _, side in { "L", "R" } do
			local wing = found["wing" .. side]
			if wing then
				local sign = if side == "L" then -1 else 1
				local world = V((wing.cf.Position.X - sign * wing.size.X * 0.4) * scale, wing.cf.Position.Y * scale, wing.cf.Position.Z * scale)
				local entry = joint("wing" .. side, "body", world)
				entry.pivot = world - middle
				attach(entry, wing)
			end
		end
	else
		local body = joint(if kind == "dummy" then "body" else "torso", nil, V(0, 0, 0))
		for _, piece in pieces do
			attach(body, piece)
		end
	end
	rig.model.Parent = parent
	return rig
end

-- Creates the parts and returns a rig that can be posed every frame.
function Rigs.build(kind: string, style: string?, parent: Instance)
	local named = kind == "npc" or kind == "spirit"
	local key = if named then style or "mira" else kind
	-- Training dummies with a look of their own are built from parts, not the mesh.
	local dummyLook = kind == "dummy" and style ~= nil and specs[style :: string] ~= nil
	local meshRig = if dummyLook then nil else fromTemplate(kind, key, parent)
	if meshRig then
		return meshRig
	end
	local spec
	if named then
		spec = if style == "fox" or style == "owl" or style == "hare" then specs[style :: string]() else (styles[style or "mira"] or styles.mira)()
	else
		spec = specs[if dummyLook then style :: string else kind]()
	end
	local rig = newRig(kind)
	rig.joints = spec
	local model = rig.model
	for _, joint in spec do
		joint.built = {}
		for _, s in joint.parts do
			local part = Instance.new("Part")
			if s.shape then
				part.Shape = s.shape
			end
			part.Size = s.size
			part.Color = s.color
			part.Material = s.mat
			part.Transparency = s.alpha or 0
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
			part.Parent = model
			if s.light then
				local light = Instance.new("PointLight")
				light.Color = C(255, 180, 90)
				light.Range = 10
				light.Brightness = 0.7
				light.Parent = part
				local sparkle = Instance.new("ParticleEmitter")
				sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				sparkle.Color = ColorSequence.new(C(255, 200, 100))
				sparkle.Size = NumberSequence.new(0.35, 0)
				sparkle.Lifetime = NumberRange.new(0.5, 1)
				sparkle.Rate = 9
				sparkle.Speed = NumberRange.new(0.3, 1)
				sparkle.LightEmission = 1
				sparkle.Parent = part
			end
			local offset = if typeof(s.offset) == "CFrame" then s.offset else CFrame.new(s.offset)
			table.insert(joint.built, { part = part, offset = offset })
			table.insert(rig.parts, part)
			rig.colors[part] = s.color
			rig.alphas[part] = s.alpha or 0
		end
	end
	model.Parent = parent
	return rig
end

-- angles: joint name -> CFrame applied at that joint. base: world CFrame of the feet.
function Rigs.pose(rig, base: CFrame, angles: { [string]: CFrame })
	local world = {}
	local parts, cframes = {}, {}
	for _, joint in rig.joints do
		local parent = if joint.parent then world[joint.parent] else base
		local cf = parent * CFrame.new(joint.pivot) * (angles[joint.name] or CFrame.identity)
		world[joint.name] = cf
		for _, b in joint.built do
			table.insert(parts, b.part)
			table.insert(cframes, cf * b.offset)
		end
	end
	Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

return Rigs
