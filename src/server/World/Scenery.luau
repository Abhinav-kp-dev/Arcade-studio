-- Low-poly props: trees, rocks, houses, lamps, lanterns, fences.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Models = require(script.Parent.Models)

local Scenery = {}

local WOOD = Color3.fromRGB(104, 72, 48)
local DARKWOOD = Color3.fromRGB(70, 48, 36)
local STONE = Color3.fromRGB(122, 122, 134)
local WARM = Color3.fromRGB(255, 186, 96)

-- An invisible box, so buildings and trunks stay solid without expensive mesh collision.
local function solid(parent, cf: CFrame, size: Vector3)
	local part = Kit.part(parent, { name = "Solid", size = size, cf = cf, alpha = 1, shadow = false })
	part.CanQuery = false
	return part
end
Scenery.solid = solid

-- A collision box fitted to what a model actually looks like. `width` trims overhangs.
local function solidFor(parent, model: Model, width: number?)
	local cf, size = model:GetBoundingBox()
	return solid(parent, cf, Vector3.new(size.X * (width or 0.85), size.Y, size.Z * (width or 0.85)))
end
Scenery.solidFor = solidFor

local function turned(pos: Vector3, rng: Random): CFrame
	return CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
end

-- Places a mesh prop if it loaded. Leaves are tagged so they fade when they block the camera.
function Scenery.prop(parent, name: string, cf: CFrame, scale: number?, foliage: boolean?): Model?
	local model = Models.place(parent, name, cf, scale)
	if model and foliage then
		for _, part in model:GetChildren() do
			part:AddTag("Foliage")
			part.CanQuery = true -- so the camera can find it and fade it
		end
	end
	return model
end

-- A part squashed into an ellipsoid: mushroom caps, petals, moss.
local function blob(parent, size: Vector3, position: Vector3, color: Color3, material: Enum.Material?): Part
	local part = Kit.part(parent, { size = size, pos = position, color = color, mat = material, collide = false, shadow = false })
	part.CanQuery = false
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end
Scenery.blob = blob

-- The valley's lantern: a round paper shade with gold caps, two red bands and a tassel, hung
-- with its middle at `at`. Returns the shade, which is the part that glows.
local GOLD = Color3.fromRGB(226, 178, 84)
local CRIMSON = Color3.fromRGB(184, 46, 52)
local PAPER = Color3.fromRGB(238, 150, 76)

