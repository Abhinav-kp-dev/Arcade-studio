-- How each outfit looks, built from parts over a body. The same code dresses players (welded on,
-- server), the mannequins in the boutique and the previews in its window (anchored).
--
-- A body is a table of segments { part, offset, size }: Head, UpperTorso, LowerTorso, and
-- L/R UpperArm, LowerArm, UpperLeg, LowerLeg. Every piece is sized from its segment, so it fits
-- any avatar. Front is -Z. Welds named "Sway" or "Flap" are moved by the client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Meshes = require(script.Parent.Config.OutfitMeshes)

local OutfitModels = {}

local C = Color3.fromRGB
local V = Vector3.new
local CF, A = CFrame.new, CFrame.Angles
local MAT = Enum.Material
local FABRIC, METAL, NEON, SMOOTH, LEATHER = MAT.Fabric, MAT.Metal, MAT.Neon, MAT.SmoothPlastic, MAT.Leather

local SEGMENTS = {
	"Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "RightUpperArm", "RightLowerArm",
	"LeftUpperLeg", "LeftLowerLeg", "RightUpperLeg", "RightLowerLeg",
}

-- R6 bodies have one part per limb: split it in two.
local R6 = {
	UpperTorso = { "Torso", 0.2, 0.8 }, LowerTorso = { "Torso", -0.8, 0.2 },
	LeftUpperArm = { "Left Arm", 0.5, 0.5 }, LeftLowerArm = { "Left Arm", -0.5, 0.5 },
	RightUpperArm = { "Right Arm", 0.5, 0.5 }, RightLowerArm = { "Right Arm", -0.5, 0.5 },
	LeftUpperLeg = { "Left Leg", 0.5, 0.5 }, LeftLowerLeg = { "Left Leg", -0.5, 0.5 },
	RightUpperLeg = { "Right Leg", 0.5, 0.5 }, RightLowerLeg = { "Right Leg", -0.5, 0.5 },
}

-- The segments of a player's character.
function OutfitModels.bodyOf(character: Model): { [string]: any }
	local body = {}
	for _, name in SEGMENTS do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			body[name] = { part = part, offset = CFrame.identity, size = if name == "Head" then V(1.2, 1.2, 1.2) else part.Size }
		elseif R6[name] then
			local rule = R6[name]
			local limb = character:FindFirstChild(rule[1])
			if limb and limb:IsA("BasePart") then
				body[name] = { part = limb, offset = CF(0, rule[2], 0), size = V(limb.Size.X, limb.Size.Y * rule[3], limb.Size.Z) }
			end
		end
	end
	return body
end

-- A plain figure to stand in a window, about five studs tall, with its feet at `base`.
function OutfitModels.mannequin(base: CFrame, parent: Instance): { [string]: any }
	local body = {}
	local skin = C(226, 214, 204)
	local function seg(name: string, at: Vector3, size: Vector3, ball: boolean?)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Color = skin
		part.Material = SMOOTH
		part.Size = size * 0.86
		part.CFrame = base * CF(at)
		if ball then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.Parent = parent
		body[name] = { part = part, offset = CFrame.identity, size = size }
	end
	for _, side in { { "Left", -0.5 }, { "Right", 0.5 } } do
		seg(side[1] .. "LowerLeg", V(side[2], 0.55, 0), V(0.9, 1.1, 0.9))
		seg(side[1] .. "UpperLeg", V(side[2], 1.65, 0), V(0.95, 1.1, 0.95))
		seg(side[1] .. "UpperArm", V(side[2] * 3, 3.55, 0), V(0.9, 1.0, 0.9))
		seg(side[1] .. "LowerArm", V(side[2] * 3, 2.55, 0), V(0.85, 1.0, 0.85))
	end
	seg("LowerTorso", V(0, 2.45, 0), V(1.95, 0.5, 0.95))
	seg("UpperTorso", V(0, 3.4, 0), V(2, 1.4, 1))
	seg("Head", V(0, 4.7, 0), V(1.2, 1.2, 1.2), true)
	return body
end

