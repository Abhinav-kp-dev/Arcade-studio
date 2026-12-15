-- One private copy of a contract's field area per run. Everything that changes during a mission
-- (collapsing log, hidden stones, ledges, bridges, lanterns) belongs to the arena object, so one
-- party can never pull the floor from under another.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Kit)
local Scenery = require(script.Parent.Scenery)
local Ground = require(script.Parent.Ground)
local Dungeons = require(script.Parent.Dungeons)
local Stage1 = require(script.Parent.Stage1)

local H = Layout.H
local C = Color3.fromRGB
local WOOD, DARK, STONE = C(128, 92, 60), C(70, 48, 36), C(132, 130, 140)

local Arenas = {}

-- Local bounding boxes of each arena, used to clear its terrain afterwards.
local EXTENT = {
	rain = { -220, 40, -110, 110 },
	marker = { -110, 110, -250, 40 },
	warden = { -20, 260, -110, 110 },
	crypt = Dungeons.Extent, archive = Dungeons.Extent, rootvault = Dungeons.Extent,
}

-- A group of parts that rises into place, falls away, or snaps hidden.
local function segments(parts: { BasePart })
	local homes = {}
	for i, part in parts do
		homes[i] = { cf = part.CFrame, alpha = part.Transparency, collide = part.CanCollide }
	end
	local token = 0
	local group = { visible = true }

	function group.hide()
		token += 1
		group.visible = false
		for i, part in parts do
			part.CFrame = homes[i].cf - Vector3.new(0, 14, 0)
			part.Transparency = 1
			part.CanCollide = false
		end
	end

	function group.reveal(stagger: number?)
		token += 1
		local mine = token
		group.visible = true
		for i, part in parts do
			task.delay((i - 1) * (stagger or 0.12), function()
				if token ~= mine or not part.Parent then
					return
				end
				part.CanCollide = homes[i].collide
				TweenService:Create(part, TweenInfo.new(0.55, Enum.EasingStyle.Back), { CFrame = homes[i].cf, Transparency = homes[i].alpha }):Play()
			end)
		end
	end

	function group.restore()
		token += 1
		group.visible = true
		for i, part in parts do
			part.CFrame = homes[i].cf
			part.Transparency = homes[i].alpha
			part.CanCollide = homes[i].collide
		end
	end

	function group.collapse()
		token += 1
		local mine = token
		group.visible = false
		for i, part in parts do
			task.delay((i - 1) * 0.08, function()
				if token ~= mine or not part.Parent then
					return
				end
				part.CanCollide = false
				TweenService:Create(part, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					CFrame = homes[i].cf * CFrame.new(0, -24, 0) * CFrame.Angles(math.rad(25), 0, math.rad(40)),
					Transparency = 1,
				}):Play()
			end)
		end
	end

	return group
end

-- Helpers bound to one arena: `p` turns a local (x, y, z) into a world position.
local function helpers(origin: Vector3)
	local function p(x: number, y: number, z: number): Vector3
		return Vector3.new(origin.X + x, H + y, origin.Z + z)
	end
	local function ground(x0, x1, z0, z1)
		Ground.plateau(origin.X + x0, origin.X + x1, H, origin.Z + z0, origin.Z + z1)
	end
	local function path(x0, x1, z0, z1)
		Ground.surface(origin.X + x0, origin.X + x1, H, origin.Z + z0, origin.Z + z1, Enum.Material.Ground)
	end
	return p, ground, path
end

local function surroundings(origin: Vector3, rng: Random, extent, avoid)
	local x0, x1, z0, z1 = table.unpack(extent)
	Ground.fill(origin.X + x0, origin.X + x1, H - 32, H - 24, origin.Z + z0, origin.Z + z1, Enum.Material.Water)
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local rx, rz = (x1 - x0) / 2 + 20, (z1 - z0) / 2 + 20
	for i = 1, 14 do
		local a = i / 14 * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local base = Vector3.new(origin.X + cx + math.cos(a) * rx, H - 34, origin.Z + cz + math.sin(a) * rz)
		if not avoid or not avoid(base - origin) then
			Ground.mountain(base, rng:NextNumber(26, 42), rng)
		end
	end
end