function Scenery.paperLantern(parent, at: CFrame, scale: number): Part
	local upright = CFrame.Angles(0, 0, math.pi / 2)
	local function piece(offset: Vector3, size: Vector3, color: Color3, material: Enum.Material, shape: Enum.PartType?): Part
		local turn = if shape == Enum.PartType.Cylinder then upright else CFrame.identity
		local part = Kit.part(parent, { size = size * scale, cf = at * CFrame.new(offset * scale) * turn, color = color, mat = material, shape = shape, collide = false, shadow = false })
		part.CanQuery = false
		part.CanTouch = false
		return part
	end
	local glass = piece(Vector3.zero, Vector3.new(1.55, 1.8, 1.55), PAPER, Enum.Material.Neon)
	glass.Name = "Glass"
	local round = Instance.new("SpecialMesh")
	round.MeshType = Enum.MeshType.Sphere
	round.Parent = glass
	-- cylinders lie along X, so their size reads (height, width, width)
	for _, y in { 0.9, -0.9 } do
		piece(Vector3.new(0, y, 0), Vector3.new(0.24, 0.82, 0.82), GOLD, Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	for _, y in { 0.45, -0.45 } do
		piece(Vector3.new(0, y, 0), Vector3.new(0.12, 1.4, 1.4), CRIMSON, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	end
	piece(Vector3.new(0, -1.15, 0), Vector3.one * 0.28, GOLD, Enum.Material.Metal, Enum.PartType.Ball)
	piece(Vector3.new(0, -1.6, 0), Vector3.new(0.2, 0.7, 0.2), CRIMSON, Enum.Material.Fabric)
	return glass
end

-- A lantern hanging on a cord. Used sparingly, on a few trees beside the paths.
function Scenery.hangingLantern(parent, top: Vector3, drop: number)
	Kit.part(parent, { size = Vector3.new(0.14, drop, 0.14), pos = top - Vector3.new(0, drop / 2, 0), color = Color3.fromRGB(150, 118, 70), mat = Enum.Material.Fabric, collide = false, shadow = false })
	-- No PointLight here: this close to the crown it turns the leaves gold. The neon glows by itself.
	Scenery.paperLantern(parent, CFrame.new(top - Vector3.new(0, drop + 1.1, 0)), 1.05)
end

-- No two crowns alike: each clump is nudged, resized and shaded, and some trees lose one.
local function varyCrown(model: Model, scale: number, rng: Random, deep: boolean?)
	local clumps = {}
	for _, part in model:GetChildren() do
		if part.Name == "canopy" then
			table.insert(clumps, part :: BasePart)
		end
	end
	local spare = if deep then 2 elseif rng:NextNumber() < 0.45 then 1 else 0
	for _ = 1, spare do
		if #clumps > 3 then
			table.remove(clumps, rng:NextInteger(2, #clumps)):Destroy()
		end
	end
	local shade = rng:NextNumber(-0.05, 0.07)
	-- Leaf meshes that wrap their own branches must stay where they are; only loose clumps move.
	local loose = #clumps > 2
	for _, part in clumps do
		if loose then
			part.CFrame += Vector3.new(rng:NextNumber(-1.4, 1.4), rng:NextNumber(-0.8, 1.4), rng:NextNumber(-1.4, 1.4)) * scale
			part.Size *= rng:NextNumber(0.86, 1.16)
		end
		local h, sat, v = part.Color:ToHSV()
		part.Color = Color3.fromHSV(h + rng:NextNumber(-0.02, 0.02), sat, math.clamp(v + shade, 0.2, 0.62))
		part:AddTag("Foliage")
		part.CanQuery = true -- so the camera can find it and fade it
	end
end

-- The great forest tree: a thick mossy trunk and a broad crown high enough to walk under.
-- `hang` is a direction to hang a lantern toward, for the trees that carry one.
function Scenery.greatTree(parent, pos: Vector3, scale: number, rng: Random, hang: Vector3?, deep: boolean?)
	local pick = rng:NextNumber()
	local kind = if pick < 0.4 then "greatoak" elseif pick < 0.7 then "greatoak2" else "greatoak3"
	local model = Scenery.prop(parent, kind, turned(pos - Vector3.new(0, 0.2, 0), rng), scale)
	local canopyFloor = 14 * scale
	if model then
		varyCrown(model, scale, rng, deep)
	else
		Kit.pillar(parent, pos + Vector3.new(0, 7 * scale, 0), 14 * scale, 3.4 * scale, WOOD, Enum.Material.Wood)
		local green = Color3.fromRGB(70 + rng:NextInteger(0, 24), 110, 46)
		for _, o in { Vector3.new(0, 20, 0), Vector3.new(8, 16, 2), Vector3.new(-8, 17, -2), Vector3.new(1, 16, 8), Vector3.new(-2, 17, -8) } do
			local leaves = blob(parent, Vector3.new(16, 9, 16) * scale, pos + o * scale, green, Enum.Material.LeafyGrass)
			leaves:AddTag("Foliage")
		end
	end
	solid(parent, CFrame.new(pos + Vector3.new(0, 5 * scale, 0)), Vector3.new(5 * scale, 10 * scale, 5 * scale))
	if hang and hang.Magnitude > 0 then
		local side = hang.Unit * 8 * scale
		Scenery.hangingLantern(parent, pos + side + Vector3.new(0, canopyFloor + 1, 0), math.max(2, canopyFloor - 8))
	end
end

-- A slender young tree that fills the space between the old ones.
function Scenery.youngTree(parent, pos: Vector3, scale: number, rng: Random)
	local model = Scenery.prop(parent, "youngtree", turned(pos - Vector3.new(0, 0.3, 0), rng), scale)
	if model then
		varyCrown(model, scale * 0.6, rng)
		local trunk = model:FindFirstChild("trunk") :: BasePart?
		if trunk then
			trunk.CastShadow = false
		end
	else
		Kit.pillar(parent, pos + Vector3.new(0, 8 * scale, 0), 16 * scale, 1.1 * scale, WOOD, Enum.Material.Wood)
		blob(parent, Vector3.new(9, 6, 9) * scale, pos + Vector3.new(0, 17 * scale, 0), Color3.fromRGB(70, 108, 46), Enum.Material.LeafyGrass)
	end
	solid(parent, CFrame.new(pos + Vector3.new(0, 4 * scale, 0)), Vector3.new(1.4 * scale, 8 * scale, 1.4 * scale))
end

function Scenery.fern(parent, pos: Vector3, scale: number, rng: Random)
	local model = Scenery.prop(parent, "fern", turned(pos - Vector3.new(0, 0.35 * scale, 0), rng), scale)
	if model then
		for _, part in model:GetChildren() do
			(part :: BasePart).CastShadow = false
		end
		return
	end
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2 + rng:NextNumber()
		local frond = Kit.part(parent, {
			size = Vector3.new(0.7, 0.12, 2.6) * scale,
			cf = CFrame.new(pos + Vector3.new(0, 0.9 * scale, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -1.1 * scale) * CFrame.Angles(math.rad(22), 0, 0),
			color = Color3.fromRGB(64, 112, 46), mat = Enum.Material.LeafyGrass, collide = false, shadow = false,
		})
		frond.CanQuery = false
	end
end

function Scenery.stump(parent, pos: Vector3, scale: number, rng: Random)
	if not Scenery.prop(parent, "stump", turned(pos - Vector3.new(0, 0.3, 0), rng), scale) then
		Kit.pillar(parent, pos + Vector3.new(0, 1.4 * scale, 0), 2.8 * scale, 3 * scale, WOOD, Enum.Material.Wood)
	end
	solid(parent, CFrame.new(pos + Vector3.new(0, 1.2 * scale, 0)), Vector3.new(2 * scale, 2.4 * scale, 2 * scale))
end

function Scenery.fallenLog(parent, pos: Vector3, scale: number, rng: Random)
	local cf = turned(pos - Vector3.new(0, 0.25, 0), rng)
	if not Scenery.prop(parent, "log", cf, scale) then
		Kit.part(parent, { size = Vector3.new(9, 1.8, 1.8) * scale, cf = cf * CFrame.new(0, 0.9 * scale, 0), color = WOOD, mat = Enum.Material.Wood })
	end
	solid(parent, cf * CFrame.new(0, 0.9 * scale, 0), Vector3.new(8, 1.6, 1.8) * scale)
end

-- Older callers ask for pines and round trees; both are great trees now.
function Scenery.pine(parent, pos: Vector3, scale: number, rng: Random)
	Scenery.greatTree(parent, pos, scale * 0.75, rng)
end

function Scenery.roundTree(parent, pos: Vector3, scale: number, rng: Random)
	Scenery.greatTree(parent, pos, scale * 0.75, rng)
end

function Scenery.mushrooms(parent, pos: Vector3, rng: Random)
	if Scenery.prop(parent, "mushroom", turned(pos, rng), rng:NextNumber(0.8, 1.3)) then
		return
	end
	for i = 1, 3 do
		local s = rng:NextNumber(0.7, 1.3) * (if i == 1 then 1.3 else 0.8)
		local at = pos + Vector3.new(rng:NextNumber(-1.1, 1.1), 0, rng:NextNumber(-1.1, 1.1))
		blob(parent, Vector3.new(0.45, 1.2, 0.45) * s, at + Vector3.new(0, 0.5 * s, 0), Color3.fromRGB(240, 228, 200))
		blob(parent, Vector3.new(1.5, 0.85, 1.5) * s, at + Vector3.new(0, 1.15 * s, 0), Color3.fromRGB(206, 56, 46))
		for _, o in { Vector3.new(0.35, 1.5, 0.2), Vector3.new(-0.3, 1.52, -0.25), Vector3.new(0.05, 1.58, -0.05) } do
			blob(parent, Vector3.new(0.24, 0.14, 0.24) * s, at + o * s, Color3.fromRGB(255, 250, 236))
		end
	end
end

function Scenery.flowers(parent, pos: Vector3, rng: Random)
	local petals = if rng:NextNumber() < 0.75 then Color3.fromRGB(250, 248, 238) else Color3.fromRGB(150, 190, 255)
	for _ = 1, 4 do
		local at = pos + Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2))
		local h = rng:NextNumber(0.7, 1.3)
		Kit.part(parent, { size = Vector3.new(0.1, h, 0.1), pos = at + Vector3.new(0, h / 2, 0), color = Color3.fromRGB(96, 140, 70), collide = false, shadow = false }).CanQuery = false
		blob(parent, Vector3.new(0.62, 0.18, 0.62), at + Vector3.new(0, h, 0), petals)
		blob(parent, Vector3.new(0.22, 0.16, 0.22), at + Vector3.new(0, h + 0.1, 0), Color3.fromRGB(255, 204, 70))
	end
end

function Scenery.rock(parent, pos: Vector3, scale: number, rng: Random)
	local mossy = rng:NextNumber() < 0.5
	if Scenery.prop(parent, "rock", turned(pos - Vector3.new(0, 0.3 * scale, 0), rng), scale) then
		solid(parent, CFrame.new(pos + Vector3.new(0, 1.4 * scale, 0)), Vector3.new(4.4, 2.8, 3.6) * scale)
		if mossy then
			blob(parent, Vector3.new(3.2, 0.9, 2.8) * scale, pos + Vector3.new(0, 2.75 * scale, 0), Color3.fromRGB(94, 128, 56), Enum.Material.Grass)
		end
		return
	end
	for i = 1, 3 do
		local s = Vector3.new(rng:NextNumber(1.5, 3), rng:NextNumber(1, 2.4), rng:NextNumber(1.5, 3)) * scale
		Kit.part(parent, {
			size = s,
			cf = CFrame.new(pos + Vector3.new((i - 2) * scale, s.Y * 0.3, rng:NextNumber(-1, 1) * scale))
				* CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)),
			color = STONE:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.2)),
			mat = Enum.Material.Slate,
		})
	end