---------------------------------------------------------------- sculpted outfits
-- The sizes the meshes were modelled round: a standard blocky R15 avatar.
local MODELLED = {
	UpperTorso = V(2, 1.6, 1), LowerTorso = V(2, 0.4, 1),
	LeftUpperArm = V(1, 1.17, 1), LeftLowerArm = V(1, 1.05, 1), RightUpperArm = V(1, 1.17, 1), RightLowerArm = V(1, 1.05, 1),
	LeftUpperLeg = V(1, 1.22, 1), LeftLowerLeg = V(1, 1.19, 1), RightUpperLeg = V(1, 1.22, 1), RightLowerLeg = V(1, 1.19, 1),
}

-- Holds `part` at `offset` from a segment: welded for a player, anchored for a mannequin.
local function hang(seg: any, part: BasePart, offset: CFrame, welded: boolean, swing: any?)
	local c0 = seg.offset * offset
	part.CFrame = seg.part.CFrame * c0
	part.Anchored = not welded
	if welded then
		local weld = Instance.new("Weld")
		weld.Name = if swing then "Sway" else "Weld"
		weld.Part0 = seg.part
		weld.Part1 = part
		weld.C0 = c0
		if swing then
			weld:SetAttribute("Base", c0)
			weld:SetAttribute("Hinge", seg.offset * CF(swing.hinge))
			weld:SetAttribute("Phase", swing.phase)
			weld:SetAttribute("Amount", swing.amount)
			weld:SetAttribute("Heavy", swing.heavy)
			weld:SetAttribute("Side", swing.side)
		end
		weld.Parent = part
	end
end

-- The sculpted version of an outfit, stretched to fit the body. False if it is not uploaded
-- or has not loaded.
local function sculpted(id: string, body: { [string]: any }, folder: Instance, welded: boolean): boolean
	local info = Meshes[id]
	local kit = info and ReplicatedStorage:FindFirstChild("ArtKit")
	local template = kit and kit:FindFirstChild("outfit_" .. id)
	if not template then
		return false
	end
	for index, mesh in info do
		local seg = body[mesh.segment]
		local source = template:FindFirstChild(mesh.key)
		if seg and source then
			local fit = seg.size / MODELLED[mesh.segment]
			local part = source:Clone() :: BasePart
			-- Named for the garment, never like a body part: the Animator finds joints by name.
			part.Name = "Garment_" .. mesh.key
			part.Size = mesh.size * fit
			local swing = mesh.swing and {
				hinge = mesh.swing.hinge * fit, heavy = mesh.swing.heavy, amount = mesh.swing.amount,
				side = mesh.swing.side, phase = index * 0.7,
			}
			hang(seg, part, CF(mesh.offset * fit), welded, swing)
			part.Parent = folder
		end
	end
	return true
end

---------------------------------------------------------------- the maker
local function maker(body: { [string]: any }, folder: Instance, welded: boolean)
	-- piece(segment, size, offset, color, material, opts). size and offset are in studs.
	local function piece(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, opts: any?): BasePart?
		local seg = body[name]
		if not seg then
			return nil
		end
		opts = opts or {}
		local part = Instance.new("Part")
		if opts.shape then
			part.Shape = opts.shape
		end
		part.Size = size
		part.Color = color
		part.Material = material or FABRIC
		part.Transparency = opts.alpha or 0
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Massless = true
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		if opts.round then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		local c0 = seg.offset * offset
		part.CFrame = seg.part.CFrame * c0
		if welded then
			part.Anchored = false
			local weld = Instance.new("Weld")
			weld.Name = opts.move or "Weld"
			weld.Part0 = seg.part
			weld.Part1 = part
			weld.C0 = c0
			if opts.move then
				weld:SetAttribute("Base", c0)
				weld:SetAttribute("Phase", opts.phase or 0)
				weld:SetAttribute("Amount", opts.amount or 1)
				weld:SetAttribute("Hinge", seg.offset * (opts.hinge or offset))
			end
			weld.Parent = part
		else
			part.Anchored = true
		end
		part.Parent = folder
		return part
	end
	local function size(name: string): Vector3
		return if body[name] then body[name].size else V(1, 1, 1)
	end
	return piece, size
end

---------------------------------------------------------------- shared garments
-- A close shell over a segment, a little larger than it.
local function shell(piece, size, name: string, color: Color3, material: Enum.Material?, grow: number?, height: number?, shift: number?)
	local s = size(name)
	local g = grow or 0.1
	return piece(name, V(s.X + g, s.Y * (height or 1) + 0.02, s.Z + g), CF(0, shift or 0, 0), color, material)
end

