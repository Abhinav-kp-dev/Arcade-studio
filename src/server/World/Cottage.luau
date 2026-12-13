-- The players' cottage. Every plot gets this same house: a stone footing, heavy timber framing,
-- a steep slate roof with a dormer, a stone chimney, an arched door and a bay window.
-- Local space: plot centre at the origin, ground at y = 0, the front on -Z. Seen from the
-- front, +X is on your left.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Kit)
local Craft = require(script.Parent.Craft)

local Cottage = {}

local C = Color3.fromRGB
local V = Vector3.new
local CF, ANG = CFrame.new, CFrame.Angles
local WOOD, SLATE, PLASTER = Enum.Material.Wood, Enum.Material.Slate, Enum.Material.Plaster
local PLANK, METAL, NEON = Enum.Material.WoodPlanks, Enum.Material.Metal, Enum.Material.Neon

local TIMBER, TIMBER_DARK = C(94, 80, 66), C(72, 62, 52) -- greyed: the wood grain reddens under the evening light
local CREAM = C(226, 202, 150)
local STONES = { C(116, 110, 104), C(96, 94, 92), C(130, 121, 108), C(84, 84, 86) }
local SLATES = { C(66, 68, 76), C(76, 76, 82), C(56, 60, 68), C(86, 82, 80) }
local UNDERLAY, MORTAR = C(46, 48, 58), C(74, 70, 66)
local DOOR_WOOD = { C(104, 84, 66), C(90, 72, 56) }
local GOLD, IRON = C(204, 160, 76), C(44, 40, 44)
local MOSS, LEAVES = C(92, 112, 50), { C(104, 140, 56), C(130, 160, 66), C(82, 118, 46) }
local AMBER = C(206, 122, 48)

local W, D = Layout.Cottage.width, Layout.Cottage.depth
local HW, HD = W / 2, D / 2
local WALL_TOP, RISE, FLOOR = 12.2, 10.6, 1.2
local RIDGE = WALL_TOP + RISE
local PITCH = math.atan2(RISE, HD)
local DOOR_X, DOOR_W, SPRING = 2.2, 5.2, FLOOR + 5.6 -- the door's arch springs at SPRING
local RADIUS = DOOR_W / 2
local ARCH_TOP = SPRING + RADIUS
local BAY_X, DORMER_X = -6, -3.5
local FRONT = -HD - 0.35 -- the outer face of the front wall

Cottage.floor = FLOOR
Cottage.wallTop = WALL_TOP
Cottage.doorX = DOOR_X
Cottage.doorWidth = DOOR_W
Cottage.amber = AMBER

