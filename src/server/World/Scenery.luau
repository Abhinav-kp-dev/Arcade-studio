-- Low-poly props: trees, rocks, houses, lamps, lanterns, fences.
local Kit = require(script.Parent.Kit)

local Scenery = {}

local WOOD = Color3.fromRGB(104, 72, 48)
local DARKWOOD = Color3.fromRGB(70, 48, 36)
local STONE = Color3.fromRGB(122, 122, 134)
local WARM = Color3.fromRGB(255, 186, 96)

function Scenery.pine(parent, pos: Vector3, scale: number, rng: Random)
	local green = Color3.fromRGB(38 + rng:NextInteger(0, 18), 84 + rng:NextInteger(0, 26), 68)
	Kit.pillar(parent, pos + Vector3.new(0, 2 * scale, 0), 4 * scale, 1.2 * scale, DARKWOOD, Enum.Material.Wood)
	local turn = rng:NextNumber(0, 6)
	for i = 0, 3 do
		local w = (7 - i * 1.6) * scale
		local leaves = Kit.part(parent, {
			size = Vector3.new(w, 1.9 * scale, w),
			cf = CFrame.new(pos + Vector3.new(0, (4 + i * 1.8) * scale, 0)) * CFrame.Angles(0, turn + i * 0.6, 0),
			color = green:Lerp(Color3.fromRGB(120, 160, 130), i * 0.08),
			mat = Enum.Material.Grass,
			collide = false,
		})
		leaves:AddTag("Foliage")
	end
end

function Scenery.roundTree(parent, pos: Vector3, scale: number, rng: Random)
	Kit.pillar(parent, pos + Vector3.new(0, 3 * scale, 0), 6 * scale, 1.4 * scale, WOOD, Enum.Material.Wood)
	local base = Color3.fromRGB(70 + rng:NextInteger(0, 30), 122, 66)
	for _, o in { Vector3.new(0, 8, 0), Vector3.new(2.2, 6.8, 0.6), Vector3.new(-2, 7, -1), Vector3.new(0.4, 7, 2.2) } do
		local d = rng:NextNumber(3.6, 5.2) * scale
		local leaves = Kit.part(parent, { shape = Enum.PartType.Ball, size = Vector3.new(d, d, d), pos = pos + o * scale, color = base, mat = Enum.Material.Grass, collide = false })
		leaves:AddTag("Foliage")
	end
end

function Scenery.rock(parent, pos: Vector3, scale: number, rng: Random)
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

-- A hanging lantern on a post. Returns a function that lights or dims it.
function Scenery.lantern(parent, pos: Vector3, lit: boolean): (boolean) -> ()
	Kit.pillar(parent, pos + Vector3.new(0, 3, 0), 6, 0.5, DARKWOOD, Enum.Material.Wood)
	Kit.part(parent, { size = Vector3.new(2, 0.35, 0.35), pos = pos + Vector3.new(0.8, 5.9, 0), color = DARKWOOD, mat = Enum.Material.Wood })
	local glass = Kit.part(parent, { name = "Glass", size = Vector3.new(1, 1.3, 1), pos = pos + Vector3.new(1.6, 4.8, 0), color = WARM, mat = Enum.Material.Neon, collide = false })
	Kit.part(parent, { size = Vector3.new(1.4, 0.3, 1.4), pos = pos + Vector3.new(1.6, 5.6, 0), color = DARKWOOD, mat = Enum.Material.Metal, collide = false })
	Kit.part(parent, { size = Vector3.new(1.2, 0.2, 1.2), pos = pos + Vector3.new(1.6, 4.05, 0), color = DARKWOOD, mat = Enum.Material.Metal, collide = false })
	local light = Kit.light(glass, WARM, 18, 0.8)
	local function set(on: boolean)
		glass.Material = if on then Enum.Material.Neon else Enum.Material.Glass
		glass.Color = if on then WARM else Color3.fromRGB(74, 78, 96)
		light.Enabled = on
	end
	set(lit)
	return set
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
function Scenery.house(parent, cf: CFrame, w: number, d: number, wall: Color3, roof: Color3)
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

function Scenery.crate(parent, pos: Vector3, rng: Random)
	Kit.part(parent, { size = Vector3.new(2.2, 2.2, 2.2), cf = CFrame.new(pos + Vector3.new(0, 1.1, 0)) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0), color = Color3.fromRGB(150, 112, 70), mat = Enum.Material.WoodPlanks })
end

return Scenery