-- Sleeves, trousers and boots are shells over pairs of segments.
local function limbs(piece, size, part: string, color: Color3, material: Enum.Material?, grow: number?, height: number?, shift: number?)
	for _, side in { "Left", "Right" } do
		shell(piece, size, side .. part, color, material, grow, height, shift)
	end
end

-- A hanging panel from the hips, hinged at its top so the client can swing it.
local function tail(piece, size, x: number, z: number, width: number, length: number, color: Color3, trim: Color3?, phase: number)
	local s = size("LowerTorso")
	local lean = if z > 0 then -0.1 else 0.1 -- the hem hangs away from the legs
	local top = CF(x, -s.Y / 2, z * (s.Z / 2 + 0.12)) * A(lean, 0, 0)
	local swing = { move = "Sway", phase = phase, amount = if z > 0 then 1 else -0.45, hinge = top }
	piece("LowerTorso", V(width, length, 0.1), top * CF(0, -length / 2, 0), color, FABRIC, swing)
	if trim then
		piece("LowerTorso", V(width + 0.04, 0.14, 0.14), top * CF(0, -length + 0.05, 0), trim, METAL, swing)
	end
end

local function belt(piece, size, color: Color3, buckle: Color3)
	local s = size("LowerTorso")
	piece("LowerTorso", V(s.X + 0.22, 0.28, s.Z + 0.22), CF(0, s.Y * 0.2, 0), color, LEATHER)
	piece("LowerTorso", V(0.36, 0.34, 0.12), CF(0, s.Y * 0.2, -s.Z / 2 - 0.14), buckle, METAL)
end

local function particles(holder: BasePart?, color: Color3, rate: number, size: number, life: number, speed: number, drop: number, texture: string?)
	if not holder then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Name = "Aura"
	e.Texture = texture or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new(size, 0)
	e.Transparency = NumberSequence.new(0.15, 1)
	e.Lifetime = NumberRange.new(life * 0.7, life)
	e.Rate = rate
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = V(0, -drop, 0)
	e.LightEmission = 0.9
	e.LockedToPart = false
	e.Parent = holder
end

local function auraBox(piece, size): BasePart?
	local s = size("UpperTorso")
	return piece("UpperTorso", V(s.X + 1.2, s.Y + 1.6, s.Z + 1.2), CF(0, -0.4, 0), Color3.new(1, 1, 1), SMOOTH, { alpha = 1 })
end

---------------------------------------------------------------- the six outfits
local designs = {}

function designs.rags(piece, size)
	local cloth, dark, patch, rope = C(150, 126, 98), C(104, 88, 72), C(116, 128, 122), C(196, 170, 120)
	local t = size("UpperTorso")
	shell(piece, size, "UpperTorso", cloth, FABRIC, 0.1)
	piece("UpperTorso", V(0.55, 0.5, 0.08), CF(-t.X * 0.22, -0.15, -t.Z / 2 - 0.08) * A(0, 0, 0.2), patch)
	piece("UpperTorso", V(0.4, 0.45, 0.08), CF(t.X * 0.24, 0.2, -t.Z / 2 - 0.08) * A(0, 0, -0.25), C(146, 90, 76))
	piece("UpperTorso", V(0.14, t.Y * 0.9, 0.08), CF(0.1, 0, -t.Z / 2 - 0.09) * A(0, 0, 0.5), dark)
	shell(piece, size, "LowerTorso", dark, FABRIC, 0.08)
	local s = size("LowerTorso")
	piece("LowerTorso", V(s.X + 0.2, 0.16, s.Z + 0.2), CF(0, s.Y * 0.2, 0), rope, FABRIC)
	piece("LowerTorso", V(0.14, 0.7, 0.12), CF(0.3, -0.25, -s.Z / 2 - 0.14) * A(0, 0, 0.15), rope)
	limbs(piece, size, "UpperArm", cloth, FABRIC, 0.08, 0.7, 0.12)
	limbs(piece, size, "UpperLeg", dark, FABRIC, 0.08)
	local knee = size("LeftUpperLeg")
	piece("LeftUpperLeg", V(0.55, 0.45, 0.08), CF(0, -knee.Y * 0.3, -knee.Z / 2 - 0.07), patch)
	limbs(piece, size, "LowerLeg", C(86, 62, 46), LEATHER, 0.12, 0.5, -size("LeftLowerLeg").Y * 0.24)
end