-- Builds the shell into `model` (which must be the plot's own model, as doors read its owner).
-- Returns the window panes, so the owner's lamp switch can darken them, and the door lock.
function Cottage.build(model: Instance, cf: CFrame, index: number): ({ BasePart }, BasePart)
	-- Seeded the same for every plot, so the twelve houses are identical.
	local craft = Craft.new(model, cf, 7)
	local rng, pick, jitter = craft.rng, craft.pick, craft.jitter
	local deco, solid, ball, bar = craft.deco, craft.solid, craft.ball, craft.bar
	local glows: { BasePart } = {}

	-- Parts tagged here fade while you are inside. `to` is how far: small overlapping pieces
	-- vanish completely, so hundreds of them never stack into a haze.
	local function mark(part: BasePart, to: number?)
		part.CanQuery = false
		part:SetAttribute("Building", "plot" .. index)
		part:SetAttribute("FadeTo", to or 1)
		CollectionService:AddTag(part, "FadeRoof")
	end

	-- A wall face: its -Z points out of the house.
	local front = CF(0, 0, FRONT)
	local back = CF(0, 0, HD + 0.35) * ANG(0, math.pi, 0)
	local left = CF(HW + 0.35, 0, 0) * ANG(0, -math.pi / 2, 0)
	local right = CF(-HW - 0.35, 0, 0) * ANG(0, math.pi / 2, 0)

	local function on(face: CFrame, x: number, y: number, z: number, size: Vector3, color: Color3, material: Enum.Material?, shadow: boolean?): Part
		return deco(face * CF(x, y, z), size, color, material, shadow)
	end

	local function window(face: CFrame, x: number, y: number, w: number, h: number)
		local glass = on(face, x, y, -0.06, V(w, h, 0.14), AMBER, NEON)
		table.insert(glows, glass)
		for _, s in { -1, 1 } do
			on(face, x + s * (w / 2 + 0.22), y, -0.22, V(0.44, h + 0.2, 0.5), TIMBER)
			on(face, x + s * w / 4, y, -0.16, V(0.09, h, 0.1), TIMBER_DARK)
			on(face, x, y + s * h / 6, -0.16, V(w, 0.09, 0.1), TIMBER_DARK)
		end
		on(face, x, y, -0.17, V(0.2, h, 0.14), TIMBER_DARK)
		on(face, x, y + h / 2 + 0.3, -0.28, V(w + 1.4, 0.55, 0.62), TIMBER_DARK, nil, true)
		on(face, x, y - h / 2 - 0.28, -0.36, V(w + 1.6, 0.48, 0.82), TIMBER, nil, true)
	end

	-- Three courses of separate stones along the foot of a face, each with its corners knocked off.
	local function footing(face: CFrame, x0: number, x1: number)
		on(face, (x0 + x1) / 2, 1.65, 0.02, V(x1 - x0, 2.7, 0.2), MORTAR, SLATE)
		for row, band in { { 0.35, 1.3 }, { 1.3, 2.15 }, { 2.15, 3.0 } } do
			local x = x0
			local first = row == 2
			while x < x1 - 0.2 do
				local w = if first then rng:NextNumber(0.6, 0.9) else rng:NextNumber(0.95, 1.9)
				first = false
				if x1 - x - w < 0.6 then
					w = x1 - x
				end
				local h = band[2] - band[1]
				local at = face * CF(x + w / 2, (band[1] + band[2]) / 2 + jitter(0.05), -0.14 - rng:NextNumber(0, 0.22)) * ANG(jitter(0.06), jitter(0.08), jitter(0.07))
				craft.stone(at, w - 0.08, h - 0.06, 0.72, pick(STONES))
				x += w
			end
		end
		for _ = 1, math.floor((x1 - x0) / 4) do
			ball(face * CF(rng:NextNumber(x0 + 0.5, x1 - 0.5), rng:NextNumber(0.45, 0.8), -0.55), V(rng:NextNumber(0.7, 1.4), 0.45, 0.5), MOSS, Enum.Material.Grass)
		end
	end

	------------------------------------------------------------ platform, floor and steps
	solid(CF(0, 0.1, 0), V(W + 3, 0.5, D + 3), C(108, 102, 96), SLATE)
	for _, s in { -1, 1 } do
		for x = -HW - 0.4, HW + 0.4, 2.36 do
			deco(CF(x, 0.14, s * (HD + 1.55)) * ANG(0, jitter(0.03), 0), V(2.24, 0.46, 1.15), pick(STONES), SLATE)
		end
		for z = -HD + 0.6, HD - 0.6, 2.4 do
			deco(CF(s * (HW + 1.55), 0.14, z) * ANG(0, jitter(0.03), 0), V(1.15, 0.46, 2.28), pick(STONES), SLATE)
		end
	end
	solid(CF(0, (0.35 + FLOOR) / 2, 0), V(W, FLOOR - 0.35, D), C(150, 110, 74), PLANK)
	-- Two shallow steps up to the door, with a block at each side
	solid(CF(DOOR_X, (0.35 + FLOOR) / 2, -HD - 0.7), V(6.2, FLOOR - 0.35, 1.4), STONES[3], SLATE)
	solid(CF(DOOR_X, 0.56, -HD - 2), V(6.8, 0.42, 1.2), STONES[1], SLATE)
	for _, s in { -1, 1 } do
		solid(CF(DOOR_X + s * 3.95, 1.0, -HD - 0.95), V(1.3, 1.3, 1.5), STONES[2], SLATE)
		solid(CF(DOOR_X + s * 4.05, 0.72, -HD - 2.2), V(1.1, 0.75, 1.1), STONES[1], SLATE)
		deco(CF(DOOR_X + s * 3.95, 1.75, -HD - 0.95), V(1.45, 0.25, 1.65), STONES[3], SLATE)
	end

	------------------------------------------------------------ walls
	solid(CF(0, WALL_TOP / 2, HD), V(W, WALL_TOP, 0.7), CREAM, PLASTER)
	for _, s in { -1, 1 } do
		solid(CF(s * HW, WALL_TOP / 2, 0), V(0.7, WALL_TOP, D), CREAM, PLASTER)
	end
	-- The front wall, leaving the doorway
	local leftWidth = HW - (DOOR_X + RADIUS)
	local rightWidth = (DOOR_X - RADIUS) + HW
	solid(CF(HW - leftWidth / 2, WALL_TOP / 2, -HD), V(leftWidth, WALL_TOP, 0.7), CREAM, PLASTER)
	solid(CF(-HW + rightWidth / 2, WALL_TOP / 2, -HD), V(rightWidth, WALL_TOP, 0.7), CREAM, PLASTER)
	solid(CF(DOOR_X, (ARCH_TOP + WALL_TOP) / 2, -HD), V(DOOR_W, WALL_TOP - ARCH_TOP, 0.7), CREAM, PLASTER)
	-- Plaster in the two corners above the curve of the arch
	for k = 0, 5 do
		local band = RADIUS / 6
		local mid = (k + 0.5) * band
		-- measured at the foot of the band, so no corner pokes in front of the door
		local reach = math.sqrt(RADIUS ^ 2 - (k * band) ^ 2)
		for _, s in { -1, 1 } do
			if RADIUS - reach > 0.06 then
				deco(CF(DOOR_X + s * (reach + RADIUS) / 2, SPRING + mid, -HD), V(RADIUS - reach, band, 0.7), CREAM, PLASTER)
			end
		end
	end

	footing(back, -HW, HW)
	footing(left, -HD, HD)
	footing(right, -HD, HD)
	footing(front, DOOR_X + 3.3, HW)
	footing(front, -HW, DOOR_X - 3.3)

	------------------------------------------------------------ timber frame
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			deco(CF(x * (HW + 0.15), (3 + WALL_TOP) / 2, z * (HD + 0.15)), V(1.15, WALL_TOP - 3, 1.15), TIMBER, WOOD, true)
			deco(CF(x * (HW + 0.15), 3.25, z * (HD + 0.15)), V(1.5, 0.75, 1.5), TIMBER_DARK)
		end
	end
	-- Sill and head beams
	for _, face in { back, left, right } do
		local span = if face == back then W else D
		on(face, 0, 3.25, -0.2, V(span + 0.6, 0.65, 0.55), TIMBER_DARK)
		on(face, 0, WALL_TOP - 0.35, -0.22, V(span + 0.8, 0.85, 0.6), TIMBER, nil, true)
	end
	on(front, 0, WALL_TOP - 0.35, -0.24, V(W + 1.4, 0.85, 0.65), TIMBER, nil, true)
	on(front, (DOOR_X + 3.5 + HW) / 2, 3.25, -0.2, V(HW - DOOR_X - 3.5, 0.65, 0.55), TIMBER_DARK)
	on(front, (DOOR_X - 3.5 - HW) / 2, 3.25, -0.2, V(DOOR_X - 3.5 + HW, 0.65, 0.55), TIMBER_DARK)
	-- Front: a post either side of the door, and a braced bay at the end
	for _, x in { DOOR_X + 3.9, DOOR_X - 3.9 } do
		on(front, x, (3 + WALL_TOP) / 2, -0.18, V(0.75, WALL_TOP - 3, 0.55), TIMBER, nil, true)
	end
	on(front, (DOOR_X + 3.9 + HW) / 2, 9.3, -0.16, V(HW - DOOR_X - 3.9, 0.5, 0.45), TIMBER)
	bar(V(HW - 0.4, 3.6, FRONT - 0.15), V(DOOR_X + 4.3, 9, FRONT - 0.15), 0.55, 0.4, TIMBER)
	for _, x in { -HW + 0.5, DOOR_X - 3.9, DOOR_X + 3.9, HW - 0.5 } do
		bar(V(x, WALL_TOP - 2.2, FRONT - 0.3), V(x, WALL_TOP - 0.7, FRONT - 1.2), 0.55, 0.55, TIMBER_DARK, V(1, 0, 0))
	end
	-- Back
	for _, s in { -1, 1 } do
		on(back, s * 3.6, (3 + WALL_TOP) / 2, -0.16, V(0.65, WALL_TOP - 3, 0.45), TIMBER)
		window(back, s * 7, 7, 2.8, 2.8)
		local out = V(0, 0, HD + 0.5)
		bar(V(s * 3.2, 3.6, out.Z), V(s * 0.3, 9.6, out.Z), 0.5, 0.4, TIMBER)
	end
	-- Sides
	for i, face in { left, right } do
		local x = (if i == 1 then 1 else -1) * (HW + 0.5)
		local normal = V(1, 0, 0)
		window(face, -2, 6.9, 2.6, 2.7)
		on(face, 2, (3 + WALL_TOP) / 2, -0.16, V(0.65, WALL_TOP - 3, 0.45), TIMBER)
		-- face-local x runs along the depth; convert it for beams given in house space
		local function along(u: number, y: number): Vector3
			return V(x, y, if i == 1 then u else -u)
		end
		bar(along(2.4, 3.6), along(HD - 0.6, WALL_TOP - 0.9), 0.6, 0.4, TIMBER, normal)
		bar(along(-HD + 0.6, WALL_TOP - 0.9), along(-5.4, 3.6), 0.6, 0.4, TIMBER, normal)
	end

	------------------------------------------------------------ the arched door
	for _, s in { -1, 1 } do
		local x = DOOR_X + s * (RADIUS + 0.42)
		on(front, x, (FLOOR + SPRING) / 2, -0.22, V(0.86, SPRING - FLOOR, 0.8), TIMBER, nil, true)
		on(front, x, SPRING, -0.3, V(1.2, 0.45, 0.95), TIMBER_DARK)
		on(front, x, FLOOR + 0.3, -0.3, V(1.15, 0.6, 0.95), TIMBER_DARK)
	end
	for i = 0, 8 do
		local angle = (i + 0.5) * math.pi / 9
		local r = RADIUS + 0.45
		local key = i == 4
		deco(CF(DOOR_X + math.cos(angle) * r, SPRING + math.sin(angle) * r, FRONT - (if key then 0.36 else 0.22)) * ANG(0, 0, angle - math.pi / 2),
			V(r * math.pi / 9 + (if key then 0 else 0.1), if key then 1.3 else 0.9, if key then 0.95 else 0.8), if i % 2 == 0 then TIMBER else TIMBER_DARK, WOOD)
	end

	local hinge = cf * CF(DOOR_X + RADIUS, 0, -HD - 0.05)
	local doorZ = -HD - 0.05
	local function hung(part: BasePart)
		part:SetAttribute("Hinge", hinge)
		part:SetAttribute("Closed", hinge:ToObjectSpace(part.CFrame))
		part:SetAttribute("Swing", -1)
		part:SetAttribute("Plot", index)
		CollectionService:AddTag(part, "HomeDoor")
	end
	local function leaf(x: number, y: number, z: number, size: Vector3, color: Color3, material: Enum.Material?, turn: CFrame?, shape: Enum.PartType?)
		hung(deco(CF(x, y, doorZ + z) * (turn or CFrame.identity), size, color, material, false, shape))
	end
	local straight = SPRING - FLOOR - 0.06
	leaf(DOOR_X, FLOOR + 0.03 + straight / 2, 0.06, V(DOOR_W - 0.14, straight, 0.2), TIMBER_DARK, WOOD)
	local plank = (DOOR_W - 0.1) / 5
	for i = 0, 4 do
		leaf(DOOR_X - RADIUS + 0.05 + plank * (i + 0.5), FLOOR + 0.03 + straight / 2, 0, V(plank - 0.05, straight, 0.35), DOOR_WOOD[i % 2 + 1], WOOD)
	end
	leaf(DOOR_X, SPRING, 0, V(0.3, DOOR_W - 0.12, DOOR_W - 0.12), DOOR_WOOD[1], WOOD, ANG(0, math.pi / 2, 0), Enum.PartType.Cylinder)
	for i = 1, 4 do
		local off = -RADIUS + 0.05 + plank * i
		local height = math.sqrt(math.max(0, (RADIUS - 0.08) ^ 2 - off ^ 2))
		leaf(DOOR_X + off, SPRING + height / 2, -0.15, V(0.05, height, 0.05), TIMBER_DARK)
	end
	-- Brass strap hinges, studs and the ring knocker
	for _, y in { FLOOR + 1.3, SPRING - 0.3 } do
		leaf(DOOR_X + RADIUS - 1.75, y, -0.23, V(3.2, 0.26, 0.12), GOLD, METAL)
		leaf(DOOR_X + RADIUS - 3.45, y, -0.23, V(0.26, 0.66, 0.12), GOLD, METAL)
		for i = 0, 2 do
			leaf(DOOR_X + RADIUS - 0.5 - i * 1.15, y, -0.31, V(0.14, 0.14, 0.08), TIMBER_DARK, METAL)
		end
	end
	local knock = V(DOOR_X - RADIUS + 1.15, FLOOR + 3.5, 0)
	for i = 0, 11 do
		local angle = i * math.pi / 6
		leaf(knock.X + math.cos(angle) * 0.52, knock.Y + math.sin(angle) * 0.52, -0.34, V(0.31, 0.17, 0.17), GOLD, METAL, ANG(0, 0, angle + math.pi / 2))
	end
	leaf(knock.X, knock.Y + 0.6, -0.27, V(0.42, 0.55, 0.22), GOLD, METAL)

	-- The lock: an unseen barrier in the doorway. Only the owner's own game lets them through,
	-- and the server moves anyone else back out.
	local lock = solid(CF(DOOR_X, FLOOR + 4, -HD + 0.1), V(DOOR_W, 8, 0.6), CREAM)
	lock.Name = "DoorLock"
	lock.Transparency = 1
	lock.CastShadow = false
	lock.CanQuery = false
	lock:SetAttribute("Owner", 0)
	CollectionService:AddTag(lock, "HomeLock")

	------------------------------------------------------------ the lantern by the door
	local lx, lz = DOOR_X + 3.9, FRONT - 1.7
	deco(CF(lx, 7.5, FRONT - 0.52), V(0.45, 2.1, 0.16), IRON, METAL)
	deco(CF(lx, 8.25, FRONT - 1.2), V(0.18, 0.18, 1.35), IRON, METAL)
	for i = 0, 6 do
		local angle = math.pi / 2 + i * math.pi / 5
		deco(CF(lx, 7.72 + math.sin(angle) * 0.42, FRONT - 0.98 + math.cos(angle) * 0.42) * ANG(angle, 0, 0), V(0.14, 0.3, 0.14), IRON, METAL)
	end
	deco(CF(lx, 8.05, lz), V(0.14, 0.45, 0.14), IRON, METAL)
	local glass = deco(CF(lx, 6.9, lz), V(0.85, 1.15, 0.85), AMBER, NEON)
	for _, x in { -0.47, 0.47 } do
		for _, z in { -0.47, 0.47 } do
			deco(CF(lx + x, 6.9, lz + z), V(0.13, 1.25, 0.13), IRON, METAL)
		end
	end
	deco(CF(lx, 7.6, lz), V(1.3, 0.22, 1.3), IRON, METAL)
	deco(CF(lx, 7.83, lz), V(0.75, 0.26, 0.75), IRON, METAL)
	deco(CF(lx, 6.22, lz), V(1.1, 0.2, 1.1), IRON, METAL)
	deco(CF(lx, 6.0, lz), V(0.4, 0.26, 0.4), IRON, METAL)
	Kit.light(glass, C(255, 184, 96), 14, 0.9)

	------------------------------------------------------------ bay window and flower box
	local bay = CF(BAY_X, 0, FRONT - 1.9)
	solid(bay * CF(0, 6.1, 1.0), V(7.4, 4.6, 1.8), CREAM, PLASTER)
	on(bay, 0, 3.7, 0.6, V(8.4, 0.55, 2.6), TIMBER_DARK, nil, true)
	on(bay, 0, 8.55, 0.7, V(8.2, 0.55, 2.2), TIMBER, nil, true)
	for _, x in { -3.7, 0.75, 3.7 } do
		on(bay, x, 6.15, -0.1, V(0.6, 4.5, 0.6), TIMBER, nil, true)
	end
	window(bay, 2.25, 6.15, 1.75, 3.2)
	window(bay, -1.5, 6.15, 3.0, 3.2)
	for _, x in { -3.3, 0, 3.3 } do
		bar(V(BAY_X + x, 1.7, FRONT), V(BAY_X + x, 3.45, FRONT - 1.95), 0.55, 0.55, TIMBER_DARK, V(1, 0, 0))
	end
	local hoodAngle = math.atan2(1.8, 2.7)
	local hoodLength = math.sqrt(2.7 ^ 2 + 1.8 ^ 2)
	local hood = CF(BAY_X, 9.6, FRONT - 1.3) * ANG(-hoodAngle, 0, 0)
	craft.onDetail = mark
	deco(hood * CF(0, 0.16, 0), V(8.6, 0.34, hoodLength), UNDERLAY, SLATE, true)
	craft.slates(hood, -4.45, 4.45, hoodLength, -1, 1.05, 1.5, SLATES)
	deco(hood * CF(0, 0.12, -hoodLength / 2), V(9, 0.42, 0.36), TIMBER)
	for _, s in { -1, 1 } do
		deco(CF(BAY_X + s * 4.55, 9.45, FRONT - 1.25) * ANG(-hoodAngle * 0.6, 0, -s * 0.6), V(1.5, 0.3, 2.6), SLATES[3], SLATE)
	end
	craft.onDetail = nil
	-- The flower box and its trailing leaves
	on(bay, 0, 3.75, -1.05, V(6.6, 0.75, 0.8), TIMBER, nil, true)
	for _ = 1, 34 do
		ball(bay * CF(jitter(3.1), rng:NextNumber(4.1, 4.65), -1.05 + jitter(0.35)) * ANG(jitter(0.7), jitter(3), jitter(0.7)), V(0.62, 0.22, 0.46), pick(LEAVES))
	end
	for _, x in { -2.6, -1.9, -0.2, 1.5, 2.5 } do
		for k = 0, rng:NextInteger(2, 5) do
			ball(bay * CF(x + jitter(0.25), 4 - k * 0.3, -1.52) * ANG(jitter(0.6), jitter(1), jitter(0.8)), V(0.46, 0.34, 0.14), pick(LEAVES))
		end
	end

	------------------------------------------------------------ the roof
	craft.onDetail = mark
	local overhang = 1.3
	local run = HD + overhang
	local length = run / math.cos(PITCH)
	local drop = overhang * math.tan(PITCH)
	local reach = HW + 1.6
	for _, s in { -1, 1 } do
		local slope = CF(0, RIDGE - (RISE + drop) / 2, s * run / 2) * ANG(s * PITCH, 0, 0)
		deco(slope * CF(0, 0.2, 0), V(reach * 2, 0.4, length), UNDERLAY, SLATE, true):SetAttribute("FadeTo", 0.92)
		craft.slates(slope, -reach, reach, length, s, 1.35, 2.05, SLATES)
		deco(slope * CF(0, 0.12, s * length / 2), V(reach * 2 + 0.2, 0.55, 0.45), TIMBER_DARK)
		for _, x in { -reach - 0.1, reach + 0.1 } do
			deco(slope * CF(x, 0.32, 0), V(0.62, 1.05, length + 0.3), TIMBER, WOOD, true)
		end
		-- Plastered gable ends
		for _, x in { -HW, HW } do
			local gable = Kit.wedge(model, { size = V(0.7, RISE, HD), cf = cf * CF(x, WALL_TOP + RISE / 2, s * HD / 2) * ANG(0, if s == 1 then math.pi else 0, 0), color = CREAM, mat = PLASTER, collide = false })
			mark(gable, 0.92)
		end
	end
	deco(CF(0, RIDGE + 0.65, 0), V(reach * 2 + 0.4, 0.6, 1.0), TIMBER_DARK)
	for x = -reach + 0.9, reach - 0.9, 1.75 do
		deco(CF(x, RIDGE + 1.0, 0) * ANG(0, jitter(0.04), 0), V(1.65, 0.36, 1.3), pick(SLATES), SLATE)
	end
	for _, s in { -1, 1 } do
		local x = s * (reach + 0.1)
		-- Crossed beam ends at the peak, and beam ends poking out under the eaves
		for _, z in { -1, 1 } do
			bar(V(x, RIDGE - 0.4, z * 0.95), V(x, RIDGE + 1.9, -z * 0.95), 0.6, 0.6, TIMBER, V(1, 0, 0))
		end
		deco(CF(x, RIDGE - 0.4, 0), V(0.85, 1.5, 0.85), TIMBER_DARK)
		for _, height in { 0.3, 5.6 } do
			for _, z in { -1, 1 } do
				deco(CF(s * (HW + 1.0), WALL_TOP + height, z * (HD * (1 - height / RISE) - 0.35)), V(1.5, 0.65, 0.65), TIMBER_DARK)
			end
		end
	end
	-- Timber and a lit window in each gable
	for i, face in { left, right } do
		local side = if i == 1 then 1 else -1
		local x = side * (HW + 0.52)
		local normal = V(1, 0, 0)
		on(face, 0, WALL_TOP + 0.15, -0.26, V(D + 1, 0.95, 0.62), TIMBER, nil, true)
		for _, s in { -1, 1 } do
			local top = RISE * (1 - 2.6 / HD)
			on(face, s * 2.6, WALL_TOP + top / 2, -0.18, V(0.65, top, 0.48), TIMBER)
			bar(V(x, WALL_TOP + 0.5, s * 7), V(x, WALL_TOP + 3.9, s * 2.9), 0.55, 0.4, TIMBER, normal)
			bar(V(x, WALL_TOP, s * (HD - 0.25)), V(x, RIDGE - 0.25, 0), 0.7, 0.5, TIMBER_DARK, normal)
		end
		on(face, 0, WALL_TOP + 6.3, -0.2, V(7.4, 0.6, 0.5), TIMBER)
		on(face, 0, WALL_TOP + 8.1, -0.18, V(0.6, 3.2, 0.48), TIMBER)
		window(face, 0, WALL_TOP + 3.4, 2.5, 2.8)
	end

	------------------------------------------------------------ dormer
	local faceZ = -HD + 1.5
	local dormer = CF(DORMER_X, 0, faceZ)
	local sill, head, gableRise = 13.6, 17.9, 3.0
	deco(CF(DORMER_X, (sill + head) / 2, faceZ + 2.75), V(5.8, head - sill, 5.5), CREAM, PLASTER, true)
	window(dormer, 0, 15.95, 3.0, 2.6)
	for _, s in { -1, 1 } do
		on(dormer, s * 2.7, (sill + head) / 2, -0.15, V(0.65, head - sill, 0.55), TIMBER)
		local wedge = Kit.wedge(model, { size = V(0.5, gableRise, 2.9), cf = cf * CF(DORMER_X + s * 1.45, head + gableRise / 2, faceZ + 0.25) * ANG(0, -s * math.pi / 2, 0), color = CREAM, mat = PLASTER, collide = false })
		mark(wedge)
	end
	on(dormer, 0, sill + 0.55, -0.2, V(6.4, 0.6, 0.62), TIMBER_DARK)
	on(dormer, 0, head, -0.2, V(6.4, 0.6, 0.62), TIMBER)
	on(dormer, 0, head + 1.35, -0.12, V(0.5, 2.4, 0.35), TIMBER)
	local side = 3.6
	local angle = math.atan2(gableRise, 2.9)
	local dormerRidge = head + gableRise + 0.25
	local dormerDrop = (side - 2.9) * math.tan(angle)
	local nose, tail = faceZ - 1.0, faceZ + 5.9
	local span = side / math.cos(angle)
	for _, t in { -1, 1 } do
		local slope = CF(DORMER_X + t * side / 2, dormerRidge - (gableRise + dormerDrop) / 2, (nose + tail) / 2) * ANG(0, 0, -t * angle)
		deco(slope * CF(0, 0.14, 0), V(span, 0.3, tail - nose), UNDERLAY, SLATE, true)
		for row = 0, math.ceil(span / 1.15 - 0.25) - 1 do
			local x = t * (span / 2 - 1.15 * row - 0.58)
			local z = -(tail - nose) / 2 - (row % 2) * 0.7
			while z < (tail - nose) / 2 - 0.2 do
				local w = rng:NextNumber(1.25, 1.65)
				local from, to = math.max(z, -(tail - nose) / 2), math.min(z + w, (tail - nose) / 2)
				deco(slope * CF(x, 0.4 + jitter(0.025), (from + to) / 2) * ANG(0, jitter(0.02), t * 0.11), V(1.5, 0.18, to - from - 0.06), pick(SLATES), SLATE)
				z += w
			end
		end
		bar(V(DORMER_X + t * (side + 0.1), dormerRidge - gableRise - dormerDrop, nose - 0.05), V(DORMER_X, dormerRidge + 0.15, nose - 0.05), 0.55, 0.45, TIMBER)
	end
	deco(CF(DORMER_X, dormerRidge + 0.35, (nose + tail) / 2), V(0.75, 0.5, tail - nose + 0.2), TIMBER_DARK)
	deco(CF(DORMER_X, dormerRidge + 0.3, nose - 0.1), V(0.75, 1.1, 0.6), TIMBER)

	------------------------------------------------------------ chimney
	local cx, cz = -6.8, 3.4
	local base, top = 16, RIDGE + 2.6
	deco(CF(cx, (base + top) / 2, cz), V(2.4, top - base, 2.4), MORTAR, SLATE, true)
	local rows = math.floor((top - base) / 1.05)
	for row = 0, rows - 1 do
		local y = base + (top - base) * (row + 0.5) / rows
		local turn = if row % 2 == 0 then 0 else math.pi / 2
		for _, s in { -1, 1 } do
			deco(CF(cx, y, cz) * ANG(0, turn, 0) * CF(s * 0.72, 0, 0) * ANG(0, jitter(0.05), jitter(0.02)), V(1.38, (top - base) / rows - 0.1, 2.85 + jitter(0.1)), pick(STONES), SLATE)
		end
	end
	deco(CF(cx, top + 0.3, cz), V(3.6, 0.65, 3.6), STONES[3], SLATE, true)
	local pot = deco(CF(cx, top + 1.05, cz), V(1.7, 0.95, 1.7), STONES[4], SLATE)
	ball(CF(cx + 0.9, RIDGE - 2, cz - 1.45), V(1.2, 0.7, 0.4), MOSS, Enum.Material.Grass)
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
	smoke.Parent = pot
	craft.onDetail = nil

	-- Ceiling ties and inner corner posts, so the room is timbered too
	for _, x in { -6.2, 6.2 } do
		deco(CF(x, WALL_TOP - 0.3, 0), V(0.6, 0.55, D), TIMBER_DARK)
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			deco(CF(x * (HW - 0.55), (FLOOR + WALL_TOP) / 2, z * (HD - 0.55)), V(0.45, WALL_TOP - FLOOR, 0.45), TIMBER)
		end
	end

	return glows, lock
end

return Cottage
