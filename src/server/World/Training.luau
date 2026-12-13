-- The two training grounds. "lantern" is the red-bannered yard with a raised pavilion;
-- "leaf" is the blue yard with an arched gate and an open weapon shed.
-- Local space: the yard's centre at the origin, ground at y = 0, the gate on -Z. Seen from the
-- gate, +X is on your left.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Swords = require(Shared.Config.Swords)
local SwordModels = require(Shared.SwordModels)
local Kit = require(script.Parent.Kit)
local Craft = require(script.Parent.Craft)
local Scenery = require(script.Parent.Scenery)

local Training = {}

local C = Color3.fromRGB
local V = Vector3.new
local CF, ANG = CFrame.new, CFrame.Angles
local WOOD, PLANK, SLATE = Enum.Material.Wood, Enum.Material.WoodPlanks, Enum.Material.Slate
local METAL, FABRIC, NEON, SMOOTH = Enum.Material.Metal, Enum.Material.Fabric, Enum.Material.Neon, Enum.Material.SmoothPlastic

local TIMBER, DARK = C(118, 92, 68), C(90, 70, 54)
local STONES = { C(134, 124, 116), C(116, 108, 104), C(150, 140, 126), C(104, 98, 98) }
local SLATES = { C(70, 68, 76), C(80, 76, 80), C(60, 60, 68), C(90, 82, 80) }
local IRON, GOLD = C(46, 42, 44), C(212, 168, 78)
local RED, RED_DARK, NAVY = C(128, 34, 42), C(98, 26, 34), C(34, 44, 74)
local STRAW, LINEN = C(212, 172, 96), C(228, 216, 190)

local HW, HD = Layout.TrainingSize.width / 2, Layout.TrainingSize.depth / 2
local GATE = 7 -- half the opening

export type Dummy = { at: Vector3, look: string, face: Vector3 }
export type Rack = { id: string, prompt: ProximityPrompt }