function designs.willow(piece, size)
	local leaf, deep, trim, leather = C(104, 164, 96), C(62, 108, 70), C(222, 196, 128), C(110, 78, 50)
	local t = size("UpperTorso")
	shell(piece, size, "UpperTorso", leaf, FABRIC, 0.14)
	piece("UpperTorso", V(0.5, 0.5, 0.1), CF(0, t.Y * 0.36, -t.Z / 2 - 0.08) * A(0, 0, math.pi / 4), trim, FABRIC)
	piece("UpperTorso", V(0.12, t.Y * 0.85, 0.08), CF(0, -0.05, -t.Z / 2 - 0.1), trim)
	shell(piece, size, "LowerTorso", leaf, FABRIC, 0.14)
	belt(piece, size, leather, trim)
	local w = size("LowerTorso").X
	tail(piece, size, 0, -1, w * 0.9, 1.0, leaf, trim, 0)
	tail(piece, size, 0, 1, w * 0.95, 1.2, deep, trim, 1.4)
	limbs(piece, size, "UpperArm", leaf, FABRIC, 0.14, 0.75, 0.1)
	limbs(piece, size, "LowerArm", leather, LEATHER, 0.1, 0.55, -0.12)
	limbs(piece, size, "UpperLeg", C(92, 84, 70), FABRIC, 0.08)
	limbs(piece, size, "LowerLeg", leather, LEATHER, 0.14, 0.75, -0.1)
	-- a sprig of leaves on the shoulder
	local a = size("LeftUpperArm")
	for i = -1, 1 do
		piece("LeftUpperArm", V(0.3, 0.7, 0.1), CF(-a.X / 2 - 0.05, a.Y / 2 - 0.05, i * 0.22) * A(i * 0.5, 0, 0.8), C(150, 214, 110), SMOOTH, { round = true })
	end
	particles(auraBox(piece, size), C(170, 232, 110), 4, 0.3, 1.4, 0.6, 1.6)
end

function designs.tidewater(piece, size)
	local sea, foam, navy, sand = C(62, 160, 178), C(226, 244, 244), C(36, 56, 92), C(214, 190, 140)
	local t = size("UpperTorso")
	shell(piece, size, "UpperTorso", foam, FABRIC, 0.06)
	-- the haori: a back and two open fronts with white lapels
	piece("UpperTorso", V(t.X + 0.3, t.Y + 0.1, 0.14), CF(0, 0, t.Z / 2 + 0.1), sea)
	for _, x in { -1, 1 } do
		piece("UpperTorso", V(t.X * 0.34, t.Y + 0.1, 0.14), CF(x * t.X * 0.36, 0, -t.Z / 2 - 0.1), sea)
		piece("UpperTorso", V(0.16, t.Y + 0.12, 0.18), CF(x * t.X * 0.18, 0, -t.Z / 2 - 0.12) * A(0, 0, x * 0.08), foam)
		piece("UpperTorso", V(0.14, t.Y, t.Z + 0.2), CF(x * (t.X / 2 + 0.1), 0, 0), sea)
	end
	-- a wave crest across the back
	for i = -2, 2 do
		piece("UpperTorso", V(0.42, 0.42, 0.06), CF(i * 0.36, -0.28 + (i % 2) * 0.12, t.Z / 2 + 0.18), foam, SMOOTH, { round = true })
	end
	shell(piece, size, "LowerTorso", navy, FABRIC, 0.12)
	belt(piece, size, navy, sand)
	local w = size("LowerTorso").X
	tail(piece, size, -w * 0.3, -1, w * 0.36, 1.3, sea, foam, 0.3)
	tail(piece, size, w * 0.3, -1, w * 0.36, 1.3, sea, foam, 0.9)
	tail(piece, size, 0, 1, w + 0.2, 1.5, sea, foam, 1.7)
	-- wide hanging sleeves
	limbs(piece, size, "UpperArm", sea, FABRIC, 0.18)
	for _, side in { "Left", "Right" } do
		local name = side .. "LowerArm"
		local s = size(name)
		piece(name, V(s.X + 0.34, s.Y * 0.75, s.Z + 0.6), CF(0, s.Y * 0.1, 0.08), sea)
		piece(name, V(s.X + 0.38, 0.14, s.Z + 0.64), CF(0, -s.Y * 0.3, 0.08), foam)
	end
	-- loose pleated trousers and sandals
	limbs(piece, size, "UpperLeg", navy, FABRIC, 0.22)
	limbs(piece, size, "LowerLeg", navy, FABRIC, 0.3, 0.8, 0.1)
	limbs(piece, size, "LowerLeg", sand, LEATHER, 0.1, 0.16, -size("LeftLowerLeg").Y * 0.42)
	particles(auraBox(piece, size), C(150, 230, 255), 6, 0.28, 1.1, 0.8, 3)
