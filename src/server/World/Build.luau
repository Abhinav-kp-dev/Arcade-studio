-- Shared building pieces, so cottages, shops and the guild look like one village: timber
-- framing, pitched roofs with gables and eaves, shuttered windows, chimneys and lanterns.
-- Every offset is in the building's local space, with the floor at y = 0 and the front on -Z.
local Kit = require(script.Parent.Kit)

local Build = {}

local C = Color3.fromRGB
local V = Vector3.new
local TIMBER, STONE, WARM = C(74, 50, 36), C(128, 124, 128), C(255, 206, 130)
local WOOD, NEON = Enum.Material.Wood, Enum.Material.Neon

Build.TIMBER, Build.STONE = TIMBER, STONE

-- A plain block. Trim passes collide = false.
function Build.block(model: Instance, cf: CFrame, offset: Vector3, size: Vector3, color: Color3, material: Enum.Material?, collide: boolean?): Part
	return Kit.part(model, { size = size, cf = cf * CFrame.new(offset), color = color, mat = material, collide = collide })
end

local function trim(model: Instance, cf: CFrame, size: Vector3, color: Color3?, material: Enum.Material?): Part
	local part = Kit.part(model, { size = size, cf = cf, color = color or TIMBER, mat = material or WOOD, collide = false })
	part.CanQuery = false
	return part
end
Build.trim = trim

-- A beam between two local points, for braces and rafters.
function Build.beam(model: Instance, cf: CFrame, from: Vector3, to: Vector3, thick: number, color: Color3?): Part
	local a, b = cf * from, cf * to
	local up = cf.UpVector
	if math.abs((b - a).Unit:Dot(up)) > 0.98 then
		up = cf.RightVector
	end
	return trim(model, CFrame.lookAt((a + b) / 2, b, up), V(thick, thick, (b - a).Magnitude), color)
end

-- Half-timbering on one wall: posts, a sill and a head beam, and crossed braces in the outer bays.
-- `face` is the wall's outer surface, its -Z pointing out of the building.
function Build.frame(model: Instance, face: CFrame, width: number, height: number, bays: number, braced: boolean?)
	local half = width / 2
	for i = 0, bays do
		local x = -half + width * i / bays
		trim(model, face * CFrame.new(x, height / 2, -0.12), V(0.55, height, 0.3))
	end
	for _, y in { 2.6, height * 0.66, height - 0.3 } do
		trim(model, face * CFrame.new(0, y, -0.14), V(width + 0.4, 0.5, 0.3))
	end
	if braced ~= false and bays >= 2 then
		for _, side in { -1, 1 } do
			local x0, x1 = side * half, side * (half - width / bays)
			Build.beam(model, face, V(x0, 2.8, -0.18), V(x1, height * 0.64, -0.18), 0.4)
		end
	end
end

-- A lit window with frame, mullions, sill and shutters. `face` as for Build.frame, but placed
-- at the window's centre. Returns the glass, so lamps can be switched off.
function Build.window(model: Instance, face: CFrame, w: number, h: number, shutter: Color3?, flowers: number?): Part
	local glass = trim(model, face * CFrame.new(0, 0, -0.05), V(w, h, 0.12), WARM, NEON)
	glass.CastShadow = false
	for _, x in { -w / 2 - 0.15, 0, w / 2 + 0.15 } do
		trim(model, face * CFrame.new(x, 0, -0.16), V(if x == 0 then 0.14 else 0.3, h + 0.3, 0.14))
	end
	for _, y in { -h / 2, 0, h / 2 + 0.15 } do
		trim(model, face * CFrame.new(0, y, -0.16), V(w + 0.6, 0.16, 0.14))
	end
	trim(model, face * CFrame.new(0, -h / 2 - 0.25, -0.4), V(w + 1, 0.35, 0.75), STONE, Enum.Material.Limestone)
	trim(model, face * CFrame.new(0, h / 2 + 0.55, -0.3), V(w + 1.2, 0.4, 0.55))
	if shutter then
		for _, side in { -1, 1 } do
			local x = side * (w / 2 + 0.85)
			trim(model, face * CFrame.new(x, 0, -0.22), V(1.1, h + 0.2, 0.2), shutter, Enum.Material.WoodPlanks)
			for _, y in { -h / 3, h / 3 } do
				trim(model, face * CFrame.new(x, y, -0.34), V(1.2, 0.18, 0.08))
			end
		end
	end
	if flowers then
		trim(model, face * CFrame.new(0, -h / 2 - 0.7, -0.55), V(w + 0.4, 0.6, 0.7))
		local rng = Random.new(flowers)
		for i = 0, 5 do
			local petal = Kit.part(model, {
				shape = Enum.PartType.Ball, size = Vector3.one * rng:NextNumber(0.35, 0.6), cf = face * CFrame.new(-w / 2 + 0.2 + i * w / 5.2, -h / 2 - 0.3, -0.65),
				color = if i % 2 == 0 then Color3.fromHSV((flowers % 10) / 10, 0.55, 0.95) else C(92, 140, 70),
				mat = Enum.Material.Grass, collide = false, shadow = false,
			})
			petal.CanQuery = false
		end
	end
	return glass
