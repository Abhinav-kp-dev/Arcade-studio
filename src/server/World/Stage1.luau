-- World 1, stage 1 (Bellkeeper, easy): the four private arenas of its missions. Everything is built
-- from parts, in the arena's own local coordinates (x east, z south, y up from the ground), and
-- every piece that moves belongs to the arena object, so one squad can never change another's.
-- The step-by-step flow of each mission is in src/server/Contracts/ (Ford, Signs, Watch, Belfry).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Kit)
local Scenery = require(script.Parent.Scenery)

local C = Color3.fromRGB
local WOOD, DARK, STONE, MOSS = C(128, 92, 60), C(70, 48, 36), C(132, 130, 140), C(96, 124, 72)
local AMBER, BRASS = C(255, 190, 90), C(224, 176, 80)

local Stage1 = {}
Stage1.Builders = {}
local builders = Stage1.Builders

-- Local bounding boxes {minX, maxX, minZ, maxZ}, used to clear each arena's terrain afterwards.
Stage1.Extent = {
	ford = { -100, 120, -44, 44 },
	signs = { -140, 140, -100, 70 },
	watch = { -70, 70, -70, 50 },
	belfry = { -70, 70, -100, 50 },
}

-- A direction, k * 30 degrees round from north (-Z) towards the west: the way a signpost's arrow
-- points. k = 0 is north, 3 west, 6 south, 9 east.
function Stage1.direction(k: number): Vector3
	local a = math.rad(30 * k)
	return Vector3.new(-math.sin(a), 0, -math.cos(a))
end

local function lamp(folder: Instance, position: Vector3, color: Color3?): (boolean) -> ()
	-- a small standing lantern whose glow can be switched on and off
	local post = Kit.part(folder, { size = Vector3.new(0.5, 3.2, 0.5), pos = position + Vector3.new(0, 1.6, 0), color = DARK, mat = Enum.Material.Wood })
	local glass = Kit.part(folder, { size = Vector3.new(1.2, 1.4, 1.2), pos = position + Vector3.new(0, 3.9, 0), color = C(74, 78, 96), mat = Enum.Material.Glass, collide = false })
	local light = Kit.light(glass, color or AMBER, 16, 1.6)
	post.CanQuery = false
	local function set(on: boolean)
		glass.Material = if on then Enum.Material.Neon else Enum.Material.Glass
		glass.Color = if on then (color or AMBER) else C(74, 78, 96)
		light.Enabled = on
	end
	set(false)
	return set
end

-- Writes text on a face of a part.
local function label(part: BasePart, text: string, face: Enum.NormalId, color: Color3?)
	Kit.sign(part, text, face)
	local gui = part:FindFirstChildOfClass("SurfaceGui")
	local words = gui and gui:FindFirstChildOfClass("TextLabel")
	if words and color then
		words.TextColor3 = color
	end
end

---------------------------------------------------------------------------- A Light in the Rain