end

function Scenery.tuft(parent, pos: Vector3, rng: Random)
	for _ = 1, 3 do
		local h = rng:NextNumber(0.6, 1.5)
		Kit.part(parent, {
			size = Vector3.new(0.18, h, 0.18),
			cf = CFrame.new(pos + Vector3.new(rng:NextNumber(-0.6, 0.6), h / 2, rng:NextNumber(-0.6, 0.6))) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3)),
			color = Color3.fromRGB(104, 150, 88),
			collide = false,
			shadow = false,
		})
	end
	if rng:NextNumber() < 0.3 then
		Kit.part(parent, { shape = Enum.PartType.Ball, size = Vector3.one * 0.45, pos = pos + Vector3.new(0, 1.2, 0), color = Color3.fromRGB(235, 220, 140), mat = Enum.Material.Neon, collide = false, shadow = false })
	end
end

-- A street lantern: a slim post whose crook curls over to hold a paper lantern. Returns a
-- function that lights or dims it.
-- How much taller the street lantern stands than it first did. On the forest paths it keeps the
-- first height (`short`), or the oak leaves swallow it.
local LIFT = 1.6

-- The sculpted street lantern, when its model is in. Its arm reaches the same way, and its paper
-- hangs where the part-built one does.
local function sculptedLamp(parent, pos: Vector3, lift: number): BasePart?
	local kit = ReplicatedStorage:FindFirstChild("ArtKit")
	local template = kit and kit:FindFirstChild("prop_streetlamp")
	if not template then
		return nil
	end
	local model = template:Clone() :: Model
	model.Name = "StreetLamp"
	local paper: BasePart? = nil
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.CFrame += pos
			-- only the big pieces are worth a shadow
			part.CastShadow = part.Name == "stone" or part.Name == "wood" or part.Name == "shade"
			if part.Name == "shade_glow" then
				paper = part
				part.CanQuery = false
			end
		end
	end
	model.WorldPivot = CFrame.new(pos)
	if lift < LIFT then
		model:ScaleTo(0.84) -- the sculpt is the tall one, 9.7 studs against 8.1
	end
	model.Parent = parent
	-- meshes do not collide, so an unseen post and plinth do
	for _, block in { { Vector3.new(1.55, 0.9, 1.55), 0.45 }, { Vector3.new(0.55, 6.6 + lift, 0.55), 4.1 + lift / 2 } } do
		Kit.part(parent, { name = "Core", size = block[1], pos = pos + Vector3.new(0, block[2], 0), alpha = 1, collide = true, shadow = false })
	end
	return paper
