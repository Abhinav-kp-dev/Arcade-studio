-- Wickrest, the shared town: plaza, guild hall, market, homes, training yard, pond, farm,
-- park, the three expedition gates and the far shore beyond the restored bridge.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Contracts = require(ReplicatedStorage.Shared.Config.Contracts)
local Kit = require(script.Parent.Kit)
local Scenery = require(script.Parent.Scenery)
local Ground = require(script.Parent.Ground)
local Plots = require(script.Parent.Plots)
local Training = require(script.Parent.Training)
local Guild = require(script.Parent.Guild)
local Boutique = require(script.Parent.Boutique)
local Market = require(script.Parent.Market)
local Gardens = require(script.Parent.Gardens)
local FarGate = require(script.Parent.FarGate)

local at, H = Layout.at, Layout.H
local C = Color3.fromRGB
local WOOD, DARK, STONE = C(128, 92, 60), C(70, 48, 36), C(132, 130, 140)
local CREAM, GOLD = C(236, 222, 186), C(255, 196, 100)

local Town = {}

local function group(root: Instance, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = root
	return folder
end

local function buildTerrain(_rng: Random)
	-- The valley floor and its long roads are already there (World/Valley).
	-- Plaza, reaching up to the guild steps
	Ground.surface(-32, 32, H, -28, 28, Enum.Material.Cobblestone)
	Ground.surface(-24, 24, H, -36, 56, Enum.Material.Cobblestone)
	-- Paving under the guild hall, so no grass grows through its floor
	local hall, guild = Layout.GuildHall, Layout.Guild
	Ground.surface(guild.X - hall.width / 2 - 4, guild.X + hall.width / 2 + 4, H, guild.Z - hall.depth / 2 - 8, guild.Z + hall.depth / 2 + 4, Enum.Material.Cobblestone)
	-- Training grounds: packed sand inside the fence, and a path to each gate
	for _, yard in Layout.TrainingGrounds do
		local w, d = Layout.TrainingSize.width / 2, Layout.TrainingSize.depth / 2
		Ground.surface(yard.x - w - 1, yard.x + w + 1, H, yard.z - d - 1, yard.z + d + 1, Enum.Material.Sandstone)
		local gate = yard.z + d
		if yard.x > 0 then
			Ground.surface(yard.x - 3, yard.x + 3, H, gate, -64, Enum.Material.Ground) -- from the east road
		else
			Ground.surface(yard.x - 3, yard.x + 3, H, gate, -82, Enum.Material.Ground)
			Ground.surface(yard.x - 3, -4, H, -87, -81, Enum.Material.Ground) -- from the north road
		end
	end
	-- Cottage yards: leafy ground has no tall blades to poke through floors.
	local side, front = Layout.Cottage.yardSide, Layout.Cottage.yardFront
	for _, plot in Layout.Plots do
		local toFront = if plot[3] == "north" then -1 else 1
		local back, edge = plot[2] - toFront * 12, plot[2] + toFront * front
		-- (stopping short of the south road, which runs past the inner west cottages)
		local west, east = plot[1] - side - 2, plot[1] + side + 2
		-- The pet house side reaches further.
		if plot[3] == "north" then
			west -= 14
		else
			east += 14
		end
		if plot[1] < 0 then
			east = math.min(east, if plot[3] == "north" then -48 else -35)
		end
		Ground.surface(west, east, H, math.min(back, edge), math.max(back, edge), Enum.Material.LeafyGrass)
		-- A path from the road to each gate
		Ground.surface(plot[1] - 2, plot[1] + 2, H, math.min(toFront * -8, edge), math.max(toFront * -8, edge), Enum.Material.Ground)
	end
	-- Cobbled forecourts for the shops, from the road to behind them, so no grass hides them
	for _, shop in Layout.Shops do
		local side = math.sign(shop.position.X)
		Ground.surface(math.min(7 * side, 39 * side), math.max(7 * side, 39 * side), H, shop.position.Z - 13, shop.position.Z + 13, Enum.Material.Cobblestone)
	end
	-- The path from the south road to the garden gate
	Ground.surface(-40, 76, H, 142, 148, Enum.Material.Ground)
	Ground.surface(68, 76, H, 142, 164, Enum.Material.Ground)
	-- Pond
	Ground.fill(48, 88, H - 10, H - 2, -140, -112, Enum.Material.Water)
	Ground.surface(44, 92, H, -112, -108, Enum.Material.Sand)
	-- Farm soil
	for row = 0, 3 do
		Ground.surface(132, 176, H, 80 + row * 12, 88 + row * 12, Enum.Material.Ground)
	end
end

local function buildPlaza(root: Instance, _rng: Random, out)
	local town = group(root, "Plaza")

	-- Fountain at the centre
	-- the sculpted lotus fountain, with water that moves; or the older one
	if not Scenery.fountain(town, CFrame.new(at(0, 0, -4))) then
		if not Scenery.prop(town, "fountain", CFrame.new(at(0, 0, -4))) then
			Kit.pillar(town, at(0, 1, -4), 2, 14, STONE, Enum.Material.Cobblestone)
			Kit.pillar(town, at(0, 4, -4), 6, 2, STONE, Enum.Material.Cobblestone)
		end
		Scenery.solid(town, CFrame.new(at(0, 1.2, -4)), Vector3.new(11, 2.4, 11))
	end

	Guild.build(town, out)

	-- Lamps around the plaza and along the streets
	for _, v in {
		{ -28, -26 }, { 28, -26 }, { -28, 26 }, { 28, 26 }, { -16, 48 }, { 16, 48 },
		-- one lamp between each pair of cottages, alternating sides
		{ -83, 12 }, { -125, -12 }, { -173, 12 }, { 83, -12 }, { 125, 12 }, { 173, -12 },
		{ 11, -30 }, { 11, -94 }, { 11, -130 },
	} do
		Scenery.lantern(town, at(v[1], 0, v[2]), true)
	end
end

local function buildQuarters(root: Instance, rng: Random)
	-- The twelve player cottages.
	local homes = group(root, "Homes")
	Plots.build(homes)

	-- A few villagers' houses behind the players' street
	local north = CFrame.Angles(0, 0, 0) -- front faces -Z
	local south = CFrame.Angles(0, math.pi, 0)
	for _, home in { { -90, 104, north, "cottage2" }, { -140, 110, north, "cottage" }, { 60, 108, north, "cottage" }, { -130, -110, south, "cottage2" }, { -170, -108, south, "cottage" } } do
		local cf = CFrame.new(at(home[1], 0, home[2])) * home[3]
		Scenery.house(homes, cf, 14, 12, C(172, 150, 122), C(120, 58, 54), home[4], 1.5)
		Scenery.bush(homes, (cf * CFrame.new(-14, 0, -8)).Position, rng:NextNumber(0.8, 1.2), rng)
		Scenery.barrel(homes, (cf * CFrame.new(14, 0, -6)).Position, rng)
	end

	-- Market street, along the north road
	local market = group(root, "Market")
	for _, v in { { -22, -76, -1 }, { 22, -102, 1 } } do
		local cf = CFrame.new(at(v[1], 0, v[2])) * CFrame.Angles(0, v[3] * math.pi / 2, 0)
		if not Scenery.prop(market, "stall", cf) then
			Kit.part(market, { size = Vector3.new(9, 3, 3), cf = cf * CFrame.new(0, 1.5, 0), color = WOOD, mat = Enum.Material.WoodPlanks })
			Kit.part(market, { size = Vector3.new(10, 0.4, 6), cf = cf * CFrame.new(0, 7, 0), color = C(170, 60, 60), mat = Enum.Material.Fabric })
		end
		Scenery.solid(market, cf * CFrame.new(0, 2, 0), Vector3.new(9, 4, 4))
		Scenery.crate(market, (cf * CFrame.new(6.5, 0, 0)).Position, rng)
		Scenery.barrel(market, (cf * CFrame.new(-6.5, 0, 0)).Position, rng)
	end
	if not Scenery.prop(market, "well", CFrame.new(at(-34, 0, 100))) then
		Kit.pillar(market, at(-34, 1.2, 100), 2.4, 5, STONE, Enum.Material.Cobblestone)
	end
	Scenery.solid(market, CFrame.new(at(-34, 1.5, 100)), Vector3.new(5, 3, 5))
end

local function buildCountryside(root: Instance, rng: Random, out)
	local country = group(root, "Countryside")

	-- Training grounds: their dummies are live targets, spawned by the server.
	out.Dummies, out.SwordRacks = Training.build(country, rng)

	-- Windmill and fields
	local mill = Scenery.prop(country, "windmill", CFrame.new(at(176, 0, 142)))
	if mill then
		Scenery.solidFor(country, mill, 0.55)
	else
		Kit.pillar(country, at(176, 12, 142), 24, 10, STONE, Enum.Material.Brick)
	end
	for row = 0, 3 do
		for x = 134, 174, 3.6 do
			local h = rng:NextNumber(1.6, 2.4)
			Kit.part(country, {
				size = Vector3.new(0.5, h, 0.5),
				pos = at(x + rng:NextNumber(-0.6, 0.6), h / 2, 84 + row * 12 + rng:NextNumber(-2, 2)),
				color = C(214, 180, 92), mat = Enum.Material.Grass, collide = false, shadow = false,
			})
		end
	end
	Scenery.fence(country, at(128, 0, 72), at(180, 0, 72))

	-- Park with a camp
	if not Scenery.prop(country, "tent", CFrame.new(at(-174, 0, 108)) * CFrame.Angles(0, math.rad(130), 0)) then
		Kit.wedge(country, { size = Vector3.new(8, 6, 4), pos = at(-174, 3, 108), color = C(196, 180, 140), mat = Enum.Material.Fabric })
	end
	Scenery.solid(country, CFrame.new(at(-174, 2.5, 108)), Vector3.new(6, 5, 6))
	local fire = Kit.part(country, { size = Vector3.new(2, 0.6, 2), pos = at(-164, 0.3, 96), color = C(255, 130, 50), mat = Enum.Material.Neon, collide = false })
	Kit.light(fire, C(255, 140, 60), 26, 1.4)
	local flames = Instance.new("Fire")
	flames.Size = 4
	flames.Heat = 8
	flames.Parent = fire
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		Kit.part(country, { size = Vector3.new(1.1, 0.8, 0.9), pos = at(-164 + math.cos(a) * 2, 0.4, 96 + math.sin(a) * 2), color = STONE, mat = Enum.Material.Slate })
	end
	if not Scenery.prop(country, "log", CFrame.new(at(-164, 0, 89))) then
		Kit.part(country, { size = Vector3.new(8, 1.6, 1.6), pos = at(-164, 0.8, 89), color = DARK, mat = Enum.Material.Wood })
	end
	Scenery.solid(country, CFrame.new(at(-164, 0.9, 89)), Vector3.new(10, 1.8, 2))

	-- Pond pier
	for i = 0, 4 do
		Kit.part(country, { size = Vector3.new(5, 0.5, 2.8), pos = at(68, 0.1, -111 - i * 3), color = WOOD, mat = Enum.Material.WoodPlanks })
	end

	-- Great trees around the edges, spaced so their trunks and crowns never crowd a building.
	for _, v in {
		{ -188, 40 }, { -188, 70 }, { -186, 136 }, { -150, 144 }, { -112, 142 }, { -74, 140 }, { -28, 134 },
		{ 42, 124 }, { 82, 140 }, { 112, 148 }, { 188, 40 }, { 188, 68 },
		{ -188, -60 }, { -186, -144 }, { -146, -146 }, { -106, -144 },
		{ 30, -146 }, { 186, -110 }, { -88, -146 }, { -24, -146 }, { 188, -38 },
		{ -58, 124 },
		{ 96, -80 }, { 150, -84 }, { -104, -80 }, { -160, -86 }, { 62, -80 },
	} do
		Scenery.greatTree(country, at(v[1], 0, v[2]), rng:NextNumber(0.6, 0.75), rng)
	end

	-- Flowers and mushrooms in the grass, away from roads, plaza and plots
	local placed = 0
	while placed < 90 do
		local x, z = rng:NextNumber(-190, 190), rng:NextNumber(-150, 150)
		local onPlot = false
		for _, plot in Layout.Plots do
			local rel = Layout.plotCFrame(plot):PointToObjectSpace(at(x, 0, z))
			if rel.X > -29 and rel.X < 16 and math.abs(rel.Z) < 25 then
				onPlot = true
			end
		end
		local busy = (math.abs(x) < 40 and math.abs(z) < 100) or math.abs(z) < 14 or math.abs(x) < 14
			or (x > -54 and x < -34 and z > 0) or (math.abs(x) < 44 and z > -66 and z < -30) or (x > 4 and z > -74 and z < -54) or (x > -84 and x < -28 and z < -88) or (x > 96 and x < 152 and z < -88) or (x > 40 and x < 96 and z < -104) or (x > 126 and z > 68) or (x > -44 and x < 80 and z > 138)
		if not onPlot and not busy then
			placed += 1
			if placed % 9 == 0 then
				Scenery.mushrooms(country, at(x, 0, z), rng)
			elseif placed % 4 == 0 then
				Scenery.bush(country, at(x, 0, z), rng:NextNumber(0.6, 1), rng)
			else
				Scenery.flowers(country, at(x, 0, z), rng)
			end
		end
	end

	-- Town fence, open where the four roads leave.
	local lo, hi = Layout.TownMin, Layout.TownMax
	for _, seg in {
		{ lo.X, lo.Z, -12, lo.Z }, { 12, lo.Z, hi.X, lo.Z }, { lo.X, hi.Z, -52, hi.Z }, { -36, hi.Z, 62, hi.Z }, { 82, hi.Z, hi.X, hi.Z },
		{ lo.X, lo.Z, lo.X, -12 }, { lo.X, 12, lo.X, hi.Z },
		{ hi.X, lo.Z, hi.X, -72 }, { hi.X, -56, hi.X, -12 }, { hi.X, 12, hi.X, hi.Z },
	} do
		Scenery.fence(country, at(seg[1], 0, seg[2]), at(seg[3], 0, seg[4]))
	end
end

local function buildGates(root: Instance, out)
	local gates = group(root, "Gates")
	-- Contract gates only; dungeon doors are built out in their lands (see Landmarks).
	for _, kind in Contracts.Order do
		local gate = Layout.Gates[kind]
		local cf = CFrame.lookAt(gate.position, gate.position + gate.facing)
		for _, x in { -9, 9 } do
			Kit.part(gates, { size = Vector3.new(3, 13, 3), cf = cf * CFrame.new(x, 6.5, 0), color = STONE, mat = Enum.Material.Cobblestone })
			Kit.part(gates, { size = Vector3.new(3.8, 1, 3.8), cf = cf * CFrame.new(x, 13.5, 0), color = DARK, mat = Enum.Material.Slate })
		end
		local beam = Kit.part(gates, { size = Vector3.new(21, 2.4, 1.6), cf = cf * CFrame.new(0, 12, 0), color = DARK, mat = Enum.Material.Wood })
		Kit.sign(beam, string.upper(gate.label), Enum.NormalId.Front)
		-- A soft veil that glows while you have a contract through this gate (client side).
		local veil = Kit.part(gates, { name = "Veil_" .. kind, size = Vector3.new(15, 10.8, 0.2), cf = cf * CFrame.new(0, 5.4, 0), color = C(120, 200, 255), mat = Enum.Material.ForceField, alpha = 0.55, collide = false, shadow = false })
		veil.CanQuery = false
	end
	out.GateFolder = gates
end

local function buildFarShore(root: Instance, rng: Random)
	local shore = group(root, "FarShore")
	local from, to = Layout.FarBridge.from, Layout.FarBridge.to
	-- Posts of the broken bridge: the deck itself is drawn only for players who unlocked it.
	for _, x in { from.X - 1, to.X + 1 } do
		for _, z in { from.Z - 6.5, from.Z + 6.5 } do
			Kit.pillar(shore, Vector3.new(x, H + 3, z), 6, 2, STONE, Enum.Material.Cobblestone)
		end
	end
	local sign = Kit.part(shore, { size = Vector3.new(0.4, 2.2, 8), pos = at(506, 6.5, -52), color = DARK, mat = Enum.Material.Wood, collide = false })
	Kit.sign(sign, "THE FAR SHORE", Enum.NormalId.Left)
	Kit.pillar(shore, at(506, 3, -52), 6, 0.6, DARK, Enum.Material.Wood)

	-- Shrine and camp on the far side
	Kit.pillar(shore, at(634, 0.6, -64), 1.2, 22, STONE, Enum.Material.Cobblestone)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		local pos = at(634 + math.cos(a) * 9, 0, -64 + math.sin(a) * 9)
		if not Scenery.prop(shore, "column", CFrame.new(pos + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, a, 0)) then
			Kit.pillar(shore, pos + Vector3.new(0, 5, 0), 10, 2.4, STONE, Enum.Material.Cobblestone)
		end
		Scenery.solid(shore, CFrame.new(pos + Vector3.new(0, 5, 0)), Vector3.new(2.6, 8, 2.6))
	end
	local orb = Kit.part(shore, { shape = Enum.PartType.Ball, size = Vector3.one * 3, pos = at(634, 8, -64), color = GOLD, mat = Enum.Material.Neon, collide = false })
	Kit.light(orb, GOLD, 40, 2)
	Scenery.house(shore, CFrame.new(at(610, 0, -32)), 14, 12, C(140, 136, 150), C(60, 62, 82), "cottage2")
	local trees = {}
	for _ = 1, 80 do
		local x, z = rng:NextNumber(596, 712), rng:NextNumber(-142, 12)
		local free = math.abs(z + 64) > 18 and (Vector2.new(x - 610, z + 32)).Magnitude > 24
		for _, other in trees do
			free = free and (Vector2.new(x, z) - other).Magnitude > 24
		end
		if free and #trees < 12 then
			table.insert(trees, Vector2.new(x, z))
			Scenery.greatTree(shore, at(x, 0, z), rng:NextNumber(0.7, 0.95), rng)
		end
	end
	Scenery.lantern(shore, at(592, 0, -54), true)
	Scenery.lantern(shore, at(618, 0, -74), true)
	FarGate.build(shore)
end

-- Returns the prompts, dummy positions and gate folder the services need.
function Town.build(parent: Instance): any
	local out = {}
	local rng = Random.new(1212) -- fixed seed: the same village every time
	buildTerrain(rng)
	out.Garden = Gardens.build(parent)
	buildPlaza(parent, rng, out)
	buildQuarters(parent, rng)
	out.ShopPrompts = Market.build(parent)
	out.ShopPrompts.boutique = Boutique.build(parent)
	buildCountryside(parent, rng, out)
	buildGates(parent, out)
	buildFarShore(parent, rng)
	return out
end

return Town