end

function designs.emberguard(piece, size)
	local red, black, gold, coal = C(166, 46, 56), C(44, 34, 40), C(232, 182, 84), C(255, 130, 50)
	local t = size("UpperTorso")
	shell(piece, size, "UpperTorso", red, FABRIC, 0.16)
	piece("UpperTorso", V(t.X * 0.42, t.Y + 0.05, 0.1), CF(0, 0, -t.Z / 2 - 0.1), black, LEATHER)
	for i = 0, 2 do
		piece("UpperTorso", V(0.16, 0.16, 0.1), CF(t.X * 0.27, t.Y * 0.28 - i * 0.32, -t.Z / 2 - 0.13), coal, NEON)
	end
	for _, x in { -1, 1 } do
		piece("UpperTorso", V(0.14, t.Y, 0.14), CF(x * t.X * 0.22, 0, -t.Z / 2 - 0.12), gold, METAL)
		-- the high collar
		piece("UpperTorso", V(0.5, 0.55, 0.14), CF(x * 0.45, t.Y / 2 + 0.16, -0.18) * A(-0.2, x * 0.7, x * -0.25), red)
	end
	piece("UpperTorso", V(1.2, 0.6, 0.14), CF(0, t.Y / 2 + 0.2, t.Z / 2) * A(0.2, 0, 0), red)
	for _, side in { "Left", "Right" } do
		local x = if side == "Left" then -1 else 1
		local name = side .. "UpperArm"
		local s = size(name)
		piece(name, V(s.X + 0.6, 0.6, s.Z + 0.5), CF(x * 0.1, s.Y / 2, 0) * A(0, 0, x * -0.2), black, METAL, { round = true })
		piece(name, V(s.X + 0.66, 0.14, s.Z + 0.56), CF(x * 0.12, s.Y / 2 - 0.08, 0) * A(0, 0, x * -0.2), gold, METAL)
	end
	limbs(piece, size, "UpperArm", red, FABRIC, 0.14)
	limbs(piece, size, "LowerArm", black, METAL, 0.2, 0.7, -0.14)
	limbs(piece, size, "LowerArm", gold, METAL, 0.28, 0.12, size("LeftLowerArm").Y * 0.14)
	shell(piece, size, "LowerTorso", red, FABRIC, 0.14)
	belt(piece, size, black, gold)
	local w = size("LowerTorso").X
	tail(piece, size, -w * 0.3, 1, w * 0.46, 2.4, red, gold, 0)
	tail(piece, size, w * 0.3, 1, w * 0.46, 2.4, red, gold, 1.1)
	tail(piece, size, -w * 0.4, -1, w * 0.22, 1.7, red, gold, 2.0)
	tail(piece, size, w * 0.4, -1, w * 0.22, 1.7, red, gold, 2.8)
	limbs(piece, size, "UpperLeg", black, FABRIC, 0.08)
	limbs(piece, size, "LowerLeg", black, LEATHER, 0.2, 0.9, -0.06)
	limbs(piece, size, "LowerLeg", gold, METAL, 0.28, 0.12, size("LeftLowerLeg").Y * 0.36)
	particles(auraBox(piece, size), coal, 8, 0.32, 1.2, 1, -3)
end

