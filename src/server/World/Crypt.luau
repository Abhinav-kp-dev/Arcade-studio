-- The Bellkeeper's Crypt. Same floor plan and the same handles as the other dungeons (see
-- Layout.Crypt and Contracts/Crypt), with its own look: blue-grey stone, gold bell emblems,
-- amber lanterns and purple crystals.
--
-- It is put together from named kit pieces. Each is a Model whose origin is the middle of its
-- base and whose front is -Z. Where a sculpted model has been uploaded (ArtKit "crypt_<name>",
-- see Config/CryptMeshes) it is stamped from that, stretched to fit; otherwise it is built from
-- parts here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Kit)
local Charm = require(script.Parent.Charm)

local Crypt = {}

local H = Layout.H
local C = Color3.fromRGB
local V = Vector3.new
local CF, A = CFrame.new, CFrame.Angles
local MAT = Enum.Material
local pi, sin, cos = math.pi, math.sin, math.cos

local STONE, DARK, PALE = C(118, 108, 136), C(72, 64, 92), C(154, 142, 168)
local FLOOR, INLAY = C(78, 68, 98), C(214, 166, 74)
local GOLD, BRONZE, IRON, WOOD = C(220, 172, 82), C(176, 122, 58), C(52, 46, 62), C(84, 58, 46)
local BLUE, PURPLE, CRIMSON = C(44, 48, 100), C(88, 50, 128), C(134, 34, 52)
local AMBER, VIOLET, ECHO = C(255, 164, 62), C(128, 72, 214), C(112, 78, 168)
local FIRE = "rbxasset://textures/particles/fire_main.dds"
-- darker than the light they give, so that neon does not flare into a flat blob
local EMBER, FLAME, CRYSTAL = C(214, 112, 34), C(240, 142, 42), C(96, 54, 178)

local NORTH, SOUTH = A(0, 0, 0), A(0, pi, 0) -- fronts facing -Z and +Z
local EAST, WEST = A(0, -pi / 2, 0), A(0, pi / 2, 0) -- fronts facing +X and -X

