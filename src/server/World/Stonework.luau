-- The stonework the three dungeons are built from, inside and out: block walls, timber, arches,
-- banners with each dungeon's emblem, braziers, lanterns, crystals, water and vines. Every piece
-- takes a world CFrame whose -Z is the side you look at, so doors and halls share one kit.
local Kit = require(script.Parent.Kit)

local Stonework = {}

local C = Color3.fromRGB
local V = Vector3.new
local CF, A = CFrame.new, CFrame.Angles
local MAT = Enum.Material

export type Theme = {
	stone: Color3, dark: Color3, light: Color3, moss: Color3, wood: Color3, cloth: Color3,
	gold: Color3, lamp: Color3, glow: Color3, crystal: Color3, vine: Color3,
	emblem: string, mat: Enum.Material?,
}

Stonework.Themes = {
	crypt = {
		stone = C(140, 136, 140), dark = C(94, 90, 98), light = C(176, 170, 168), moss = C(110, 128, 78),
		wood = C(104, 70, 48), cloth = C(48, 78, 150), gold = C(216, 172, 84), lamp = C(255, 178, 90),
		glow = C(255, 160, 56), crystal = C(150, 108, 232), vine = C(162, 172, 72), emblem = "crystal",
	},
	archive = {
		stone = C(96, 126, 130), dark = C(62, 88, 96), light = C(150, 176, 174), moss = C(88, 146, 92),
		wood = C(90, 62, 42), cloth = C(44, 126, 120), gold = C(212, 172, 92), lamp = C(255, 188, 96),
		glow = C(80, 232, 220), crystal = C(96, 214, 232), vine = C(84, 150, 104), emblem = "lantern",
	},
	rootvault = {
		stone = C(132, 130, 118), dark = C(90, 88, 80), light = C(170, 166, 146), moss = C(96, 138, 66),
		wood = C(100, 70, 46), cloth = C(156, 48, 46), gold = C(214, 170, 80), lamp = C(255, 184, 92),
		glow = C(178, 108, 255), crystal = C(166, 100, 240), vine = C(110, 140, 60), emblem = "stag",
	},
	-- the park's own warm stone and wood
	gardens = {
		stone = C(170, 164, 150), dark = C(120, 112, 100), light = C(204, 198, 182), moss = C(104, 146, 70),
		wood = C(132, 88, 56), cloth = C(176, 62, 52), gold = C(220, 178, 84), lamp = C(255, 188, 100),
		glow = C(255, 196, 110), crystal = C(150, 200, 255), vine = C(120, 156, 66), emblem = "lantern",
	},
} :: { [string]: Theme }