end

local function partLamp(parent, pos: Vector3, lift: number): BasePart
	local LACQUER = Color3.fromRGB(58, 40, 44)
	local function wood(size: Vector3, cf: CFrame, collide: boolean?): Part
		return Kit.part(parent, { size = size, cf = cf, color = LACQUER, mat = Enum.Material.Wood, collide = collide == true })
	end
	Kit.pillar(parent, pos + Vector3.new(0, 0.3, 0), 0.6, 1.2, Color3.fromRGB(120, 116, 130), Enum.Material.Slate)
	wood(Vector3.new(0.42, 6.4 + lift, 0.42), CFrame.new(pos + Vector3.new(0, 3.5 + lift / 2, 0)), true)
	wood(Vector3.new(0.34, 1.2, 0.34), CFrame.new(pos + Vector3.new(0.36, 7.05 + lift, 0)) * CFrame.Angles(0, 0, -0.75))
	wood(Vector3.new(1.3, 0.3, 0.3), CFrame.new(pos + Vector3.new(1.3, 7.45 + lift, 0)))
	wood(Vector3.new(0.3, 0.55, 0.3), CFrame.new(pos + Vector3.new(2.02, 7.2 + lift, 0)) * CFrame.Angles(0, 0, 0.35))
	Kit.part(parent, { size = Vector3.new(0.08, 0.8, 0.08), pos = pos + Vector3.new(1.5, 6.95 + lift, 0), color = Color3.fromRGB(196, 150, 80), mat = Enum.Material.Fabric, collide = false, shadow = false })
	return Scenery.paperLantern(parent, CFrame.new(pos + Vector3.new(1.5, 5.5 + lift, 0)), 1)