-- Two banks and a river between them, wider than a jump. Nine stepping stones in three groups lie
-- under the water until the fox lights them.
function builders.ford(folder: Instance, origin: Vector3, rng: Random, arena)
	local p, ground, path = arena.helpers(origin)
	ground(-44, 4, -28, 28)
	ground(52, 104, -28, 28)
	path(-40, -4, -3, 3)
	path(56, 92, -3, 3)

	-- the river: a riverbed to land on, and a sheet of water over it (no terrain water, so nobody
	-- can swim across)
	Kit.part(folder, { name = "Riverbed", size = Vector3.new(60, 1, 64), pos = p(28, -8, 0), color = C(120, 106, 86), mat = Enum.Material.Sand })
	local water = Kit.part(folder, { name = "Water", size = Vector3.new(60, 0.4, 64), pos = p(28, -2.4, 0), color = C(60, 112, 134), mat = Enum.Material.Glass, alpha = 0.3, collide = false, shadow = false })
	water.CanQuery = false
	for _, z in { -30, 30 } do -- banks of rock that hold the water in
		Kit.part(folder, { size = Vector3.new(60, 7, 3), pos = p(28, -4.5, z), color = STONE, mat = Enum.Material.Slate })
	end
	-- foam round the stones' places, so the water reads as moving
	local rain = Instance.new("Part")
	rain.Name = "RainEmitter"
	rain.Size = Vector3.new(60, 0.2, 64)
	rain.Position = p(28, 28, 0)
	rain.Anchored, rain.CanCollide, rain.CanQuery, rain.CanTouch, rain.CastShadow = true, false, false, false, false
	rain.Transparency = 1
	local drops = Instance.new("ParticleEmitter")
	drops.Texture = "rbxasset://textures/particles/smoke_main.dds"
	drops.Color = ColorSequence.new(C(190, 214, 236))
	drops.Rate = 40
	drops.Lifetime = NumberRange.new(1.2, 1.8)
	drops.Speed = NumberRange.new(40, 46)
	drops.EmissionDirection = Enum.NormalId.Bottom
	drops.Size = NumberSequence.new(0.18)
	drops.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0.7) })
	drops.Parent = rain
	rain.Parent = folder

	-- stepping stones: nine of them, a zigzag; each lit one is a slate body and a glowing top
	local layout = { { 8, 13, 18 }, { 24, 29, 34 }, { 40, 45, 50 } }
	arena.stones = {}
	arena.stonesAt = layout
	for g, xs in layout do
		local parts = {}
		for i, x in xs do
			local z = if (g + i) % 2 == 0 then 3 else -3
			local body = Kit.pillar(folder, p(x, -0.7, z), 1.4, 6, C(120, 126, 142), Enum.Material.Slate)
			local top = Kit.pillar(folder, p(x, 0.03, z), 0.12, 4.8, AMBER, Enum.Material.Neon)
			top.CanCollide = false
			top.CanQuery = false
			Kit.light(top, AMBER, 12, 1.2)
			table.insert(parts, body)
			table.insert(parts, top)
		end
		arena.stones[g] = arena.segments(parts)
		arena.stones[g].hide()
	end

	-- the lantern on the far bank
	arena.FarLantern = Scenery.lantern(folder, p(90, 0, 0), false)
	Scenery.lantern(folder, p(-24, 0, 8), true)
	Kit.part(folder, { size = Vector3.new(4, 0.6, 4), pos = p(90, 0.3, 0), color = STONE, mat = Enum.Material.Cobblestone, collide = false })

	arena.forest(folder, p, rng, -44, -8, -26, -12, 8, 16)
	arena.forest(folder, p, rng, -44, -8, 12, 26, 8, 16)
	arena.forest(folder, p, rng, 58, 100, -26, -12, 9, 18)
	arena.forest(folder, p, rng, 58, 100, 12, 26, 9, 18)
	for _ = 1, 9 do
		Scenery.rock(folder, p(rng:NextNumber(-40, 100), 0, if rng:NextNumber() < 0.5 then rng:NextNumber(-26, -14) else rng:NextNumber(14, 26)), rng:NextNumber(0.6, 1.3), rng)
	end
	arena.surroundings(origin, rng, Stage1.Extent.ford)
end

---------------------------------------------------------------------------- The Road That Lies