local function forest(folder, p, rng: Random, x0, x1, z0, z1, trees: number, tufts: number)
	-- Fewer, bigger trees, kept apart from each other.
	local placed = {}
	for _ = 1, trees * 3 do
		if #placed >= math.ceil(trees * 0.6) then
			break
		end
		local x, z = rng:NextNumber(x0, x1), rng:NextNumber(z0, z1)
		local free = true
		for _, other in placed do
			if (x - other.X) ^ 2 + (z - other.Y) ^ 2 < 11 ^ 2 then
				free = false
				break
			end
		end
		if free then
			table.insert(placed, Vector2.new(x, z))
			Scenery.greatTree(folder, p(x, 0, z), rng:NextNumber(0.58, 0.72), rng, if #placed % 4 == 1 then Vector3.new(0, 0, if z > 0 then -1 else 1) else nil)
		end
	end
	-- Young trees between the old ones, then ferns, bushes and grass on the floor.
	for _ = 1, math.ceil(trees * 0.65) do
		Scenery.youngTree(folder, p(rng:NextNumber(x0, x1), 0, rng:NextNumber(z0, z1)), rng:NextNumber(0.5, 0.8), rng)
	end
	for i = 1, tufts do
		local pos = p(rng:NextNumber(x0, x1), 0, rng:NextNumber(z0, z1))
		if i % 3 == 0 then
			Scenery.fern(folder, pos, rng:NextNumber(0.7, 1.3), rng)
		elseif i % 7 == 0 then
			Scenery.bush(folder, pos, rng:NextNumber(0.6, 1), rng)
		else
			Scenery.tuft(folder, pos, rng)
		end
	end
end

local builders = {}

function builders.rain(folder: Instance, origin: Vector3, rng: Random, arena)
	local p, ground, path = helpers(origin)
	ground(-72, -28, -28, 28)
	ground(-152, -104, -36, 36)
	path(-72, -32, -4, 4)
	path(-140, -104, -4, 4)

	local logs = {}
	for i = 0, 6 do
		table.insert(logs, Kit.part(folder, { name = "Log", size = Vector3.new(5.8, 1.2, 5), pos = p(-71.8 - i * 5.4, -0.55, 0), color = DARK, mat = Enum.Material.Wood }))
	end
	arena.Log = segments(logs)

	local stones = {}
	for i, x in { -73, -79, -85, -91, -97, -103 } do
		table.insert(stones, Kit.part(folder, { name = "Stone", size = Vector3.new(6.3, 1.4, 7), pos = p(x, -0.65, if i % 2 == 0 then 1 else -1), color = C(140, 220, 230), mat = Enum.Material.Ice, alpha = 0.15 }))
	end
	arena.Stones = segments(stones)
	arena.Stones.hide()

	-- The worn lantern Flicker protects
	local L = Layout.Rain.Lantern + origin
	Kit.part(folder, { size = Vector3.new(3, 0.8, 3), pos = L + Vector3.new(0, 0.4, 0), color = STONE, mat = Enum.Material.Cobblestone })
	local worn = Kit.part(folder, { name = "WornLantern", size = Vector3.new(1.4, 1.8, 1.4), pos = L + Vector3.new(0, 1.7, 0), color = C(255, 170, 80), mat = Enum.Material.Neon })
	Kit.part(folder, { size = Vector3.new(1.9, 0.4, 1.9), pos = L + Vector3.new(0, 2.8, 0), color = DARK, mat = Enum.Material.Metal })
	Kit.light(worn, C(255, 170, 80), 22, 2)
	arena.WornLantern = worn

	Kit.pillar(folder, Layout.Rain.Socket + origin + Vector3.new(0, 0.15, -6), 0.3, 3.4, STONE, Enum.Material.Slate)

	for _, v in { { -52, 6 }, { -68, -6 }, { -112, 8 }, { -126, -10 } } do
		Scenery.lantern(folder, p(v[1], 0, v[2]), false)
	end
	forest(folder, p, rng, -68, -34, -26, -16, 9, 26)
	forest(folder, p, rng, -68, -34, 16, 26, 9, 26)
	forest(folder, p, rng, -148, -110, -34, -20, 13, 30)
	forest(folder, p, rng, -148, -110, 20, 34, 13, 30)
	forest(folder, p, rng, -151, -146, -18, 18, 5, 8)
	for _ = 1, 11 do
		Scenery.rock(folder, p(rng:NextNumber(-142, -108), 0, if rng:NextNumber() < 0.5 then rng:NextNumber(-24, -14) else rng:NextNumber(14, 24)), rng:NextNumber(0.6, 1.4), rng)
	end
	if Scenery.prop(folder, "tent", CFrame.new(p(-34, 0, 16)) * CFrame.Angles(0, math.rad(-40), 0)) then
		Scenery.solid(folder, CFrame.new(p(-34, 2.5, 16)), Vector3.new(6, 5, 6))
	end
	surroundings(origin, rng, EXTENT.rain)
end

function builders.marker(folder: Instance, origin: Vector3, rng: Random, arena)
	local p, ground, path = helpers(origin)
	ground(-36, 36, -80, -20)
	ground(-36, 36, -184, -132)
	path(-4, 4, -80, -24)
	path(-4, 4, -180, -132)

	local ledge = {}
	for i = 0, 7 do
		table.insert(ledge, Kit.part(folder, { name = "Ledge", size = Vector3.new(7, 1.4, 8), pos = p(-16 + (if i % 2 == 0 then 0 else 2), -0.65, -81 - i * 7), color = C(150, 200, 230), mat = Enum.Material.Ice, alpha = 0.12 }))
	end
	arena.Ledge = segments(ledge)
	arena.Ledge.hide()

	local planks = {}
	for i = 0, 19 do
		table.insert(planks, Kit.part(folder, { name = "Plank", size = Vector3.new(7, 0.6, 2.9), pos = p(14, -0.25, -79 - i * 2.76), color = WOOD, mat = Enum.Material.WoodPlanks }))
	end
	arena.RopeBridge = segments(planks)
	arena.RopeBridge.hide()
	for _, z in { -79, -133 } do
		for _, x in { 9.8, 18.2 } do
			Kit.pillar(folder, p(x, 2, z), 4, 0.8, DARK, Enum.Material.Wood)
		end
	end

	local B = Layout.Marker.Beacon + origin
	local beacon = Kit.part(folder, { name = "Beacon", size = Vector3.new(2.4, 5, 2.4), pos = B + Vector3.new(0, 2.5, 0), color = STONE, mat = Enum.Material.Cobblestone })
	local flame = Kit.part(folder, { shape = Enum.PartType.Ball, size = Vector3.one * 2, pos = B + Vector3.new(0, 6, 0), color = C(74, 78, 96), mat = Enum.Material.Glass, collide = false })
	local flameLight = Kit.light(flame, C(120, 190, 255), 34, 3)
	flameLight.Enabled = false
	arena.BeaconPart = beacon
	function arena.setBeacon(on: boolean)
		flame.Material = if on then Enum.Material.Neon else Enum.Material.Glass
		flame.Color = if on then C(120, 190, 255) else C(74, 78, 96)
		flameLight.Enabled = on
	end

	local S = Layout.Marker.Sign + origin
	Kit.pillar(folder, S + Vector3.new(0, 2.5, 0), 5, 0.7, DARK, Enum.Material.Wood)
	local signBoard = Kit.part(folder, { name = "ErasedSign", size = Vector3.new(6, 2.6, 0.4), cf = CFrame.new(S + Vector3.new(0, 4.6, 0.4)) * CFrame.Angles(0, 0, 0.08), color = WOOD, mat = Enum.Material.WoodPlanks })
	Kit.sign(signBoard, "// - - - -  ROAD", Enum.NormalId.Back)
	arena.SignBoard = signBoard

	for _, v in { { -7, -44 }, { 7, -62 }, { -7, -150 } } do
		Scenery.lantern(folder, p(v[1], 0, v[2]), false)
	end
	forest(folder, p, rng, -34, -23, -78, -24, 13, 24)
	forest(folder, p, rng, 23, 34, -78, -24, 13, 24)
	forest(folder, p, rng, -34, -20, -182, -134, 14, 28)
	forest(folder, p, rng, 20, 34, -182, -134, 14, 28)
	for _ = 1, 10 do
		Scenery.rock(folder, p(rng:NextNumber(-28, 28), 0, rng:NextNumber(-182, -177)), rng:NextNumber(0.7, 1.5), rng)
	end
	surroundings(origin, rng, EXTENT.marker)
end

function builders.warden(folder: Instance, origin: Vector3, rng: Random, arena)
	local p, ground, path = helpers(origin)
	ground(20, 100, -32, 32)
	ground(148, 196, -24, 24)
	path(20, 100, -4, 4)
	path(148, 184, -4, 4)

	-- Arena flagstones and broken columns
	Kit.pillar(folder, p(78, 0.06, 0), 0.12, 44, C(132, 128, 142), Enum.Material.Cobblestone).CanCollide = false
	for _, v in { { 58, -26, 9 }, { 58, 26, 6 }, { 76, -28, 5 }, { 76, 28, 10 }, { 96, 26, 8 }, { 96, -28, 7 } } do
		if not Scenery.prop(folder, "column", CFrame.new(p(v[1], 0, v[2])), v[3] / 9) then
			Kit.pillar(folder, p(v[1], v[3] / 2, v[2]), v[3], 3.2, C(150, 146, 160), Enum.Material.Cobblestone)
		end
		Scenery.solid(folder, CFrame.new(p(v[1], v[3] / 2, v[2])), Vector3.new(3.2, v[3], 3.2))
		Kit.part(folder, { size = Vector3.new(4.6, 0.6, 4.6), pos = p(v[1], 0.3, v[2]), color = C(110, 108, 122), mat = Enum.Material.Slate })
	end

	local deck = {}
	for i = 0, 11 do
		local x = 100.4 + i * 4.3
		table.insert(deck, Kit.part(folder, { name = "Bridge", size = Vector3.new(4.4, 1.2, 10), pos = p(x, -0.55, 0), color = WOOD, mat = Enum.Material.WoodPlanks }))
		for _, z in { -5.2, 5.2 } do
			table.insert(deck, Kit.part(folder, { name = "Rail", size = Vector3.new(0.5, 3, 0.5), pos = p(x, 1.5, z), color = DARK, mat = Enum.Material.Wood }))
			table.insert(deck, Kit.part(folder, { name = "Rope", size = Vector3.new(4.2, 0.25, 0.25), pos = p(x, 2.9, z), color = C(255, 208, 130), mat = Enum.Material.Neon, collide = false }))
		end
	end
	arena.OldBridge = segments(deck)
	arena.OldBridge.hide()

	arena.NearLantern = Scenery.lantern(folder, Layout.Warden.Socket + origin + Vector3.new(0, 0, -1), false)
	arena.FarLantern = Scenery.lantern(folder, Layout.Warden.Far + origin + Vector3.new(0, 0, -6), false)
	arena.FarAnchor = Kit.part(folder, { name = "FarAnchor", size = Vector3.new(3, 3, 3), pos = Layout.Warden.Far + origin + Vector3.new(0, 1.5, 0), color = STONE, mat = Enum.Material.Cobblestone })
	for _, z in { -7, 7 } do
		Kit.pillar(folder, p(99, 3, z), 6, 2, STONE, Enum.Material.Cobblestone)
		Kit.pillar(folder, p(149, 3, z), 6, 2, STONE, Enum.Material.Cobblestone)
	end
	forest(folder, p, rng, 24, 50, -30, -14, 8, 20)
	forest(folder, p, rng, 24, 50, 14, 30, 8, 20)
	forest(folder, p, rng, 170, 194, -22, -15, 8, 16)
	forest(folder, p, rng, 170, 194, 15, 22, 8, 16)
	Scenery.house(folder, CFrame.new(p(190, 0, 0)) * CFrame.Angles(0, math.rad(90), 0), 12, 10, C(120, 116, 130), C(60, 62, 82), "cottage2")
	surroundings(origin, rng, EXTENT.warden)
end

for kind, builder in Dungeons.Builders do
	builders[kind] = builder
end
-- World 1's missions: one file per stage (World/Stage1, Stage2, Stage3), each with Builders and Extent.
for _, stage in { Stage1, require(script.Parent.Stage2), require(script.Parent.Stage3) } do
	for kind, builder in stage.Builders do
		builders[kind] = builder
	end
	for kind, extent in stage.Extent do
		EXTENT[kind] = extent
	end
end
-- The Bellkeeper's Crypt has its own builder. Delete this line to fall back to the old one.
builders.crypt = require(script.Parent.Crypt).Build

-- Builds a fresh arena under `parent` and returns its handles.
function Arenas.create(parent: Instance, kind: string, slot: number): any
	local origin = Layout.arenaOrigin(kind, slot)
	local model = Instance.new("Model")
	model.Name = `Arena_{kind}_{slot}`
	-- Each member's client keeps the whole area loaded while they are on the run.
	model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer

	local arena: any = {
		kind = kind, slot = slot, origin = origin, model = model, segments = segments,
		-- shared builders for the mission arenas
		helpers = helpers, forest = forest, surroundings = surroundings,
	}
	builders[kind](model, origin, Random.new(77 + #kind), arena)
	model.Parent = parent

	function arena.destroy()
		model:Destroy()
		local x0, x1, z0, z1 = table.unpack(EXTENT[kind])
		-- Mountains reach past the box, so clear a generous margin (arenas are 640 apart).
		Ground.clear(origin.X + x0 - 120, origin.X + x1 + 120, H - 96, H + 140, origin.Z + z0 - 120, origin.Z + z1 + 120)
	end

	return arena
end

return Arenas
