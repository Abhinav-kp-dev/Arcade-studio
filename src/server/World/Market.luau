-- The two village shops: gable-fronted timber stalls with an open counter. Wickrest Goods has a
-- striped awning, shutters and shelves of wares; the Anvil has a forge, an anvil and iron bands.
-- Local space: floor centre at the origin, the open front on -Z. Seen from the front, +X is
-- on your left.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local ShopConfig = require(Shared.Config.Shop)
local Kit = require(script.Parent.Kit)
local Craft = require(script.Parent.Craft)

local Market = {}

local C = Color3.fromRGB
local V = Vector3.new
local CF, ANG = CFrame.new, CFrame.Angles
local WOOD, PLANK, SLATE = Enum.Material.Wood, Enum.Material.WoodPlanks, Enum.Material.Slate
local PLASTER, METAL, NEON = Enum.Material.Plaster, Enum.Material.Metal, Enum.Material.Neon
local FABRIC, GRASS, SMOOTH = Enum.Material.Fabric, Enum.Material.Grass, Enum.Material.SmoothPlastic

local STONES = { C(118, 110, 104), C(98, 94, 92), C(134, 124, 110), C(86, 84, 84) }
local COBBLES = { C(116, 114, 114), C(98, 98, 102), C(132, 128, 122) }
local SLATES = { C(66, 68, 76), C(76, 76, 82), C(56, 60, 68), C(86, 82, 80) }
local AMBER, FLAME = C(198, 108, 38), C(255, 130, 44)
local GREEN, GREEN_DARK, CANVAS = C(82, 110, 68), C(58, 80, 50), C(234, 214, 170)
local IRON, RUST, SCRAP = C(46, 42, 44), C(98, 60, 46), C(150, 150, 158)
local SIGN_IRON = C(160, 96, 64) -- brighter, so the hanging anvil reads under the eaves
local CLAY, LINEN, STRAW = C(232, 214, 178), C(226, 214, 188), C(178, 132, 76)

local W, D = 16, 13
local HW, HD = W / 2, D / 2
local EAVE, RISE = 10, 7.6
local RIDGE = EAVE + RISE
local PITCH = math.atan2(RISE, HW)
local BACKDROP = -HD + 4.4 -- the display wall the wares are set against

local LOOK = {
	smith = { plaster = C(212, 196, 168), timber = C(86, 72, 60), dark = C(62, 53, 46) },
	goods = { plaster = C(232, 220, 190), timber = C(124, 100, 76), dark = C(92, 74, 58) },
}

