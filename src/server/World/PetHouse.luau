-- The pet house beside each cottage: an open timber pavilion on stone footings with a shingled
-- gable roof, a glowing triple spiral, lanterns, banners, vines, a straw nest and bowls.
-- Local space: floor centre at the origin, the open front on -Z.
local Kit = require(script.Parent.Kit)
local Build = require(script.Parent.Build)
local Scenery = require(script.Parent.Scenery)

local PetHouse = {}

local C = Color3.fromRGB
local V = Vector3.new
local WOOD, PLANK, STONE_MAT = Enum.Material.Wood, Enum.Material.WoodPlanks, Enum.Material.Limestone
local FABRIC, METAL, NEON = Enum.Material.Fabric, Enum.Material.Metal, Enum.Material.Neon

local TIMBER, DARK, FLOOR = C(124, 76, 46), C(88, 54, 36), C(160, 108, 66)
local STONE = { C(176, 158, 142), C(158, 142, 130), C(190, 172, 154) }
local SLATE = { C(76, 88, 130), C(62, 74, 114), C(90, 100, 140), C(70, 80, 120) }
local GLOW, FLAME, GOLD = C(255, 206, 110), C(255, 156, 62), C(218, 172, 90)
local NAVY, BLUE = C(58, 50, 94), C(48, 78, 136)
local STRAW = { C(226, 188, 100), C(204, 164, 82), C(240, 208, 126) }
local LEAF = { C(118, 156, 58), C(146, 176, 62), C(92, 132, 52) }
local BLOSSOM = { C(172, 118, 214), C(148, 96, 196), C(196, 146, 230) }

local W, D = 12.4, 11 -- footprint
local FLOOR_Y, EAVE, RISE = 1, 7.4, 3.6
local SPAN = W / 2 + 0.8 -- roof half width

export type House = {
	nest: BasePart,
	bowl: BasePart,
	ball: BasePart,
	label: TextLabel,
	cushion: Vector3,
	face: Vector3,
}