-- A crossroads with two signposts whose arrows spin, and the two landmarks they must point at: a
-- windmill to the north-west and a wagon to the north-east, each far off but in plain view.
function builders.signs(folder: Instance, origin: Vector3, rng: Random, arena)
	local p, ground, path = arena.helpers(origin)
	ground(-130, 130, -96, 64)
	path(-4, 4, -90, 60)
	path(-130, 130, -4, 4)

	local posts = {
		{ at = Vector3.new(-9, 0, 5), want = 2, start = 8, word = "WINDMILL", distance = 100 },
		{ at = Vector3.new(9, 0, 5), want = 10, start = 3, word = "WAGON", distance = 100 },
	}
	arena.signs = {}
	for index, info in posts do
		local position = p(info.at.X, 0, info.at.Z)
		local pole = Kit.pillar(folder, position + Vector3.new(0, 3.5, 0), 7, 0.7, DARK, Enum.Material.Wood)
		-- a plaque that names the landmark, on a board that never turns
		local plaque = Kit.part(folder, { name = "Plaque", size = Vector3.new(4.2, 1.5, 0.3), cf = CFrame.new(position + Vector3.new(0, 1.9, 0)) * CFrame.Angles(0, math.rad(180), 0) * CFrame.new(0, 0, -0.6), color = WOOD, mat = Enum.Material.WoodPlanks, collide = false })
		label(plaque, info.word, Enum.NormalId.Front)
		local plaque2 = plaque:Clone()
		plaque2.CFrame = CFrame.new(position + Vector3.new(0, 1.9, 0)) * CFrame.new(0, 0, -0.6)
		plaque2.Parent = folder

		-- the arrow: a board and a tip, turned together about the pole
		local model = Instance.new("Model")
		model.Name = "Arrow"
		local pivot = Kit.part(model, { name = "Pivot", size = Vector3.new(0.4, 0.4, 0.4), pos = position + Vector3.new(0, 5.6, 0), alpha = 1, collide = false, shadow = false })
		pivot.CanQuery = false
		local arm = Kit.part(model, { name = "Arm", size = Vector3.new(1.3, 1.1, 6.4), pos = position + Vector3.new(0, 5.6, -3.6), color = WOOD, mat = Enum.Material.WoodPlanks, collide = false })
		local tip = Kit.wedge(model, { name = "Tip", size = Vector3.new(1.3, 1.1, 1.8), cf = CFrame.new(position + Vector3.new(0, 5.6, -7.6)) * CFrame.Angles(0, 0, 0), color = WOOD, mat = Enum.Material.WoodPlanks, collide = false })
		-- a wedge's slope runs along its length; turn it so the point leads
		tip.CFrame = CFrame.new(position + Vector3.new(0, 5.6, -7.7)) * CFrame.Angles(0, math.rad(180), 0) * CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(0, 0, math.rad(180))
		tip.Size = Vector3.new(1.1, 1.8, 1.3)
		local band = Kit.part(model, { name = "Band", size = Vector3.new(0.5, 0.2, 5.2), pos = position + Vector3.new(0, 6.2, -3.4), color = AMBER, mat = Enum.Material.Neon, collide = false })
		band.CanQuery = false
		model.PrimaryPart = pivot
		model.Parent = folder
		local setLamp = lamp(folder, position + Vector3.new(1.4, 0, -1.2))

		local entry = { prompt = pole, want = info.want, k = info.start, lit = false, setLamp = setLamp, model = model, home = position + Vector3.new(0, 5.6, 0) }
		function entry.aim(k: number, quick: boolean?)
			entry.k = k % 12
			local goal = CFrame.new(entry.home) * CFrame.Angles(0, math.rad(30 * entry.k), 0)
			if quick then
				model:PivotTo(goal)
				return
			end
			local from = model:GetPivot()
			task.spawn(function()
				for step = 1, 8 do
					if not model.Parent then
						return
					end
					model:PivotTo(from:Lerp(goal, step / 8))
					task.wait(0.03)
				end
				model:PivotTo(goal)
			end)
		end
		entry.aim(info.start, true)
		arena.signs[index] = entry

		-- the landmark each one must point at: exactly `want` * 30 degrees from its own post
		local far = position + Stage1.direction(info.want) * info.distance
		entry.landmark = far
		if index == 1 then
			local mill = Scenery.prop(folder, "windmill", CFrame.new(far) * CFrame.Angles(0, math.rad(40), 0))
			if mill then
				Scenery.solidFor(folder, mill, 0.55)
			else
				Kit.pillar(folder, far + Vector3.new(0, 12, 0), 24, 10, STONE, Enum.Material.Brick)
			end
		else
			-- a broken wagon, one wheel off, on the road's edge
			local at = CFrame.new(far) * CFrame.Angles(0, math.rad(-30), math.rad(6))
			Kit.part(folder, { size = Vector3.new(9, 1, 4.6), cf = at * CFrame.new(0, 2.1, 0), color = WOOD, mat = Enum.Material.WoodPlanks })
			for _, side in { -2.4, 2.4 } do
				Kit.part(folder, { size = Vector3.new(9, 2, 0.4), cf = at * CFrame.new(0, 3.2, side), color = DARK, mat = Enum.Material.Wood })
			end
			for _, w in { { -3, -2.6 }, { 3, -2.6 }, { 3, 2.6 } } do
				local wheel = Kit.pillar(folder, Vector3.zero, 0.4, 4, DARK, Enum.Material.Wood)
				wheel.CFrame = at * CFrame.new(w[1], 1.4, w[2]) * CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(0, 0, math.rad(90))
			end
			Kit.part(folder, { size = Vector3.new(7, 0.5, 0.5), cf = at * CFrame.new(-8, 1.6, 0) * CFrame.Angles(0, 0, math.rad(-8)), color = DARK, mat = Enum.Material.Wood })
			Scenery.solid(folder, at * CFrame.new(0, 2.5, 0), Vector3.new(9, 5, 5))
		end
	end

	arena.forest(folder, p, rng, -125, -22, 14, 58, 14, 30)
	arena.forest(folder, p, rng, 22, 125, 14, 58, 14, 30)
	arena.forest(folder, p, rng, -125, -16, -92, -56, 7, 20)
	arena.forest(folder, p, rng, 16, 125, -92, -56, 7, 20)
	for _ = 1, 10 do
		Scenery.rock(folder, p(rng:NextNumber(-120, 120), 0, rng:NextNumber(-60, -16)), rng:NextNumber(0.6, 1.3), rng)
	end
	arena.surroundings(origin, rng, Stage1.Extent.signs)