end

function Scenery.lantern(parent, pos: Vector3, lit: boolean, short: boolean?): (boolean) -> ()
	local lift = if short then 0 else LIFT
	local glass = sculptedLamp(parent, pos, lift) or partLamp(parent, pos, lift)
	local light = Kit.light(glass, WARM, 20, 0.8)
	local function set(on: boolean)
		glass.Material = if on then Enum.Material.Neon else Enum.Material.Glass
		glass.Color = if on then Color3.fromRGB(238, 150, 76) else Color3.fromRGB(74, 78, 96)
		light.Enabled = on
	end
	set(lit)
	return set
end

-- The town fountain: the sculpted three-tier lotus, with its water brought to life from plain
-- instances (beams, emitters, a light) so it replicates and runs on every client with no script.
-- Numbers are in the model's own space (y up, front -Z, origin at the centre of the base), taken
-- from tools/make_fountain.py. Correct them from tools/fountain/fountain.json "points" if the
-- sculpt moves.
local FOUNTAIN = {
	basinRadius = 7.7, -- the collision core under the stone basin (its rim is 8.4)
	basinHeight = 2.1,
	pedestalRadius = 1.6,
	pedestalTop = 9.0, -- the core stops under the top bowl's water
	-- five spouts per bowl at k * 72 degrees, k = 0 at the front (-Z); `from` sits at the lip of the
	-- bowl, `to` is where the arc lands (radius, height)
	spouts = 5,
	bowls = {
		{ name = "Middle", fromRadius = 4.55, fromY = 5.95, toRadius = 6.2, toY = 1.85 },
		{ name = "Top", fromRadius = 2.55, fromY = 8.95, toRadius = 3.4, toY = 5.9 },
	},
	bubble = Vector3.new(0, 9.2, 0), -- sculpted at 9.9; sat down into the water below (see Scenery.fountain)
	lightAt = Vector3.new(0, 10.6, 0),
}

local WATER = Color3.fromRGB(60, 200, 190)
local SPRAY = Color3.fromRGB(170, 240, 235)

