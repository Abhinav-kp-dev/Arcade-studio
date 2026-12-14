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