end

---------------------------------------------------------------------------- A Bell for the Watch

local BELLS = {
	{ name = "gold", color = C(232, 182, 72), pitch = 1.0 },
	{ name = "blue", color = C(80, 132, 232), pitch = 1.26 },
	{ name = "green", color = C(80, 192, 112), pitch = 0.8 },
}
Stage1.Bells = BELLS

-- A timber watch post: two lanterns to light, and a rack of three bells under the old bell.
function builders.watch(folder: Instance, origin: Vector3, rng: Random, arena)
	local p, ground, path = arena.helpers(origin)
	ground(-64, 64, -62, 44)
	path(-4, 4, -50, 40)

	-- palisade round the back, with banners
	for i = -7, 7 do
		for _, z in { -46 } do
			Kit.part(folder, { size = Vector3.new(2.4, 11 - math.abs(i) % 2 * 1.5, 1.4), pos = p(i * 2.6, 5, z), color = WOOD, mat = Enum.Material.Wood })
		end
	end
	for _, x in { -30, 30 } do
		local banner = Kit.part(folder, { size = Vector3.new(4, 7, 0.3), pos = p(x, 8, -44.5), color = C(60, 62, 110), mat = Enum.Material.Fabric, collide = false })
		label(banner, "WATCH", Enum.NormalId.Front, C(240, 214, 150))
	end

	-- the two watch lanterns, each a post, a bowl and a prompt
	arena.lanterns = {}
	for i, x in { -16, 16 } do
		local position = p(x, 0, -12)
		Kit.pillar(folder, position + Vector3.new(0, 0.5, 0), 1, 3.2, STONE, Enum.Material.Cobblestone)
		local post = Kit.part(folder, { name = "WatchPost", size = Vector3.new(0.9, 7, 0.9), pos = position + Vector3.new(0, 4.5, 0), color = DARK, mat = Enum.Material.Wood })
		local glass = Kit.part(folder, { size = Vector3.new(2.4, 2.8, 2.4), pos = position + Vector3.new(0, 8.6, 0), color = C(74, 78, 96), mat = Enum.Material.Glass, collide = false })
		Kit.part(folder, { size = Vector3.new(3.2, 0.5, 3.2), pos = position + Vector3.new(0, 10.2, 0), color = DARK, mat = Enum.Material.Wood })
		local light = Kit.light(glass, AMBER, 30, 2.2)
		light.Enabled = false
		arena.lanterns[i] = {
			prompt = post,
			set = function(on: boolean)
				glass.Material = if on then Enum.Material.Neon else Enum.Material.Glass
				glass.Color = if on then AMBER else C(74, 78, 96)
				light.Enabled = on
			end,
		}
	end

	-- the bell rack: a beam on two posts, three bells hung under it, a lit plate above each
	local rack = p(0, 0, -26)
	for _, x in { -11, 11 } do
		Kit.part(folder, { size = Vector3.new(1.4, 14, 1.4), pos = rack + Vector3.new(x, 7, 0), color = DARK, mat = Enum.Material.Wood })
	end
	Kit.part(folder, { size = Vector3.new(25, 1.4, 1.8), pos = rack + Vector3.new(0, 13.6, 0), color = WOOD, mat = Enum.Material.WoodPlanks })
	Kit.part(folder, { size = Vector3.new(27, 0.6, 3.2), pos = rack + Vector3.new(0, 14.7, 0), color = C(66, 62, 108), mat = Enum.Material.Slate })
	arena.bells = {}
	for i, info in BELLS do
		local x = (i - 2) * 7
		local top = rack + Vector3.new(x, 0, 0)
		Kit.part(folder, { size = Vector3.new(0.3, 3, 0.3), pos = top + Vector3.new(0, 11.8, 0), color = DARK, mat = Enum.Material.Wood, collide = false })
		local body = Kit.part(folder, { name = "Bell_" .. info.name, shape = Enum.PartType.Ball, size = Vector3.new(4.2, 4.8, 4.2), pos = top + Vector3.new(0, 8.6, 0), color = C(120, 104, 76), mat = Enum.Material.Metal })
		Kit.part(folder, { size = Vector3.new(0.9, 4.6, 4.6), cf = CFrame.new(top + Vector3.new(0, 6.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), color = C(120, 104, 76), mat = Enum.Material.Metal, shape = Enum.PartType.Cylinder })
		body.CanQuery = true
		-- the plate above each bell, its colour the clue
		local plate = Kit.part(folder, { name = "Plate", size = Vector3.new(3.4, 2.4, 0.4), pos = top + Vector3.new(0, 16.2, 0.9), color = C(40, 42, 58), mat = Enum.Material.SmoothPlastic, collide = false })
		local glow = Kit.part(folder, { name = "Glow", size = Vector3.new(2.6, 1.6, 0.2), pos = top + Vector3.new(0, 16.2, 1.15), color = info.color, mat = Enum.Material.SmoothPlastic, collide = false })
		glow.CanQuery = false
		plate.CanQuery = false
		local light = Kit.light(glow, info.color, 20, 0)
		local tone = Instance.new("Sound")
		tone.Name = "Tone"
		tone.SoundId = "rbxassetid://9119448154" -- the same bell the dungeons toll
		tone.PlaybackSpeed = info.pitch
		tone.Volume = 1.6
		tone.RollOffMaxDistance = 160
		tone.Parent = body
		arena.bells[i] = {
			prompt = body,
			-- a ring: the plate lights, the bell swings and sounds
			ring = function(strike: Color3?)
				tone:Play()
				glow.Material = Enum.Material.Neon
				glow.Color = strike or info.color
				light.Brightness = 3
				task.delay(0.55, function()
					if glow.Parent then
						glow.Material = Enum.Material.SmoothPlastic
						glow.Color = info.color
						light.Brightness = 0
					end
				end)
			end,
		}
	end
	-- the cord that rings the old bell again
	local cord = Kit.part(folder, { name = "Cord", size = Vector3.new(0.4, 6, 0.4), pos = rack + Vector3.new(15, 8, 5), color = C(196, 150, 90), mat = Enum.Material.Fabric, collide = false })
	Kit.part(folder, { size = Vector3.new(0.5, 8, 0.5), pos = rack + Vector3.new(15, 4, 5), color = DARK, mat = Enum.Material.Wood })
	arena.cord = cord

	arena.forest(folder, p, rng, -62, -34, -40, 40, 9, 22)
	arena.forest(folder, p, rng, 34, 62, -40, 40, 9, 22)
	Scenery.lantern(folder, p(-8, 0, 30), true)
	Scenery.lantern(folder, p(8, 0, 30), true)
	arena.surroundings(origin, rng, Stage1.Extent.watch)
end

---------------------------------------------------------------------------- Find the Bellkeeper's Map

-- `top` is the height of the top floor's surface; the last step is level with it
Stage1.Tower = { radius = 13, steps = 72, riseEach = 0.6, turnEach = 7.5, top = 43.5 }

-- A bell tower with a stair that winds up its middle column, a lit landing every twelve steps, and
-- the keeper's cache on the top floor beneath the great bell.
function builders.belfry(folder: Instance, origin: Vector3, rng: Random, arena)
	local p, ground, path = arena.helpers(origin)
	ground(-64, 64, -90, 44)
	path(-4, 4, -40, 40)

	local T = Stage1.Tower
	local centre = p(0, 0, -34)
	arena.centre = centre

	-- walls: a hollow stone drum, with a doorway towards the road
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		if math.abs(a - math.pi / 2) > 0.28 then -- the doorway faces +Z, the way you arrive
			local wall = Kit.part(folder, { size = Vector3.new(11.8, 64, 2.4), cf = CFrame.new(centre + Vector3.new(math.cos(a) * 20, 32, math.sin(a) * 20)) * CFrame.Angles(0, -a + math.pi / 2, 0), color = C(120, 116, 128), mat = Enum.Material.Cobblestone })
			wall.CastShadow = true
		end
	end
	-- the arch over the door, and window slits are left as gaps between the wall pieces
	Kit.part(folder, { size = Vector3.new(11, 53, 2.6), cf = CFrame.new(centre + Vector3.new(0, 37.5, 20)), color = C(120, 116, 128), mat = Enum.Material.Cobblestone })
	Kit.part(folder, { size = Vector3.new(7, 1, 2.6), cf = CFrame.new(centre + Vector3.new(0, 11, 20)), color = C(90, 86, 98), mat = Enum.Material.Slate })
	-- the middle column the stair winds round, and the top floor
	Kit.pillar(folder, centre + Vector3.new(0, T.top / 2, 0), T.top, 14, C(112, 108, 120), Enum.Material.Cobblestone)
	-- the top floor is slabs round the middle, left open in the sector where the stair arrives
	for i = 0, 23 do
		local degrees = i * 15
		if degrees < 165 or degrees > 270 then
			local a = math.rad(degrees + 7.5)
			Kit.part(folder, { size = Vector3.new(4.9, 1, 18), cf = CFrame.new(centre + Vector3.new(math.cos(a) * 9, T.top - 0.5, math.sin(a) * 9)) * CFrame.Angles(0, -a + math.pi / 2, 0), color = C(130, 124, 138), mat = Enum.Material.Slate })
		end
	end
	-- the roof, held up by the walls, and the great bell hung from its middle
	Kit.part(folder, { size = Vector3.new(46, 2, 46), pos = centre + Vector3.new(0, 65, 0), color = C(66, 62, 108), mat = Enum.Material.Slate })
	Kit.part(folder, { size = Vector3.new(1.2, 5, 1.2), pos = centre + Vector3.new(0, 62.5, 0), color = DARK, mat = Enum.Material.Wood, collide = false })
	local bell = Kit.part(folder, { shape = Enum.PartType.Ball, size = Vector3.new(11, 12, 11), pos = centre + Vector3.new(0, 57, 0), color = C(160, 128, 72), mat = Enum.Material.Metal, collide = false })
	bell.CanQuery = false
	Kit.light(bell, AMBER, 36, 0.6)

	-- the stair: one step every 7.5 degrees, rising 0.6, lit landings every twelve
	local steps = {}
	arena.landings = {}
	for i = 0, T.steps - 1 do
		local a = math.rad(90 + i * T.turnEach)
		local y = 0.3 + i * T.riseEach
		local cf = CFrame.new(centre + Vector3.new(math.cos(a) * T.radius, y, math.sin(a) * T.radius)) * CFrame.Angles(0, -a + math.pi / 2, 0)
		local step = Kit.part(folder, { size = Vector3.new(3.6, 0.6, 5.6), cf = cf, color = C(150, 142, 150), mat = Enum.Material.Slate })
		step.CanQuery = false
		table.insert(steps, step)
		if i % 12 == 11 then
			local landing = Kit.part(folder, { size = Vector3.new(6, 0.8, 8), cf = cf * CFrame.new(0, 0.1, 0), color = C(170, 160, 150), mat = Enum.Material.Cobblestone })
			local glow = Kit.part(folder, { size = Vector3.new(5, 0.15, 7), cf = cf * CFrame.new(0, 0.55, 0), color = C(255, 240, 200), mat = Enum.Material.Neon, collide = false })
			glow.Transparency = 1
			glow.CanQuery = false
			local light = Kit.light(glow, AMBER, 22, 0)
			table.insert(arena.landings, {
				position = cf.Position + Vector3.new(0, 1, 0),
				light = function(on: boolean)
					glow.Transparency = if on then 0.25 else 1
					glow.Color = AMBER
					light.Brightness = if on then 1.8 else 0
				end,
			})
		end
	end
	-- a rail on the open side of the stair
	for i = 0, T.steps - 1, 3 do
		local a = math.rad(90 + i * T.turnEach)
		local y = 0.3 + i * T.riseEach
		Kit.part(folder, { size = Vector3.new(0.3, 3, 0.3), pos = centre + Vector3.new(math.cos(a) * (T.radius + 2.9), y + 1.7, math.sin(a) * (T.radius + 2.9)), color = DARK, mat = Enum.Material.Wood, collide = false })
	end

	-- the cache: a chest on the top floor, beneath the bell
	local chestAt = centre + Vector3.new(0, T.top, 0)
	Kit.part(folder, { size = Vector3.new(5, 2.6, 3.2), pos = chestAt + Vector3.new(0, 1.3, 0), color = WOOD, mat = Enum.Material.WoodPlanks })
	Kit.part(folder, { size = Vector3.new(5.2, 1.2, 3.4), pos = chestAt + Vector3.new(0, 3, 0), color = DARK, mat = Enum.Material.Wood })
	Kit.part(folder, { size = Vector3.new(0.6, 3.4, 3.5), pos = chestAt + Vector3.new(-1.2, 1.7, 0), color = BRASS, mat = Enum.Material.Metal, collide = false })
	Kit.part(folder, { size = Vector3.new(0.6, 3.4, 3.5), pos = chestAt + Vector3.new(1.2, 1.7, 0), color = BRASS, mat = Enum.Material.Metal, collide = false })
	arena.chest = Kit.part(folder, { name = "Cache", size = Vector3.new(5, 4, 3.4), pos = chestAt + Vector3.new(0, 2, 0), alpha = 1, collide = false, shadow = false })
	arena.chestAt = chestAt
	local scroll = Kit.part(folder, { size = Vector3.new(2.6, 0.4, 1.8), pos = chestAt + Vector3.new(0, 3.9, 0), color = C(236, 214, 160), mat = Enum.Material.Fabric, collide = false })
	scroll.Transparency = 1
	arena.scroll = scroll

	-- a lamp or two at the door, so the way in is clear
	Scenery.lantern(folder, p(-8, 0, 12), true)
	Scenery.lantern(folder, p(8, 0, 12), true)
	arena.forest(folder, p, rng, -62, -26, -20, 40, 9, 24)
	arena.forest(folder, p, rng, 26, 62, -20, 40, 9, 24)
	arena.surroundings(origin, rng, Stage1.Extent.belfry)
end

return Stage1