function designs.starfall(piece, size)
	local night, violet, silver, star = C(44, 46, 104), C(112, 92, 200), C(214, 222, 240), C(150, 214, 255)
	local t = size("UpperTorso")
	shell(piece, size, "UpperTorso", night, FABRIC, 0.14)
	-- silver breast lines meeting at a star
	for _, x in { -1, 1 } do
		piece("UpperTorso", V(0.1, t.Y * 0.8, 0.08), CF(x * t.X * 0.2, 0.05, -t.Z / 2 - 0.1) * A(0, 0, x * -0.45), silver, METAL)
		piece("UpperTorso", V(0.08, t.Y + 0.04, 0.08), CF(x * (t.X / 2 + 0.04), 0, -t.Z / 2 - 0.06), star, NEON)
	end
	piece("UpperTorso", V(0.34, 0.34, 0.1), CF(0, 0.18, -t.Z / 2 - 0.14) * A(0, 0, math.pi / 4), star, NEON)
	piece("UpperTorso", V(0.12, 0.66, 0.08), CF(0, 0.18, -t.Z / 2 - 0.13), star, NEON)
	piece("UpperTorso", V(0.66, 0.12, 0.08), CF(0, 0.18, -t.Z / 2 - 0.13), star, NEON)
	-- the cape: three falling panels, wider as they go
	local top = CF(0, t.Y / 2, t.Z / 2 + 0.16)
	for i = 1, 3 do
		local y = -(i - 1) * 1.05
		local at = top * CF(0, y - 0.55, (i - 1) * 0.16) * A(-(0.1 + i * 0.04), 0, 0)
		local swing = { move = "Sway", phase = i * 0.7, amount = 0.35 + i * 0.2, hinge = top }
		piece("UpperTorso", V(t.X * (0.95 + i * 0.16), 1.14, 0.1), at, if i == 3 then violet else night, FABRIC, swing)
		piece("UpperTorso", V(0.14, 0.14, 0.06), at * CF((i - 2) * 0.55, 0.1, 0.09) * A(0, 0, math.pi / 4), star, NEON, swing)
	end
	piece("UpperTorso", V(t.X * 1.2, 0.18, 0.2), top, silver, METAL)
	-- a crescent over one shoulder
	local a = size("LeftUpperArm")
	for i = 0, 4 do
		local turn = -0.9 + i * 0.45
		piece("LeftUpperArm", V(0.16, 0.4, a.Z + 0.3), CF(-0.2 - math.cos(turn) * 0.45, a.Y / 2 + math.sin(turn) * 0.45, 0) * A(0, 0, -turn), silver, METAL)
	end
	-- a hair ornament
	local h = size("Head")
	piece("Head", V(0.3, 0.3, 0.1), CF(h.X * 0.42, h.Y * 0.42, -h.Z * 0.25) * A(0, 0.5, math.pi / 4), star, NEON)
	piece("Head", V(0.08, 0.55, 0.08), CF(h.X * 0.5, h.Y * 0.3, -h.Z * 0.2) * A(0, 0, -0.6), silver, METAL)
	limbs(piece, size, "UpperArm", night, FABRIC, 0.14)
	limbs(piece, size, "LowerArm", violet, FABRIC, 0.24, 0.6, -0.18)
	limbs(piece, size, "LowerArm", star, NEON, 0.3, 0.06, size("LeftLowerArm").Y * 0.12)
	shell(piece, size, "LowerTorso", night, FABRIC, 0.14)
	belt(piece, size, silver, star)
	local w = size("LowerTorso").X
	tail(piece, size, 0, -1, w * 0.4, 1.6, violet, silver, 0.5)
	limbs(piece, size, "UpperLeg", night, FABRIC, 0.08)
	limbs(piece, size, "LowerLeg", silver, METAL, 0.18, 0.85, -0.08)
	limbs(piece, size, "LowerLeg", star, NEON, 0.24, 0.05, size("LeftLowerLeg").Y * 0.3)
	particles(auraBox(piece, size), star, 10, 0.34, 1.5, 0.8, 1.2)
end