end

-- A pitched roof whose ridge runs along X, sitting on walls of the given width and depth, with
-- eaves, barge boards and plastered gable ends. `mark` receives every part, so it can be faded.
function Build.roof(model: Instance, cf: CFrame, width: number, depth: number, base: number, rise: number, color: Color3, material: Enum.Material, wall: Color3, mark: ((BasePart) -> ())?)
	local overhang = 1.6
	local run = depth / 2 + overhang
	local angle = math.atan2(rise, depth / 2)
	local length = run / math.cos(angle)
	local eaveDrop = overhang * math.tan(angle)
	local function add(part: BasePart)
		part.CanQuery = false
		if mark then
			mark(part)
		end
	end
	for _, s in { -1, 1 } do
		-- s = -1 is the front slope, +1 the back one
		local middle = base + rise - (rise + eaveDrop) / 2
		local slope = cf * CFrame.new(0, middle, s * run / 2) * CFrame.Angles(s * angle, 0, 0)
		add(Kit.part(model, { size = V(width + 3, 0.6, length), cf = slope * CFrame.new(0, 0.3, 0), color = color, mat = material, collide = false }))
		-- Stepped courses give the slope some depth.
		for row = 1, 3 do
			add(trim(model, slope * CFrame.new(0, 0.68, -s * 0 + (row - 2) * length * 0.27), V(width + 3.1, 0.18, 0.5), color:Lerp(Color3.new(0, 0, 0), 0.22), material))
		end
		-- Eave board and barge boards
		add(trim(model, slope * CFrame.new(0, 0.2, s * length / 2), V(width + 3.2, 0.7, 0.35)))
		for _, x in { -width / 2 - 1.6, width / 2 + 1.6 } do
			add(trim(model, slope * CFrame.new(x, 0.3, 0), V(0.35, 0.95, length + 0.1)))
		end
		-- Gable ends: a plaster triangle under each half
		for _, x in { -width / 2, width / 2 } do
			local gable = Kit.wedge(model, { size = V(0.7, rise, depth / 2), cf = cf * CFrame.new(x, base + rise / 2, s * depth / 4) * CFrame.Angles(0, if s == 1 then math.pi else 0, 0), color = wall, mat = Enum.Material.Plaster, collide = false })
			add(gable)
		end
	end
	add(trim(model, cf * CFrame.new(0, base + rise + 0.55, 0), V(width + 3.4, 0.6, 0.9)))
	for _, x in { -width / 2 - 0.4, width / 2 + 0.4 } do
		add(trim(model, cf * CFrame.new(x, base + rise / 2, 0), V(0.3, rise - 0.6, 0.5)))
		add(trim(model, cf * CFrame.new(x, base + 0.2, 0), V(0.35, 0.5, depth)))
		add(trim(model, cf * CFrame.new(x * 1.01, base + rise * 0.42, 0), V(0.2, 2.2, 2.2), WARM, NEON))
	end
end

-- A stone chimney with a little smoke.
function Build.chimney(model: Instance, cf: CFrame, at: Vector3, height: number, mark: ((BasePart) -> ())?)
	local stack = Kit.part(model, { size = V(2.4, height, 2.4), cf = cf * CFrame.new(at + V(0, height / 2, 0)), color = STONE, mat = Enum.Material.Cobblestone, collide = false })
	local cap = Kit.part(model, { size = V(3, 0.5, 3), cf = cf * CFrame.new(at + V(0, height + 0.25, 0)), color = C(92, 88, 96), mat = Enum.Material.Slate, collide = false })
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
	smoke.Parent = cap
	if mark then
		mark(stack)
		mark(cap)
	end
end

-- A stone base course along a wall face (see Build.frame).
function Build.plinth(model: Instance, face: CFrame, width: number)
	trim(model, face * CFrame.new(0, 1.1, -0.2), V(width + 0.5, 2.2, 0.55), STONE, Enum.Material.Cobblestone)
	trim(model, face * CFrame.new(0, 2.3, -0.28), V(width + 0.6, 0.28, 0.7), C(150, 144, 140), Enum.Material.Limestone)
end

-- A small iron wall lantern.
function Build.wallLantern(model: Instance, face: CFrame)
	trim(model, face * CFrame.new(0, 0.9, -0.45), V(0.16, 0.16, 0.9), C(52, 48, 54), Enum.Material.Metal)
	local glass = trim(model, face * CFrame.new(0, 0.1, -0.8), V(0.6, 0.8, 0.6), C(255, 190, 100), NEON)
	trim(model, face * CFrame.new(0, 0.6, -0.8), V(0.9, 0.2, 0.9), C(52, 48, 54), Enum.Material.Metal)
	trim(model, face * CFrame.new(0, -0.4, -0.8), V(0.8, 0.15, 0.8), C(52, 48, 54), Enum.Material.Metal)
	Kit.light(glass, C(255, 188, 100), 14, 0.9)
end

return Build