local function yard(parent: Instance, index: number, spot: any, rng: Random, dummies: { Dummy }, racks: { Rack })
	local red = spot.style == "lantern"
	local cf = CF(Layout.at(spot.x, 0, spot.z)) * ANG(0, math.pi, 0)
	local model = Instance.new("Model")
	model.Name = "TrainingGround_" .. index
	model.Parent = parent

	local craft = Craft.new(model, cf, 40 + index)
	local pick, jitter = craft.pick, craft.jitter
	local deco, solid, ball, bar = craft.deco, craft.solid, craft.ball, craft.bar
	local wedge, post, stone, lantern = craft.wedge, craft.post, craft.stone, craft.lantern

	local function blocker(at: CFrame, size: Vector3)
		local part = solid(at, size, DARK)
		part.Transparency = 1
		part.CastShadow = false
		part.CanQuery = false
	end

	-- A banner hanging from a rod, with a pointed foot and a gold hem. `face` is at the
	-- middle of its rod, -Z towards the viewer.
	local function banner(face: CFrame, w: number, h: number, cloth: Color3, emblem: string?)
		local tip = w * 0.36
		deco(face * CF(0, -h / 2, 0), V(w, h, 0.12), cloth, FABRIC)
		for _, s in { -1, 1 } do
			wedge(face * CF(s * w / 4, -h - tip / 2, 0) * ANG(0, s * math.pi / 2, 0) * ANG(math.pi, 0, 0), V(0.12, tip, w / 2), cloth, FABRIC)
			deco(face * CF(s * (w / 2 - 0.1), -h / 2, -0.06), V(0.2, h, 0.06), GOLD, FABRIC)
			bar(face * V(s * w / 2, -h, -0.08), face * V(0, -h - tip, -0.08), 0.2, 0.06, GOLD, face:VectorToWorldSpace(V(0, 0, 1)), FABRIC)
		end
		deco(face, V(w + 0.6, 0.24, 0.3), if red then GOLD else IRON, METAL)
		if not emblem then
			return
		end
		local mid = face * CF(0, -h * 0.52, -0.1)
		local u = w / 4
		if emblem == "lantern" then
			deco(mid, V(u * 0.95, u * 1.15, 0.05), C(255, 196, 104), NEON)
			for _, x in { -0.55, 0, 0.55 } do
				deco(mid * CF(x * u, 0, -0.04), V(0.13 * u, u * 1.3, 0.05), GOLD, METAL)
			end
			for _, y in { -0.68, 0.68 } do
				deco(mid * CF(0, y * u, -0.04), V(u * 1.5, 0.2 * u, 0.06), GOLD, METAL)
			end
			deco(mid * CF(0, u * 1.05, -0.04) * ANG(0, 0, math.pi / 4), V(u * 0.55, u * 0.55, 0.05), GOLD, METAL)
			deco(mid * CF(0, -u, -0.04), V(u * 0.5, u * 0.5, 0.05), GOLD, METAL)
		else
			deco(mid * CF(0, -u * 0.5, 0), V(u * 0.18, u * 1.8, 0.06), GOLD, FABRIC)
			ball(mid * CF(0, u * 0.75, 0), V(u * 0.6, u * 1.3, 0.14), GOLD)
			for _, s in { -1, 1 } do
				ball(mid * CF(s * u * 0.55, u * 0.15, 0) * ANG(0, 0, -s * 0.75), V(u * 0.5, u * 1.15, 0.14), GOLD)
				ball(mid * CF(s * u * 0.5, -u * 0.55, 0) * ANG(0, 0, -s * 1.05), V(u * 0.42, u * 0.9, 0.14), GOLD)
			end
		end
	end

	-- A square block of stacked stones.
	local function pier(at: Vector3, width: number, height: number)
		local courses = math.max(1, math.floor(height / 0.9 + 0.5))
		local each = height / courses
		deco(CF(at + V(0, height / 2, 0)), V(width - 0.4, height, width - 0.4), C(80, 74, 72), SLATE)
		for course = 0, courses - 1 do
			local turn = if course % 2 == 0 then 0 else math.pi / 2
			for _, s in { -0.25, 0.25 } do
				stone(CF(at + V(0, (course + 0.5) * each, 0)) * ANG(0, turn, 0) * CF(s * width, 0, 0) * ANG(0, jitter(0.06), 0), width / 2 - 0.03, each - 0.04, width + jitter(0.1), pick(STONES))
			end
		end
	end

	-- A banded timber post with a cap.
	local function timberPost(at: Vector3, width: number, height: number)
		deco(CF(at + V(0, height / 2, 0)), V(width, height, width), TIMBER, WOOD, true)
		deco(CF(at + V(0, height + 0.18, 0)), V(width + 0.3, 0.36, width + 0.3), DARK, WOOD)
		if not red then
			local y = height - 0.7
			deco(CF(at + V(0, y, 0)), V(width + 0.12, 0.45, width + 0.12), IRON, METAL)
			for _, s in { -1, 1 } do
				ball(CF(at + V(0, y, s * (width / 2 + 0.1))), V(0.22, 0.22, 0.14), C(120, 112, 108), METAL)
				ball(CF(at + V(s * (width / 2 + 0.1), y, 0)), V(0.14, 0.22, 0.22), C(120, 112, 108), METAL)
			end
		end
	end

	-- A stretch of fence on its low stone footing, from a to b.
	local function fence(a: Vector3, b: Vector3)
		local along = b - a
		local length = along.Magnitude
		local dir = along.Unit
		local turn = math.atan2(-dir.Z, dir.X)
		local courses = if red then 2 else 1
		for course = 0, courses - 1 do
			local x = if course % 2 == 1 then -0.8 else 0
			while x < length - 0.2 do
				local w = craft.rng:NextNumber(1.5, 2.4)
				local from, to = math.max(x, 0), math.min(x + w, length)
				if to - from > 0.4 then
					stone(CF(a + dir * ((from + to) / 2) + V(0, 0.4 + course * 0.75, 0)) * ANG(0, turn + jitter(0.04), 0), to - from - 0.07, 0.74, 1.35 + jitter(0.1), pick(STONES))
				end
				x += w
			end
		end
		local foot = courses * 0.75
		local bays = math.max(1, math.floor(length / 6.5 + 0.5))
		for i = 0, bays do
			timberPost(a + dir * (length * i / bays) + V(0, foot, 0), 0.95, 4.4 - foot)
		end
		for _, y in { foot + 1.1, 3.6 } do
			bar(a + V(0, y, 0), b + V(0, y, 0), 0.42, 0.55, TIMBER, V(dir.Z, 0, -dir.X))
		end
		blocker(CF((a + b) / 2 + V(0, 2.3, 0)) * ANG(0, turn, 0), V(length, 4.6, 0.8))
	end

	-- A tall lantern post. `reach` is the way its arm points.
	local function lanternPost(at: Vector3, reach: Vector3, flag: boolean)
		pier(at, 2.1, 2.4)
		timberPost(at + V(0, 2.4, 0), 1.15, 8.6)
		local head = at + V(0, 10.1, 0)
		bar(head - reach * 0.7, head + reach * 3, 0.6, 0.6, TIMBER, reach:Cross(V(0, 1, 0)))
		bar(head + V(0, -2, 0) + reach * 0.4, head + reach * 2, 0.4, 0.4, DARK, reach:Cross(V(0, 1, 0)))
		local hang = head + reach * 2.5
		deco(CF(hang + V(0, -0.6, 0)), V(0.12, 0.7, 0.12), IRON, METAL)
		lantern(CF(hang + V(0, -1.9, 0)), 1)
		if flag then
			banner(CF(at + V(0, 8.7, -0.8)), 2, 3.6, RED, "lantern")
		end
		blocker(CF(at + V(0, 3, 0)), V(2.1, 6, 2.1))
	end

	local function barrel(at: Vector3, height: number, width: number)
		post(CF(at + V(0, height / 2, 0)), height, width, C(124, 88, 58), PLANK)
		for _, y in { 0.2, 0.8 } do
			post(CF(at + V(0, height * y, 0)), 0.2, width + 0.12, IRON, METAL)
		end
		post(CF(at + V(0, height + 0.04, 0)), 0.1, width - 0.3, DARK, WOOD)
	end
	local function crate(at: Vector3, size: number)
		local middle = CF(at + V(0, size / 2, 0))
		deco(middle, Vector3.one * size, C(132, 94, 60), PLANK, true)
		for _, z in { -1, 1 } do
			local face = middle * CF(0, 0, z * (size / 2 + 0.05))
			for _, s in { -1, 1 } do
				deco(face * CF(s * (size / 2 - 0.13), 0, 0), V(0.26, size, 0.12), DARK, WOOD)
				deco(face * CF(0, s * (size / 2 - 0.13), 0), V(size, 0.26, 0.12), DARK, WOOD)
			end
			deco(face * ANG(0, 0, math.pi / 4), V(0.22, size * 1.2, 0.1), TIMBER, WOOD)
		end
	end
	local function spearRack(at: Vector3, count: number)
		local wide = count * 0.75
		for _, y in { 0.7, 2.6 } do
			deco(CF(at + V(0, y, 0)), V(wide + 0.6, 0.32, 0.5), DARK, WOOD)
		end
		for _, s in { -1, 1 } do
			deco(CF(at + V(s * (wide / 2 + 0.3), 1.5, 0)), V(0.4, 3, 0.7), TIMBER, WOOD)
		end
		for i = 1, count do
			local x = -wide / 2 + (i - 0.5) * 0.75
			deco(CF(at + V(x, 2.9, 0)), V(0.18, 5.6, 0.18), C(150, 112, 72), WOOD)
			deco(CF(at + V(x, 5.95, 0)) * ANG(0, 0, math.pi / 4), V(0.42, 0.42, 0.14), C(196, 200, 208), METAL)
			deco(CF(at + V(x, 6.3, 0)), V(0.12, 0.6, 0.1), C(196, 200, 208), METAL)
		end
	end

	-- A slate gable roof whose ridge runs back from the front, centred on x = cx.
	local function gableRoof(cx: number, z0: number, z1: number, halfWidth: number, eave: number, rise: number)
		local pitch = math.atan2(rise, halfWidth)
		local run = halfWidth + 1
		local length = run / math.cos(pitch)
		local drop = math.tan(pitch)
		local ridge = eave + rise
		local half, middle = (z1 - z0) / 2, (z1 + z0) / 2
		for _, s in { -1, 1 } do
			local slope = CF(cx + s * run / 2, ridge - (rise + drop) / 2, middle) * ANG(0, 0, -s * pitch) * ANG(0, s * math.pi / 2, 0)
			deco(slope * CF(0, 0.18, 0), V(half * 2, 0.36, length), C(48, 46, 54), SLATE, true)
			craft.slates(slope, -half, half, length, 1, 1.2, 1.7, SLATES)
			for _, z in { z0 - 0.1, z1 + 0.1 } do
				bar(V(cx + s * (run + 0.1), eave - drop + 0.2, z), V(cx, ridge + 0.4, z), 0.8, 0.5, TIMBER)
			end
		end
		deco(CF(cx, ridge + 0.6, middle), V(0.9, 0.6, z1 - z0 + 0.4), DARK, WOOD)
		deco(CF(cx, ridge + 0.5, z0 - 0.2), V(1.2, 1.4, 0.8), TIMBER, WOOD)
	end

	------------------------------------------------------------ perimeter and gate
	local corners = { V(-HW, 0, -HD), V(HW, 0, -HD), V(HW, 0, HD), V(-HW, 0, HD) }
	fence(V(-HW, 0, -HD), V(-GATE - 0.6, 0, -HD))
	fence(V(GATE + 0.6, 0, -HD), V(HW, 0, -HD))
	fence(V(-HW, 0, -HD), V(-HW, 0, HD))
	fence(V(HW, 0, -HD), V(HW, 0, HD))
	if red then
		-- the pavilion stands where the back fence would be
		fence(V(-HW, 0, HD), V(-13, 0, HD))
		fence(V(13, 0, HD), V(HW, 0, HD))
	else
		fence(V(-HW, 0, HD), V(HW, 0, HD))
	end
	for i, corner in corners do
		local inward = V(if corner.X > 0 then -1 else 1, 0, 0)
		lanternPost(corner, inward, red)
		if red and i <= 2 then
			lanternPost(V(corner.X, 0, 4), inward, true)
		end
	end

	if red then
		for _, s in { -1, 1 } do
			local x = s * GATE
			pier(V(x, 0, -HD), 2.6, 3.6)
			timberPost(V(x, 3.6, -HD), 1.4, 8.8)
			bar(V(x, 8.6, -HD), V(x - s * 2.6, 11, -HD), 0.55, 0.55, DARK)
			bar(V(x, 8.6, -HD), V(x + s * 2, 11, -HD), 0.55, 0.55, DARK)
			deco(CF(x, 9.6, -HD), V(1.6, 0.4, 1.6), IRON, METAL)
			banner(CF(x + s * 1.05, 9.3, -HD), 1.1, 3, RED_DARK, nil)
			deco(CF(x - s * 3.3, 10.6, -HD), V(0.12, 1, 0.12), IRON, METAL)
			lantern(CF(x - s * 3.3, 9.1, -HD), 1.1)
			blocker(CF(x, 4, -HD), V(2.6, 8, 2.6))
		end
		deco(CF(0, 11.5, -HD), V(GATE * 2 + 6, 1, 1.1), TIMBER, WOOD, true)
		banner(CF(0, 11.9, -HD - 0.65), 4.2, 4, RED, "lantern")
	else
		for _, s in { -1, 1 } do
			local x = s * GATE
			pier(V(x, 0, -HD), 3, 8.4)
			stone(CF(x, 9.2, -HD), 3.6, 1.5, 3.6, STONES[3])
			for _, y in { 3.4, 7.2 } do
				deco(CF(x, y, -HD), V(3.25, 0.55, 3.25), IRON, METAL)
				for _, dx in { -1, 1 } do
					ball(CF(x + dx, y, -HD - 1.66), V(0.3, 0.3, 0.18), C(130, 122, 116), METAL)
				end
			end
			bar(V(x - s * 1.4, 7.3, -HD), V(x - s * 3.9, 8.9, -HD), 0.8, 0.8, DARK)
			bar(V(x, 8.3, -HD), V(0, 10.9, -HD), 1.05, 1.1, TIMBER)
			deco(CF(x + s * 2.2, 7.4, -HD), V(1.8, 0.8, 0.9), TIMBER, WOOD)
			banner(CF(x, 6.4, -HD - 1.75), 2.2, 3.9, NAVY, "leaf")
			blocker(CF(x, 4.5, -HD), V(3, 9, 3))
		end
		deco(CF(0, 8.6, -HD), V(GATE * 2 - 1, 0.85, 0.9), TIMBER, WOOD, true)
		banner(CF(0, 11.4, -HD - 0.7), 4, 2, NAVY, nil)
		deco(CF(0, 7.9, -HD), V(0.14, 0.8, 0.14), IRON, METAL)
		lantern(CF(0, 6.5, -HD), 1.2)
		-- lanterns on the front corners too
		for _, s in { -1, 1 } do
			lantern(CF(s * (HW - 1.1), 3.4, -HD - 1), 0.9)
		end
	end

	-- Stepping stones up to the gate
	for i = 1, 6 do
		stone(CF(jitter(1.2), 0.08, -HD - i * 1.9) * ANG(0, jitter(0.4), 0), 2.6 + jitter(0.6), 0.22, 1.6 + jitter(0.3), pick(STONES))
	end

	if red then
		------------------------------------------------------ the paved ring in the middle
		for ring = 0, 5 do
			local r = ring * 1.15 + 0.6
			local count = if ring == 0 then 3 else math.floor(2 * math.pi * r / 1.35)
			for i = 1, count do
				local a = i / count * math.pi * 2 + ring * 0.4
				deco(CF(math.cos(a) * r, 0.1, math.sin(a) * r) * ANG(0, -a + math.pi / 2, 0), V(2 * math.pi * r / count - 0.1, 0.22, 1.02), if (ring + i) % 3 == 0 then C(150, 134, 116) else C(128, 118, 108), SLATE)
			end
		end

		------------------------------------------------------ the pavilion
		local front, back = HD - 3, HD + 8
		local deck = 2.4
		solid(CF(0, deck / 2, (front + back) / 2), V(26, deck, back - front), C(128, 92, 62), PLANK)
		for _, s in { -1, 1 } do
			for course = 0, 2 do
				local x = 5.2 + (course % 2) * 0.7
				while x < 12.6 do
					local w = math.min(craft.rng:NextNumber(1.6, 2.3), 13 - x)
					stone(CF(s * (x + w / 2), 0.42 + course * 0.8, front - 0.25), w - 0.07, 0.78, 0.9, pick(STONES))
					x += w
				end
				for z = front + 1, back - 1, 2 do
					stone(CF(s * 13.1, 0.42 + course * 0.8, z), 0.9, 0.78, 1.9, pick(STONES))
				end
			end
		end
		-- steps: each a little higher than the last, so you walk straight up
		for i = 1, 3 do
			local h = deck * (4 - i) / 4
			solid(CF(0, h / 2, front - (i - 0.5) * 1.3), V(10, h, 1.3), STONES[i], SLATE)
		end
		for _, s in { -1, 1 } do
			-- corner and middle posts on stone feet
			for _, at in { V(s * 12, 0, front + 0.3), V(s * 5.6, 0, front + 0.3), V(s * 12, 0, back - 0.5) } do
				pier(V(at.X, 0, at.Z), 2, 4)
				deco(CF(at.X, 7.3, at.Z), V(1.15, 6.6, 1.15), TIMBER, WOOD, true)
				for _, dx in { -1, 1 } do
					bar(V(at.X, 8.2, at.Z), V(at.X + dx * 2.1, 10.2, at.Z), 0.45, 0.45, DARK)
				end
				blocker(CF(at.X, 5, at.Z), V(1.6, 6, 1.6))
			end
			-- deck rails either side of the steps
			for _, y in { deck + 1.1, deck + 2.2 } do
				bar(V(s * 6.4, y, front + 0.2), V(s * 11.2, y, front + 0.2), 0.35, 0.4, TIMBER)
				bar(V(s * 12.6, y, front + 1), V(s * 12.6, y, back - 1), 0.35, 0.4, TIMBER, V(1, 0, 0))
			end
			blocker(CF(s * 8.8, deck + 1.2, front + 0.2), V(5.6, 2.4, 0.5))
			blocker(CF(s * 12.6, deck + 1.2, (front + back) / 2), V(0.5, 2.4, back - front))
			-- a red awning out to each side
			local awning = CF(s * 15, 9.2, (front + back) / 2) * ANG(0, 0, -s * 0.32)
			deco(awning, V(4.6, 0.18, back - front - 1), RED, FABRIC, true)
			deco(awning * CF(s * 2.3, -0.5, 0), V(0.14, 1, back - front - 1), RED_DARK, FABRIC)
			deco(awning * CF(s * 2.35, -1, 0), V(0.16, 0.16, back - front - 1), GOLD, FABRIC)
			deco(CF(s * 16.9, 4.3, front + 0.8), V(0.45, 8.6, 0.45), TIMBER, WOOD)
			deco(CF(s * 5.4, 9.8, front - 0.2), V(0.12, 1, 0.12), IRON, METAL)
			lantern(CF(s * 5.4, 8.4, front - 0.2), 1.1)
		end
		deco(CF(0, 10.5, front + 0.3), V(26, 0.9, 1), TIMBER, WOOD, true)
		deco(CF(0, 10.5, back - 0.5), V(26, 0.9, 1), TIMBER, WOOD, true)
		gableRoof(0, front - 1.2, back + 0.6, 13.4, 11, 5)
		deco(CF(0, 13.4, front + 0.3), V(0.8, 4.8, 0.7), TIMBER, WOOD)
		deco(CF(0, 12.6, front + 0.3), V(13, 0.6, 0.6), TIMBER, WOOD)
		for _, s in { -1, 1 } do
			bar(V(s * 7, 11, front + 0.3), V(s * 1, 14.4, front + 0.3), 0.55, 0.5, DARK)
		end
		banner(CF(0, 15, front - 0.9), 5, 5.2, RED, "lantern")
		-- the table, the barrels and the weapon rack
		local tz = back - 3
		deco(CF(0, deck + 2.1, tz), V(8, 0.4, 2.4), TIMBER, PLANK, true)
		deco(CF(0, deck + 2.34, tz), V(3, 0.1, 2.6), RED, FABRIC)
		deco(CF(0, deck + 1.7, tz - 1.3), V(3, 1.2, 0.1), RED, FABRIC)
		for _, x in { -3.4, 3.4 } do
			deco(CF(x, deck + 1, tz), V(0.6, 2, 1.8), DARK, WOOD)
		end
		for i, x in { 10.4, 8.2, 9.3 } do
			barrel(V(x, deck + (if i == 3 then 2.4 else 0), back - 2.5), 2.4, 2)
		end
		barrel(V(10.6, deck, front + 2.4), 2.4, 2)
		crate(V(7.4, deck, front + 2.6), 1.9)
		deco(CF(7.4, deck + 2, front + 2.6), V(2.2, 0.16, 1.4), LINEN, FABRIC)
		spearRack(V(-8.6, deck, back - 3), 7)
		crate(V(-9.6, deck, front + 2.4), 2.2)
		crate(V(-7.2, deck, front + 2.2), 1.6)

		for _, s in { -1, 1 } do
			for _, z in { -7, 10 } do
				local at = cf * V(s * (HW - 6), 0, z)
				table.insert(dummies, { at = at, look = "padded", face = (cf * V(0, 0, z) - at).Unit })
			end
		end
	else
		------------------------------------------------------ the weapon shed on your left
		local sx, z0, z1 = HW - 5.5, -3, 17
		for z = z0 - 0.5, z1 + 0.5, 1.9 do
			stone(CF(sx - 5.6, 0.08, z) * ANG(0, jitter(0.08), 0), 1.5, 0.24, 1.75, pick(STONES))
		end
		for _, x in { sx - 4.4, sx + 4.4 } do
			for _, z in { z0, (z0 + z1) / 2, z1 } do
				pier(V(x, 0, z), 1.9, 1.9)
				deco(CF(x, 4.95, z), V(1.05, 6.1, 1.05), TIMBER, WOOD, true)
				deco(CF(x, 2.2, z), V(1.25, 0.4, 1.25), IRON, METAL)
				blocker(CF(x, 4, z), V(1.4, 8, 1.4))
			end
			deco(CF(x, 8, (z0 + z1) / 2), V(0.8, 0.8, z1 - z0 + 1.6), TIMBER, WOOD, true)
			for _, z in { z0, z1 } do
				bar(V(x, 6, z), V(x, 7.8, z + (if z == z0 then 1.9 else -1.9)), 0.45, 0.45, DARK, V(1, 0, 0))
			end
		end
		for _, z in { z0, z1 } do
			deco(CF(sx, 8, z), V(9.6, 0.8, 0.8), TIMBER, WOOD, true)
			deco(CF(sx, 9.8, z), V(0.6, 3.2, 0.6), TIMBER, WOOD)
			for _, s in { -1, 1 } do
				bar(V(sx + s * 4, 6.2, z), V(sx + s * 2, 7.8, z), 0.45, 0.45, DARK)
			end
		end
		gableRoof(sx, z0 - 1.2, z1 + 1.2, 5.2, 8.4, 3.6)
		banner(CF(sx, 10.2, z0 - 1.6), 2.6, 3.6, NAVY, "leaf")
		for _, x in { sx - 4.4, sx + 4.4 } do
			deco(CF(x, 6.9, z0 - 0.9), V(0.14, 0.14, 0.9), IRON, METAL)
			lantern(CF(x, 6, z0 - 1.2), 0.95)
		end
		-- Racks and stores along the outer side
		spearRack(V(sx, 0, z0 + 0.4), 5)
		for _, y in { 2.4, 4.4, 6.2 } do
			deco(CF(sx + 3.2, y, 10.5), V(2, 0.28, 8), TIMBER, PLANK)
		end
		for _, z in { 6.6, 10.5, 14.4 } do
			deco(CF(sx + 3.2, 3.2, z), V(1.8, 6.4, 0.28), DARK, WOOD)
		end
		for _, y in { 2.95, 4.95, 6.75 } do
			for _, z in { 7.8, 9.4, 11.6, 13.2 } do
				deco(CF(sx + 3, y, z), V(1.7, 0.9, 0.9), pick({ LINEN, C(150, 120, 90), C(108, 116, 128) }), FABRIC, false, Enum.PartType.Cylinder)
			end
		end
		crate(V(sx + 3, 0, 8), 2.1)
		barrel(V(sx + 3, 0, 15.4), 2.8, 2.2)
		crate(V(sx + 2.8, 0, 12), 1.8)
		for i, z in { 1.6, 3.9 } do
			-- round shields leaning against the stores
			local face = CF(sx - 1.2 - i * 0.2, 1.55, z) * ANG(0, 0, -0.2)
			deco(face, V(0.28, 3, 3), GOLD, METAL, false, Enum.PartType.Cylinder)
			deco(face * CF(-0.08, 0, 0), V(0.3, 2.55, 2.55), NAVY, FABRIC, false, Enum.PartType.Cylinder)
			ball(face * CF(-0.28, 0, 0), V(0.3, 0.75, 0.75), GOLD, METAL)
		end
		blocker(CF(sx + 3, 3, 10.5), V(2.6, 6, 12))
		blocker(CF(sx, 2, z0 + 0.4), V(4.6, 4, 1))

		------------------------------------------------------ drapes behind the straw dummies
		for _, x in { -13, -2, 9 } do
			local face = CF(x, 3.9, HD - 0.55)
			deco(face * CF(0, -1.1, 0), V(6.4, 2.2, 0.14), NAVY, FABRIC)
			deco(face, V(6.8, 0.35, 0.3), DARK, WOOD)
			for _, s in { -1, 1 } do
				bar(V(x + s * 3.2, 3.8, HD - 0.68), V(x + s * 0.4, 1.8, HD - 0.68), 0.3, 0.06, GOLD, nil, FABRIC)
			end
			local at = cf * V(x, 0, HD - 4)
			table.insert(dummies, { at = at, look = "straw", face = cf:VectorToWorldSpace(V(0, 0, -1)) })
		end

		------------------------------------------------------ bench and water butt on your right
		local rx = -HW + 2.4
		deco(CF(rx, 1.9, 7), V(1.9, 0.4, 7), TIMBER, PLANK, true)
		for _, z in { 4.4, 9.6 } do
			deco(CF(rx, 0.9, z), V(1.6, 1.8, 0.6), DARK, WOOD)
		end
		blocker(CF(rx, 1.1, 7), V(1.9, 2.2, 7))
		barrel(V(rx + 0.4, 0, -2), 3.6, 3)
		post(CF(rx + 0.4, 3.62, -2), 0.12, 2.5, C(120, 170, 200), SMOOTH)
		deco(CF(rx + 0.4, 3.75, -2.9), V(1.2, 0.16, 1.4), LINEN, FABRIC)
		deco(CF(rx + 0.4, 2.8, -3.6), V(1.2, 2, 0.12), LINEN, FABRIC)
		for _, x in { -0.3, 0.3 } do
			deco(CF(rx + 0.4 + x, 2.3, -3.68), V(0.12, 0.6, 0.04), NAVY, FABRIC)
		end
		deco(CF(rx + 2.1, 1.7, -2), V(0.9, 0.2, 0.2), C(190, 130, 70), METAL)
		barrel(V(rx + 2.5, 0, -2), 1.1, 1.2)
		blocker(CF(rx + 1.2, 2, -2), V(4.2, 4, 3.2))
	end

	------------------------------------------------------------ the sword racks
	-- All fifteen stand inside the front fence, weakest on your left, either side of the gate.
	local rackZ = -HD + 2.1
	for _, s in { -1, 1 } do
		local middle = s * 15.7
		deco(CF(middle, 0.35, rackZ), V(17, 0.5, 1.5), DARK, WOOD)
		deco(CF(middle, 1.15, rackZ - 0.55), V(17, 0.3, 0.3), TIMBER, WOOD)
		for _, x in { -8.4, 0, 8.4 } do
			deco(CF(middle + x, 0.9, rackZ - 0.55), V(0.4, 1.8, 0.4), TIMBER, WOOD)
		end
		blocker(CF(middle, 1.5, rackZ), V(17, 3, 1.6))
	end
	for i, id in Swords.Order do
		local x = if i <= 8 then -23.3 + (i - 1) * 2.17 else 8.6 + (i - 9) * 2.45
		SwordModels.build(id, cf * CF(x, 1.75, rackZ), model, 0.8)
		local hand = deco(CF(x, 2.6, rackZ + 0.5), V(0.4, 0.4, 0.4), DARK, WOOD)
		hand.Transparency = 1
		local prompt = Kit.prompt(hand, "Try it", Swords.List[id].name)
		prompt.MaxActivationDistance = 5.5
		table.insert(racks, { id = id, prompt = prompt })
	end

	------------------------------------------------------------ planting at the gate
	for _, s in { -1, 1 } do
		local foot = V(s * (GATE + 4.5), 0, -HD - 2.6)
		if red then
			-- a bush with red leaves
			for _ = 1, 34 do
				local off = V(jitter(1.7), craft.rng:NextNumber(0.3, 2), jitter(1.3))
				ball(CF(foot + off) * ANG(jitter(0.8), jitter(3), jitter(0.8)), V(1, 0.34, 0.6), pick({ C(128, 34, 40), C(156, 46, 46), C(100, 28, 40) }))
			end
		else
			Scenery.bush(model, cf * foot, 0.8, rng)
		end
		Scenery.rock(model, cf * V(s * (GATE + 9), 0, -HD - 3.4), 0.6, rng)
		for i = 1, 3 do
			Scenery.flowers(model, cf * V(s * (GATE + 3 + i * 4.2), 0, -HD - 2 - jitter(1.6)), rng)
		end
	end
end

-- Builds both grounds. Returns where their practice dummies stand, and the racked swords.
function Training.build(parent: Instance, rng: Random): ({ Dummy }, { Rack })
	local dummies: { Dummy }, racks: { Rack } = {}, {}
	for index, spot in Layout.TrainingGrounds do
		yard(parent, index, spot, rng, dummies, racks)
	end
	return dummies, racks
end

return Training