function designs.dawnfire(piece, size)
	local white, gold, red, light = C(248, 244, 234), C(244, 192, 76), C(196, 52, 60), C(255, 224, 140)
	local t = size("UpperTorso")
	shell(piece, size, "UpperTorso", white, FABRIC, 0.14)
	piece("UpperTorso", V(t.X * 0.7, t.Y * 0.55, 0.14), CF(0, t.Y * 0.14, -t.Z / 2 - 0.1), gold, METAL)
	piece("UpperTorso", V(0.42, 0.42, 0.12), CF(0, t.Y * 0.14, -t.Z / 2 - 0.19) * A(0, 0, math.pi / 4), light, NEON)
	for _, x in { -1, 1 } do
		piece("UpperTorso", V(0.14, t.Y * 0.8, 0.1), CF(x * t.X * 0.24, -0.1, -t.Z / 2 - 0.09) * A(0, 0, x * -0.25), red)
		piece("UpperTorso", V(0.55, 0.6, 0.12), CF(x * 0.5, t.Y / 2 + 0.22, t.Z / 2 - 0.2) * A(0.1, x * -0.5, x * -0.35), gold, METAL)
	end
	for _, side in { "Left", "Right" } do
		local x = if side == "Left" then -1 else 1
		local name = side .. "UpperArm"
		local s = size(name)
		for i = 0, 2 do
			piece(name, V(s.X + 0.75 - i * 0.18, 0.3, s.Z + 0.55 - i * 0.12), CF(x * (0.16 + i * 0.05), s.Y / 2 - i * 0.24, 0) * A(0, 0, x * -0.3), if i == 1 then white else gold, if i == 1 then SMOOTH else METAL)
		end
		piece(name, V(0.2, 0.2, 0.2), CF(x * (s.X / 2 + 0.45), s.Y / 2 + 0.05, 0), light, NEON, { shape = Enum.PartType.Ball })
	end
	limbs(piece, size, "UpperArm", white, FABRIC, 0.12)
	limbs(piece, size, "LowerArm", gold, METAL, 0.2, 0.65, -0.16)
	limbs(piece, size, "LowerArm", light, NEON, 0.28, 0.05, -0.02)
	shell(piece, size, "LowerTorso", white, FABRIC, 0.14)
	belt(piece, size, red, gold)
	local w = size("LowerTorso").X
	tail(piece, size, -w * 0.34, 1, w * 0.42, 2.7, white, gold, 0)
	tail(piece, size, w * 0.34, 1, w * 0.42, 2.7, white, gold, 0.9)
	tail(piece, size, 0, 1, w * 0.3, 2.3, red, gold, 1.8)
	tail(piece, size, 0, -1, w * 0.34, 1.8, red, gold, 2.6)
	limbs(piece, size, "UpperLeg", white, FABRIC, 0.08)
	limbs(piece, size, "LowerLeg", gold, METAL, 0.2, 0.85, -0.08)
	-- the halo: a ring of light behind the head
	local h = size("Head")
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		piece("Head", V(0.34, 0.1, 0.1), CF(math.cos(a) * 0.82, h.Y * 0.62 + math.sin(a) * 0.82, h.Z / 2 + 0.3) * A(0, 0, a + math.pi / 2), light, NEON)
	end
	-- wings of light: two fans of blades behind the back
	for _, x in { -1, 1 } do
		for i = 0, 4 do
			local length = 2.9 - i * 0.34
			local root = CF(x * 0.35, 0.25 - i * 0.2, t.Z / 2 + 0.34) * A(0, x * -0.25, x * (0.55 - i * 0.34))
			piece("UpperTorso", V(length, 0.26 - i * 0.02, 0.08), root * CF(x * length / 2, 0, 0), if i % 2 == 0 then light else C(255, 250, 232), NEON,
				{ move = "Flap", phase = i * 0.18, amount = x, alpha = 0.18 + i * 0.08, hinge = root })
		end
	end
	particles(auraBox(piece, size), light, 14, 0.42, 1.6, 1.2, -1.2)
end

-- color, rate, size, life, speed, fall
local AURAS: { [string]: { any } } = {
	willow = { C(170, 232, 110), 3, 0.24, 1.4, 0.5, 1.4 },
	tidewater = { C(150, 230, 255), 4, 0.22, 1.1, 0.7, 2.6 },
	emberguard = { C(255, 140, 50), 5, 0.24, 1.2, 0.8, -2.6 },
	starfall = { C(150, 214, 255), 6, 0.26, 1.5, 0.7, 1 },
	dawnfire = { C(255, 224, 140), 7, 0.3, 1.6, 0.9, -1 },
}

-- Dresses `body` in an outfit, putting the parts in a new model under `parent`.
function OutfitModels.dress(id: string, body: { [string]: any }, parent: Instance, welded: boolean): Model?
	local design = designs[id]
	if not design then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "LanternOutfit"
	local piece, size = maker(body, model, welded)
	if sculpted(id, body, model, welded) then
		-- the sculpted outfits keep the drifting motes of their rank, a little quieter
		local aura = AURAS[id]
		if aura then
			particles(auraBox(piece, size), table.unpack(aura))
		end
	else
		design(piece, size)
	end
	model.Parent = parent
	return model
end

return OutfitModels