-- An axis-aligned frame whose X axis (the one a beam curves along) points `along`.
local function leaning(pos: Vector3, along: Vector3): CFrame
	local x = along.Unit
	local y = if math.abs(x.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	local z = x:Cross(y).Unit
	return CFrame.fromMatrix(pos, x, z:Cross(x))
end

-- One stream of water: a beam from `from` to `to` that leaves the lip sideways and falls.
local function stream(host: BasePart, home: CFrame, from: Vector3, to: Vector3)
	local out = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local span, drop = out.Magnitude, from.Y - to.Y
	local a0 = Instance.new("Attachment")
	a0.Name = "SpoutFrom"
	a0.CFrame = host.CFrame:ToObjectSpace(home * leaning(from, out.Unit + Vector3.yAxis * 0.25))
	a0.Parent = host
	local a1 = Instance.new("Attachment")
	a1.Name = "SpoutTo"
	a1.CFrame = host.CFrame:ToObjectSpace(home * leaning(to, Vector3.yAxis))
	a1.Parent = host

	local beam = Instance.new("Beam")
	beam.Name = "Stream"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.FaceCamera = true
	beam.Segments = 14
	beam.CurveSize0 = span * 0.8 + 0.2
	beam.CurveSize1 = drop * 0.3
	beam.Width0 = 0.8
	beam.Width1 = 1.0
	beam.Color = ColorSequence.new(SPRAY, WATER)
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(0.15, 0.18),
		NumberSequenceKeypoint.new(0.85, 0.18),
		NumberSequenceKeypoint.new(1, 0.55),
	})
	beam.LightEmission = 0.5
	beam.LightInfluence = 0.3
	beam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = 3
	beam.TextureSpeed = 1.5
	beam.Parent = host
	-- a plain glassy ribbon under the flowing one, so the stream reads as water even where the
	-- moving texture is faint
	local base = beam:Clone()
	base.Name = "StreamBase"
	base.Texture = ""
	base.Width0 = 0.7
	base.Width1 = 0.9
	base.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.12, 0.3),
		NumberSequenceKeypoint.new(0.88, 0.3),
		NumberSequenceKeypoint.new(1, 0.65),
	})
	base.LightEmission = 0.4
	base.Parent = host

	-- the splash where it lands (an upright attachment, so the emitter's top is up)
	local splash = Instance.new("Attachment")
	splash.Name = "Splash"
	splash.CFrame = host.CFrame:ToObjectSpace(home * CFrame.new(to))
	splash.Parent = host
	local puff = Instance.new("ParticleEmitter")
	puff.Name = "Splash"
	puff.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	puff.Color = ColorSequence.new(SPRAY, WATER)
	puff.LightEmission = 0.6
	puff.Rate = 6
	puff.Lifetime = NumberRange.new(0.5, 0.9)
	puff.Speed = NumberRange.new(1.5, 3)
	puff.SpreadAngle = Vector2.new(25, 25)
	puff.Acceleration = Vector3.new(0, -6, 0)
	puff.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.4, 0.55),
		NumberSequenceKeypoint.new(1, 0.2),
	})
	puff.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(0.6, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	puff.Parent = splash
end

-- The sculpted fountain at `cf` (position and turn). False when its model is not in, and the
-- caller keeps its part-built one.
function Scenery.fountain(parent: Instance, cf: CFrame): boolean
	local kit = ReplicatedStorage:FindFirstChild("ArtKit")
	local template = kit and kit:FindFirstChild("prop_fountain")
	if not template then
		return false
	end
	local model = template:Clone() :: Model
	model.Name = "Fountain"
	local home = CFrame.new(cf.Position) * (cf - cf.Position) -- the model's frame in the world
	local stone: BasePart? = nil
	local bubble: BasePart? = nil
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CastShadow = part.Name == "stone"
			if part.Name == "stone" then
				stone = part
			elseif part.Name == "water" then
				part.Material = Enum.Material.Glass
				part.Color = WATER
				part.Transparency = 0.3
				part.Reflectance = 0.05
				part.CanQuery = false
			elseif part.Name == "bubble" then
				bubble = part
				part.Material = Enum.Material.Glass
				part.Color = SPRAY
				part.Transparency = 0.2
				part.CanQuery = false
			end
			if part.Name == "water" or part.Name == "bubble" then
				for _, child in part:GetChildren() do
					if child:IsA("SurfaceAppearance") then
						child:Destroy()
					end
				end
				if part:IsA("MeshPart") then
					part.TextureID = ""
				end
			end
		end
	end
	if not stone then
		model:Destroy()
		return false
	end
	if bubble then
		bubble.CFrame -= Vector3.new(0, 0.7, 0) -- the sculpt floats it 0.55 above the top water
	end
	model.WorldPivot = CFrame.identity
	model:PivotTo(home)
	-- model space -> the part's own space, which is where attachments live
	local host = stone :: BasePart

	for _, bowl in FOUNTAIN.bowls do
		for k = 0, FOUNTAIN.spouts - 1 do
			local a = math.rad(k * 72)
			local s, c = math.sin(a), -math.cos(a)
			stream(
				host,
				home,
				Vector3.new(s * bowl.fromRadius, bowl.fromY, c * bowl.fromRadius),
				Vector3.new(s * bowl.toRadius, bowl.toY, c * bowl.toRadius)
			)
		end
	end

	-- a few slow sparkles rising from the bubble, and a soft light above the top bowl
	local sparkHost = bubble or host
	local spark = Instance.new("Attachment")
	spark.Name = "Sparkle"
	spark.CFrame = sparkHost.CFrame:ToObjectSpace(home * CFrame.new(FOUNTAIN.bubble))
	spark.Parent = sparkHost
	local rise = Instance.new("ParticleEmitter")
	rise.Name = "Sparkle"
	rise.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rise.Color = ColorSequence.new(SPRAY)
	rise.LightEmission = 0.8
	rise.Rate = 3
	rise.Lifetime = NumberRange.new(1.4, 2.2)
	rise.Speed = NumberRange.new(0.6, 1.2)
	rise.SpreadAngle = Vector2.new(30, 30)
	rise.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.4),
		NumberSequenceKeypoint.new(1, 0),
	})
	rise.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	rise.Parent = spark

	local glow = Instance.new("Attachment")
	glow.Name = "Glow"
	glow.CFrame = host.CFrame:ToObjectSpace(home * CFrame.new(FOUNTAIN.lightAt))
	glow.Parent = host
	local light = Instance.new("PointLight")
	light.Color = WATER
	light.Range = 18
	light.Brightness = 1
	light.Shadows = false
	light.Parent = glow

	-- the meshes do not collide, so unseen blocks do: the basin, and the column up to the top bowl
	local function core(height: number, radius: number, y: number, opaque: boolean)
		local part = Kit.part(model, {
			name = "Core",
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(height, radius * 2, radius * 2),
			cf = home * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)),
			alpha = if opaque then 0 else 1,
			collide = true,
			shadow = false,
		})
		part.CanQuery = opaque
		if opaque then
			-- the camera looks through anything transparent, so a zero-size mesh keeps it opaque
			-- to it while drawing nothing (as the crypt's cores do)
			local nothing = Instance.new("SpecialMesh")
			nothing.Scale = Vector3.zero
			nothing.Parent = part
		end
	end
	core(FOUNTAIN.basinHeight, FOUNTAIN.basinRadius, FOUNTAIN.basinHeight / 2, false)
	local top = FOUNTAIN.pedestalTop
	core(top - FOUNTAIN.basinHeight, FOUNTAIN.pedestalRadius, (top + FOUNTAIN.basinHeight) / 2, true)

	model:AddTag("Fountain")
	model.Parent = parent
	return true
end

-- A low stone lantern with a curved roof, for gardens.
function Scenery.stoneLantern(parent, pos: Vector3)
	local STONE_PALE = Color3.fromRGB(168, 162, 170)
	Kit.pillar(parent, pos + Vector3.new(0, 0.25, 0), 0.5, 2.2, STONE, Enum.Material.Slate)
	Kit.pillar(parent, pos + Vector3.new(0, 1.5, 0), 2, 0.8, STONE_PALE, Enum.Material.Limestone)
	Kit.pillar(parent, pos + Vector3.new(0, 2.65, 0), 0.3, 1.9, STONE, Enum.Material.Slate)
	local glow = Kit.part(parent, { size = Vector3.new(1, 0.95, 1), pos = pos + Vector3.new(0, 3.28, 0), color = Color3.fromRGB(232, 160, 90), mat = Enum.Material.Neon, collide = false, shadow = false })
	for _, x in { -0.56, 0.56 } do
		for _, z in { -0.56, 0.56 } do
			Kit.part(parent, { size = Vector3.new(0.22, 1, 0.22), pos = pos + Vector3.new(x, 3.28, z), color = STONE_PALE, mat = Enum.Material.Limestone, collide = false })
		end
	end
	Kit.pillar(parent, pos + Vector3.new(0, 3.92, 0), 0.28, 2.6, STONE, Enum.Material.Slate).CanCollide = false
	Kit.pillar(parent, pos + Vector3.new(0, 4.22, 0), 0.34, 1.5, STONE, Enum.Material.Slate).CanCollide = false
	Kit.part(parent, { shape = Enum.PartType.Ball, size = Vector3.one * 0.55, pos = pos + Vector3.new(0, 4.62, 0), color = STONE_PALE, mat = Enum.Material.Limestone, collide = false })
	Kit.light(glow, Color3.fromRGB(255, 186, 110), 14, 0.7)
end

function Scenery.fence(parent, a: Vector3, b: Vector3)
	local delta = b - a
	local n = math.max(1, math.floor(delta.Magnitude / 4))
	for i = 0, n do
		Kit.part(parent, { size = Vector3.new(0.5, 2.4, 0.5), pos = a + delta * (i / n) + Vector3.new(0, 1.2, 0), color = DARKWOOD, mat = Enum.Material.Wood })
	end
	for _, h in { 0.9, 1.9 } do
		Kit.part(parent, {
			size = Vector3.new(0.25, 0.3, delta.Magnitude),
			cf = CFrame.lookAt((a + b) / 2 + Vector3.new(0, h, 0), b + Vector3.new(0, h, 0)),
			color = WOOD, mat = Enum.Material.Wood,
		})
	end
end

-- House facing -Z of cf, with a gabled roof and lit windows.
function Scenery.house(parent, cf: CFrame, w: number, d: number, wall: Color3, roof: Color3, style: string?, scale: number?)
	local mesh = Scenery.prop(parent, style or "cottage", cf, scale)
	if mesh then
		solidFor(parent, mesh)
		return
	end
	local function p(offset: Vector3, size: Vector3, color: Color3, mat: Enum.Material?)
		return Kit.part(parent, { size = size, cf = cf * CFrame.new(offset), color = color, mat = mat })
	end
	p(Vector3.new(0, 4, 0), Vector3.new(w, 8, d), wall, Enum.Material.WoodPlanks)
	p(Vector3.new(0, 0.4, 0), Vector3.new(w + 0.8, 0.8, d + 0.8), STONE, Enum.Material.Cobblestone)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			p(Vector3.new(sx * w / 2, 4, sz * d / 2), Vector3.new(0.8, 8.2, 0.8), DARKWOOD, Enum.Material.Wood)
		end
		local win = p(Vector3.new(sx * w * 0.28, 4.6, -d / 2 - 0.05), Vector3.new(2.2, 2.2, 0.2), WARM, Enum.Material.Neon)
		win.CanCollide = false
		p(Vector3.new(sx * w * 0.28, 4.6, -d / 2 - 0.2), Vector3.new(0.2, 2.4, 0.1), DARKWOOD)
		p(Vector3.new(sx * w * 0.28, 4.6, -d / 2 - 0.2), Vector3.new(2.4, 0.2, 0.1), DARKWOOD)
	end
	p(Vector3.new(0, 2.5, -d / 2 - 0.1), Vector3.new(2.8, 5, 0.3), DARKWOOD, Enum.Material.Wood)
	-- Two wedges make the gable.
	for _, s in { -1, 1 } do
		Kit.wedge(parent, {
			size = Vector3.new(w + 2, 4.5, d / 2 + 1),
			cf = cf * CFrame.new(0, 10.25, s * (d / 4 + 0.5)) * CFrame.Angles(0, if s == 1 then math.pi else 0, 0),
			color = roof, mat = Enum.Material.Slate,
		})
	end
	p(Vector3.new(w * 0.28, 11, d * 0.2), Vector3.new(1.6, 4, 1.6), STONE, Enum.Material.Brick)
end

function Scenery.bush(parent, pos: Vector3, scale: number, rng: Random)
	if not Scenery.prop(parent, "bush", turned(pos, rng), scale) then
		Kit.part(parent, { shape = Enum.PartType.Ball, size = Vector3.one * 2.4 * scale, pos = pos + Vector3.new(0, scale, 0), color = Color3.fromRGB(76, 120, 68), mat = Enum.Material.Grass, collide = false })
	end
end

function Scenery.barrel(parent, pos: Vector3, rng: Random)
	if Scenery.prop(parent, "barrel", turned(pos, rng)) then
		solid(parent, CFrame.new(pos + Vector3.new(0, 1.4, 0)), Vector3.new(2, 2.8, 2))
	else
		Kit.pillar(parent, pos + Vector3.new(0, 1.3, 0), 2.6, 2, Color3.fromRGB(128, 90, 56), Enum.Material.WoodPlanks)
	end
end

function Scenery.crate(parent, pos: Vector3, rng: Random)
	if Scenery.prop(parent, "crate", turned(pos, rng)) then
		solid(parent, CFrame.new(pos + Vector3.new(0, 1.2, 0)), Vector3.new(2.3, 2.4, 2.3))
		return
	end
	Kit.part(parent, { size = Vector3.new(2.2, 2.2, 2.2), cf = CFrame.new(pos + Vector3.new(0, 1.1, 0)) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0), color = Color3.fromRGB(150, 112, 70), mat = Enum.Material.WoodPlanks })
end

return Scenery