local function builder(folder: Instance, origin: Vector3, rng: Random)
	local k = { folder = folder, rng = rng }
	local groups: { [string]: Folder } = {}
	local function group(name: string): Folder
		local f = groups[name]
		if not f then
			f = Instance.new("Folder")
			f.Name = name
			f.Parent = folder
			groups[name] = f
		end
		return f
	end
	k.group = group

	function k.p(x: number, y: number, z: number): Vector3
		return Vector3.new(origin.X + x, H + y, origin.Z + z)
	end
	function k.at(x: number, y: number, z: number, face: CFrame?): CFrame
		return CF(k.p(x, y, z)) * (face or CFrame.identity)
	end
	function k.shade(color: Color3, by: number): Color3
		local d = rng:NextNumber(-by, by)
		return Color3.new(math.clamp(color.R + d, 0, 1), math.clamp(color.G + d, 0, 1), math.clamp(color.B + d, 0, 1))
	end

	-- One part. `solid` parts stop feet and arrows; the rest are only for the eyes.
	function k.part(into: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, solid: boolean?, shape: Enum.PartType?): Part
		local p = Kit.part(into, {
			size = size, cf = cf, color = color, mat = mat or MAT.SmoothPlastic, shape = shape,
			collide = solid == true, shadow = solid == true and size.X * size.Y * size.Z > 80,
		})
		p.CanQuery = solid == true
		p.CanTouch = false
		return p
	end
	-- An upright drum.
	function k.drum(into: Instance, height: number, width: number, cf: CFrame, color: Color3, mat: Enum.Material?): Part
		return k.part(into, V(height, width, width), cf * A(0, 0, pi / 2), color, mat, false, Enum.PartType.Cylinder)
	end
	-- A flattened ball, for domes and round marks.
	function k.round(into: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
		local p = k.part(into, size, cf, color, mat)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end

	-- A sculpted model stamped at `cf`, stretched along its own axes. Nil until it is uploaded.
	function k.mesh(into: Instance, name: string, cf: CFrame, stretch: Vector3?): Model?
		local art = ReplicatedStorage:FindFirstChild("ArtKit")
		local template = art and art:FindFirstChild("crypt_" .. name)
		if not template then
			return nil
		end
		local by = stretch or Vector3.one
		local model = template:Clone()
		model.Name = name
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				part.Size *= by
				part.CFrame = cf * CFrame.new(part.Position * by) * part.CFrame.Rotation
			end
		end
		model.WorldPivot = cf
		model.Parent = into
		return model
	end

	-- A named piece standing at `cf`, built by `make`.
	function k.piece(name: string, into: string, cf: CFrame, make: (Model) -> ()): Model
		local model = Instance.new("Model")
		model.Name = name
		make(model)
		model.WorldPivot = cf
		model.Parent = group(into)
		return model
	end

	-- Unseen stone, for feet and arrows to stop against where a sculpted model stands. The camera
	-- passes through anything transparent, so where it could end up inside the model (`solid`) the
	-- block counts as opaque and is drawn at no size instead.
	function k.core(into: Instance, size: Vector3, cf: CFrame, solid: boolean?)
		local part = k.part(into, size, cf, STONE, MAT.SmoothPlastic, true)
		part.Name = "Core"
		part.CastShadow = false
		if solid then
			local nothing = Instance.new("SpecialMesh")
			nothing.Scale = Vector3.zero
			nothing.Parent = part
		else
			part.Transparency = 1
		end
		return part
	end
	return k
end

---------------------------------------------------------------- small pieces
-- The bell mark, flat against its front (-Z), `s` studs tall.
local function emblem(k, m: Instance, cf: CFrame, s: number, color: Color3, glow: boolean?)
	local mat = if glow then MAT.Neon else MAT.Metal
	k.round(m, V(s * 0.52, s * 0.52, 0.12), cf * CF(0, s * 0.18, 0), color, mat)
	k.part(m, V(s * 0.52, s * 0.34, 0.12), cf * CF(0, s * 0.01, 0), color, mat)
	k.part(m, V(s * 0.16, s * 0.16, 0.12), cf * CF(-s * 0.28, -s * 0.12, 0) * A(0, 0, pi / 4), color, mat)
	k.part(m, V(s * 0.16, s * 0.16, 0.12), cf * CF(s * 0.28, -s * 0.12, 0) * A(0, 0, pi / 4), color, mat)
	k.part(m, V(s * 0.78, s * 0.1, 0.14), cf * CF(0, -s * 0.2, 0), color, mat)
	k.round(m, V(s * 0.18, s * 0.18, 0.14), cf * CF(0, -s * 0.34, 0), color, mat)
	k.round(m, V(s * 0.14, s * 0.14, 0.12), cf * CF(0, s * 0.47, 0), color, mat)
end

-- A hanging bell, its mouth at the bottom of `cf`, `s` studs across.
local function bell(k, m: Instance, cf: CFrame, s: number)
	if k.mesh(m, "hangbell", cf, Vector3.one * (s / 3)) then
		return
	end
	k.drum(m, 0.14 * s, 1.06 * s, cf * CF(0, 0.07 * s, 0), GOLD, MAT.Metal)
	k.drum(m, 0.42 * s, 0.82 * s, cf * CF(0, 0.34 * s, 0), BRONZE, MAT.Metal)
	k.drum(m, 0.24 * s, 0.66 * s, cf * CF(0, 0.66 * s, 0), BRONZE, MAT.Metal)
	k.round(m, V(0.66, 0.5, 0.66) * s, cf * CF(0, 0.79 * s, 0), BRONZE, MAT.Metal)
	k.drum(m, 0.08 * s, 0.9 * s, cf * CF(0, 0.2 * s, 0), GOLD, MAT.Metal)
	k.part(m, V(0.32, 0.22, 0.12) * s, cf * CF(0, 1.1 * s, 0), IRON, MAT.Metal)
	k.round(m, V(0.24, 0.24, 0.24) * s, cf * CF(0, -0.04 * s, 0), AMBER, MAT.Neon)
end

local function chain(k, m: Instance, from: Vector3, to: Vector3)
	local length = (to - from).Magnitude
	local cf = CFrame.lookAt((from + to) / 2, to)
	local links = math.max(2, math.floor(length / 1.1))
	for i = 0, links - 1 do
		local at = cf * CF(0, 0, -length / 2 + (i + 0.5) * length / links)
		k.part(m, if i % 2 == 0 then V(0.34, 0.1, length / links) else V(0.1, 0.34, length / links), at, IRON, MAT.Metal)
	end
end

local function lantern(k, m: Instance, cf: CFrame, lit: boolean?)
	local sculpt = k.mesh(m, "lantern", cf, V(0.8, 0.8, 0.8))
	if sculpt then
		local glass = sculpt:FindFirstChild("glass_glow")
		if lit and glass then
			Kit.light(glass, AMBER, 24, 1.3)
		end
		return
	end
	k.part(m, V(1.5, 0.22, 1.5), cf * CF(0, 0.11, 0), IRON, MAT.Metal)
	local glass = k.part(m, V(1.1, 1.5, 1.1), cf * CF(0, 1, 0), EMBER, MAT.Neon)
	glass.CastShadow = false
	for _, x in { -0.62, 0.62 } do
		for _, z in { -0.62, 0.62 } do
			k.part(m, V(0.18, 1.6, 0.18), cf * CF(x, 1, z), IRON, MAT.Metal)
		end
	end
	k.part(m, V(1.8, 0.3, 1.8), cf * CF(0, 1.95, 0), IRON, MAT.Metal)
	k.part(m, V(1.1, 0.45, 1.1), cf * CF(0, 2.3, 0), BRONZE, MAT.Metal)
	if lit then
		Kit.light(glass, AMBER, 24, 1.3)
	end
end

local function crystal(k, m: Instance, cf: CFrame, s: number, color: Color3, lit: boolean?)
	local function shard(at: CFrame, w: number, h: number): Part
		local body = k.part(m, V(w, h, w), at * CF(0, h / 2, 0) * A(0, pi / 4, 0), color, MAT.Neon)
		body.Transparency = 0.12
		body.CastShadow = false
		local tip = k.part(m, V(w * 0.7, w * 0.7, w * 0.7), at * CF(0, h, 0) * A(pi / 4, 0, math.atan(1 / math.sqrt(2))), color:Lerp(Color3.new(1, 1, 1), 0.16), MAT.Neon)
		tip.CastShadow = false
		return body
	end
	local first = shard(cf, 0.8 * s, 2.6 * s)
	shard(cf * CF(-0.7 * s, 0, 0.2 * s) * A(0, 0, 0.4), 0.55 * s, 1.7 * s)
	shard(cf * CF(0.75 * s, 0, -0.1 * s) * A(0.1, 0, -0.45), 0.55 * s, 1.5 * s)
	shard(cf * CF(0.1 * s, 0, -0.7 * s) * A(-0.45, 0, 0), 0.4 * s, 1.1 * s)
	if lit then
		Kit.light(first, color, 18, 1.1)
	end
end

local function brazierFire(k, m: Instance, cf: CFrame, lit: boolean?)
	k.drum(m, 0.7, 2.4, cf * CF(0, 0.35, 0), IRON, MAT.Metal)
	k.drum(m, 0.24, 2.8, cf * CF(0, 0.75, 0), GOLD, MAT.Metal)
	local coals = k.drum(m, 0.2, 2.2, cf * CF(0, 0.9, 0), EMBER, MAT.Neon)
	coals.CastShadow = false
	for i = 0, 4 do -- tongues of flame
		local a = i * 1.35
		local tall = if i == 0 then 1.7 else 0.9 + (i % 3) * 0.2
		local at = cf * CF(if i == 0 then 0 else cos(a) * 0.55, 0.9 + tall / 2, if i == 0 then 0 else sin(a) * 0.55) * A(sin(a) * 0.14, a, cos(a) * 0.14)
		local flame = k.round(m, V(0.34, tall, 0.34), at, if i == 0 then FLAME else C(226, 92, 30), MAT.Neon)
		flame.Transparency = 0.35
		flame.CastShadow = false
	end
	Charm.motes(m, (cf * CF(0, 1.4, 0)).Position, V(1.2, 0.4, 1.2), AMBER, 14, 3, 0.7, 2, FIRE)
	if lit then
		Kit.light(coals, AMBER, 20, 1.2)
	end
end

---------------------------------------------------------------- the kit
local Pieces = {}

function Pieces.pillar(k, cf: CFrame, height: number, broken: boolean?)
	return k.piece(if broken then "BrokenPillar" else "Pillar", "Walls", cf, function(m)
		if not broken and k.mesh(m, "pillar", cf, V(0.88, height / 31.35, 0.88)) then
			k.core(m, V(3, height, 3), cf * CF(0, height / 2, 0), true)
			return
		end
		local body = if broken then height * 0.5 else height
		k.part(m, V(4.4, 1.2, 4.4), cf * CF(0, 0.6, 0), DARK, MAT.Slate, true)
		k.part(m, V(3.8, 0.6, 3.8), cf * CF(0, 1.5, 0), PALE, MAT.Slate)
		local y = 1.8
		while y < body - 1.6 do
			local tall = math.min(3.4, body - 1.6 - y)
			k.part(m, V(3, tall - 0.12, 3), cf * CF(0, y + tall / 2, 0) * A(0, k.rng:NextNumber(-0.02, 0.02), 0), k.shade(STONE, 0.05), MAT.Slate, true)
			y += tall
		end
		if broken then
			k.part(m, V(2.4, 1.4, 2.6), cf * CF(0.2, body - 0.9, 0.1) * A(0.25, 0.4, -0.2), STONE, MAT.Slate)
			k.part(m, V(1.8, 1.4, 1.9), cf * CF(2.8, 0.7, -1.4) * A(0.3, 0.7, 0.2), STONE, MAT.Slate)
		else
			k.part(m, V(3.3, 0.5, 3.3), cf * CF(0, body - 4, 0), GOLD, MAT.Metal)
			k.part(m, V(1.2, 1.2, 0.2), cf * CF(0, body * 0.55, -1.56) * A(0, 0, pi / 4), GOLD, MAT.Metal)
			k.part(m, V(3.8, 0.8, 3.8), cf * CF(0, body - 1.2, 0), PALE, MAT.Slate)
			k.part(m, V(4.6, 1, 4.6), cf * CF(0, body - 0.3, 0), STONE, MAT.Slate)
		end
	end)
end

-- A stretch of tall wall behind the fighting floor. `window` gives it a barred violet window.
function Pieces.wall(k, cf: CFrame, width: number, height: number, window: boolean?)
	return k.piece(if window then "WindowWall" else "Wall", "Walls", cf, function(m)
		local name = if window then "wall" else "wallplain"
		local art = ReplicatedStorage:FindFirstChild("ArtKit")
		if art and art:FindFirstChild("crypt_" .. name) then
			-- as many 14-wide panels as fit, on a solid backing that keeps the camera in
			k.part(m, V(width, height, 1), cf * CF(0, height / 2, 1.6), DARK, MAT.Cobblestone, true)
			local panels = math.max(1, math.floor(width / 14 + 0.5))
			for i = 1, panels do
				k.mesh(m, name, cf * CF(-width / 2 + (i - 0.5) * width / panels, 0, 0), V(width / panels / 14, height / 31, 1))
			end
			return
		end
		k.part(m, V(width, height, 1.6), cf * CF(0, height / 2, 0.8), DARK, MAT.Cobblestone, true)
		-- a string course two thirds of the way up
		k.part(m, V(width, 0.9, 1.4), cf * CF(0, height * 0.82, -0.3), PALE, MAT.Slate)
		-- courses of blocks standing a little proud of it
		local y, row = 0.4, 0
		while y < height - 2 do
			local x = -width / 2
			local first = if row % 2 == 0 then 4.6 else 2.6
			while x < width / 2 - 0.5 do
				local w = math.min(if x == -width / 2 then first else k.rng:NextNumber(4, 5.6), width / 2 - x)
				if k.rng:NextNumber() < 0.34 then
					k.part(m, V(w - 0.2, 1.8, 0.5), cf * CF(x + w / 2, y + 1, -0.1 - k.rng:NextNumber(0, 0.15)), k.shade(STONE, 0.06), MAT.Slate)
				end
				x += w
			end
			y += 2.1
			row += 1
		end
		k.part(m, V(width, 1.6, 2.4), cf * CF(0, 0.8, 0.4), STONE, MAT.Slate)
		k.part(m, V(width, 0.9, 2.6), cf * CF(0, height - 0.2, 0.5), PALE, MAT.Slate)
		if window then
			local glass = k.part(m, V(3.4, 10, 0.2), cf * CF(0, 15, -0.3), VIOLET, MAT.Neon)
			glass.Transparency = 0.25
			k.round(m, V(3.4, 3.4, 0.2), cf * CF(0, 20, -0.3), VIOLET, MAT.Neon).Transparency = 0.25
			for _, x in { -0.9, 0, 0.9 } do
				k.part(m, V(0.22, 12.4, 0.24), cf * CF(x, 15.7, -0.5), IRON, MAT.Metal)
			end
			for _, x in { -2.2, 2.2 } do
				k.part(m, V(0.9, 13, 0.9), cf * CF(x, 15.4, -0.4), PALE, MAT.Slate)
			end
			k.part(m, V(5.4, 0.9, 1.2), cf * CF(0, 9.3, -0.5), PALE, MAT.Slate)
		end
	end)
end

function Pieces.banner(k, cf: CFrame, width: number, height: number, cloth: Color3)
	return k.piece("Banner", "Props", cf, function(m)
		-- sculpted banners come in purple and crimson; the blue pair is built from parts
		local woven = if cloth == PURPLE then "banner" elseif cloth == CRIMSON then "redbanner" else nil
		if woven and k.mesh(m, woven, cf, V(width / 6, height / 15, width / 6)) then
			return
		end
		-- the origin is the middle of the rail it hangs from
		k.part(m, V(width + 1.2, 0.35, 0.4), cf, IRON, MAT.Metal)
		for _, x in { -1, 1 } do
			k.round(m, V(0.6, 0.6, 0.6), cf * CF(x * (width / 2 + 0.7), 0, 0), GOLD, MAT.Metal)
			k.part(m, V(0.22, height - 1, 0.24), cf * CF(x * width / 2, -(height - 1) / 2, 0), GOLD, MAT.Metal)
			k.part(m, V(width * 0.56, 0.24, 0.24), cf * CF(x * width / 4, -height + 0.3, 0) * A(0, 0, x * 0.66), GOLD, MAT.Metal)
		end
		k.part(m, V(width, height - 1.2, 0.14), cf * CF(0, -(height - 1.2) / 2, 0.02), cloth, MAT.Fabric)
		k.part(m, V(width * 0.66, width * 0.66, 0.14), cf * CF(0, -height + 1.2, 0.03) * A(0, 0, pi / 4), cloth, MAT.Fabric)
		emblem(k, m, cf * CF(0, -height * 0.42, -0.14), width * 0.62, GOLD)
	end)
end

function Pieces.hanginglantern(k, top: Vector3, drop: number, lit: boolean?)
	local cf = CF(top - V(0, drop + 2.4, 0))
	return k.piece("HangingLantern", "Lights", cf, function(m)
		lantern(k, m, cf, lit)
		chain(k, m, (cf * CF(0, 2.5, 0)).Position, top)
	end)
end

function Pieces.walllantern(k, cf: CFrame, lit: boolean?)
	return k.piece("WallLantern", "Lights", cf, function(m)
		k.part(m, V(0.5, 0.5, 1.8), cf * CF(0, 2.6, 0.8), IRON, MAT.Metal)
		lantern(k, m, cf * CF(0, 0, -0.2), lit)
	end)
end

function Pieces.brazier(k, cf: CFrame, lit: boolean?)
	return k.piece("Brazier", "Lights", cf, function(m)
		local sculpt = k.mesh(m, "brazier", cf)
		if sculpt then
			k.core(m, V(3, 3, 3), cf * CF(0, 1.5, 0))
			Charm.motes(m, (cf * CF(0, 4.4, 0)).Position, V(1.4, 0.4, 1.4), AMBER, 9, 3, 0.7, 1.6, FIRE)
			local heart = sculpt:FindFirstChild("heart_glow")
			if lit and heart then
				Kit.light(heart, AMBER, 20, 1.2)
			end
			return
		end
		k.part(m, V(3, 2.4, 3), cf * CF(0, 1.2, 0), STONE, MAT.Cobblestone, true)
		k.part(m, V(3.6, 0.5, 3.6), cf * CF(0, 2.6, 0), PALE, MAT.Slate)
		k.part(m, V(3.6, 0.6, 3.6), cf * CF(0, 0.3, 0), DARK, MAT.Slate)
		brazierFire(k, m, cf * CF(0, 2.9, 0), lit)
	end)
end

function Pieces.crystal(k, cf: CFrame, lit: boolean?)
	return k.piece("CrystalPedestal", "Lights", cf, function(m)
		local sculpt = k.mesh(m, "crystals", cf)
		if sculpt then
			k.core(m, V(3.4, 2.7, 3.4), cf * CF(0, 1.35, 0))
			local shard = sculpt:FindFirstChild("light_crystal")
			if lit and shard then
				Kit.light(shard, VIOLET, 18, 1.1)
			end
			return
		end
		k.part(m, V(3.4, 2.2, 3.4), cf * CF(0, 1.1, 0), STONE, MAT.Cobblestone, true)
		k.part(m, V(4, 0.5, 4), cf * CF(0, 2.4, 0), PALE, MAT.Slate)
		k.part(m, V(4, 0.6, 4), cf * CF(0, 0.3, 0), DARK, MAT.Slate)
		crystal(k, m, cf * CF(0, 2.6, 0), 1.1, CRYSTAL, lit)
	end)
end

function Pieces.arch(k, cf: CFrame, span: number, rise: number)
	return k.piece("Arch", "Walls", cf, function(m)
		local r = span / 2
		if k.mesh(m, "arch", cf, V(span / 14, rise / 14, 1)) then
			for _, side in { -1, 1 } do
				k.core(m, V(3, rise, 3.4), cf * CF(side * (r + 0.3 * span / 14), rise / 2, 0), true)
			end
			return
		end
		for _, side in { -1, 1 } do
			local y = 0
			while y < rise - 0.1 do
				local tall = math.min(2.8, rise - y)
				k.part(m, V(3, tall - 0.1, 3.4), cf * CF(side * (r + 0.2), y + tall / 2, 0), k.shade(STONE, 0.06), MAT.Slate, true)
				y += tall
			end
			k.part(m, V(3.8, 0.8, 4), cf * CF(side * (r + 0.2), rise, 0), GOLD, MAT.Metal)
			k.part(m, V(4, 1.4, 4.2), cf * CF(side * (r + 0.2), 0.7, 0), DARK, MAT.Slate)
		end
		for i = 0, 8 do
			local a = pi * (i + 0.5) / 9
			local at = cf * CF(cos(a) * (r + 0.2), rise + sin(a) * (r * 0.62) + 0.6, 0) * A(0, 0, math.atan2(cos(a) * 0.62, -sin(a)))
			k.part(m, V(pi * r * 0.8 / 9 + 0.7, 2.4, 3.2), at, if i == 4 then PALE else k.shade(STONE, 0.06), MAT.Slate)
		end
		emblem(k, m, cf * CF(0, rise + r * 0.62 + 0.6, -1.68), 2.1, GOLD)
	end)
end

function Pieces.chandelier(k, cf: CFrame, radius: number, hang: number, lit: boolean?)
	return k.piece("Chandelier", "Lights", cf, function(m)
		-- its chains run on up into the roof
		local sculpt = k.mesh(m, "chandelier", cf, Vector3.one * (radius / 5.5))
		if sculpt then
			local lamp = sculpt:FindFirstChild("lamp_glow")
			if lit and lamp then
				Kit.light(lamp, AMBER, 40, 1.4)
			end
			return
		end
		for i = 0, 17 do
			local a = i / 18 * pi * 2
			k.part(m, V(radius * 0.36, 0.5, 0.45), cf * CF(cos(a) * radius, 4.4, sin(a) * radius) * A(0, -a - pi / 2, 0), if i % 3 == 0 then GOLD else IRON, MAT.Metal)
		end
		for i = 0, 2 do
			local a = i / 3 * pi * 2 + pi / 2
			local rim = (cf * CF(cos(a) * radius, 4.4, sin(a) * radius)).Position
			chain(k, m, rim, (cf * CF(0, 4.4 + hang, 0)).Position)
			bell(k, m, CF((cf * CF(cos(a) * radius, 1.7, sin(a) * radius)).Position), 1.9)
			chain(k, m, rim, rim - V(0, 0.7, 0))
		end
		chain(k, m, (cf * CF(0, 4.4 + hang, 0)).Position, (cf * CF(0, 5.2, 0)).Position)
		bell(k, m, cf, 4.6)
		if lit then
			local glow = k.round(m, V(1, 1, 1), cf * CF(0, -0.6, 0), AMBER, MAT.Neon)
			Kit.light(glow, AMBER, 40, 1.4)
		end
	end)
end

-- The floor mark in the middle of an arena.
function Pieces.medallion(k, cf: CFrame, radius: number, color: Color3, glow: boolean?)
	return k.piece("Medallion", "Floor", cf, function(m)
		local mat = if glow then MAT.Neon else MAT.Metal
		local color = color:Lerp(DARK, 0.42)
		local function ring(r: number, width: number, pieces: number)
			for i = 0, pieces - 1 do
				local a = i / pieces * pi * 2
				k.part(m, V(2 * pi * r / pieces + 0.15, 0.1, width), cf * CF(cos(a) * r, 0.12, sin(a) * r) * A(0, -a - pi / 2, 0), color, mat)
			end
		end
		ring(radius, 0.7, 36)
		ring(radius * 0.72, 0.35, 30)
		for i = 0, 7 do
			local a = i / 8 * pi * 2
			local from = radius * 0.72
			k.part(m, V(radius * 0.28, 0.1, 0.35), cf * CF(cos(a) * (from + radius * 0.14), 0.12, sin(a) * (from + radius * 0.14)) * A(0, -a, 0), color, mat)
			k.part(m, V(1.3, 0.12, 1.3), cf * CF(cos(a) * radius, 0.12, sin(a) * radius) * A(0, -a + pi / 4, 0), color, mat)
		end
		-- the bell lies along the way you walk in, so it reads from the door
		emblem(k, m, cf * CF(0, 0.11, 0) * EAST * A(pi / 2, 0, 0) * A(0, 0, pi), radius * 0.95, color, glow)
	end)
end

function Pieces.statue(k, cf: CFrame)
	return k.piece("GuardStatue", "Props", cf, function(m)
		if k.mesh(m, "statue", cf) then
			k.core(m, V(5, 2.2, 5), cf * CF(0, 1.1, 0))
			k.core(m, V(3.4, 8, 2.4), cf * CF(0, 6.2, 0))
			return
		end
		k.part(m, V(5, 1.6, 5), cf * CF(0, 0.8, 0), DARK, MAT.Slate, true)
		k.part(m, V(4.2, 0.7, 4.2), cf * CF(0, 1.9, 0), PALE, MAT.Slate)
		for _, x in { -0.8, 0.8 } do
			k.part(m, V(1.2, 3, 1.5), cf * CF(x, 3.8, 0), STONE, MAT.Slate)
		end
		k.part(m, V(3.2, 3, 2), cf * CF(0, 6.7, 0), STONE, MAT.Slate, true)
		k.part(m, V(3.5, 0.35, 2.2), cf * CF(0, 5.5, 0), PALE, MAT.Slate)
		for _, x in { -2.1, 2.1 } do
			k.part(m, V(1.6, 1.3, 2.2), cf * CF(x, 7.9, 0), PALE, MAT.Slate)
			k.part(m, V(0.9, 2.6, 1), cf * CF(x * 0.95, 6, -0.3), STONE, MAT.Slate)
		end
		k.part(m, V(1.7, 1.7, 1.7), cf * CF(0, 9.2, 0), STONE, MAT.Slate)
		k.part(m, V(1.9, 0.4, 1.9), cf * CF(0, 10.1, 0), PALE, MAT.Slate)
		k.part(m, V(1.3, 0.25, 0.2), cf * CF(0, 9.3, -0.9), C(30, 24, 40))
		k.part(m, V(0.5, 6.4, 0.3), cf * CF(0, 5, -1.4), PALE, MAT.Metal)
		k.part(m, V(2, 0.4, 0.5), cf * CF(0, 7.4, -1.4), GOLD, MAT.Metal)
	end)
end

function Pieces.rubble(k, cf: CFrame, size: number)
	return k.piece("Rubble", "Props", cf, function(m)
		for _ = 1, 4 do
			local s = k.rng:NextNumber(0.6, 1.8) * size
			k.part(m, V(s, s * 0.7, s * 0.9), cf * CF(k.rng:NextNumber(-2, 2) * size, s * 0.25, k.rng:NextNumber(-1.2, 1.2) * size) * A(k.rng:NextNumber(-0.4, 0.4), k.rng:NextNumber(0, 3), k.rng:NextNumber(-0.4, 0.4)), k.shade(STONE, 0.08), MAT.Slate)
		end
	end)
end

function Pieces.stores(k, cf: CFrame)
	return k.piece("Stores", "Props", cf, function(m)
		k.part(m, V(2.6, 2.6, 2.6), cf * CF(0, 1.3, 0) * A(0, 0.2, 0), WOOD, MAT.WoodPlanks, true)
		for _, y in { 0.3, 2.3 } do
			k.part(m, V(2.75, 0.3, 2.75), cf * CF(0, y, 0) * A(0, 0.2, 0), IRON, MAT.Metal)
		end
		k.drum(m, 2.4, 2, cf * CF(2.7, 1.2, 0.4), WOOD, MAT.WoodPlanks)
		k.drum(m, 0.25, 2.12, cf * CF(2.7, 0.6, 0.4), IRON, MAT.Metal)
		k.drum(m, 0.25, 2.12, cf * CF(2.7, 1.8, 0.4), IRON, MAT.Metal)
	end)
end

-- Iron bars with the bell on them, `width` across. Returns its parts, so it can be opened.
function Pieces.gate(k, cf: CFrame, width: number, height: number): { BasePart }
	local parts: { BasePart } = {}
	local model = k.piece("Gate", "Gates", cf, function(m)
		if k.mesh(m, "gate", cf, V(width / 14, height / 16, 1)) then
			-- thick enough to cover the bell that stands proud of the bars
			k.core(m, V(width, height, 2.4), cf * CF(0, height / 2, 0), true)
			return
		end
		for x = -width / 2 + 0.6, width / 2 - 0.4, 1.8 do
			k.part(m, V(0.5, height, 0.5), cf * CF(x, height / 2, 0), IRON, MAT.Metal, true)
			k.part(m, V(0.55, 0.55, 0.55), cf * CF(x, height + 0.3, 0) * A(0, 0, pi / 4), GOLD, MAT.Metal)
		end
		for _, y in { 1.6, height - 3 } do
			k.part(m, V(width, 0.6, 0.7), cf * CF(0, y, 0), GOLD, MAT.Metal, true)
		end
		for _, z in { -0.5, 0.5 } do
			local face = if z < 0 then NORTH else SOUTH
			k.round(m, V(4.2, 4.2, 0.4), cf * CF(0, height * 0.52, z), IRON, MAT.Metal)
			emblem(k, m, cf * CF(0, height * 0.52, z * 1.6) * face, 3, GOLD)
		end
	end)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	return parts
end

---------------------------------------------------------------- floor and edges
-- A walkable slab with its top at y = 0: big flagstones, a few cracked, gold lines set in.
local function floor(k, x0: number, x1: number, z0: number, z1: number)
	local f = k.group("Floor")
	k.part(f, V(x1 - x0, 2, z1 - z0), k.at((x0 + x1) / 2, -1, (z0 + z1) / 2), DARK, MAT.Cobblestone, true)
	local art = ReplicatedStorage:FindFirstChild("ArtKit")
	if art and art:FindFirstChild("crypt_floortile") then
		local along = math.max(1, math.floor((x1 - x0) / 14 + 0.5))
		local across = math.max(1, math.floor((z1 - z0) / 14 + 0.5))
		local w, d = (x1 - x0) / along, (z1 - z0) / across
		for i = 1, along do
			for j = 1, across do
				k.mesh(f, "floortile", k.at(x0 + (i - 0.5) * w, 0.1, z0 + (j - 0.5) * d), V(w / 14, 1, d / 14))
			end
		end
		return
	end
	local across = math.max(1, math.floor((z1 - z0) / 7 + 0.5))
	local along = math.max(1, math.floor((x1 - x0) / 7 + 0.5))
	local w, d = (x1 - x0) / along, (z1 - z0) / across
	for i = 0, along - 1 do
		for j = 0, across - 1 do
			local at = k.at(x0 + (i + 0.5) * w, 0.02 + k.rng:NextNumber(0, 0.02), z0 + (j + 0.5) * d)
			k.part(f, V(w - 0.3, 0.1, d - 0.3), at, k.shade(FLOOR, 0.035), MAT.Slate)
			if k.rng:NextNumber() < 0.14 then -- a crack
				local turn = k.rng:NextNumber(0, 3)
				k.part(f, V(w * 0.6, 0.02, 0.12), at * CF(0, 0.06, 0) * A(0, turn, 0), DARK)
				k.part(f, V(w * 0.25, 0.02, 0.1), at * CF(0.6, 0.06, 0.6) * A(0, turn + 0.8, 0), DARK)
			end
		end
	end
	for _, z in { z0 + 3.2, z1 - 3.2 } do
		k.part(f, V(x1 - x0 - 1, 0.1, 0.5), k.at((x0 + x1) / 2, 0.08, z), INLAY, MAT.Metal)
	end
end

-- The low edge of the floor, with an unseen wall above it so nobody is knocked over.
local function edge(k, x0: number, z0: number, x1: number, z1: number, height: number)
	local from, to = k.p(x0, 0, z0), k.p(x1, 0, z1)
	local length = (to - from).Magnitude
	local cf = CFrame.lookAt((from + to) / 2, to)
	local f = k.group("Walls")
	k.part(f, V(2, height, length), cf * CF(0, height / 2, 0), DARK, MAT.Cobblestone, true)
	k.part(f, V(2.5, 0.5, length), cf * CF(0, height + 0.25, 0), PALE, MAT.Slate)
	local stop = k.part(f, V(1, 30, length), cf * CF(0, 15, 0), STONE, MAT.SmoothPlastic, true)
	stop.Name = "Stop"
	stop.Transparency = 1
	stop.CanQuery = false
	stop.CastShadow = false
end

---------------------------------------------------------------- the rooms
local WALL, THRONE = 30, 36 -- how high the halls and the throne room stand

-- One long side: wall panels, pillars between them, banners, lanterns, braziers and crystals.
local function side(k, x0: number, x1: number, z: number, cloth: Color3, lit: boolean?, height: number)
	local face = if z < 0 then SOUTH else NORTH
	local inward = if z < 0 then 1 else -1
	local bays = math.max(1, math.floor((x1 - x0) / 14 + 0.5))
	local w = (x1 - x0) / bays
	for i = 0, bays - 1 do
		local x = x0 + (i + 0.5) * w
		local window = i % 3 == 1
		Pieces.wall(k, k.at(x, 0, z + 1.4 * -inward, face), w, height, window)
		if not window then
			Pieces.banner(k, k.at(x, 21, z + 0.1 * -inward + 0.4 * inward, face), 5, 13, cloth)
		end
		if i % 2 == 0 then
			Pieces.walllantern(k, k.at(x - w / 2 + 2.4, 6.4, z + 0.2 * inward, face), lit and i % 4 == 0)
		end
		if i % 2 == 0 then
			Pieces.brazier(k, k.at(x, 0, z + 3.4 * inward), lit and i % 4 == 0)
		else
			Pieces.crystal(k, k.at(x, 0, z + 3.4 * inward), lit)
		end
	end
	for i = 0, bays do
		local x = x0 + i * w
		Pieces.pillar(k, k.at(x, 0, z + 0.6 * inward), height + 1, false)
	end
end

-- A timber truss just under the roof.
local function beams(k, x: number, half: number, height: number)
	local f = k.group("Roof")
	k.part(f, V(1.4, 1.5, half * 2 + 3), k.at(x, height - 4.2, 0), WOOD, MAT.Wood)
	local slope = math.atan(4.4 / half)
	for _, s in { -1, 1 } do
		k.part(f, V(1.1, 1.1, half / cos(slope)), k.at(x, height - 1.8, s * half / 2) * A(s * slope, 0, 0), WOOD, MAT.Wood)
		k.part(f, V(1, 1, 7), k.at(x, height - 6.4, s * (half - 2.6)) * A(s * 0.75, 0, 0), WOOD, MAT.Wood)
	end
	k.part(f, V(1, 5, 1), k.at(x, height - 1.6, 0), WOOD, MAT.Wood)
	k.part(f, V(1.7, 0.5, 1.7), k.at(x, height - 4.2, 0), GOLD, MAT.Metal)
end

-- The stone roof over a room. It is solid, so the camera stays under it.
local function ceiling(k, x0: number, x1: number, half: number, height: number)
	local f = k.group("Roof")
	local long, mid = x1 - x0, (x0 + x1) / 2
	local slab = k.part(f, V(long, 2, half * 2), k.at(mid, height + 2, 0), DARK, MAT.Slate, true)
	slab.CastShadow = false
	for _, z in { -half * 0.5, 0, half * 0.5 } do
		k.part(f, V(long, 0.7, 1.6), k.at(mid, height + 0.7, z), STONE, MAT.Slate)
	end
	local ribs = math.max(1, math.floor(long / 16 + 0.5))
	for i = 0, ribs do
		local x = x0 + i * long / ribs
		k.part(f, V(1.8, 0.9, half * 2), k.at(x, height + 0.6, 0), STONE, MAT.Slate)
	end
end

-- Stonework filling the way above an arch, up to the roof.
local function header(k, x: number, width: number, from: number, to: number)
	if to - from < 0.5 then
		return
	end
	local f = k.group("Walls")
	k.part(f, V(2.6, to - from, width), k.at(x, (from + to) / 2, 0), DARK, MAT.Cobblestone, true)
	for y = from + 1.2, to - 1, 2.1 do
		for z = -width / 2 + 2.4, width / 2 - 2, 4.8 do
			if k.rng:NextNumber() < 0.5 then
				k.part(f, V(3, 1.8, 4.4), k.at(x, y, z), k.shade(STONE, 0.06), MAT.Slate)
			end
		end
	end
	k.part(f, V(3.2, 0.8, width), k.at(x, from + 0.4, 0), PALE, MAT.Slate)
end

local function vines(k, at: Vector3, length: number)
	local f = k.group("Props")
	k.part(f, V(0.1, length, 0.1), CF(at - V(0, length / 2, 0)), C(92, 112, 62), MAT.Grass)
	for y = 0.5, length, 1.1 do
		k.part(f, V(0.7, 0.5, 0.12), CF(at - V(0, y, 0)) * A(0.3, y * 2.1, 0.5), C(120, 150, 70), MAT.Grass)
	end
end

local function hallRoom(k, x0: number, x1: number, mid: number, cloth: Color3, mark: Color3, glow: boolean)
	floor(k, x0, x1, -28, 28)
	for _, s in { -1, 1 } do
		edge(k, x0 + 1, s * 29, x1, s * 29, 1.6)
		side(k, x0 + 1, x1 - 1, s * 30, cloth, true, WALL)
	end
	Pieces.medallion(k, k.at(mid, 0, 0), 14, mark, glow)
	for _, z in { -18, 18 } do
		Pieces.hanginglantern(k, k.p(mid - 14, WALL + 1, z), WALL - 20, false)
		Pieces.hanginglantern(k, k.p(mid + 14, WALL + 1, z), WALL - 20, false)
	end
	for _, x in { mid - 20, mid, mid + 20 } do
		beams(k, x, 30, WALL)
		vines(k, k.p(x, WALL + 1, -27), 10)
		vines(k, k.p(x, WALL + 1, 26), 13)
	end
end

local function build(folder: Instance, origin: Vector3, rng: Random, arena)
	local k = builder(folder, origin, rng)

	-- Entrance and Arena 1: the Forgotten Guard
	hallRoom(k, -12, 70, 38, PURPLE, INLAY, false)
	edge(k, -10, -28, -10, 28, 1.5)
	Pieces.wall(k, k.at(-12.6, 0, 0, EAST), 68, WALL, false)
	Pieces.arch(k, k.at(-11.4, 0, 0, EAST), 10, 12)
	k.part(k.group("Gates"), V(10, 16, 0.6), k.at(-11.6, 8, 0, EAST), C(40, 30, 60), MAT.SmoothPlastic)
	Pieces.banner(k, k.at(-11, 22, -16, EAST), 6, 15, BLUE)
	Pieces.banner(k, k.at(-11, 22, 16, EAST), 6, 15, BLUE)
	for _, z in { -13, 13 } do
		Pieces.statue(k, k.at(65, 0, z, WEST))
	end
	Pieces.rubble(k, k.at(20, 0, -24), 1)
	Pieces.rubble(k, k.at(54, 0, 24), 0.8)
	Pieces.pillar(k, k.at(10, 0, 23), WALL, true)
	Pieces.stores(k, k.at(4, 0, -22))
	Pieces.chandelier(k, k.at(38, 19, 0), 5.5, WALL + 1 - 19 - 4.4, true)

	-- the way out of Arena 1
	for _, v in { { 70, 14, 14 }, { 104, 14, 14 }, { 160, 20, 16 }, { 166, 20, 16 } } do
		local x, span, rise = v[1], v[2], v[3]
		Pieces.arch(k, k.at(x, 0, 0, WEST), span, rise)
		header(k, x, span + 5, rise + span / 2 * 0.62 + 1.4, (if x == 166 then THRONE else WALL) + 1)
	end
	for _, s in { -1, 1 } do
		edge(k, 70, s * 7, 70, s * 29, 3)
		edge(k, 104, s * 7, 104, s * 29, 3)
		Pieces.wall(k, k.at(71.4, 0, s * 20.5, EAST), 25, WALL, false)
		Pieces.wall(k, k.at(102.6, 0, s * 20.5, WEST), 25, WALL, false)
		Pieces.banner(k, k.at(68.6, 21, s * 18, WEST), 5, 13, PURPLE)
		-- over the chasm the walls stand back and run down into the dark
		Pieces.wall(k, k.at(87, -36, s * 22, if s < 0 then SOUTH else NORTH), 38, WALL + 36, true)
	end

	-- the gate, the bell mechanism before it, and the stones the spirit raises
	arena.Gate = arena.segments(Pieces.gate(k, k.at(69.6, 0, 0, WEST), 14, 16))
	-- the chasm is shut in below the floors too
	for _, x in { 69.4, 104.6 } do
		k.part(k.group("Walls"), V(1, 36, 46), k.at(x, -20, 0), DARK, MAT.Cobblestone)
	end
	k.piece("Mechanism", "Props", k.at(Layout.Crypt.Socket.X, 0, -10), function(m)
		local cf = k.at(Layout.Crypt.Socket.X, 0, -10)
		k.part(m, V(3, 3, 3), cf * CF(0, 1.5, 0), STONE, MAT.Cobblestone, true)
		k.part(m, V(3.6, 0.5, 3.6), cf * CF(0, 3.2, 0), PALE, MAT.Slate)
		emblem(k, m, cf * CF(0, 1.6, -1.6), 2, GOLD, true)
		bell(k, m, cf * CF(0, 3.5, 0), 1.6)
	end)
	local ring = k.drum(k.group("Floor"), 0.15, 9, k.at(Layout.Crypt.Socket.X, 0.16, 0), AMBER, MAT.Neon)
	ring.Transparency = 0.45
	arena.SocketRing = ring
	for _, x in { 78, 87, 96 } do
		for _, z in { -7, 7 } do
			k.part(k.group("Walls"), V(2.6, 26, 2.6), k.at(x, -20, z), STONE, MAT.Cobblestone)
		end
	end
	local stones = {}
	for i = 0, 6 do
		local x = 72.4 + i * 4.9
		table.insert(stones, k.part(k.group("Floor"), V(5.2, 1.4, 12), k.at(x, -0.7, (i % 2) * 0.6 - 0.3), PALE, MAT.Slate, true))
		for _, s in { -1, 1 } do
			table.insert(stones, k.part(k.group("Floor"), V(4.6, 0.25, 0.3), k.at(x, 0.1, s * 5.6), AMBER, MAT.Neon))
		end
	end
	for _, s in { -1, 1 } do
		-- unseen rails, so the stones are safe to cross
		local rail = k.part(k.group("Walls"), V(36, 24, 1), k.at(87, 12, s * 7), STONE, MAT.SmoothPlastic, true)
		rail.Transparency, rail.CanQuery, rail.CastShadow = 1, false, false
	end
	local stop = k.part(k.group("Gates"), V(1, 24, 14), k.at(70.8, 12, 0), STONE, MAT.SmoothPlastic, true)
	stop.Transparency, stop.CanQuery = 1, false
	arena.Crossing = arena.segments(stones)
	arena.Crossing.hide()
	local raise = arena.Crossing.reveal
	arena.Crossing.reveal = function(stagger: number?)
		raise(stagger)
		task.delay(#stones * (stagger or 0.12) + 0.6, function()
			stop.CanCollide = false
		end)
	end

	-- Arena 2: the Chamber of Echoes
	hallRoom(k, 104, 160, 130, PURPLE, ECHO, false)
	for _, s in { -1, 1 } do
		edge(k, 160, s * 10, 160, s * 29, 3)
		Pieces.wall(k, k.at(158.6, 0, s * 22, WEST), 22, WALL, false)
		Pieces.banner(k, k.at(157.4, 21, s * 18, WEST), 5, 13, PURPLE)
	end
	for i, v in { { 114, 20, -16 }, { 120, 24, 14 }, { 132, 19, 18 }, { 142, 23, -12 }, { 150, 18, 16 } } do
		local at = k.p(v[1], v[2], v[3])
		k.piece("Bell", "Props", CF(at), function(m)
			bell(k, m, CF(at), 3)
			chain(k, m, at + V(0, 3.4, 0), k.p(v[1], WALL + 1, v[3]))
		end)
	end
	Pieces.chandelier(k, k.at(130, 19, 0), 5, WALL + 1 - 19 - 4.4, true)
	-- the Echo Bell that opens the last door
	local echo = k.piece("EchoBell", "Props", k.at(152, 0, -15), function(m)
		local cf = k.at(152, 0, -15)
		k.part(m, V(4, 1.2, 4), cf * CF(0, 0.6, 0), DARK, MAT.Slate, true)
		k.part(m, V(2.6, 2.4, 2.6), cf * CF(0, 2.4, 0), STONE, MAT.Cobblestone, true)
		k.part(m, V(3.4, 0.5, 3.4), cf * CF(0, 3.8, 0), PALE, MAT.Slate)
		bell(k, m, cf * CF(0, 4.2, 0), 2.4)
		crystal(k, m, cf * CF(-2.4, 0, 2.4), 0.6, ECHO)
		crystal(k, m, cf * CF(-2.4, 0, -2.4), 0.6, ECHO)
	end)
	arena.EchoBell = echo:FindFirstChildWhichIsA("BasePart") :: BasePart

	-- the passage and the last door
	floor(k, 160, 166, -10, 10)
	arena.BossDoor = arena.segments(Pieces.gate(k, k.at(160.4, 0, 0, WEST), 20, 18))
	local shut = k.part(k.group("Gates"), V(1, 26, 20), k.at(160.4, 13, 0), STONE, MAT.SmoothPlastic, true)
	shut.Transparency, shut.CanQuery = 1, false
	local open = arena.BossDoor.collapse
	arena.BossDoor.collapse = function(...)
		shut.CanCollide = false
		return open(...)
	end

	-- the throne: the Bellkeeper's ground
	floor(k, 166, 250, -38, 38)
	for _, s in { -1, 1 } do
		edge(k, 160, s * 10, 166, s * 10, 9)
		Pieces.wall(k, k.at(163, 0, s * 11.6, if s < 0 then SOUTH else NORTH), 7, WALL, false)
		edge(k, 166, s * 10, 166, s * 39, 3)
		edge(k, 166, s * 39, 249, s * 39, 1.6)
		side(k, 167, 249, s * 40, CRIMSON, true, THRONE)
		Pieces.wall(k, k.at(164.6, 0, s * 27, EAST), 32, THRONE, false)
		Pieces.banner(k, k.at(166.8, 24, s * 24, EAST), 6, 15, CRIMSON)
	end
	edge(k, 249.2, -39, 249.2, 39, 1.5)
	Pieces.wall(k, k.at(250.6, 0, 0, WEST), 90, THRONE, false)
	Pieces.medallion(k, k.at(204, 0, 0), 20, INLAY, false)
	Pieces.chandelier(k, k.at(204, 22, 0), 7.5, THRONE + 1 - 22 - 4.4, true)
	for _, x in { 182, 204, 226 } do
		beams(k, x, 40, THRONE)
		vines(k, k.p(x, THRONE + 1, -37), 12)
		vines(k, k.p(x, THRONE + 1, 36), 16)
	end
	for _, z in { -26, 26 } do
		for _, x in { 188, 220 } do
			Pieces.hanginglantern(k, k.p(x, THRONE + 1, z), THRONE - 24, false)
		end
	end
	-- steps, carpet and throne, behind where the chest appears
	k.piece("Throne", "Props", k.at(244, 0, 0, WEST), function(m)
		local cf = k.at(244, 0, 0, WEST)
		if k.mesh(m, "throne", cf) then
			for i = 0, 3 do
				k.core(m, V(20 - i * 2, 0.8, 7 - i * 1.3), cf * CF(0, 0.4 + i * 0.8, -1.2 + i * 0.65))
			end
			k.core(m, V(5, 1.2, 3.4), cf * CF(0, 3.8, 1.6))
			return
		end
		for i = 0, 3 do
			k.part(m, V(20 - i * 2, 0.8, 7 - i * 1.3), cf * CF(0, 0.4 + i * 0.8, -1.2 + i * 0.65), if i % 2 == 0 then STONE else PALE, MAT.Slate, true)
			k.part(m, V(5, 0.12, 1.3), cf * CF(0, 0.86 + i * 0.8, -4.1 + i * 1.3), CRIMSON, MAT.Fabric)
		end
		k.part(m, V(5, 1.2, 3.4), cf * CF(0, 3.8, 1.6), WOOD, MAT.Wood, true)
		k.part(m, V(5.6, 9, 1), cf * CF(0, 7.6, 3.4), CRIMSON, MAT.Fabric)
		for _, x in { -3.1, 3.1 } do
			k.part(m, V(0.9, 10.4, 1.2), cf * CF(x, 8, 3.4), GOLD, MAT.Metal)
			k.part(m, V(0.9, 2.2, 3.4), cf * CF(x * 0.9, 4.6, 1.6), GOLD, MAT.Metal)
		end
		k.part(m, V(4.4, 4.4, 0.9), cf * CF(0, 12.2, 3.4) * A(0, 0, pi / 4), GOLD, MAT.Metal)
		emblem(k, m, cf * CF(0, 12.2, 2.8), 3.2, C(255, 214, 120), true)
	end)
	Pieces.banner(k, k.at(248.4, 33, 0, WEST), 9, 21, CRIMSON)
	for _, z in { -13, 13 } do
		Pieces.brazier(k, k.at(240, 0, z), true)
	end
	for _, z in { -30, 30 } do
		Pieces.crystal(k, k.at(244, 0, z), true)
		Pieces.statue(k, k.at(243, 0, z * 0.72, WEST))
	end

	-- the chest, out of sight until the boss falls
	local chest = {}
	local base = k.at(Layout.Crypt.Chest.X, 0, 0, WEST)
	local function box(size: Vector3, offset: Vector3, color: Color3, mat: Enum.Material, shape: Enum.PartType?): Part
		local part = k.part(k.group("Props"), size, base * CF(offset), color, mat, true, shape)
		table.insert(chest, part)
		return part
	end
	local body: BasePart
	local sculpt = k.mesh(k.group("Props"), "chest", base)
	if sculpt then
		for _, part in sculpt:GetChildren() do
			table.insert(chest, part)
		end
		body = box(V(6, 4.6, 4), V(0, 2.3, 0), PURPLE, MAT.WoodPlanks)
		body.Transparency, body.CastShadow = 1, false
	else
		body = box(V(6, 3.2, 4), V(0, 1.6, 0), PURPLE, MAT.WoodPlanks)
		box(V(6, 3.6, 3.6), V(0, 3.4, 0), PURPLE, MAT.WoodPlanks, Enum.PartType.Cylinder)
		for _, x in { -2.6, 2.6 } do
			box(V(0.6, 3.4, 4.2), V(x, 1.6, 0), GOLD, MAT.Metal)
			box(V(0.6, 3.9, 3.9), V(x, 3.4, 0), GOLD, MAT.Metal, Enum.PartType.Cylinder)
		end
		box(V(6.2, 0.5, 4.2), V(0, 3.1, 0), GOLD, MAT.Metal)
		box(V(1.5, 1.8, 0.3), V(0, 2.7, -2.1), GOLD, MAT.Metal)
		box(V(0.6, 0.8, 0.2), V(0, 2.6, -2.3), AMBER, MAT.Neon)
	end
	arena.ChestPart = body
	arena.Chest = arena.segments(chest)
	arena.Chest.hide()

	-- the roof, hall by hall
	ceiling(k, -14, 70, 34, WALL)
	ceiling(k, 70, 104, 25, WALL)
	ceiling(k, 104, 160, 34, WALL)
	ceiling(k, 160, 166, 14, WALL)
	ceiling(k, 164, 253, 45, THRONE)

	-- motes in the air, and what glimmers far below
	for _, v in { { 38, 0 }, { 130, 0 }, { 204, 0 } } do
		Charm.motes(folder, k.p(v[1], 6, v[2]), V(40, 10, 40), C(214, 170, 255), 6, 0.6, 5, 0.3)
	end
	local sheet = k.part(k.group("Floor"), V(60, 0.4, 130), k.at(87, -34, 0), C(70, 56, 150), MAT.Glass)
	sheet.Transparency = 0.35
end

Crypt.Build = build

return Crypt