function Stonework.new(folder: Instance, theme: Theme, rng: Random)
	local s = { theme = theme, rng = rng, folder = folder }

	-- Decoration: never in the way of feet, arrows or the camera. Small pieces cast no shadow.
	local function part(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
		local p = Kit.part(folder, {
			size = size, cf = cf, color = color, mat = mat, shape = shape,
			collide = false, shadow = size.X * size.Y * size.Z > 60,
		})
		p.CanQuery = false
		p.CanTouch = false
		return p
	end
	s.part = part

	local function solid(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
		local p = Kit.part(folder, { size = size, cf = cf, color = color, mat = mat })
		return p
	end
	s.solid = solid

	local function glow(size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?): Part
		local p = part(size, cf, color, MAT.Neon, shape)
		p.CastShadow = false
		return p
	end
	s.glow = glow

	local function shade(color: Color3, amount: number): Color3
		local t = rng:NextNumber(-amount, amount)
		return color:Lerp(if t < 0 then Color3.new(0, 0, 0) else Color3.new(1, 1, 1), math.abs(t))
	end
	s.shade = shade

	-- A flat diamond, its face toward -Z.
	local function diamond(cf: CFrame, side: number, deep: number, color: Color3, mat: Enum.Material?): Part
		return part(V(side, side, deep), cf * A(0, 0, math.pi / 4), color, mat)
	end
	s.diamond = diamond

	---------------------------------------------------------------- stone and timber
	-- A wall `width` wide and `height` tall, standing on `cf`: a backing slab with proud blocks,
	-- a footing and a coping.
	function s.wall(cf: CFrame, width: number, height: number, collide: boolean?)
		local back = if collide then solid else part
		back(V(width, height, 1.6), cf * CF(0, height / 2, 0.8), theme.dark, MAT.Cobblestone)
		part(V(width, 2, 2.6), cf * CF(0, 1, 0.3), theme.stone, MAT.Slate)
		part(V(width, 1.2, 2.8), cf * CF(0, height + 0.6, 0.6), theme.light, MAT.Slate)
		local row = 0
		for y = 3.6, height - 2, 3.4 do
			row += 1
			local x = -width / 2 + (row % 2) * 4 + rng:NextNumber(0, 3)
			while x < width / 2 - 3 do
				local w = rng:NextNumber(3.4, 6.4)
				w = math.min(w, width / 2 - x)
				if rng:NextNumber() < 0.62 then
					local proud = rng:NextNumber(0.15, 0.7)
					part(V(w - 0.25, 3.1, proud), cf * CF(x + w / 2, y, -proud / 2), shade(theme.stone, 0.12), MAT.Slate)
				end
				x += w + rng:NextNumber(0, 2.5)
			end
		end
	end

	-- A timber post on a stone foot, with a capital.
	function s.post(cf: CFrame, height: number)
		part(V(2.6, 1.6, 2.6), cf * CF(0, 0.8, 0), theme.light, MAT.Slate)
		part(V(1.6, height - 1.6, 1.6), cf * CF(0, 1.6 + (height - 1.6) / 2, 0), theme.wood, MAT.Wood)
		part(V(2.4, 0.8, 2.4), cf * CF(0, height - 0.4, 0), theme.wood, MAT.Wood)
		part(V(1.9, 0.35, 1.9), cf * CF(0, 3, 0), theme.dark, MAT.Metal)
	end

	function s.beam(from: Vector3, to: Vector3, thick: number, color: Color3?, mat: Enum.Material?): Part
		local up = if math.abs((to - from).Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
		return part(V(thick, thick, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to, up), color or theme.wood, mat or MAT.Wood)
	end

	-- A round arch of stone blocks with a gold keystone, `span` wide between the middles of its legs.
	function s.arch(cf: CFrame, span: number, rise: number, thick: number, collide: boolean?)
		local r = span / 2
		local body = if collide then solid else part
		for _, side in { -1, 1 } do
			body(V(thick, rise, thick), cf * CF(side * r, rise / 2, 0), theme.stone, MAT.Cobblestone)
			part(V(thick + 1.2, 1.4, thick + 1.2), cf * CF(side * r, 0.7, 0), theme.dark, MAT.Slate)
			part(V(thick + 0.9, 0.9, thick + 0.9), cf * CF(side * r, rise, 0), theme.light, MAT.Slate)
			for y = 3, rise - 2, 3.2 do
				part(V(thick + 0.35, 1.7, thick + 0.35), cf * CF(side * r, y + 0.4, 0), shade(theme.stone, 0.14), MAT.Slate)
			end
		end
		local count = math.max(7, math.floor(math.pi * r / 3.2) // 2 * 2 + 1)
		for i = 0, count - 1 do
			local a = math.pi * (i + 0.5) / count
			local key = i == count // 2
			part(V(math.pi * r / count - 0.2, thick * (if key then 1.35 else 1), thick + (if key then 0.5 else 0)),
				cf * CF(math.cos(a) * r, rise + math.sin(a) * r, 0) * A(0, 0, a - math.pi / 2), if key then theme.light else shade(theme.stone, 0.14), MAT.Slate)
		end
	end

	-- Two great sloped stones meeting in a point, over a doorway.
	function s.gable(cf: CFrame, span: number, rise: number, thick: number)
		local half = span / 2
		local length = math.sqrt(half ^ 2 + rise ^ 2)
		local angle = math.atan2(rise, half)
		for _, side in { -1, 1 } do
			local slope = cf * CF(side * half / 2, rise / 2, 0) * A(0, 0, -side * angle)
			part(V(length + 1, 1.8, thick), slope, theme.stone, MAT.Slate)
			part(V(length + 1.6, 0.5, thick + 0.6), slope * CF(0, 1.15, 0), theme.light, MAT.Slate)
		end
		for row = 1, 3 do
			local w = span * (1 - row / 3.6) - 2
			part(V(w, rise / 3.6, thick * 0.6), cf * CF(0, (row - 0.5) * rise / 3.6, 0.3), shade(theme.dark, 0.08), MAT.Cobblestone)
		end
	end

	-- A dark arched door with iron straps. `lit` gives it a glowing seam and emblem.
	function s.door(cf: CFrame, width: number, height: number)
		part(V(width, height, 0.8), cf * CF(0, height / 2, 0), theme.wood, MAT.WoodPlanks)
		part(V(0.8, width, width), cf * CF(0, height, 0) * A(0, math.pi / 2, 0), theme.wood, MAT.WoodPlanks, Enum.PartType.Cylinder)
		for _, y in { 2, height - 1.5 } do
			part(V(width + 0.2, 0.5, 0.3), cf * CF(0, y, -0.5), theme.dark, MAT.Metal)
		end
		glow(V(0.25, height + width / 2 - 0.5, 0.2), cf * CF(0, (height + width / 2) / 2, -0.45), theme.glow)
		s.emblem(cf * CF(0, height * 0.62, -0.8), width * 0.42)
	end

	---------------------------------------------------------------- emblems and cloth
	-- The dungeon's mark, `size` studs across, facing -Z.
	function s.emblem(cf: CFrame, size: number, lit: boolean?)
		local k = size / 4
		local function piece(sz: Vector3, offset: CFrame)
			if lit == false then
				part(sz * k, cf * CF(offset.Position * k) * offset.Rotation, theme.gold, MAT.Metal)
			else
				glow(sz * k, cf * CF(offset.Position * k) * offset.Rotation, theme.gold:Lerp(theme.glow, 0.25))
			end
		end
		if theme.emblem == "crystal" then
			piece(V(1.3, 2.9, 0.4), CF(0, 0.45, 0))
			piece(V(0.92, 0.92, 0.4), CF(0, 1.9, 0) * A(0, 0, math.pi / 4))
			for _, side in { -1, 1 } do
				piece(V(0.85, 1.9, 0.35), CF(side * 1.15, -0.15, 0.02) * A(0, 0, -side * 0.45))
				piece(V(0.6, 0.6, 0.35), CF(side * 1.6, 0.75, 0.02) * A(0, 0, math.pi / 4 - side * 0.45))
			end
			piece(V(3.6, 0.45, 0.45), CF(0, -1.35, 0))
		elseif theme.emblem == "stag" then
			piece(V(1.1, 1.1, 0.35), CF(0, -0.45, 0) * A(0, 0, math.pi / 4))
			piece(V(0.6, 1.1, 0.35), CF(0, -1.25, 0))
			for _, side in { -1, 1 } do
				piece(V(0.8, 0.3, 0.3), CF(side * 0.85, -0.15, 0) * A(0, 0, side * 0.4))
				piece(V(0.32, 1.8, 0.3), CF(side * 0.85, 0.7, 0) * A(0, 0, -side * 0.6))
				piece(V(0.28, 1.5, 0.3), CF(side * 1.6, 1.6, 0) * A(0, 0, -side * 0.2))
				piece(V(0.25, 0.9, 0.3), CF(side * 0.75, 1.55, 0) * A(0, 0, side * 0.35))
				piece(V(0.25, 0.8, 0.3), CF(side * 1.85, 1.05, 0) * A(0, 0, -side * 1.2))
			end
		else
			piece(V(1.7, 1.7, 0.3), CF(0, 0, 0) * A(0, 0, math.pi / 4))
			piece(V(2.2, 0.35, 0.4), CF(0, 1.45, 0))
			piece(V(2.2, 0.35, 0.4), CF(0, -1.45, 0))
			piece(V(0.3, 0.8, 0.3), CF(0, 2, 0))
		end
	end

	-- A long banner hung from a rod: cloth, gold edging, the emblem and a forked tail.
	function s.banner(cf: CFrame, width: number, height: number)
		part(V(width + 1.2, 0.35, 0.45), cf * CF(0, 0.2, 0), theme.dark, MAT.Metal)
		for _, side in { -1, 1 } do
			part(V(0.55, 0.55, 0.55), cf * CF(side * (width / 2 + 0.75), 0.2, 0), theme.gold, MAT.Metal, Enum.PartType.Ball)
		end
		part(V(width, height, 0.18), cf * CF(0, -height / 2, 0), theme.cloth, MAT.Fabric)
		for _, side in { -1, 1 } do
			part(V(0.22, height, 0.24), cf * CF(side * (width / 2 - 0.2), -height / 2, -0.04), theme.gold, MAT.Metal)
			-- the two points of the tail
			local w = width / 2 * 0.707
			diamond(cf * CF(side * width / 4, -height, 0), w, 0.18, theme.cloth, MAT.Fabric)
		end
		part(V(width, 0.22, 0.24), cf * CF(0, -1, -0.04), theme.gold, MAT.Metal)
		s.emblem(cf * CF(0, -height * 0.45, -0.22), width * 0.82, false)
	end

	---------------------------------------------------------------- fire and light
	local function flame(position: Vector3, size: number, range: number?)
		local core = glow(V(1, 1.4, 1) * size, CF(position) * A(0, rng:NextNumber(0, 3), math.pi / 4), C(255, 168, 60))
		core.Transparency = 0.25
		local fire = Instance.new("ParticleEmitter")
		fire.Texture = "rbxasset://textures/particles/fire_main.dds"
		fire.Color = ColorSequence.new(C(255, 214, 110), C(240, 96, 40))
		fire.Size = NumberSequence.new(size * 1.3, 0.2)
		fire.Transparency = NumberSequence.new(0.25, 1)
		fire.Lifetime = NumberRange.new(0.5, 0.9)
		fire.Rate = 14
		fire.Speed = NumberRange.new(1.6 * size, 2.6 * size)
		fire.SpreadAngle = Vector2.new(9, 9)
		fire.LightEmission = 0.9
		fire.Parent = core
		if range then
			Kit.light(core, C(255, 170, 84), range, 1.5)
		end
	end
	s.flame = flame

	-- An iron bowl of fire on a stone plinth; `cf` is on the floor.
	function s.brazier(cf: CFrame, lit: boolean?)
		solid(V(2.8, 2.6, 2.8), cf * CF(0, 1.3, 0), theme.stone, MAT.Cobblestone)
		part(V(3.4, 0.5, 3.4), cf * CF(0, 2.8, 0), theme.light, MAT.Slate)
		part(V(3.4, 0.6, 3.4), cf * CF(0, 0.3, 0), theme.dark, MAT.Slate)
		diamond(cf * CF(0, 1.4, -1.45), 0.9, 0.15, theme.gold, MAT.Metal)
		part(V(0.9, 2.8, 2.8), cf * CF(0, 3.6, 0) * A(0, 0, math.pi / 2), theme.dark, MAT.Metal, Enum.PartType.Cylinder)
		part(V(0.25, 3.1, 3.1), cf * CF(0, 4.05, 0) * A(0, 0, math.pi / 2), theme.gold, MAT.Metal, Enum.PartType.Cylinder)
		flame((cf * CF(0, 4.8, 0)).Position, 1.3, if lit == false then nil else 26)
	end

	-- A square iron lantern hanging on a chain below `top`.
	function s.hanging(top: Vector3, drop: number, lit: boolean?)
		part(V(0.14, drop, 0.14), CF(top - V(0, drop / 2, 0)), theme.dark, MAT.Metal)
		local mid = top - V(0, drop + 1, 0)
		local glass = glow(V(1.1, 1.5, 1.1), CF(mid), theme.lamp)
		for _, dx in { -0.65, 0.65 } do
			for _, dz in { -0.65, 0.65 } do
				part(V(0.16, 1.8, 0.16), CF(mid + V(dx, 0, dz)), theme.dark, MAT.Metal)
			end
		end
		part(V(1.7, 0.35, 1.7), CF(mid + V(0, 1.05, 0)), theme.dark, MAT.Metal)
		part(V(1.5, 0.25, 1.5), CF(mid + V(0, -1, 0)), theme.dark, MAT.Metal)
		part(V(0.6, 0.6, 0.6), CF(mid + V(0, 1.45, 0)), theme.gold, MAT.Metal, Enum.PartType.Ball)
		if lit ~= false then
			Kit.light(glass, theme.lamp, 24, 1.3)
		end
	end

	-- A lantern on a stone pedestal.
	function s.pedestal(cf: CFrame, lit: boolean?)
		solid(V(2, 3.2, 2), cf * CF(0, 1.6, 0), theme.stone, MAT.Cobblestone)
		part(V(2.7, 0.5, 2.7), cf * CF(0, 3.4, 0), theme.light, MAT.Slate)
		part(V(2.7, 0.6, 2.7), cf * CF(0, 0.3, 0), theme.dark, MAT.Slate)
		local glass = glow(V(1.3, 1.6, 1.3), cf * CF(0, 4.5, 0), theme.lamp)
		for _, dx in { -0.75, 0.75 } do
			for _, dz in { -0.75, 0.75 } do
				part(V(0.18, 1.8, 0.18), cf * CF(dx, 4.5, dz), theme.dark, MAT.Metal)
			end
		end
		part(V(2.2, 0.5, 2.2), cf * CF(0, 5.6, 0), theme.dark, MAT.Slate)
		part(V(1.2, 0.5, 1.2), cf * CF(0, 6, 0), theme.dark, MAT.Slate)
		if lit ~= false then
			Kit.light(glass, theme.lamp, 20, 1.2)
		end
	end

	---------------------------------------------------------------- crystals and runes
	function s.crystals(cf: CFrame, size: number, lit: boolean?)
		local first: Part? = nil
		for i = 1, 6 do
			local h = size * rng:NextNumber(1.2, 3.4) * (if i == 1 then 1.3 else 1)
			local w = size * rng:NextNumber(0.45, 0.8)
			local at = cf * CF(if i == 1 then 0 else rng:NextNumber(-1.2, 1.2) * size, 0, if i == 1 then 0 else rng:NextNumber(-1, 1) * size)
				* A(rng:NextNumber(-0.35, 0.35), rng:NextNumber(0, 3), rng:NextNumber(-0.45, 0.45))
			local shard = part(V(w, h, w), at * CF(0, h / 2 - 0.2, 0), shade(theme.crystal, 0.18), MAT.Glass)
			shard.Transparency = 0.12
			glow(V(w * 0.45, h * 0.8, w * 0.45), at * CF(0, h / 2, 0), theme.crystal)
			first = first or shard
		end
		part(V(3.2, 0.8, 2.8) * size, cf * CF(0, 0.2, 0), theme.dark, MAT.Slate)
		if lit and first then
			Kit.light(first, theme.crystal, 18, 1.4)
		end
	end

	-- A tall standing stone with glowing diamonds cut up its face.
	function s.runestone(cf: CFrame, height: number, color: Color3, lit: boolean?)
		solid(V(2.8, height, 2.4), cf * CF(0, height / 2, 0), theme.stone, MAT.Cobblestone)
		part(V(3.8, 1.2, 3.4), cf * CF(0, 0.6, 0), theme.dark, MAT.Slate)
		part(V(3.6, 0.8, 3.2), cf * CF(0, height + 0.4, 0), theme.light, MAT.Slate)
		diamond(cf * CF(0, height + 1.8, 0), 1.6, 1.6, theme.light, MAT.Slate)
		local core: Part? = nil
		local i = 0
		for y = 2.6, height - 1, 2.3 do
			i += 1
			local rune = diamond(cf * CF(0, y, -1.25), if i % 2 == 0 then 0.9 else 1.3, 0.2, color, MAT.Neon)
			core = core or rune
		end
		if lit and core then
			Kit.light(core, color, 18, 1.6)
		end
	end

	---------------------------------------------------------------- water, plants and wood
	function s.fence(from: Vector3, to: Vector3, collide: boolean?)
		local length = (to - from).Magnitude
		local look = CFrame.lookAt(from, to)
		local count = math.max(1, math.floor(length / 5.5))
		for i = 0, count do
			part(V(0.6, 3, 0.6), look * CF(0, 1.5, -i * length / count), theme.wood, MAT.Wood)
			part(V(0.85, 0.3, 0.85), look * CF(0, 3.1, -i * length / count), theme.dark, MAT.Wood)
		end
		for _, y in { 1.4, 2.5 } do
			part(V(0.3, 0.3, length), look * CF(0, y, -length / 2), theme.wood, MAT.Wood)
		end
		if collide then
			local stop = solid(V(0.6, 3, length), look * CF(0, 1.5, -length / 2), theme.wood)
			stop.Transparency = 1
			stop.CastShadow = false
		end
	end

	-- A raised stone trough of running water along the X axis of `cf`, sitting on the floor.
	function s.trough(cf: CFrame, length: number, width: number)
		solid(V(length, 0.8, width), cf * CF(0, 0.4, 0), theme.dark, MAT.Slate)
		for _, side in { -1, 1 } do
			part(V(length, 1.3, 0.8), cf * CF(0, 0.65, side * (width / 2 - 0.4)), theme.stone, MAT.Cobblestone)
			part(V(0.8, 1.3, width), cf * CF(side * (length / 2 - 0.4), 0.65, 0), theme.stone, MAT.Cobblestone)
		end
		local water = part(V(length - 1.6, 0.25, width - 1.6), cf * CF(0, 1, 0), C(84, 186, 214), MAT.Glass)
		water.Transparency = 0.35
		water.Name = "Water"
	end

	-- A sheet of falling water from `cf` (its top edge), with spray where it lands.
	function s.waterfall(cf: CFrame, width: number, height: number)
		for i, v in { { 0, 0, 0.15, C(84, 176, 214) }, { -0.22, -0.35, 0.3, C(176, 228, 240) }, { 0.2, -0.55, 0.45, C(236, 250, 254) } } do
			local sheet = part(V(width * (1 - (i - 1) * 0.22), height, 0.3), cf * CF(v[1] * width, -height / 2, v[2]), v[4], MAT.Glass)
			sheet.Transparency = v[3]
			sheet.CastShadow = false
		end
		for i = 1, 5 do
			local streak = part(V(0.18, height * rng:NextNumber(0.4, 0.95), 0.12), cf * CF(width * ((i - 0.5) / 5 - 0.5), -height * rng:NextNumber(0.3, 0.55), -0.75), C(244, 252, 255), MAT.SmoothPlastic)
			streak.Transparency = 0.35
			streak.CastShadow = false
		end
		local lip = part(V(width + 1.4, 1, 2.6), cf * CF(0, 0.3, 0.8), theme.stone, MAT.Slate)
		lip.Name = "Spout"
		for _, spot in { { -0.2, 3, 26, 1.1 }, { -height + 0.5, 0, 36, 2 } } do
			local mouth = part(V(width, 0.2, 0.6), cf * CF(0, spot[1], -0.6), theme.light)
			mouth.Transparency = 1
			local spray = Instance.new("ParticleEmitter")
			spray.Texture = "rbxasset://textures/particles/smoke_main.dds"
			spray.Color = ColorSequence.new(C(226, 244, 252))
			spray.Size = NumberSequence.new(spot[4] * 0.6, spot[4] * 1.8)
			spray.Transparency = NumberSequence.new(0.55, 1)
			spray.Lifetime = NumberRange.new(0.8, 1.5)
			spray.Rate = spot[3]
			spray.Speed = NumberRange.new(0.6, 2.2)
			spray.Acceleration = V(0, if spot[2] == 0 then 1.5 else -14, 0)
			spray.SpreadAngle = Vector2.new(35, 35)
			spray.Parent = mouth
		end
	end

	-- Strands of leaves hanging from a point.
	function s.vines(top: Vector3, spread: number, count: number, length: number)
		for _ = 1, count do
			local x, z = rng:NextNumber(-spread, spread), rng:NextNumber(-spread, spread) * 0.35
			local drop = rng:NextNumber(length * 0.4, length)
			local at = top + V(x, 0, z)
			part(V(0.08, drop, 0.08), CF(at - V(0, drop / 2, 0)), theme.vine, MAT.Grass)
			for y = 0.4, drop, 0.75 do
				diamond(CF(at - V(rng:NextNumber(-0.25, 0.25), y, rng:NextNumber(-0.15, 0.15))) * A(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 3), 0), rng:NextNumber(0.25, 0.48), 0.08, shade(theme.vine, 0.22), MAT.Grass)
			end
		end
	end

	-- Ivy clinging to a wall face.
	function s.ivy(cf: CFrame, width: number, height: number, count: number)
		for _ = 1, count do
			local size = rng:NextNumber(0.4, 1.1)
			diamond(cf * CF(rng:NextNumber(-width / 2, width / 2), -rng:NextNumber(0, height) * rng:NextNumber(0.3, 1), -rng:NextNumber(0.1, 0.5)), size, 0.15, shade(theme.moss, 0.22), MAT.Grass)
		end
	end

	function s.flowers(position: Vector3, spread: number, count: number)
		for _ = 1, count do
			local at = position + V(rng:NextNumber(-spread, spread), 0, rng:NextNumber(-spread, spread))
			part(V(0.1, 0.7, 0.1), CF(at + V(0, 0.35, 0)), theme.moss, MAT.Grass)
			part(V(0.45, 0.3, 0.45), CF(at + V(0, 0.8, 0)), C(246, 244, 236), MAT.SmoothPlastic, Enum.PartType.Ball)
		end
	end

	function s.ladder(cf: CFrame, height: number)
		for _, x in { -1.1, 1.1 } do
			part(V(0.35, height, 0.35), cf * CF(x, height / 2, 0), theme.wood, MAT.Wood)
		end
		for y = 1, height - 0.5, 1.3 do
			part(V(2.2, 0.25, 0.25), cf * CF(0, y, 0), theme.wood, MAT.Wood)
		end
	end

	-- A timber gallery against a wall: deck, braces and rail. `cf` is on the floor under it.
	function s.balcony(cf: CFrame, length: number, height: number)
		part(V(length, 0.7, 4.4), cf * CF(0, height, -1.4), theme.wood, MAT.WoodPlanks)
		for x = -length / 2 + 1, length / 2 - 1, (length - 2) / 3 do
			s.beam((cf * CF(x, height - 3.6, 0.6)).Position, (cf * CF(x, height - 0.4, -3)).Position, 0.6)
		end
		s.fence((cf * CF(-length / 2 + 0.3, height + 0.3, -3.4)).Position, (cf * CF(length / 2 - 0.3, height + 0.3, -3.4)).Position)
	end

	function s.signpost(cf: CFrame, title: string, lines: string)
		for _, x in { -4.6, 4.6 } do
			solid(V(1, 7.4, 1), cf * CF(x, 3.7, 0), theme.wood, MAT.Wood)
			part(V(1.5, 0.5, 1.5), cf * CF(x, 7.6, 0), theme.dark, MAT.Wood)
		end
		local board = part(V(8.6, 4.6, 0.5), cf * CF(0, 4.6, 0), theme.wood, MAT.WoodPlanks)
		board.CanQuery = true
		for _, y in { 2.3, 6.9 } do
			part(V(9, 0.35, 0.7), cf * CF(0, y, 0), theme.dark, MAT.Wood)
		end
		Kit.sign(board, `{title}\n{lines}`, Enum.NormalId.Front)
		s.emblem(cf * CF(0, 8.2, -0.2), 2.4)
		s.hanging((cf * CF(5.9, 7.4, 0)).Position, 0.8, false)
		s.beam((cf * CF(4.6, 7.4, 0)).Position, (cf * CF(6.2, 7.4, 0)).Position, 0.4)
	end

	return s
end

return Stonework
