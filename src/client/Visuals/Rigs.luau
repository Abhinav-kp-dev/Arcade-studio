-- Original low-poly creature and character models built from parts, posed by joint angles.
-- Rig space: feet at y = 0, facing -Z.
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

specs.flicker = function()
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

-- Creates the parts and returns a rig that can be posed every frame.
function Rigs.build(kind: string, style: string?, parent: Instance)
	local spec
	if kind == "npc" then
		spec = if style == "fox" then specs.flicker() else (styles[style or "mira"] or styles.mira)()
	else
		spec = specs[kind]()
	end
	local model = Instance.new("Model")
	model.Name = kind
	local rig = { model = model, joints = spec, parts = {}, colors = {}, alphas = {} }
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
