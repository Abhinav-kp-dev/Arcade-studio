-- Draws any of the swords out of parts, from the same outlines on the server (in your hand and
-- on the training racks) and on the client (the pictures in the forge menu).
-- Local space: the middle of the grip at the origin, the blade along +Y, its flat faces ±Z.
local SwordModels = {}

local C = Color3.fromRGB
local V = Vector3.new
local CF, ANG = CFrame.new, CFrame.Angles
local WOOD, SLATE, METAL = Enum.Material.Wood, Enum.Material.Slate, Enum.Material.Metal
local FABRIC, NEON, SMOOTH = Enum.Material.Fabric, Enum.Material.Neon, Enum.Material.SmoothPlastic

type Point = { number }

local function cross(a: Point, b: Point, c: Point): number
	return (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1])
end

-- Ear clipping, so an outline may be any simple shape, curled or jagged.
local function triangles(points: { Point }): { { Point } }
	local area = 0
	for i, p in points do
		local q = points[i % #points + 1]
		area += p[1] * q[2] - q[1] * p[2]
	end
	local left = {}
	if area >= 0 then
		for _, p in points do
			table.insert(left, p)
		end
	else
		for i = #points, 1, -1 do
			table.insert(left, points[i])
		end
	end
	local out = {}
	local guard = 0
	while #left > 3 and guard < 400 do
		guard += 1
		local clipped = false
		for i = 1, #left do
			local a, b, c = left[(i - 2) % #left + 1], left[i], left[i % #left + 1]
			if cross(a, b, c) > 1e-6 then
				local inside = false
				for _, p in left do
					if p ~= a and p ~= b and p ~= c and cross(a, b, p) >= 0 and cross(b, c, p) >= 0 and cross(c, a, p) >= 0 then
						inside = true
						break
					end
				end
				if not inside then
					table.insert(out, { a, b, c })
					table.remove(left, i)
					clipped = true
					break
				end
			end
		end
		if not clipped then
			table.remove(left, 1) -- a sliver with no area
		end
	end
	if #left == 3 then
		table.insert(out, left)
	end
	return out
end

local function mirrored(points: { Point }): { Point }
	local out = {}
	for i = #points, 1, -1 do
		table.insert(out, { -points[i][1], points[i][2] })
	end
	return out
end

-- A blade that is the same both sides, from its right-hand edge (bottom to tip).
local function symmetric(edge: { Point }): { Point }
	local out = {}
	for _, p in edge do
		table.insert(out, p)
	end
	for i = #edge, 1, -1 do
		if edge[i][1] > 0.001 then
			table.insert(out, { -edge[i][1], edge[i][2] })
		end
	end
	return out
end

local function toolkit(model: Model, origin: CFrame, scale: number)
	local kit = {}

	local function add(part: BasePart, cf: CFrame, size: Vector3, color: Color3, material: Enum.Material)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CastShadow = false
		part.Material = material
		part.Color = color
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Size = size * scale
		part.CFrame = origin * (cf.Rotation + cf.Position * scale)
		part.Parent = model
		return part
	end

	local function triangle(p: Point, q: Point, r: Point, thickness: number, color: Color3, material: Enum.Material, z: number)
		local a, b, c = V(p[1], p[2], z), V(q[1], q[2], z), V(r[1], r[2], z)
		local ab, ac, bc = b - a, c - a, c - b
		local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
		if abd > acd and abd > bcd then
			c, a = a, c
		elseif acd > bcd and acd > abd then
			a, b = b, a
		end
		ab, ac, bc = b - a, c - a, c - b
		local normal = ac:Cross(ab)
		if normal.Magnitude < 1e-5 then
			return
		end
		local right = normal.Unit
		local up = bc:Cross(right).Unit
		local back = bc.Unit
		local height = math.abs(ab:Dot(up))
		add(Instance.new("WedgePart"), CFrame.fromMatrix((a + b) / 2, right, up, back), V(thickness, height, math.abs(ab:Dot(back))), color, material)
		add(Instance.new("WedgePart"), CFrame.fromMatrix((a + c) / 2, -right, up, -back), V(thickness, height, math.abs(ac:Dot(back))), color, material)
	end

	-- A flat shape cut from an outline in the XY plane.
	function kit.poly(points: { Point }, thickness: number, color: Color3, material: Enum.Material?, z: number?)
		for _, t in triangles(points) do
			triangle(t[1], t[2], t[3], thickness, color, material or METAL, z or 0)
		end
	end
	function kit.pair(points: { Point }, thickness: number, color: Color3, material: Enum.Material?)
		kit.poly(points, thickness, color, material)
		kit.poly(mirrored(points), thickness, color, material)
	end
	function kit.box(x: number, y: number, w: number, h: number, thickness: number, color: Color3, material: Enum.Material?, turn: number?): Part
		return add(Instance.new("Part"), CF(x, y, 0) * ANG(0, 0, turn or 0), V(w, h, thickness), color, material or METAL) :: Part
	end
	-- A line of metal, a vein or a crack, through a run of points.
	function kit.line(points: { Point }, width: number, thickness: number, color: Color3, material: Enum.Material?)
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local dx, dy = b[1] - a[1], b[2] - a[2]
			local length = math.sqrt(dx * dx + dy * dy)
			kit.box((a[1] + b[1]) / 2, (a[2] + b[2]) / 2, width, length + width * 0.4, thickness, color, material, math.atan2(-dx, dy))
		end
	end
	function kit.gem(x: number, y: number, size: number, thickness: number, color: Color3, material: Enum.Material?): Part
		return kit.box(x, y, size, size, thickness, color, material or NEON, math.pi / 4)
	end
	function kit.ball(x: number, y: number, size: number, color: Color3, material: Enum.Material?): Part
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Ball
		return add(part, CF(x, y, 0), V(size, size, size), color, material or METAL) :: Part
	end
	-- A round piece standing along the grip.
	function kit.round(y: number, height: number, width: number, color: Color3, material: Enum.Material?)
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Cylinder
		add(part, CF(0, y, 0) * ANG(0, 0, math.pi / 2), V(height, width, width), color, material or METAL)
	end
	function kit.grip(color: Color3, wrap: Color3?, material: Enum.Material?)
		kit.round(-0.02, 1.22, 0.27, color, material or FABRIC)
		if wrap then
			for i = 0, 4 do
				local part = Instance.new("Part")
				part.Shape = Enum.PartType.Cylinder
				add(part, CF(0, -0.48 + i * 0.23, 0) * ANG(0, 0, math.pi / 2 + 0.3), V(0.06, 0.31, 0.31), wrap, FABRIC)
			end
		end
	end
	function kit.light(part: BasePart, color: Color3, range: number)
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = range
		light.Brightness = 0.9
		light.Parent = part
	end

	return kit
end

local designs: { [string]: (any) -> () } = {}

function designs.oath(k)
	local wood, dark = C(172, 120, 72), C(128, 86, 50)
	k.poly(symmetric({ { 0.24, 0.8 }, { 0.23, 3.9 }, { 0.16, 4.12 }, { 0, 4.22 } }), 0.15, wood, WOOD)
	k.line({ { 0, 0.9 }, { 0, 3.9 } }, 0.04, 0.165, dark, WOOD)
	k.line({ { -0.2, 2.5 }, { -0.06, 2.7 } }, 0.025, 0.17, dark, WOOD)
	k.box(0, 0.74, 1.35, 0.22, 0.34, C(158, 108, 62), WOOD)
	k.grip(C(152, 104, 62), nil, WOOD)
	k.round(-0.68, 0.12, 0.42, dark, WOOD)
	k.round(-0.86, 0.26, 0.5, C(160, 110, 66), WOOD)
end

function designs.notched(k)
	local iron, dark = C(124, 122, 122), C(76, 72, 74)
	k.poly(symmetric({ { 0.21, 0.8 }, { 0.19, 3.75 }, { 0, 4.4 } }), 0.14, iron)
	k.line({ { 0, 0.9 }, { 0, 4.1 } }, 0.035, 0.155, C(150, 148, 148))
	k.line({ { -0.19, 3.1 }, { 0, 3.35 } }, 0.04, 0.17, dark)
	k.line({ { -0.02, 1.8 }, { 0.2, 2.05 } }, 0.04, 0.17, dark)
	k.box(0, 0.72, 1.45, 0.22, 0.34, C(108, 104, 104))
	k.grip(C(140, 92, 58), C(110, 68, 40))
	k.round(-0.66, 0.1, 0.36, dark)
	k.box(0, -0.86, 0.44, 0.32, 0.36, C(108, 104, 104))
end

function designs.forged(k)
	local iron, dark = C(132, 130, 130), C(82, 78, 80)
	k.poly(symmetric({ { 0.31, 0.8 }, { 0.29, 4.05 }, { 0, 4.72 } }), 0.15, iron)
	k.poly(symmetric({ { 0.07, 1.0 }, { 0.07, 3.6 }, { 0, 3.85 } }), 0.17, dark)
	k.box(0, 0.72, 1.7, 0.3, 0.38, C(104, 100, 102))
	for _, s in { -1, 1 } do
		k.box(s * 0.85, 0.72, 0.14, 0.38, 0.42, dark)
	end
	k.grip(C(118, 68, 48), C(86, 46, 34))
	k.round(-0.68, 0.14, 0.42, C(120, 116, 118))
	k.box(0, -0.9, 0.52, 0.34, 0.42, C(108, 104, 106))
end

function designs.steel(k)
	local silver, light, iron = C(196, 200, 208), C(232, 236, 244), C(166, 168, 178)
	k.poly(symmetric({ { 0.23, 0.85 }, { 0.18, 3.9 }, { 0, 4.95 } }), 0.13, silver)
	k.line({ { 0, 0.95 }, { 0, 4.5 } }, 0.05, 0.145, light)
	k.poly({ { -0.98, 1.08 }, { -0.66, 0.9 }, { -0.28, 0.84 }, { 0, 0.95 }, { 0.28, 0.84 }, { 0.66, 0.9 }, { 0.98, 1.08 }, { 0.74, 0.7 }, { 0.34, 0.56 }, { -0.34, 0.56 }, { -0.74, 0.7 } }, 0.34, iron)
	k.grip(C(44, 50, 82), C(28, 32, 56))
	k.round(-0.66, 0.1, 0.34, iron)
	k.ball(0, -0.9, 0.48, C(188, 190, 200))
end

function designs.guild(k)
	local silver, brass, amber = C(200, 202, 208), C(188, 148, 74), C(255, 182, 70)
	k.poly(symmetric({ { 0.27, 0.9 }, { 0.21, 4.1 }, { 0, 5.0 } }), 0.13, silver)
	k.line({ { 0, 2.1 }, { 0, 4.5 } }, 0.06, 0.145, C(134, 136, 146))
	k.light(k.box(0, 1.55, 0.06, 1.15, 0.155, amber, NEON), amber, 8)
	k.poly({ { -1.08, 0.6 }, { -0.82, 0.92 }, { -0.32, 0.92 }, { 0, 1.22 }, { 0.32, 0.92 }, { 0.82, 0.92 }, { 1.08, 0.6 }, { 0.6, 0.68 }, { 0.2, 0.52 }, { -0.2, 0.52 }, { -0.6, 0.68 } }, 0.36, brass)
	k.grip(C(108, 70, 46), C(84, 54, 36), WOOD)
	k.round(0.55, 0.12, 0.4, brass)
	k.round(-0.66, 0.14, 0.42, brass)
	k.box(0, -0.9, 0.5, 0.34, 0.4, brass)
end

function designs.thorn(k)
	local leaf, green, vine = C(72, 102, 42), C(142, 232, 72), C(112, 86, 42)
	k.poly(symmetric({ { 0.18, 1.0 }, { 0.4, 1.55 }, { 0.27, 1.85 }, { 0.47, 2.55 }, { 0.32, 2.85 }, { 0.5, 3.6 }, { 0.3, 3.95 }, { 0, 5.05 } }), 0.14, leaf, SMOOTH)
	k.light(k.box(0, 2.85, 0.07, 3.5, 0.165, green, NEON), green, 9)
	for i, y in { 1.7, 2.6, 3.5 } do
		local reach = 0.24 + i * 0.02
		for _, s in { -1, 1 } do
			k.line({ { 0, y }, { s * reach, y + 0.34 } }, 0.035, 0.155, green, NEON)
		end
	end
	k.pair({ { 0.14, 0.58 }, { 0.68, 0.6 }, { 0.98, 0.76 }, { 1.1, 1.06 }, { 0.86, 1.24 }, { 0.92, 1.0 }, { 0.72, 0.86 }, { 0.14, 0.92 } }, 0.3, vine, WOOD)
	k.pair({ { 0.5, 0.62 }, { 0.66, 0.34 }, { 0.74, 0.66 } }, 0.2, vine, WOOD)
	k.pair({ { 0.98, 0.76 }, { 1.3, 0.7 }, { 1.06, 0.96 } }, 0.2, vine, WOOD)
	k.pair({ { 0.62, 1.02 }, { 0.5, 1.4 }, { 0.82, 1.24 } }, 0.1, C(104, 138, 52), SMOOTH)
	k.gem(0, 0.82, 0.3, 0.44, green)
	k.grip(C(104, 70, 40), C(104, 118, 46), WOOD)
	k.round(-0.68, 0.16, 0.4, vine, WOOD)
	k.poly({ { -0.3, -0.8 }, { 0, -1.3 }, { 0.3, -0.8 }, { 0, -0.66 } }, 0.3, vine, WOOD)
	k.gem(0, -0.9, 0.18, 0.34, green)
end

function designs.tide(k)
	local teal, pale, bronze = C(86, 150, 140), C(176, 214, 200), C(158, 122, 70)
	k.poly({ { -0.14, 1.12 }, { -0.52, 1.42 }, { -0.62, 1.68 }, { -0.24, 1.56 }, { -0.22, 2.05 }, { -0.55, 2.34 }, { -0.62, 2.62 }, { -0.2, 2.48 }, { -0.06, 3.0 }, { 0.1, 3.6 }, { 0.04, 4.25 }, { -0.42, 5.05 }, { 0.26, 4.6 }, { 0.58, 3.95 }, { 0.56, 3.45 }, { 0.86, 3.28 }, { 0.46, 2.86 }, { 0.42, 2.2 }, { 0.22, 1.12 } }, 0.13, teal, SMOOTH)
	k.line({ { 0.02, 1.3 }, { 0.14, 2.2 }, { 0.2, 3.0 }, { 0.32, 3.7 }, { 0.16, 4.4 }, { -0.14, 4.8 } }, 0.08, 0.145, pale, SMOOTH)
	for _, crest in { { -0.56, 1.6 }, { -0.56, 2.54 }, { 0.74, 3.28 } } do
		k.gem(crest[1], crest[2], 0.14, 0.17, C(232, 244, 236), SMOOTH)
	end
	k.poly({ { -0.2, 0.58 }, { -0.6, 0.9 }, { -0.5, 1.1 }, { -0.28, 1.2 }, { 0, 1.26 }, { 0.28, 1.2 }, { 0.5, 1.1 }, { 0.6, 0.9 }, { 0.2, 0.58 } }, 0.36, bronze)
	for _, x in { -0.34, 0, 0.34 } do
		k.line({ { x * 0.3, 0.64 }, { x, 1.12 } }, 0.04, 0.4, C(112, 84, 48))
	end
	k.line({ { -0.2, 0.64 }, { -0.72, 0.66 }, { -0.82, 0.3 }, { -0.66, -0.22 }, { -0.4, -0.56 }, { -0.12, -0.72 } }, 0.09, 0.12, bronze)
	k.line({ { 0.2, 0.68 }, { 0.68, 0.84 }, { 0.82, 1.12 }, { 0.66, 1.3 }, { 0.56, 1.14 } }, 0.09, 0.14, bronze)
	k.grip(C(62, 112, 102), C(44, 84, 78))
	k.round(-0.68, 0.14, 0.4, bronze)
	k.ball(0, -0.92, 0.46, bronze)
	k.gem(0, -0.92, 0.22, 0.5, C(120, 226, 204))
end

function designs.frost(k)
	local ice, pale, silver, gold = C(154, 204, 238), C(212, 238, 255), C(180, 174, 166), C(214, 172, 96)
	local blade = k.box(0, 2.6, 0.05, 0.05, 0.05, ice, NEON)
	k.light(blade, C(150, 214, 255), 9)
	k.poly(symmetric({ { 0.28, 1.15 }, { 0.35, 1.65 }, { 0.3, 3.95 }, { 0, 4.75 } }), 0.17, ice, SMOOTH)
	k.poly({ { -0.02, 1.3 }, { 0.3, 2.0 }, { 0.02, 2.9 } }, 0.19, pale, SMOOTH)
	k.poly({ { 0.02, 2.7 }, { -0.28, 3.5 }, { 0.02, 4.45 } }, 0.19, pale, SMOOTH)
	k.line({ { 0, 1.2 }, { -0.14, 2.1 }, { 0.02, 2.8 }, { 0.16, 3.7 }, { 0, 4.6 } }, 0.04, 0.2, pale, SMOOTH)
	k.poly({ { -1.1, 0.42 }, { -0.82, 0.98 }, { -0.36, 1.14 }, { 0, 1.34 }, { 0.36, 1.14 }, { 0.82, 0.98 }, { 1.1, 0.42 }, { 0.56, 0.62 }, { 0.26, 0.46 }, { -0.26, 0.46 }, { -0.56, 0.62 } }, 0.3, silver)
	k.poly({ { -0.32, 0.52 }, { -0.22, 0.64 }, { -0.17, 0.98 }, { 0, 1.08 }, { 0.17, 0.98 }, { 0.22, 0.64 }, { 0.32, 0.52 } }, 0.46, C(190, 178, 152))
	k.ball(0, 0.46, 0.22, gold)
	k.grip(C(212, 196, 170), C(170, 154, 130))
	k.round(-0.68, 0.14, 0.4, silver)
	k.poly({ { -0.16, -0.74 }, { -0.36, -1.14 }, { -0.1, -1.04 }, { 0, -1.32 }, { 0.1, -1.04 }, { 0.36, -1.14 }, { 0.16, -0.74 } }, 0.26, silver)
end

function designs.ember(k)
	local rock, magma, copper = C(70, 52, 46), C(255, 122, 36), C(164, 92, 58)
	k.poly({ { -0.4, 0.95 }, { 0.4, 0.95 }, { 0.42, 4.25 }, { 0.6, 5.1 }, { -0.54, 4.5 }, { -0.54, 3.55 }, { -0.28, 3.4 }, { -0.28, 3.08 }, { -0.54, 2.9 }, { -0.54, 2.05 }, { -0.28, 1.9 }, { -0.28, 1.58 }, { -0.5, 1.42 } }, 0.2, rock, SLATE)
	k.line({ { 0.1, 1.2 }, { -0.14, 1.75 }, { 0.06, 2.35 }, { -0.2, 2.75 }, { 0.14, 3.4 }, { -0.04, 3.9 }, { 0.24, 4.5 } }, 0.055, 0.22, magma, NEON)
	k.line({ { 0.06, 2.35 }, { 0.34, 2.6 } }, 0.04, 0.22, magma, NEON)
	k.line({ { -0.14, 1.75 }, { -0.34, 2.2 } }, 0.04, 0.22, magma, NEON)
	k.light(k.box(0, 2.6, 0.05, 0.05, 0.05, magma, NEON), magma, 9)
	k.poly({ { -1.02, 0.52 }, { -0.92, 0.98 }, { -0.44, 0.9 }, { 0, 1.34 }, { 0.44, 0.9 }, { 0.92, 0.98 }, { 1.02, 0.52 }, { 0.7, 0.26 }, { 0.54, 0.6 }, { -0.54, 0.6 }, { -0.7, 0.26 } }, 0.42, copper)
	k.gem(0, 0.9, 0.32, 0.46, C(120, 62, 40), METAL)
	k.grip(C(116, 56, 40), C(82, 38, 30))
	k.round(-0.68, 0.16, 0.44, copper)
	k.gem(0, -0.98, 0.42, 0.4, copper, METAL)
	k.gem(0, -0.98, 0.18, 0.46, magma)
end

function designs.storm(k)
	local steel, blue, dark = C(170, 168, 168), C(66, 124, 232), C(108, 104, 108)
	local middle = { { 0, 0.95 }, { -0.24, 1.65 }, { 0.2, 2.35 }, { -0.24, 3.05 }, { 0.18, 3.75 }, { -0.14, 4.4 }, { 0.02, 5.2 } }
	local outline = {}
	for i = 1, #middle - 1 do
		table.insert(outline, { middle[i][1] + 0.25, middle[i][2] })
	end
	table.insert(outline, middle[#middle])
	for i = #middle - 1, 1, -1 do
		table.insert(outline, { middle[i][1] - 0.25, middle[i][2] })
	end
	k.poly(outline, 0.14, steel)
	k.line(middle, 0.085, 0.165, blue, NEON)
	k.light(k.box(0, 2.6, 0.05, 0.05, 0.05, blue, NEON), C(110, 170, 255), 9)
	k.pair({ { 0, 0.54 }, { 0.62, 0.6 }, { 0.84, 0.26 }, { 0.8, 0.66 }, { 1.2, 0.6 }, { 0.84, 0.86 }, { 1.08, 1.1 }, { 0.56, 0.92 }, { 0, 0.96 } }, 0.32, dark)
	k.gem(0, 0.76, 0.38, 0.38, dark, METAL)
	k.gem(0, 0.76, 0.2, 0.42, blue)
	k.grip(C(50, 62, 108), C(34, 42, 76))
	k.round(-0.68, 0.16, 0.42, dark)
	k.box(0, -0.98, 0.52, 0.5, 0.36, dark)
	k.poly({ { 0.08, -0.78 }, { -0.14, -1.0 }, { 0, -1.0 }, { -0.08, -1.2 }, { 0.14, -0.94 }, { 0.0, -0.94 } }, 0.4, blue, NEON)
end

function designs.moon(k)
	local opal, sheen, rose, navy = C(216, 214, 236), C(174, 206, 255), C(236, 196, 232), C(74, 80, 144)
	k.poly({ { -0.12, 1.22 }, { 0.14, 1.22 }, { 0.36, 1.9 }, { 0.54, 2.6 }, { 0.46, 3.4 }, { 0.18, 4.2 }, { -0.42, 5.15 }, { -0.02, 4.25 }, { 0.12, 3.5 }, { 0.15, 2.8 }, { -0.02, 2.2 }, { -0.2, 1.7 } }, 0.12, opal, SMOOTH)
	k.line({ { 0.04, 1.5 }, { 0.24, 2.2 }, { 0.34, 2.9 }, { 0.26, 3.6 }, { 0.04, 4.3 } }, 0.07, 0.135, sheen, SMOOTH)
	k.line({ { 0.2, 1.7 }, { 0.42, 2.6 }, { 0.36, 3.3 } }, 0.045, 0.14, rose, SMOOTH)
	k.light(k.box(0, 2.9, 0.05, 0.05, 0.05, opal, NEON), C(206, 196, 255), 9)
	k.pair({ { 0.1, 0.5 }, { 0.54, 0.66 }, { 0.8, 1.04 }, { 0.72, 1.6 }, { 1.04, 1.16 }, { 1.0, 0.68 }, { 0.62, 0.36 }, { 0.1, 0.34 } }, 0.26, navy)
	k.pair({ { 0.2, 0.62 }, { 0.6, 0.86 }, { 0.5, 1.14 }, { 0.44, 0.88 } }, 0.2, C(196, 196, 212))
	k.ball(0, 0.9, 0.5, C(232, 236, 255), SMOOTH)
	k.poly({ { -0.2, 0.34 }, { 0, 0.14 }, { 0.2, 0.34 }, { 0, 0.54 } }, 0.3, C(196, 196, 212))
	k.grip(C(56, 58, 100), C(188, 188, 206))
	k.round(-0.68, 0.14, 0.38, C(196, 196, 212))
	k.pair({ { 0, -0.8 }, { 0.3, -0.88 }, { 0.38, -0.7 }, { 0.42, -1.02 }, { 0, -1.06 } }, 0.22, navy)
	k.gem(0, -1.18, 0.18, 0.24, C(220, 230, 255))
end

function designs.dusk(k)
	local plum, deep, iron, violet = C(82, 58, 90), C(56, 40, 66), C(62, 52, 62), C(178, 108, 236)
	k.poly(symmetric({ { 0.3, 1.3 }, { 0.62, 1.55 }, { 0.58, 1.95 }, { 0.34, 2.18 }, { 0.36, 4.0 }, { 0.54, 4.32 }, { 0.42, 4.78 }, { 0, 5.22 } }), 0.16, plum)
	k.poly(symmetric({ { 0.1, 1.3 }, { 0.14, 3.9 }, { 0, 4.35 } }), 0.18, deep)
	k.line({ { 0, 1.5 }, { 0, 4.2 } }, 0.035, 0.195, C(120, 92, 136))
	k.pair({ { 0, 0.54 }, { 0.56, 0.6 }, { 0.98, 0.24 }, { 0.92, 0.74 }, { 1.2, 1.34 }, { 0.78, 1.02 }, { 0.52, 1.28 }, { 0, 1.56 } }, 0.36, iron)
	k.gem(0, 1.0, 0.48, 0.42, iron, METAL)
	local gem = k.gem(0, 1.0, 0.3, 0.46, violet)
	k.light(gem, violet, 9)
	k.grip(C(92, 56, 104), C(62, 36, 74))
	k.round(-0.68, 0.16, 0.42, iron)
	k.poly({ { -0.32, -0.9 }, { 0, -1.42 }, { 0.32, -0.9 }, { 0, -0.66 } }, 0.32, iron)
end

function designs.sun(k)
	local ivory, gold, glow, red = C(230, 216, 180), C(214, 172, 82), C(255, 232, 170), C(168, 62, 42)
	k.poly(symmetric({ { 0.2, 1.3 }, { 0.5, 1.75 }, { 0.3, 2.05 }, { 0.42, 2.4 }, { 0.22, 2.72 }, { 0.25, 4.1 }, { 0.34, 4.38 }, { 0, 5.25 } }), 0.13, ivory, SMOOTH)
	k.light(k.box(0, 3.0, 0.075, 3.4, 0.155, glow, NEON), glow, 10)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local long = if i % 4 == 0 then 1.3 elseif i % 2 == 0 then 0.82 else 0.74
		local function at(r: number, turn: number): { number }
			return { math.cos(a + turn) * r, 0.98 + math.sin(a + turn) * r }
		end
		k.poly({ at(long, 0), at(0.3, 0.55), at(0.12, 0), at(0.3, -0.55) }, 0.24 + (i % 2) * 0.04, gold)
	end
	k.round(0.98, 0.1, 0.2, gold)
	k.ball(0, 0.98, 0.52, glow, NEON)
	k.grip(red, C(128, 42, 32))
	k.round(-0.68, 0.16, 0.42, gold)
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2
		k.poly({ { math.cos(a) * 0.42, -1.02 + math.sin(a) * 0.42 }, { math.cos(a + 1) * 0.16, -1.02 + math.sin(a + 1) * 0.16 }, { math.cos(a - 1) * 0.16, -1.02 + math.sin(a - 1) * 0.16 } }, 0.22, gold)
	end
	k.ball(0, -1.02, 0.34, glow, NEON)
end

function designs.wing(k)
	local silver, gold, amber = C(202, 196, 182), C(196, 154, 76), C(255, 172, 52)
	k.poly(symmetric({ { 0.26, 1.35 }, { 0.5, 1.72 }, { 0.3, 2.02 }, { 0.29, 3.95 }, { 0.46, 4.25 }, { 0, 5.2 } }), 0.13, silver)
	k.light(k.box(0, 2.95, 0.085, 3.2, 0.155, amber, NEON), amber, 10)
	k.pair({ { 0.16, 0.66 }, { 0.6, 0.9 }, { 1.28, 1.24 }, { 1.06, 0.98 }, { 1.2, 0.94 }, { 0.9, 0.74 }, { 1.0, 0.64 }, { 0.62, 0.52 }, { 0.16, 0.42 } }, 0.24, gold)
	k.box(0, 0.86, 0.4, 0.46, 0.44, amber, NEON)
	for _, x in { -0.22, 0, 0.22 } do
		k.box(x, 0.86, 0.055, 0.52, 0.47, gold)
	end
	k.box(0, 0.6, 0.54, 0.09, 0.5, gold)
	k.poly({ { -0.32, 1.1 }, { 0.32, 1.1 }, { 0, 1.42 } }, 0.48, gold)
	k.grip(C(112, 70, 44), C(84, 52, 34))
	k.round(-0.66, 0.12, 0.42, gold)
	k.box(0, -0.96, 0.34, 0.38, 0.38, amber, NEON)
	for _, x in { -0.19, 0.19 } do
		k.box(x, -0.96, 0.05, 0.42, 0.42, gold)
	end
	k.box(0, -0.74, 0.48, 0.09, 0.44, gold)
	k.box(0, -1.18, 0.44, 0.09, 0.42, gold)
	k.gem(0, -1.3, 0.16, 0.26, gold, METAL)
end

function designs.monolith(k)
	local stone, dark, gold, violet = C(66, 56, 54), C(46, 38, 40), C(186, 142, 62), C(186, 110, 255)
	k.poly(symmetric({ { 0.62, 1.6 }, { 0.5, 2.3 }, { 0.4, 3.2 }, { 0.54, 4.45 }, { 0, 5.35 } }), 0.2, stone, SLATE)
	k.line({ { 0, 2.3 }, { 0, 5.0 } }, 0.12, 0.215, dark, SLATE)
	k.line({ { -0.4, 2.5 }, { -0.12, 2.9 }, { -0.36, 3.5 }, { -0.14, 3.9 }, { -0.46, 4.4 } }, 0.05, 0.225, gold)
	k.line({ { 0.46, 2.3 }, { 0.2, 2.6 }, { 0.36, 3.3 }, { 0.14, 4.4 }, { 0.3, 4.8 } }, 0.05, 0.225, gold)
	k.pair({ { 0, 0.54 }, { 0.62, 0.6 }, { 1.08, 0.3 }, { 0.98, 0.98 }, { 0.6, 1.12 }, { 0.66, 1.8 }, { 0, 2.3 } }, 0.38, dark, SLATE)
	k.line({ { -1.04, 0.34 }, { -0.62, 0.62 }, { 0, 0.58 }, { 0.62, 0.62 }, { 1.04, 0.34 } }, 0.09, 0.42, gold)
	k.gem(0, 1.55, 0.72, 0.42, gold, METAL)
	k.gem(0, 1.55, 0.54, 0.44, C(60, 36, 74), SMOOTH)
	local flame = k.ball(0, 1.48, 0.3, violet, NEON)
	k.poly({ { -0.13, 1.54 }, { 0.02, 1.9 }, { 0.14, 1.54 } }, 0.46, violet, NEON)
	k.light(flame, violet, 11)
	k.grip(C(100, 66, 44), C(72, 46, 32))
	k.round(-0.68, 0.16, 0.44, gold)
	k.box(0, -1.0, 0.54, 0.52, 0.4, gold)
	k.box(0, -1.0, 0.36, 0.34, 0.44, dark, SLATE)
end

-- Builds a sword at `origin`. Parts come back anchored, so weld them before letting go.
function SwordModels.build(id: string, origin: CFrame, parent: Instance, scale: number?): Model
	local model = Instance.new("Model")
	model.Name = "Sword_" .. id
	local design = designs[id] or designs.oath
	design(toolkit(model, origin, scale or 1))
	model.Parent = parent
	return model
end

return SwordModels