function PetHouse.build(model: Instance, cf: CFrame, seed: number): House
	local rng = Random.new(seed)

	-- Detail nobody collides with, hovers over or needs a shadow from.
	local function deco(at: CFrame, size: Vector3, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
		local part = Kit.part(model, { size = size, cf = cf * at, color = color, mat = material, shape = shape, collide = false, shadow = false })
		part.CanQuery = false
		part.CanTouch = false
		return part
	end
	local function solid(offset: Vector3, size: Vector3, color: Color3, material: Enum.Material?): Part
		return Build.block(model, cf, offset, size, color, material)
	end
	local function timber(offset: Vector3, size: Vector3, color: Color3?): Part
		return Build.trim(model, cf * CFrame.new(offset), size, color or TIMBER, WOOD)
	end
	local function upright(offset: Vector3, height: number, diameter: number, color: Color3, material: Enum.Material?): Part
		return Kit.pillar(model, (cf * CFrame.new(offset)).Position, height, diameter, color, material)
	end
	local function pick(list: { Color3 }): Color3
		return list[rng:NextInteger(1, #list)]
	end

	-- A leaf or petal: a squashed ball.
	local function leaf(at: CFrame, size: Vector3, color: Color3)
		local part = deco(at, size, color, Enum.Material.SmoothPlastic)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end

	------------------------------------------------------------ footings and floor
	solid(V(0, 0.45, 0), V(W - 0.6, 0.9, D - 0.6), DARK, PLANK)
	for i = 0, 9 do
		timber(V(-W / 2 + 0.66 + i * ((W - 1.32) / 9), FLOOR_Y - 0.06, 0), V((W - 1.3) / 9 - 0.04, 0.14, D - 1), if i % 2 == 0 then FLOOR else C(146, 96, 60))
	end
	-- A border of separate stone blocks, leaving the way in clear
	local function course(from: Vector3, to: Vector3)
		local length = (to - from).Magnitude
		local count = math.max(1, math.floor(length / 1.9 + 0.5))
		for i = 1, count do
			local mid = from:Lerp(to, (i - 0.5) / count)
			local along = if math.abs(to.X - from.X) > math.abs(to.Z - from.Z) then V(length / count - 0.1, 0.96, 0.9) else V(0.9, 0.96, length / count - 0.1)
			solid(mid, along, pick(STONE), STONE_MAT)
		end
	end
	local x, z = W / 2 - 0.3, D / 2 - 0.3
	course(V(-x, 0.48, -z), V(-2.4, 0.48, -z))
	course(V(2.4, 0.48, -z), V(x, 0.48, -z))
	course(V(-x, 0.48, z), V(x, 0.48, z))
	course(V(-x, 0.48, -z + 0.5), V(-x, 0.48, z - 0.5))
	course(V(x, 0.48, -z + 0.5), V(x, 0.48, z - 0.5))
	solid(V(0, 0.25, -D / 2 - 0.2), V(4.6, 0.5, 1.2), FLOOR, PLANK)

	------------------------------------------------------------ posts and beams
	local px, pz = W / 2 - 0.7, D / 2 - 0.7
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			solid(V(sx * px, 1.2, sz * pz), V(1.8, 1.5, 1.8), pick(STONE), STONE_MAT)
			solid(V(sx * px, 2.45, sz * pz), V(1.5, 1, 1.5), pick(STONE), STONE_MAT)
			solid(V(sx * px, (2.9 + EAVE) / 2, sz * pz), V(1, EAVE - 2.9, 1), TIMBER, WOOD)
			Build.beam(model, cf, V(sx * px, EAVE - 2, sz * pz), V(sx * (px - 2), EAVE - 0.2, sz * pz), 0.45, DARK)
		end
		timber(V(sx * px, EAVE, 0), V(0.8, 0.8, D + 0.6), DARK)
	end
	for _, sz in { -pz, pz } do
		timber(V(0, EAVE, sz), V(W + 0.6, 0.8, 0.8), DARK)
		timber(V(0, EAVE + 2.3, sz), V(W * 0.36, 0.5, 0.5))
		timber(V(0, EAVE + RISE / 2 + 1.2, sz), V(0.6, 1.4, 0.6))
	end

	------------------------------------------------------------ the roof, tile by tile
	local angle = math.atan2(RISE, SPAN)
	local slope = math.sqrt(SPAN * SPAN + RISE * RISE)
	local rows, across = 5, 7
	for _, s in { -1, 1 } do
		local turn = CFrame.Angles(0, 0, -s * angle)
		deco(CFrame.new(s * SPAN / 2, EAVE + RISE / 2, 0) * turn, V(slope + 0.2, 0.25, D + 1.2), DARK, PLANK)
		for row = 1, rows do
			local t = (row - 0.5) / rows
			local centre = CFrame.new(s * SPAN * (1 - t), EAVE + RISE * t, 0) * turn * CFrame.new(0, 0.26, 0) * CFrame.Angles(0, 0, s * 0.07)
			local stagger = if row % 2 == 0 then 0.35 else -0.35
			for i = 1, across do
				local length = (D + 1.8) / across
				local tile = deco(centre * CFrame.new(rng:NextNumber(-0.08, 0.08), 0, -(D + 1.8) / 2 + (i - 0.5) * length + stagger),
					V(slope / rows + 0.3, 0.24, length - 0.07), pick(SLATE), Enum.Material.Slate)
				tile.CastShadow = true
			end
		end
		-- Barge boards down the front and back edges
		for _, sz in { -D / 2 - 0.9, D / 2 + 0.9 } do
			deco(CFrame.new(s * SPAN / 2, EAVE + RISE / 2 + 0.1, sz) * turn, V(slope + 0.5, 0.7, 0.45), TIMBER, WOOD)
		end
	end
	timber(V(0, EAVE + RISE + 0.45, 0), V(0.9, 0.55, D + 2.2), DARK)

	------------------------------------------------------------ the glowing triple spiral
	local function spiral(centre: CFrame, reach: number, thick: number, arms: number)
		for arm = 0, arms - 1 do
			local turn = arm / arms * math.pi * 2 + math.pi / 2
			local heart = Vector3.new(math.cos(turn), math.sin(turn), 0) * (if arms > 1 then reach * 0.52 else 0)
			local last = nil
			for j = 0, 12 do
				local u = j / 12
				local r = reach * (if arms > 1 then 0.5 else 1) * (1 - u * 0.82)
				local a = turn + math.pi + u * math.pi * 2.6
				local point = heart + Vector3.new(math.cos(a), math.sin(a), 0) * r
				if last then
					local a0, b0 = (cf * centre) * last, (cf * centre) * point
					local piece = deco(CFrame.identity, V(thick, thick, (b0 - a0).Magnitude + thick * 0.6), GLOW, NEON)
					piece.CFrame = CFrame.lookAt((a0 + b0) / 2, b0, cf.LookVector)
				end
				last = point
			end
		end
	end
	local emblem = CFrame.new(0, EAVE + 1.55, -pz - 0.55)
	local function disc(offset: number, diameter: number, color: Color3, material: Enum.Material?)
		deco(emblem * CFrame.new(0, 0, offset) * CFrame.Angles(0, math.pi / 2, 0), V(0.3, diameter, diameter), color, material, Enum.PartType.Cylinder)
	end
	disc(0.1, 3.3, TIMBER, WOOD)
	disc(-0.02, 2.7, C(46, 32, 34))
	spiral(emblem * CFrame.new(0, 0, -0.24), 1.2, 0.17, 3)

	-- Name plaque on the front beam
	local plaque = timber(V(0, EAVE - 0.05, -pz - 0.55), V(6.2, 0.95, 0.3), DARK)
	Kit.sign(plaque, "Spirit den", Enum.NormalId.Front)

	------------------------------------------------------------ lanterns
	local function lantern(top: CFrame, drop: number, range: number?)
		if drop > 0 then
			deco(top * CFrame.new(0, -drop / 2, 0), V(0.1, drop, 0.1), DARK, METAL)
		end
		local k = 0.76
		local at = top * CFrame.new(0, -drop - 0.75 * k, 0)
		local glass = deco(at, V(0.78, 0.95, 0.78) * k, FLAME, NEON)
		for _, x0 in { -0.42, 0.42 } do
			for _, z0 in { -0.42, 0.42 } do
				deco(at * CFrame.new(x0 * k, 0, z0 * k), V(0.14, 1.05, 0.14) * k, DARK, METAL)
			end
		end
		deco(at * CFrame.new(0, -0.58 * k, 0), V(1.05, 0.18, 1.05) * k, DARK, METAL)
		deco(at * CFrame.new(0, 0.58 * k, 0), V(1.2, 0.2, 1.2) * k, DARK, METAL)
		deco(at * CFrame.new(0, 0.78 * k, 0), V(0.7, 0.22, 0.7) * k, DARK, METAL)
		if range then
			Kit.light(glass, FLAME, range, 1.1)
		end
	end
	lantern(CFrame.new(-3.2, EAVE - 0.4, -pz - 0.2), 0.5, nil)
	lantern(CFrame.new(0, EAVE - 0.5, -pz - 0.1), 0.25, 20)
	lantern(CFrame.new(3.2, EAVE - 0.4, -pz - 0.2), 0.5, nil)
	lantern(CFrame.new(1, EAVE - 0.4, pz - 1), 0.9, 12)
	-- Lamp posts at the front corners
	for _, s in { -1, 1 } do
		solid(V(s * (W / 2 + 0.25), 1.6, -D / 2 - 0.45), V(0.45, 3.2, 0.45), DARK, WOOD)
		lantern(CFrame.new(s * (W / 2 + 0.25), 4.55, -D / 2 - 0.45), 0, nil)
	end

	------------------------------------------------------------ railings
	local function railing(from: Vector3, to: Vector3)
		local length = (to - from).Magnitude
		local mid = (from + to) / 2
		local alongX = math.abs(to.X - from.X) > math.abs(to.Z - from.Z)
		for _, y in { 2.85, 1.75 } do
			solid(V(mid.X, y, mid.Z), if alongX then V(length, 0.34, 0.34) else V(0.34, 0.34, length), TIMBER, WOOD)
		end
		local count = math.max(1, math.floor(length / 1.25))
		for i = 1, count - 1 do
			local at = from:Lerp(to, i / count)
			timber(V(at.X, 2.05, at.Z), V(0.24, 2.1, 0.24))
		end
		for _, at in { from, to } do
			solid(V(at.X, 2.2, at.Z), V(0.56, 2.4, 0.56), DARK, WOOD)
			timber(V(at.X, 3.5, at.Z), V(0.74, 0.22, 0.74))
		end
	end
	local rx, rz = W / 2 - 0.35, D / 2 - 0.35
	railing(V(-px + 0.8, 0, -rz), V(-1.9, 0, -rz))
	railing(V(1.9, 0, -rz), V(px - 0.8, 0, -rz))
	for _, s in { -1, 1 } do
		railing(V(s * rx, 0, -pz + 0.9), V(s * rx, 0, pz - 0.9))
	end

	------------------------------------------------------------ back wall, map and shelf
	for i = 0, 8 do
		solid(V(-px + 0.55 + i * ((px * 2 - 1.1) / 8), (FLOOR_Y + EAVE) / 2, pz + 0.15), V((px * 2 - 1.1) / 8 - 0.06, EAVE - FLOOR_Y, 0.3),
			if i % 2 == 0 then C(112, 72, 46) else C(100, 64, 42), PLANK)
	end
	timber(V(0, 4.3, pz - 0.1), V(px * 2, 0.4, 0.3), DARK)
	local parchment = CFrame.new(-2.2, 5.1, pz - 0.14)
	deco(parchment, V(3, 2.5, 0.12), C(214, 186, 134), Enum.Material.SmoothPlastic)
	for _, y in { -1.3, 1.3 } do
		deco(parchment * CFrame.new(0, y, -0.02), V(3.3, 0.2, 0.2), DARK, WOOD)
	end
	local ink = C(110, 76, 50)
	deco(parchment * CFrame.new(0, -0.15, -0.09), V(1, 0.5, 0.06), ink)
	deco(parchment * CFrame.new(0.55, 0.3, -0.09) * CFrame.Angles(0, 0, 0.6), V(0.3, 0.7, 0.06), ink)
	deco(parchment * CFrame.new(0.82, 0.55, -0.09), V(0.45, 0.3, 0.06), ink)
	for _, s in { -1, 1 } do
		deco(parchment * CFrame.new(s * 0.55, 0.35, -0.09) * CFrame.Angles(0, 0, s * 0.75), V(1.15, 0.28, 0.06), ink)
		deco(parchment * CFrame.new(s * 0.3, -0.6, -0.09), V(0.14, 0.5, 0.06), ink)
	end
	timber(V(2.7, 4.6, pz - 0.45), V(3.2, 0.24, 0.9), DARK)
	for i, x0 in { 1.7, 2.5 } do
		local tall = if i == 1 then 1.2 else 0.85
		local crystal = deco(CFrame.new(x0, 4.75 + tall / 2, pz - 0.45) * CFrame.Angles(0, 0.7, if i == 1 then 0.08 else -0.14), V(0.45, tall, 0.45), C(130, 204, 255), NEON)
		deco(CFrame.new(x0, 4.75 + tall + 0.12, pz - 0.45) * CFrame.Angles(0.78, 0.7, 0.78), V(0.28, 0.28, 0.28), C(160, 220, 255), NEON)
		if i == 1 then
			Kit.light(crystal, C(130, 200, 255), 8, 0.9)
		end
	end
	for i, color in { C(150, 70, 60), C(70, 104, 84), C(196, 150, 80) } do
		deco(CFrame.new(3.6, 4.72 + i * 0.26, pz - 0.45), V(1.1, 0.24, 0.7), color, FABRIC)
	end

	------------------------------------------------------------ crates with a lamp on top
	local function crate(at: Vector3, size: number)
		solid(at, V(size, size, size), C(140, 92, 56), PLANK)
		local face = CFrame.new(at.X, at.Y, at.Z - size / 2 - 0.05)
		for _, s in { -1, 1 } do
			deco(face * CFrame.new(s * size * 0.42, 0, 0), V(0.22, size, 0.1), DARK, WOOD)
			deco(face * CFrame.new(0, s * size * 0.42, 0), V(size, 0.22, 0.1), DARK, WOOD)
		end
		deco(face * CFrame.Angles(0, 0, math.pi / 4), V(size * 1.1, 0.2, 0.08), DARK, WOOD)
	end
	crate(V(-3.9, FLOOR_Y + 1.1, pz - 1.4), 2.2)
	crate(V(-2.3, FLOOR_Y + 0.65, pz - 1.3), 1.3)
	lantern(CFrame.new(-3.9, FLOOR_Y + 2.2 + 1.45, pz - 1.4), 0, nil)

	------------------------------------------------------------ the straw nest
	local nestAt = V(2.1, FLOOR_Y, 0.9)
	upright(nestAt + V(0, 0.2, 0), 0.4, 4.4, STRAW[2], Enum.Material.Grass)
	local bed = upright(nestAt + V(0, 0.45, 0), 0.14, 2.9, STRAW[3], Enum.Material.Grass)
	for i = 1, 66 do
		local a = i / 66 * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local r = rng:NextNumber(1.55, 2.25)
		local at = CFrame.new(nestAt + V(math.cos(a) * r, rng:NextNumber(0.3, 0.95) - (r - 1.55) * 0.3, math.sin(a) * r))
		deco(at * CFrame.Angles(0, -a, 0) * CFrame.Angles(rng:NextNumber(-0.35, 0.35), rng:NextNumber(-0.45, 0.45), 0), V(0.13, 0.11, rng:NextNumber(1.1, 1.9)), pick(STRAW))
	end

	------------------------------------------------------------ bowls and a ball
	local function bowlAt(at: Vector3, size: number, fill: Color3, material: Enum.Material): Part
		local body = upright(at + V(0, size * 0.22, 0), size * 0.44, size, C(62, 46, 44), METAL)
		upright(at + V(0, size * 0.46, 0), 0.08, size * 1.06, C(98, 74, 62), METAL)
		upright(at + V(0, size * 0.5, 0), 0.06, size * 0.78, fill, material)
		spiral(CFrame.new(at + V(0, size * 0.22, -size * 0.52)), size * 0.17, 0.07, 3)
		return body
	end
	local bowl = bowlAt(V(-2.9, FLOOR_Y, -2.7), 2, C(190, 130, 70), Enum.Material.Ground)
	bowlAt(V(-1, FLOOR_Y, -2.9), 1.25, C(130, 200, 240), Enum.Material.Glass)
	local ball = Kit.part(model, { shape = Enum.PartType.Ball, size = Vector3.one * 1.1, cf = cf * CFrame.new(4.4, FLOOR_Y + 0.55, -3.4), color = C(206, 76, 84), mat = FABRIC, collide = false })

	------------------------------------------------------------ banners and the draped cloth
	local function banner(at: CFrame, width: number, height: number, cloth: Color3)
		deco(at * CFrame.new(0, 0.1, 0.05), V(width + 0.3, height + 0.2, 0.08), GOLD, FABRIC)
		deco(at * CFrame.new(0, 0.1, 0), V(width, height, 0.12), cloth, FABRIC)
		-- The point: a diamond half hidden behind the cloth
		local tip = width / math.sqrt(2)
		deco(at * CFrame.new(0, 0.1 - height / 2, 0.06) * CFrame.Angles(0, 0, math.pi / 4), V(tip + 0.2, tip + 0.2, 0.07), GOLD, FABRIC)
		deco(at * CFrame.new(0, 0.1 - height / 2, 0.01) * CFrame.Angles(0, 0, math.pi / 4), V(tip, tip, 0.1), cloth, FABRIC)
		deco(at * CFrame.new(0, height / 2 + 0.3, 0), V(width + 0.8, 0.26, 0.26), DARK, WOOD)
		spiral(at * CFrame.new(0, 0, -0.14), width * 0.34, 0.11, 1)
		deco(at * CFrame.new(0.02, width * 0.5, -0.1) * CFrame.Angles(0, 0, math.pi / 4), V(0.24, 0.24, 0.08), GLOW, NEON)
	end
	for _, s in { -1, 1 } do
		banner(CFrame.new(s * px, 5.2, -pz - 0.62), 1.5, 2.6, NAVY)
	end
	banner(CFrame.new(3, 2.35, -rz - 0.3), 1.6, 1.5, BLUE)
	deco(CFrame.new(3, 3.06, -rz - 0.05), V(1.7, 0.14, 0.6), BLUE, FABRIC)

	------------------------------------------------------------ vines and blossom
	local function vine(from: Vector3, length: number, blossom: boolean)
		local x0, z0 = from.X, from.Z
		for i = 0, math.floor(length / 0.34) do
			local y = from.Y - i * 0.34
			x0 += rng:NextNumber(-0.12, 0.12)
			for _, side in { -1, 1 } do
				leaf(CFrame.new(x0 + side * rng:NextNumber(0.1, 0.24), y + rng:NextNumber(-0.14, 0.14), z0 - rng:NextNumber(0, 0.2)) *
					CFrame.Angles(rng:NextNumber(1, 1.5), 0, side * rng:NextNumber(0.4, 1.1)), V(0.3, 0.1, 0.56), pick(LEAF))
			end
		end
		if blossom then
			for i = 1, 18 do
				local u = i / 18
				leaf(CFrame.new(x0 + 0.45 + rng:NextNumber(-0.26, 0.26) * (1 - u), from.Y - u * length * 0.8, z0 - 0.2 + rng:NextNumber(-0.16, 0.16)) *
					CFrame.Angles(rng:NextNumber(-0.6, 0.6), 0, rng:NextNumber(-0.6, 0.6)), Vector3.new(0.24, 0.34, 0.24) * (1 - u * 0.45), pick(BLOSSOM))
			end
		end
	end
	local front = -D / 2 - 1.05
	for i, v in { { -5.9, 2.6, false }, { -4.6, 1.4, true }, { -2, 2.2, true }, { 2.3, 1.5, false }, { 4.2, 2.8, true }, { 5.9, 2, false } } do
		local x0 = v[1] :: number
		vine(V(x0, EAVE + RISE * (1 - math.abs(x0) / SPAN) - 0.15 - (i % 2) * 0.1, front), v[2] :: number, v[3] :: boolean)
	end

	------------------------------------------------------------ plants and stepping stones
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			local at = V(s * (W / 2 + 0.3 - k * 1.4), 0, -D / 2 - 0.9 - k * 0.3)
			Scenery.fern(model, (cf * CFrame.new(at)).Position, 0.6 - k * 0.1, rng)
			for _ = 1, 4 do
				leaf(CFrame.new(at + V(rng:NextNumber(-0.6, 0.6), rng:NextNumber(0.5, 1.4), rng:NextNumber(-0.6, 0.4))), Vector3.one * 0.26, pick(BLOSSOM))
			end
		end
	end
	for i = 0, 2 do
		solid(V((i % 2) * 0.6 - 0.3, 0.1, -D / 2 - 1.8 - i * 1.55), V(2.5, 0.2, 1.3), pick(STONE), Enum.Material.Slate)
	end

	return {
		nest = bed,
		bowl = bowl,
		ball = ball,
		label = (plaque:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui):FindFirstChildOfClass("TextLabel") :: TextLabel,
		cushion = (cf * CFrame.new(nestAt + V(0, 1.15, 0))).Position,
		face = cf.LookVector,
	}
end

return PetHouse