local function shop(parent: Instance, id: string): ProximityPrompt
	local smith = id == "smith"
	local look = LOOK[id]
	local TIMBER, DARK, PLASTERED = look.timber, look.dark, look.plaster
	local spot = Layout.Shops[id]
	local cf = CFrame.lookAt(spot.position, spot.position + spot.facing)
	local model = Instance.new("Model")
	model.Name = "Shop_" .. id

	local craft = Craft.new(model, cf, if smith then 11 else 23)
	local rng, pick, jitter = craft.rng, craft.pick, craft.jitter
	local deco, solid, ball, bar = craft.deco, craft.solid, craft.ball, craft.bar
	local wedge, post, stone = craft.wedge, craft.post, craft.stone

	-- Wall faces, each with -Z pointing out of the building.
	local front = CF(0, 0, -HD - 0.35)
	local back = CF(0, 0, HD + 0.35) * ANG(0, math.pi, 0)
	local left = CF(HW + 0.35, 0, 0) * ANG(0, -math.pi / 2, 0)
	local right = CF(-HW - 0.35, 0, 0) * ANG(0, math.pi / 2, 0)

	local function on(face: CFrame, x: number, y: number, z: number, size: Vector3, color: Color3, material: Enum.Material?, shadow: boolean?): Part
		return deco(face * CF(x, y, z), size, color, material, shadow)
	end
	-- A beam between two points on a face.
	local function brace(face: CFrame, x0: number, y0: number, x1: number, y1: number, wide: number, deep: number, color: Color3, z: number?)
		bar(face * V(x0, y0, z or -0.16), face * V(x1, y1, z or -0.16), wide, deep, color, face:VectorToWorldSpace(V(0, 0, 1)))
	end
	-- A curved timber: an elliptical quarter from (x0, y0) rising to (x1, y1).
	local function curve(face: CFrame, x0: number, y0: number, x1: number, y1: number, wide: number, color: Color3, z: number)
		local previous = V(x0, y0, z)
		for i = 1, 5 do
			local a = i / 5 * math.pi / 2
			local point = V(x0 + (x1 - x0) * (1 - math.cos(a)), y0 + (y1 - y0) * math.sin(a), z)
			local along = (point - previous).Unit * 0.14
			bar(face * (previous - along), face * (point + along), wide, 0.46, color, face:VectorToWorldSpace(V(0, 0, 1)))
			previous = point
		end
	end

	-- A plate of rusty iron with a rivet in each corner.
	local function plate(face: CFrame, x: number, y: number, w: number, h: number, z: number)
		on(face, x, y, z, V(w, h, 0.18), RUST, METAL)
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				ball(face * CF(x + sx * (w / 2 - 0.2), y + sy * math.max(0, h / 2 - 0.2), z - 0.1), V(0.22, 0.22, 0.16), IRON, METAL)
			end
		end
	end

	-- A lit window with diagonal leading.
	local function lattice(face: CFrame, x: number, y: number, w: number, h: number)
		on(face, x, y, -0.04, V(w, h, 0.12), AMBER, NEON)
		for _, m in { 1.4, -1.4 } do
			local reach = h / 2 + 1.4 * w / 2
			for c = -reach + 0.45, reach - 0.2, 0.9 do
				local low = math.max(-w / 2, math.min((-h / 2 - c) / m, (h / 2 - c) / m))
				local high = math.min(w / 2, math.max((-h / 2 - c) / m, (h / 2 - c) / m))
				if high - low > 0.2 then
					brace(face, x + low, y + m * low + c, x + high, y + m * high + c, 0.09, 0.08, DARK, -0.13)
				end
			end
		end
		for _, s in { -1, 1 } do
			on(face, x + s * (w / 2 + 0.17), y, -0.18, V(0.34, h + 0.2, 0.34), TIMBER)
		end
		on(face, x, y + h / 2 + 0.24, -0.22, V(w + 1, 0.42, 0.46), DARK)
		on(face, x, y - h / 2 - 0.22, -0.3, V(w + 1.1, 0.38, 0.66), TIMBER)
	end

	-- A green shutter with iron straps and a diamond cut out of it.
	local function shutter(face: CFrame, x: number, y: number, w: number, h: number)
		on(face, x, y, -0.3, V(w, h, 0.24), GREEN, PLANK, true)
		for _, dx in { -w / 6, w / 6 } do
			on(face, x + dx, y, -0.43, V(0.05, h - 0.1, 0.03), GREEN_DARK)
		end
		deco(face * CF(x, y, -0.45) * ANG(0, 0, math.pi / 4), V(0.36, 0.36, 0.05), C(30, 34, 24), SMOOTH)
		for _, dy in { -h * 0.3, h * 0.3 } do
			on(face, x, y + dy, -0.47, V(w + 0.1, 0.2, 0.08), IRON, METAL)
			for _, dx in { -w * 0.35, w * 0.35 } do
				ball(face * CF(x + dx, y + dy, -0.53), V(0.18, 0.18, 0.1), IRON, METAL)
			end
		end
	end

	local lantern = craft.lantern

	local function chain(from: Vector3, links: number)
		for i = 0, links - 1 do
			deco(CF(from - V(0, i * 0.3, 0)) * ANG(0, if i % 2 == 0 then 0 else math.pi / 2, 0), V(0.3, 0.4, 0.1), IRON, METAL)
		end
	end

	------------------------------------------------------------ cobbles and floor
	local row = 0
	for z = -HD - 3.6, HD + 1.4, 1.3 do
		row += 1
		for x = -HW - 2.8 + (row % 2) * 0.7, HW + 2.8, 1.45 do
			local inside = math.abs(x) < HW - 0.6 and math.abs(z) < HD - 0.6
			local corner = math.abs(x) > HW + 1.6 and z < -HD - 2.2
			if not inside and not corner then
				ball(CF(x + jitter(0.12), 0.06 + jitter(0.04), z + jitter(0.12)) * ANG(0, jitter(0.5), 0), V(1.38 + jitter(0.14), 0.62, 1.22 + jitter(0.12)), pick(COBBLES), SLATE)
				if rng:NextNumber() < 0.1 then
					for _ = 1, 4 do
						deco(CF(x + 0.7 + jitter(0.25), 0.42, z + jitter(0.3)) * ANG(jitter(0.35), jitter(3), jitter(0.35)), V(0.09, 0.6, 0.09), C(104, 138, 56), GRASS)
					end
				end
			end
		end
	end
	solid(CF(0, 0.2, 0), V(W, 0.5, D), C(130, 96, 66), PLANK)

	------------------------------------------------------------ walls
	solid(CF(0, EAVE / 2, HD), V(W, EAVE, 0.7), PLASTERED, PLASTER)
	for _, s in { -1, 1 } do
		solid(CF(s * HW, EAVE / 2, 0), V(0.7, EAVE, D), PLASTERED, PLASTER)
		-- Stacked stone blocks under each corner post
		for _, z in { -HD, HD } do
			solid(CF(s * HW, 1.5, z), V(1.5, 3, 1.5), C(80, 76, 74), SLATE).Transparency = 1
			for course = 0, 2 do
				local turn = if course % 2 == 0 then 0 else math.pi / 2
				for _, half in { -0.47, 0.47 } do
					stone(CF(s * HW, 0.95 + course * 1.0, z) * ANG(0, turn, 0) * CF(half, 0, 0) * ANG(0, jitter(0.07), 0), 0.92, 0.94, 1.9 - course * 0.1, pick(STONES))
				end
			end
		end
		-- Corner posts
		for _, z in { -HD, HD } do
			deco(CF(s * HW, (3.4 + EAVE) / 2, z), V(1.2, EAVE - 3.4, 1.2), TIMBER, WOOD, true)
			deco(CF(s * HW, 3.55, z), V(1.55, 0.45, 1.55), DARK, WOOD)
		end
	end

	-- Stone course or timber sill along the sides and back
	for _, face in { left, right, back } do
		local span = if face == back then W else D
		if smith then
			on(face, 0, 0.95, -0.22, V(span - 1.4, 0.9, 0.6), DARK, WOOD, true)
		else
			for course = 0, 1 do
				local x = -span / 2 + 0.8
				while x < span / 2 - 0.9 do
					local w = math.min(rng:NextNumber(1.1, 1.8), span / 2 - 0.8 - x)
					stone(face * CF(x + w / 2, 0.95 + course * 0.95, -0.2) * ANG(0, jitter(0.06), jitter(0.04)), w - 0.06, 0.9, 0.7, pick(STONES))
					x += w
				end
			end
			on(face, 0, 2.55, -0.2, V(span - 1.4, 0.55, 0.55), TIMBER)
		end
		on(face, 0, EAVE - 0.35, -0.24, V(span + 0.4, 0.8, 0.62), TIMBER, WOOD, true)
	end

	-- Side walls: a window between two braced bays
	for i, face in { left, right } do
		local side = if i == 1 then 1 else -1
		local y = if smith then 5.6 else 5.9
		for _, x in { -2.9, 2.9 } do
			on(face, x, EAVE / 2 + 0.6, -0.16, V(0.6, EAVE - 2.6, 0.46), TIMBER)
		end
		if smith then
			on(face, 0, 3.6, -0.18, V(D - 0.8, 0.55, 0.5), TIMBER)
			on(face, 0, 7.5, -0.18, V(5.8, 0.5, 0.46), TIMBER)
			on(face, 0, 2.4, -0.14, V(0.55, 2.2, 0.4), TIMBER)
			lattice(face, 0, y, 1.9, 2.5)
		else
			lattice(face, 0, y, 1.7, 2.8)
			for _, s in { -1, 1 } do
				shutter(face, s * 1.85, y, 1.25, 2.9)
			end
		end
		for _, s in { -1, 1 } do
			brace(face, s * (HD - 0.9), EAVE - 0.8, s * 3.2, 5.4, 0.55, 0.42, TIMBER)
			brace(face, s * 3.2, 5.4, s * (HD - 0.9), 3.1, 0.55, 0.42, TIMBER)
		end
		-- Beam ends poking out under the eaves
		for _, z in { -HD - 0.2, -2.2, 2.2, HD + 0.2 } do
			deco(CF(side * (HW + 0.9), EAVE - 0.35, z), V(1.3, 0.8, 0.8), TIMBER, WOOD, true)
		end
	end
	for _, x in { -2.7, 2.7 } do
		on(back, x, EAVE / 2 + 0.6, -0.16, V(0.6, EAVE - 2.6, 0.46), TIMBER)
	end

	------------------------------------------------------------ gables and roof
	for _, z in { -HD, HD } do
		for _, s in { -1, 1 } do
			wedge(CF(s * HW / 2, EAVE + RISE / 2, z) * ANG(0, -s * math.pi / 2, 0), V(0.7, RISE, HW), PLASTERED, PLASTER)
		end
	end
	for _, face in { front, back } do
		on(face, 0, EAVE, -0.3, V(W + 1.2, 0.9, 0.75), TIMBER, WOOD, true)
		for _, s in { -1, 1 } do
			brace(face, s * HW, EAVE + 0.2, 0, RIDGE - 0.15, 0.7, 0.5, DARK, -0.22)
		end
	end

	local overhang = 1.2
	local run = HW + overhang
	local length = run / math.cos(PITCH)
	local drop = overhang * math.tan(PITCH)
	local nose, tail = -HD - 1.6, HD + 0.9
	local half, middle = (tail - nose) / 2, (tail + nose) / 2
	for _, s in { -1, 1 } do
		-- Local Z runs down the slope, local X along the ridge.
		local slope = CF(s * run / 2, RIDGE - (RISE + drop) / 2, middle) * ANG(0, 0, -s * PITCH) * ANG(0, s * math.pi / 2, 0)
		deco(slope * CF(0, 0.2, 0), V(half * 2, 0.4, length), C(46, 46, 54), SLATE, true)
		craft.slates(slope, -half, half, length, 1, 1.3, 1.85, SLATES)
		deco(slope * CF(0, 0.12, length / 2), V(half * 2 + 0.2, 0.5, 0.42), DARK, WOOD)
		for _, z in { nose - 0.1, tail + 0.1 } do
			bar(V(s * (run + 0.15), EAVE - drop + 0.2, z), V(0, RIDGE + 0.45, z), 0.95, 0.55, TIMBER)
		end
	end
	deco(CF(0, RIDGE + 0.65, middle), V(1, 0.65, tail - nose + 0.2), DARK, WOOD)
	for z = nose + 0.9, tail - 0.8, 1.6 do
		deco(CF(0, RIDGE + 1.02, z) * ANG(0, jitter(0.04), 0), V(1.35, 0.34, 1.5), pick(SLATES), SLATE)
	end
	-- The block at the peak of the front gable
	deco(CF(0, RIDGE + 0.45, nose - 0.2), V(1.5, 1.7, 0.95), if smith then RUST else TIMBER, if smith then METAL else WOOD, true)
	if smith then
		for _, x in { -0.4, 0.4 } do
			for _, y in { -0.45, 0.45 } do
				ball(CF(x, RIDGE + 0.45 + y, nose - 0.72), V(0.24, 0.24, 0.16), IRON, METAL)
			end
		end
	end

	-- What fills the front gable
	if smith then
		on(front, 0, EAVE + RISE / 2 - 0.3, -0.24, V(1, RISE - 0.8, 0.55), TIMBER, WOOD, true)
		on(front, 0, EAVE + 0.3, -0.34, V(W - 1.4, 0.75, 0.7), TIMBER, WOOD, true)
		for _, s in { -1, 1 } do
			curve(front, s * 4.9, EAVE + 0.5, s * 0.4, EAVE + 4.1, 0.6, TIMBER, -0.2)
			brace(front, s * 4.6, EAVE + 0.5, s * 3.3, EAVE + 2.9, 0.45, 0.4, DARK)
		end
		plate(front, 0, EAVE + 0.3, 2, 1.7, -0.75)
	else
		on(front, 0, EAVE + 0.95, -0.24, V(W - 2.4, 0.55, 0.5), TIMBER, WOOD, true)
		on(front, 0, EAVE + 6.1, -0.2, V(0.6, 2, 0.46), TIMBER)
		lattice(front, 0, EAVE + 3.2, 2.2, 2.9)
		for _, s in { -1, 1 } do
			shutter(front, s * 2.15, EAVE + 3.2, 1.5, 3.2)
			curve(front, s * 2.3, EAVE + 4.9, s * 0.3, EAVE + 6.5, 0.42, TIMBER, -0.2)
			brace(front, s * 5.6, EAVE + 1.1, s * 3.3, EAVE + 3.9, 0.55, 0.42, TIMBER)
		end
	end

	------------------------------------------------------------ chimney
	do
		local cx, cz = if smith then -5 else 5, if smith then 3 else 3.6
		local width = if smith then 2.8 else 2
		local base, top = EAVE + 1, if smith then RIDGE + 3.4 else RIDGE + 0.4
		deco(CF(cx, (base + top) / 2, cz), V(width - 0.3, top - base, width - 0.3), C(70, 66, 62), SLATE, true)
		local courses = math.floor((top - base) / 0.95)
		for i = 0, courses - 1 do
			local h = (top - base) / courses
			local turn = if i % 2 == 0 then 0 else math.pi / 2
			for _, s in { -0.25, 0.25 } do
				stone(CF(cx, base + (i + 0.5) * h, cz) * ANG(0, turn, 0) * CF(s * width, 0, 0) * ANG(0, jitter(0.05), 0), width / 2 - 0.04, h - 0.05, width + jitter(0.12), pick(STONES))
			end
		end
		local smokeFrom
		if smith then
			deco(CF(cx, top - 1, cz), V(width + 0.3, 0.8, width + 0.3), RUST, METAL)
			for _, x in { -0.9, 0, 0.9 } do
				ball(CF(cx + x, top - 1, cz - width / 2 - 0.18), V(0.24, 0.24, 0.16), IRON, METAL)
			end
			deco(CF(cx, top + 0.2, cz), V(width + 0.5, 0.4, width + 0.5), STONES[1], SLATE, true)
			for _, x in { -1, 0, 1 } do
				for _, z in { -1, 1 } do
					deco(CF(cx + x, top + 0.8, cz + z), V(0.55, 0.85, 0.55), STONES[2], SLATE)
				end
			end
			smokeFrom = deco(CF(cx, top + 1.45, cz), V(width + 0.7, 0.45, width + 0.7), STONES[3], SLATE, true)
		else
			smokeFrom = deco(CF(cx, top + 0.2, cz), V(width + 0.45, 0.5, width + 0.45), STONES[3], SLATE, true)
		end
		local smoke = Instance.new("ParticleEmitter")
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(C(214, 208, 204))
		smoke.Transparency = NumberSequence.new(0.75, 1)
		smoke.Size = NumberSequence.new(1.2, 4)
		smoke.Lifetime = NumberRange.new(3, 5)
		smoke.Rate = 2.5
		smoke.Speed = NumberRange.new(1.5, 2.5)
		smoke.EmissionDirection = Enum.NormalId.Top
		smoke.SpreadAngle = Vector2.new(10, 10)
		smoke.Parent = smokeFrom
	end

	------------------------------------------------------------ the display wall
	solid(CF(0, EAVE / 2, BACKDROP + 0.3), V(W - 0.8, EAVE, 0.4), if smith then PLASTERED else C(116, 78, 50), if smith then PLASTER else PLANK)
	local wall = CF(0, 0, BACKDROP)
	for _, x in { -7, -2.6, 2.6, 7 } do
		on(wall, x, EAVE / 2, -0.1, V(0.45, EAVE - 0.6, 0.35), DARK)
	end
	if smith then
		for _, y in { 3, 6.9 } do
			on(wall, 0, y, -0.12, V(W - 1.6, 0.45, 0.3), DARK)
		end
		for _, s in { -1, 1 } do
			brace(wall, s * 6.8, 7.1, s * 3, 9.4, 0.4, 0.3, DARK, -0.1)
		end
	end

	------------------------------------------------------------ the counter
	local counterZ = -HD + 0.25
	local span = W - 1.6
	local counter = solid(CF(0, 1.8, counterZ), V(span, 2.8, 0.8), if smith then PLASTERED else C(116, 76, 46), if smith then PLASTER else PLANK)
	local face = CF(0, 0, counterZ - 0.42)
	if smith then
		for _, x in { -7, -3.4, 0, 3.4, 7 } do
			on(face, x, 1.8, -0.1, V(0.6, 2.8, 0.3), TIMBER)
		end
		on(face, 0, 0.75, -0.14, V(span, 0.6, 0.36), DARK)
		for _, s in { -1, 1 } do
			brace(face, s * 6.8, 2.95, s * 3.7, 1, 0.45, 0.28, TIMBER, -0.1)
		end
		for _, x in { -6.6, 0 } do
			plate(face, x, 0.75, 1.1, 0.9, -0.36)
		end
	else
		for i = 0, 11 do
			on(face, -span / 2 + (i + 0.5) * span / 12, 1.8, -0.06, V(span / 12 - 0.08, 2.7, 0.14), if i % 2 == 0 then C(128, 86, 52) else C(112, 74, 46), PLANK)
		end
		on(face, 0, 0.75, -0.18, V(span, 0.55, 0.3), DARK)
		for _, x in { -3.6, 3.6 } do
			on(face, x, 2.85, -0.55, V(0.7, 0.55, 1), TIMBER)
			on(face, x, 2.35, -0.3, V(0.7, 0.6, 0.55), TIMBER)
		end
	end
	solid(CF(0, 3.45, counterZ - 0.35), V(span + 0.6, 0.5, 2.1), if smith then TIMBER else C(154, 122, 88), WOOD)
	local top = 3.7

	------------------------------------------------------------ goods for sale
	local function crate(at: CFrame, size: number)
		deco(at, Vector3.one * size, C(140, 96, 56), PLANK, true)
		local front_ = at * CF(0, 0, -size / 2 - 0.05)
		for _, s in { -1, 1 } do
			deco(front_ * CF(s * (size / 2 - 0.14), 0, 0), V(0.28, size, 0.14), DARK, WOOD)
			deco(front_ * CF(0, s * (size / 2 - 0.14), 0), V(size, 0.28, 0.14), DARK, WOOD)
			deco(front_ * CF(0, 0, -0.02) * ANG(0, 0, s * math.pi / 4), V(0.24, size * 1.2, 0.1), TIMBER, WOOD)
		end
		for _, s in { -1, 1 } do
			for _, y in { -1, 1 } do
				deco(at * CF(s * (size / 2), y * (size / 2 - 0.14), 0), V(0.14, 0.28, size + 0.1), DARK, WOOD)
			end
		end
	end
	local function barrel(at: CFrame, height: number, width: number)
		post(at * CF(0, height / 2, 0), height, width, C(132, 88, 52), PLANK)
		for _, y in { 0.2, 0.8 } do
			post(at * CF(0, height * y, 0), 0.22, width + 0.12, IRON, METAL)
		end
		post(at * CF(0, height + 0.04, 0), 0.1, width - 0.3, DARK, WOOD)
	end
	local function jug(at: CFrame, s: number, color: Color3)
		ball(at * CF(0, 0.55 * s, 0), V(1, 1.1, 1) * s, color)
		post(at * CF(0, 1.15 * s, 0), 0.45 * s, 0.5 * s, color, SMOOTH)
		post(at * CF(0, 1.4 * s, 0), 0.12 * s, 0.68 * s, color, SMOOTH)
		for i, p in { V(0.55, 1.15, 0), V(0.72, 0.85, 0), V(0.6, 0.5, 0) } do
			deco(at * CF(p * s) * ANG(0, 0, (2 - i) * 0.55), V(0.13, 0.4, 0.14) * s, color, SMOOTH)
		end
		-- the little painted sprig
		for _, leaf in { V(0, 0.75, 0), V(-0.14, 0.55, -0.55), V(0.14, 0.55, -0.55) } do
			if leaf.X ~= 0 then
				deco(at * CF(leaf.X * s, 0.62 * s, -0.5 * s) * ANG(0, 0, -leaf.X * 4), V(0.1, 0.3, 0.05) * s, GREEN_DARK, SMOOTH)
			end
		end
		deco(at * CF(0, 0.6 * s, -0.5 * s), V(0.06, 0.45, 0.05) * s, GREEN_DARK, SMOOTH)
	end

	if smith then
		-- The forge in the middle of the back wall
		local forge = BACKDROP - 1
		for course = 0, 3 do
			for i = -2, 2 do
				stone(CF(i * 1.08 + (course % 2) * 0.3 - 0.15, 0.9 + course * 0.85, forge) * ANG(0, jitter(0.05), 0), 1.04, 0.82, 1.9, pick(STONES))
			end
		end
		stone(CF(0, 4.3, forge - 0.1), 6.2, 0.5, 2.3, STONES[3])
		deco(CF(0, 5.4, forge + 0.75), V(3, 2.4, 0.2), C(34, 22, 18), SLATE)
		for _, s in { -1, 1 } do
			for i = 0, 1 do
				stone(CF(s * 1.8, 4.9 + i * 0.75, forge - 0.2), 0.9, 0.72, 1.7, pick(STONES))
			end
		end
		for i = 0, 6 do
			local a = (i + 0.5) * math.pi / 7
			stone(CF(math.cos(a) * 1.82, 5.9 + math.sin(a) * 1.55, forge - 0.2) * ANG(0, 0, a - math.pi / 2), 0.9, 0.78, 1.7, pick(STONES))
		end
		for i = 0, 8 do
			ball(CF(-1 + i * 0.25, 4.7 + jitter(0.12), forge - 0.2 + jitter(0.35)), V(0.5, 0.4, 0.5), if i % 2 == 0 then FLAME else C(140, 46, 24), if i % 2 == 0 then NEON else SLATE)
		end
		local coals = deco(CF(0, 4.65, forge), V(2.2, 0.15, 1.2), FLAME, NEON)
		local fire = Instance.new("Fire")
		fire.Size, fire.Heat = 3, 5
		fire.Parent = coals
		Kit.light(coals, C(255, 140, 70), 12, 0.8)
		-- The iron hood over it
		for i = 0, 3 do
			deco(CF(0, 8 + i * 0.55, forge - 0.1), V(4.4 - i * 0.62, 0.56, 2.2 - i * 0.22), C(84, 54, 44), METAL)
		end
		deco(CF(0, 10.6, forge), V(1.9, 1.4, 1.4), C(84, 54, 44), METAL)
		plate(CF(0, 0, forge - 1.3), 0, 7.65, 4.8, 0.6, 0)

		-- Anvil on its stump, to your left
		local ax, az = 4.6, counterZ + 1.8
		post(CF(ax, 1.9, az), 3.2, 2.4, C(112, 76, 48), WOOD)
		post(CF(ax, 3.55, az), 0.12, 2.2, C(172, 126, 80), WOOD)
		deco(CF(ax, 3.82, az), V(1.9, 0.4, 1.3), IRON, METAL, true)
		deco(CF(ax, 4.3, az), V(0.95, 0.6, 0.75), IRON, METAL)
		deco(CF(ax - 0.15, 4.88, az), V(2.3, 0.6, 1.05), C(62, 58, 62), METAL, true)
		for i = 0, 2 do
			deco(CF(ax + 1.2 + i * 0.35, 4.94 + i * 0.06, az), V(0.38, 0.48 - i * 0.14, 0.8 - i * 0.24), C(62, 58, 62), METAL)
		end
		deco(CF(ax - 1.5, 4.95, az), V(0.45, 0.42, 0.85), IRON, METAL)

		-- Tongs on the wall, above the anvil
		on(wall, 4.6, 7.9, -0.3, V(2.4, 0.3, 0.3), DARK)
		for _, x in { 4, 5.2 } do
			for _, s in { -1, 1 } do
				brace(wall, x + s * 0.28, 5, x - s * 0.14, 7.2, 0.14, 0.14, IRON, -0.42)
				brace(wall, x - s * 0.14, 7.2, x + s * 0.12, 7.85, 0.14, 0.14, IRON, -0.42)
			end
			ball(wall * CF(x, 6.85, -0.45), V(0.28, 0.28, 0.2), RUST, METAL)
		end
		-- Horseshoes on the right
		on(wall, -4.8, 7.4, -0.28, V(3.8, 0.35, 0.3), DARK)
		for _, x in { -6, -4.8, -3.6 } do
			for i = 0, 6 do
				local a = -0.5 + i * (math.pi + 1) / 6
				deco(wall * CF(x + math.cos(a) * 0.42, 6.55 + math.sin(a) * 0.46, -0.3) * ANG(0, 0, a), V(0.2, 0.36, 0.16), IRON, METAL)
			end
			ball(wall * CF(x, 7.3, -0.45), V(0.18, 0.18, 0.18), RUST, METAL)
		end
		-- A barrel of bar iron behind the counter
		barrel(CF(-5.2, 0.45, counterZ + 1.8), 3.7, 2.3)
		for i = 0, 6 do
			deco(CF(-5.9 + i * 0.23, 4.6 + jitter(0.4), counterZ + 1.8 + jitter(0.45)) * ANG(jitter(0.1), jitter(1), jitter(0.16)), V(0.26, 2, 0.2), if i % 3 == 0 then RUST else SCRAP, METAL)
		end
	else
		for _, y in { 4.4, 6.5 } do
			on(wall, 0, y, -0.45, V(5, 0.25, 1), TIMBER, PLANK)
			on(wall, -4.8, y, -0.45, V(4, 0.25, 1), TIMBER, PLANK)
		end
		on(wall, 0, 8.6, -0.4, V(W - 1.8, 0.3, 0.9), TIMBER, PLANK)
		-- Bunches of herbs hanging to your left
		on(wall, 4.8, 7.6, -0.6, V(4.2, 0.22, 0.22), DARK)
		local herbs = { C(122, 90, 150), C(152, 110, 168), C(204, 158, 62), C(116, 136, 60) }
		for i, color in herbs do
			local x = 6.2 - (i - 1) * 0.95
			deco(wall * CF(x, 7.25, -0.65), V(0.4, 0.2, 0.3), STRAW, FABRIC)
			for _ = 1, 7 do
				deco(wall * CF(x + jitter(0.14), 6.55, -0.65) * ANG(jitter(0.25), 0, jitter(0.3)), V(0.07, 1.3, 0.07), C(108, 126, 62), GRASS)
			end
			for _ = 1, 22 do
				local down = rng:NextNumber(0, 1)
				ball(wall * CF(x + jitter(0.16 + down * 0.24), 6.45 - down * 1.15, -0.68 + jitter(0.2)), V(0.22, 0.32, 0.22), color:Lerp(C(255, 240, 200), rng:NextNumber(0, 0.2)))
			end
		end
		-- Crockery in the middle
		jug(wall * CF(0.6, 6.62, -0.6), 1.15, CLAY)
		jug(wall * CF(-1.1, 6.62, -0.55), 0.7, CLAY)
		jug(wall * CF(1.5, 4.52, -0.6), 0.75, CLAY)
		jug(wall * CF(0.2, 4.52, -0.55), 0.65, CLAY)
		for i = 0, 2 do
			on(wall, -1.4, 4.65 + i * 0.28, -0.55, V(1.5 - i * 0.12, 0.24, 0.75), LINEN, FABRIC)
		end
		for _, x in { -1.5, 0.6 } do
			on(wall, x, 3.95, -0.6, V(1.6, 0.85, 0.9), C(120, 80, 48), PLANK)
			on(wall, x, 4.2, -1.08, V(1.7, 0.12, 0.06), IRON, METAL)
		end
		-- Folded blankets to your right
		for i, color in { C(92, 112, 76), C(226, 212, 182), C(140, 62, 62) } do
			local y = 4.84 + (i - 1) * 0.55
			on(wall, -4.8, y, -0.55, V(3, 0.5, 0.9), color, FABRIC)
			for _, s in { -1, 1 } do
				deco(wall * CF(-4.8 + s * 1.5, y, -0.55) * ANG(0, math.pi / 2, 0), V(0.9, 0.5, 0.5), color, FABRIC, false, Enum.PartType.Cylinder)
				on(wall, -4.8 + s * 1.05, y, -1.02, V(0.14, 0.5, 0.06), LINEN, FABRIC)
			end
		end
		jug(wall * CF(-4, 6.62, -0.55), 0.65, CLAY)
		crate(wall * CF(-5.6, 7.1, -0.55), 0.9)

		-- Jars and a jug on the counter
		for i, x in { 6, 4.7 } do
			local size = if i == 1 then 1.25 else 1.05
			post(CF(x, top + size / 2, counterZ - 0.3), size, size * 0.95, C(108, 122, 90), SMOOTH)
			post(CF(x, top + size + 0.1, counterZ - 0.3), 0.2, size * 0.8, C(86, 100, 72), SMOOTH)
			ball(CF(x, top + size + 0.3, counterZ - 0.3), V(0.3, 0.25, 0.3), C(86, 100, 72))
		end
		jug(CF(-5.8, top, counterZ - 0.4), 0.9, CLAY)

		-- Out on the cobbles to your left: crates, a striped cloth and a jug
		crate(CF(7.1, 1.55, -HD - 1.7), 2.5)
		crate(CF(7.6, 3.5, -HD - 1.6) * ANG(0, 0.12, 0), 1.4)
		deco(CF(6.4, 2.86, -HD - 1.9), V(1.2, 0.14, 2.2), LINEN, FABRIC)
		deco(CF(6.4, 2.3, -HD - 3.05), V(1.2, 1.1, 0.12), LINEN, FABRIC)
		for _, x in { -0.3, 0.3 } do
			deco(CF(6.4 + x, 2.3, -HD - 3.13), V(0.12, 1.1, 0.04), GREEN, FABRIC)
		end
		jug(CF(4.9, 0.3, -HD - 2.6), 1.1, CLAY)

		-- To your right: a basket of apples, a sack and a barrel
		local bx, bz = -5.2, -HD - 2.1
		post(CF(bx, 1.05, bz), 1.5, 2.5, C(168, 116, 62), FABRIC)
		for _, y in { 0.55, 0.95, 1.35 } do
			post(CF(bx, y, bz), 0.14, 2.62, C(132, 88, 48), WOOD)
		end
		post(CF(bx, 1.85, bz), 0.24, 2.75, C(188, 138, 78), FABRIC)
		for i = 0, 10 do
			local a, r = i * 2.4, if i < 7 then 0.75 else 0.3
			ball(CF(bx + math.cos(a) * r, if i < 7 then 2.1 else 2.55, bz + math.sin(a) * r), V(0.68, 0.66, 0.68), if i % 4 == 3 then C(146, 168, 62) else C(176, 52, 40))
		end
		deco(CF(bx - 0.2, 1.55, bz - 1.32) * ANG(0, 0, 0.3), V(1.1, 0.9, 0.08), LINEN, FABRIC)
		deco(CF(bx - 0.2, 1.55, bz - 1.37) * ANG(0, 0, 0.3), V(0.1, 0.9, 0.03), GREEN, FABRIC)
		ball(CF(-7.3, 1.15, -HD - 1.7), V(1.9, 2.1, 1.8), C(196, 166, 118), FABRIC)
		post(CF(-7.3, 2.3, -HD - 1.7), 0.5, 0.75, C(196, 166, 118), FABRIC)
		post(CF(-7.3, 2.18, -HD - 1.7), 0.16, 0.9, C(128, 92, 56), FABRIC)
		ball(CF(-7.3, 2.6, -HD - 1.7), V(1.05, 0.35, 0.9), C(206, 178, 130), FABRIC)
		barrel(CF(-9.4, 0.25, -HD + 0.4), 3.4, 2.2)
		-- you bump into the wares rather than walking through them
		for _, box in { { V(7.2, 2.1, -HD - 1.7), V(2.6, 4.2, 2.8) }, { V(bx, 1.3, bz), V(2.6, 2.4, 2.6) }, { V(-7.3, 1.3, -HD - 1.7), V(1.8, 2.4, 1.8) }, { V(-9.4, 2, -HD + 0.4), V(2.2, 3.6, 2.2) } } do
			local block = solid(CF(box[1]), box[2], LINEN)
			block.Transparency = 1
			block.CastShadow = false
		end
	end

	------------------------------------------------------------ front posts, awning and lanterns
	if smith then
		for _, s in { -1, 1 } do
			for _, y in { 3.55, 8.2 } do
				plate(front, s * HW, y, 1.7, 0.85, -0.45)
			end
			curve(front, s * (HW - 0.6), 6.6, s * (HW - 3.4), EAVE - 0.3, 0.75, TIMBER, -0.1)
		end
		lantern(CF(0.2, 8.1, -HD - 0.9), 0.85)
		deco(CF(0.2, 9.35, -HD - 0.9), V(0.12, 0.7, 0.12), IRON, METAL)
		local lx = -HW
		deco(CF(lx, 8.4, -HD - 1.25), V(0.16, 0.16, 1.1), IRON, METAL)
		for i = 0, 5 do
			local a = i * math.pi / 4
			deco(CF(lx, 8.55 + math.sin(a) * 0.3, -HD - 1.6 - math.cos(a) * 0.3) * ANG(a, 0, 0), V(0.14, 0.14, 0.28), IRON, METAL)
		end
		lantern(CF(lx, 6.9, -HD - 1.8), 0.85)
	else
		for _, s in { -1, 1 } do
			curve(front, s * (HW - 0.6), 5.6, s * (HW - 2.6), EAVE - 0.3, 0.7, TIMBER, -0.1)
			local x = s * (HW + 0.15)
			deco(CF(x, 7.5, -HD - 1.2), V(0.18, 0.18, 1.3), IRON, METAL)
			deco(CF(x, 7.5, -HD - 0.65), V(0.5, 0.9, 0.18), IRON, METAL)
			deco(CF(x, 7.2, -HD - 1.75), V(0.14, 0.45, 0.14), IRON, METAL)
			lantern(CF(x, 5.95, -HD - 1.75), 0.95)
		end
		-- Green and cream stripes sloping down from the gable beam, with a pointed valance
		local stripes, wide = 11, W - 0.8
		local each = wide / stripes
		local out, fall = 3, 1.9
		local tilt = math.atan2(fall, out)
		local long = math.sqrt(out ^ 2 + fall ^ 2)
		for i = 0, stripes - 1 do
			local x = -wide / 2 + (i + 0.5) * each
			local color = if i % 2 == 0 then GREEN else CANVAS
			deco(CF(x, EAVE - 0.35 - fall / 2, -HD - 0.6 - out / 2) * ANG(-tilt, 0, 0), V(each, 0.16, long), color, FABRIC, true)
			local edge = CF(x, EAVE - 0.35 - fall, -HD - 0.6 - out)
			deco(edge * CF(0, -0.45, 0), V(each - 0.03, 0.9, 0.12), color, FABRIC)
			for _, s in { -1, 1 } do
				wedge(edge * CF(s * each / 4, -1.15, 0) * ANG(0, s * math.pi / 2, 0) * ANG(math.pi, 0, 0), V(0.12, 0.5, each / 2), color, FABRIC)
			end
		end
		bar(V(-wide / 2 - 0.3, EAVE - 0.35 - fall, -HD - 0.55 - out), V(wide / 2 + 0.3, EAVE - 0.35 - fall, -HD - 0.55 - out), 0.22, 0.22, DARK)
	end

	------------------------------------------------------------ the hanging sign
	do
		local s = if smith then 1 else -1 -- the anvil hangs to your left, the satchel to your right
		local arm = if smith then EAVE - 0.6 else EAVE + 0.1
		local z = -HD - 0.25
		local reach = HW + 4
		local armColor = if smith then IRON else TIMBER
		local armMaterial = if smith then METAL else WOOD
		deco(CF(s * (HW + reach) / 2, arm, z), V(reach - HW + 0.6, 0.45, 0.45), armColor, armMaterial, true)
		bar(V(s * (HW + 0.4), arm - 1.9, z), V(s * (HW + 2), arm - 0.2, z), 0.35, 0.35, armColor, nil, armMaterial)
		for _, x in { HW + 0.5, HW + 2.2, reach - 0.3 } do
			deco(CF(s * x, arm, z), V(0.3, 0.62, 0.62), if smith then RUST else IRON, METAL)
		end
		if smith then
			deco(CF(s * (reach + 0.45), arm, z) * ANG(0, 0, math.pi / 4), V(0.5, 0.5, 0.4), RUST, METAL)
			plate(front, s * HW, arm, 1.2, 1.5, -0.45)
		end
		local cx = s * (HW + 2.45)
		for _, dx in { -0.9, 0.9 } do
			chain(V(cx + dx, arm - 0.4, z), if smith then 5 else 4)
		end
		if smith then
			-- An anvil, cut out of rusty iron
			deco(CF(cx, arm - 2.05, z), V(3, 0.75, 0.5), SIGN_IRON, METAL, true)
			for i = 0, 2 do
				deco(CF(cx + s * (1.7 + i * 0.3), arm - 2 + i * 0.1, z), V(0.34, 0.55 - i * 0.18, 0.45), SIGN_IRON, METAL)
			end
			deco(CF(cx, arm - 2.7, z), V(1.1, 0.7, 0.48), SIGN_IRON, METAL)
			deco(CF(cx, arm - 3.2, z), V(1.6, 0.35, 0.5), SIGN_IRON, METAL)
			deco(CF(cx, arm - 3.5, z), V(2.1, 0.3, 0.52), SIGN_IRON, METAL)
		else
			-- A satchel on a wooden board
			local board = CF(cx, arm - 2.9, z)
			deco(board, V(3, 2.6, 0.3), C(112, 72, 44), WOOD, true)
			deco(board * CF(0, 1.45, 0), V(2.2, 0.35, 0.3), C(112, 72, 44), WOOD)
			deco(board * CF(0, -1.45, 0), V(2.2, 0.35, 0.3), C(112, 72, 44), WOOD)
			local leather = C(204, 136, 60)
			deco(board * CF(0, -0.35, -0.26), V(2, 1.4, 0.24), leather, FABRIC)
			deco(board * CF(0, 0.22, -0.36), V(2.1, 0.62, 0.22), C(222, 158, 76), FABRIC)
			deco(board * CF(0, -0.1, -0.5), V(0.34, 0.6, 0.08), C(120, 78, 40), FABRIC)
			deco(board * CF(0, -0.28, -0.56), V(0.28, 0.2, 0.06), C(214, 170, 90), METAL)
			for i = 0, 4 do
				local a = i * math.pi / 4
				deco(board * CF(math.cos(a) * 0.48, 0.6 + math.sin(a) * 0.45, -0.28) * ANG(0, 0, a), V(0.18, 0.4, 0.14), leather, FABRIC)
			end
		end
	end

	local prompt = Kit.prompt(counter, "Shop", ShopConfig.Shops[id].Name)
	prompt.MaxActivationDistance = 12
	model.Parent = parent
	return prompt
end

function Market.build(parent: Instance): { [string]: ProximityPrompt }
	local prompts = {}
	for _, id in ShopConfig.Order do
		prompts[id] = shop(parent, id)
	end
	return prompts
end

return Market
