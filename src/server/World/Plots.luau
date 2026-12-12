-- The twelve player cottages: walk-in houses with a porch and yard. Each has a locked door, a
-- bed, a fireplace, chairs, lamps, a mailbox and a pet house for your spirit. The server builds the
-- furniture and trophies, so visitors see exactly what the owner arranged.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Kit)
local Build = require(script.Parent.Build)
local Scenery = require(script.Parent.Scenery)
local PetHouse = require(script.Parent.PetHouse)

local Plots = {}

local C = Color3.fromRGB
local V = Vector3.new
local WOOD, FABRIC, METAL = Enum.Material.Wood, Enum.Material.Fabric, Enum.Material.Metal
local PLANK, COBBLE, NEON = Enum.Material.WoodPlanks, Enum.Material.Cobblestone, Enum.Material.Neon

local TIMBER, STONE, CREAM = C(82, 56, 40), C(128, 126, 134), C(236, 222, 186)
local WALLS = { C(226, 208, 176), C(208, 196, 182), C(232, 214, 190), C(196, 204, 190), C(224, 194, 170), C(204, 202, 214) }
local ROOFS = { C(150, 62, 56), C(62, 88, 128), C(70, 104, 84), C(120, 72, 120), C(166, 96, 52), C(72, 78, 96) }

local W, D, HEIGHT, DOOR = Layout.Cottage.width, Layout.Cottage.depth, 11, 8
local YARD, SIDE = Layout.Cottage.yardFront, Layout.Cottage.yardSide

-- Decoration spots inside the house, on its floor. -Z is the front door.
local SLOTS = { V(0, 0, 0.5), V(-8, 0, 6), V(8, 0, 6), V(-8.6, 0, 1), V(8.6, 0, 1), V(-8.4, 0, -4) }

local plots: { any } = {}

---------------------------------------------------------------- furniture
local function piece(folder: Instance, base: CFrame, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	return Kit.part(folder, { size = size, cf = base * CFrame.new(offset), color = color, mat = material, shape = shape, collide = false })
end

local furniture = {
	rug = function(f, at)
		piece(f, at, V(6, 0.12, 4.4), V(0, 0.08, 0), C(140, 50, 70), FABRIC)
		piece(f, at, V(4.8, 0.14, 3.2), V(0, 0.09, 0), C(212, 168, 86), FABRIC)
		piece(f, at, V(3.6, 0.16, 2), V(0, 0.1, 0), C(70, 56, 100), FABRIC)
	end,
	table = function(f, at)
		piece(f, at, V(3, 0.3, 2), V(0, 1.3, 0), C(150, 108, 70), WOOD)
		for _, x in { -1.2, 1.2 } do
			piece(f, at, V(0.3, 1.2, 1.6), V(x, 0.6, 0), C(100, 70, 46), WOOD)
		end
		piece(f, at, V(0.5, 0.5, 0.5), V(0.4, 1.7, 0), C(220, 220, 230))
	end,
	lamp = function(f, at)
		piece(f, at, V(0.25, 2.8, 0.25), V(0, 1.4, 0), TIMBER, WOOD)
		local shade = piece(f, at, V(1.3, 1.4, 1.3), V(0, 3.3, 0), C(255, 208, 140), NEON, Enum.PartType.Ball)
		Kit.light(shade, C(255, 196, 120), 10, 0.6)
	end,
	plant = function(f, at)
		piece(f, at, V(1.1, 1.1, 1.1), V(0, 0.55, 0), C(166, 90, 66), Enum.Material.Brick)
		for _, o in { V(0, 1.7, 0), V(0.5, 1.4, 0.2), V(-0.5, 1.5, -0.2), V(0, 2.2, 0.3) } do
			piece(f, at, V(1.1, 1.1, 1.1), o, C(72, 140, 80), Enum.Material.Grass, Enum.PartType.Ball)
		end
	end,
	bedroll = function(f, at)
		piece(f, at, V(2.4, 0.5, 3.6), V(0, 0.25, 0), C(80, 110, 150), FABRIC)
		piece(f, at, V(1.8, 0.45, 0.9), V(0, 0.65, 1.2), C(236, 228, 210), FABRIC)
	end,
	bookshelf = function(f, at)
		piece(f, at, V(3.2, 3.8, 0.9), V(0, 1.9, 0), C(100, 70, 46), WOOD)
		for row = 0, 2 do
			for i = 0, 5 do
				piece(f, at, V(0.3, 0.8, 0.5), V(-1.15 + i * 0.46, 0.85 + row * 1.1, -0.3), Color3.fromHSV((i * 0.17 + row * 0.3) % 1, 0.45, 0.8))
			end
		end
	end,
	banner = function(f, at)
		piece(f, at, V(0.25, 4.8, 0.25), V(0, 2.4, 0), TIMBER, WOOD)
		piece(f, at, V(2, 3, 0.15), V(1.1, 3.1, 0), C(120, 40, 60), FABRIC)
		piece(f, at, V(0.7, 0.7, 0.2), V(1.1, 3.3, 0), C(255, 196, 100), NEON)
	end,
	moonwell = function(f, at)
		piece(f, at, V(2.6, 1.1, 2.6), V(0, 0.55, 0), C(130, 130, 150), Enum.Material.Marble)
		local water = piece(f, at, V(2.1, 0.15, 2.1), V(0, 1.14, 0), C(130, 200, 255), NEON)
		Kit.light(water, C(150, 200, 255), 12, 0.8)
	end,
}

local trophies = {
	lantern = function(f, at)
		local glow = piece(f, at, V(0.9, 1.2, 0.9), V(0, 0, 0), C(255, 170, 80), NEON)
		piece(f, at, V(1.2, 0.25, 1.2), V(0, 0.75, 0), TIMBER, METAL)
		piece(f, at, V(1.2, 0.25, 1.2), V(0, -0.75, 0), TIMBER, METAL)
		Kit.light(glow, C(255, 180, 90), 8, 0.6)
	end,
	sign = function(f, at)
		piece(f, at, V(2.4, 1.2, 0.2), V(0, 0, 0), C(128, 92, 60), WOOD)
		piece(f, at, V(1.4, 0.15, 0.1), V(0, 0.1, -0.15), C(40, 30, 30))
		piece(f, at, V(0.5, 0.5, 0.1), V(0.7, -0.25, -0.15), C(212, 168, 86), METAL)
	end,
	seal = function(f, at)
		local disc = piece(f, at, V(0.3, 1.6, 1.6), V(0, 0, 0), C(212, 168, 86), METAL, Enum.PartType.Cylinder)
		disc.CFrame = at * CFrame.Angles(0, math.rad(90), 0)
		piece(f, at, V(0.6, 0.6, 0.15), V(0, 0, -0.2), C(130, 210, 255), NEON)
	end,
}

---------------------------------------------------------------- the house
local function buildOne(parent: Instance, index: number, cf: CFrame)
	local model = Instance.new("Model")
	model.Name = "Plot_" .. index
	local wall, roof = WALLS[(index - 1) % #WALLS + 1], ROOFS[(index * 5) % #ROOFS + 1]
	local prompts = {}
	local glows: { BasePart } = {}

	local function p(offset: Vector3, size: Vector3, color: Color3, material: Enum.Material?, collide: boolean?): Part
		return Kit.part(model, { size = size, cf = cf * CFrame.new(offset), color = color, mat = material, collide = collide })
	end
	local function roofPart(part: BasePart)
		part:SetAttribute("Building", "plot" .. index)
		CollectionService:AddTag(part, "FadeRoof")
	end
	-- `audience` is who the prompt is offered to: "owner", "visitor" or "all".
	local function ask(part: BasePart, id: string, action: string, audience: string): ProximityPrompt
		local prompt = Kit.prompt(part, action, "Empty cottage")
		prompt.MaxActivationDistance = 9
		prompt.Enabled = false
		prompt:SetAttribute("Plot", index)
		prompt:SetAttribute("Owner", 0)
		prompt:SetAttribute("Audience", audience)
		CollectionService:AddTag(prompt, "HomePrompt")
		prompts[id] = prompt
		return prompt
	end
	local function seat(offset: Vector3)
		local chair = Instance.new("Seat")
		chair.Size = V(2.4, 0.5, 2.2)
		chair.CFrame = cf * CFrame.new(offset) * CFrame.Angles(0, math.pi, 0) -- faces the fire
		chair.Color = C(110, 76, 52)
		chair.Material = WOOD
		chair.Anchored = true
		chair.TopSurface = Enum.SurfaceType.Smooth
		chair.Parent = model
		Kit.part(model, { size = V(2.4, 2.4, 0.35), cf = chair.CFrame * CFrame.new(0, 1.35, 1.1), color = TIMBER, mat = WOOD, collide = false })
		piece(model, chair.CFrame, V(2, 0.18, 1.8), V(0, 0.34, 0), roof, FABRIC)
	end

	local PLASTER = Enum.Material.Plaster
	-- Stone footing and plank floor, low enough to walk straight in.
	p(V(0, 0.1, 0), V(W + 1, 0.5, D + 1), STONE, COBBLE)
	p(V(0, 0.3, 0), V(W, 0.3, D), C(164, 126, 88), PLANK)

	-- Walls, with a wide doorway at the front.
	p(V(0, HEIGHT / 2, D / 2), V(W, HEIGHT, 0.7), wall, PLASTER)
	local side = (W - DOOR) / 2
	for _, s in { -1, 1 } do
		p(V(s * W / 2, HEIGHT / 2, 0), V(0.7, HEIGHT, D), wall, PLASTER)
		p(V(s * (DOOR / 2 + side / 2), HEIGHT / 2, -D / 2), V(side, HEIGHT, 0.7), wall, PLASTER)
	end

	-- Outer faces: the framing, stone base and windows. Each face looks outward along its -Z.
	local back = cf * CFrame.new(0, 0, D / 2 + 0.35) * CFrame.Angles(0, math.pi, 0)
	Build.frame(model, back, W, HEIGHT, 4)
	Build.plinth(model, back, W)
	for _, x in { -5.5, 5.5 } do
		table.insert(glows, Build.window(model, back * CFrame.new(x, 6, 0), 2.8, 3, nil))
	end
	for _, s in { -1, 1 } do
		local flank = cf * CFrame.new(s * (W / 2 + 0.35), 0, 0) * CFrame.Angles(0, -s * math.pi / 2, 0)
		Build.frame(model, flank, D, HEIGHT, 3)
		Build.plinth(model, flank, D)
		table.insert(glows, Build.window(model, flank * CFrame.new(0, 6, -0.1), 3, 3.2, roof))
		local x = s * (DOOR / 2 + side / 2)
		local front = cf * CFrame.new(x, 0, -D / 2 - 0.35)
		Build.frame(model, front, side, HEIGHT, 1, false)
		Build.plinth(model, front, side)
		table.insert(glows, Build.window(model, front * CFrame.new(0, 5.6, -0.05), 2.6, 3, roof, index * 7 + s))
		Build.wallLantern(model, cf * CFrame.new(s * (DOOR / 2 + 0.55), 6.4, -D / 2 - 0.35))
		p(V(s * (DOOR / 2 + 0.25), HEIGHT / 2, -D / 2), V(0.6, HEIGHT, 1), TIMBER, WOOD)
		-- A curved brace in each corner of the doorway
		Build.beam(model, cf, V(s * DOOR / 2, 6.6, -D / 2 - 0.3), V(s * (DOOR / 2 - 1.6), 8, -D / 2 - 0.3), 0.45)

		-- Door leaf: it swings open on your screen as you walk up.
		local hinge = cf * CFrame.new(s * DOOR / 2, 0, -D / 2)
		local closed = CFrame.new(-s * DOOR / 4, 3.9, 0)
		local leaf = Kit.part(model, { name = "Door", size = V(DOOR / 2 - 0.1, 7.2, 0.35), cf = hinge * closed, color = C(124, 84, 54), mat = PLANK, collide = false })
		local knob = Kit.part(model, { shape = Enum.PartType.Ball, size = Vector3.one * 0.45, cf = hinge * closed * CFrame.new(-s * 1.5, -0.3, -0.35), color = C(230, 190, 100), mat = METAL, collide = false })
		for _, piece_ in { leaf, knob } do
			piece_:SetAttribute("Hinge", hinge)
			piece_:SetAttribute("Closed", hinge:ToObjectSpace(piece_.CFrame))
			piece_:SetAttribute("Swing", -s)
			piece_:SetAttribute("Plot", index)
			CollectionService:AddTag(piece_, "HomeDoor")
		end
	end
	-- The lock: an unseen barrier in the doorway. Only the owner's own game lets them through,
	-- and the server moves anyone else back out.
	local lock = Kit.part(model, { name = "DoorLock", size = V(DOOR, HEIGHT - 1, 0.6), cf = cf * CFrame.new(0, HEIGHT / 2, -D / 2 + 0.1), alpha = 1, shadow = false })
	lock.CanQuery = false
	lock:SetAttribute("Owner", 0)
	CollectionService:AddTag(lock, "HomeLock")
	p(V(0, (HEIGHT + 7.6) / 2, -D / 2), V(DOOR, HEIGHT - 7.6, 0.7), wall, PLASTER)
	Build.trim(model, cf * CFrame.new(0, 8, -D / 2 - 0.3), V(DOOR + 1.4, 0.8, 0.6))
	p(V(0, HEIGHT, -D / 2), V(W + 0.8, 0.7, 1.1), TIMBER, WOOD, false)
	p(V(0, HEIGHT, D / 2), V(W + 0.8, 0.7, 1.1), TIMBER, WOOD, false)

	-- Pitched roof with plastered gables. It never blocks the camera, and fades while you are in.
	local rise = 7 + (index % 3) * 0.8
	local material = if index % 2 == 0 then Enum.Material.ClayRoofTiles else Enum.Material.RoofShingles
	Build.roof(model, cf, W, D, HEIGHT, rise, roof, material, wall, roofPart)
	Build.chimney(model, cf, V(W * 0.24 * (if index % 2 == 0 then 1 else -1), HEIGHT + 2, D * 0.24), rise + 0.5, roofPart)

	-- Porch roof over the door
	for _, s in { -1, 1 } do
		p(V(s * (DOOR / 2 + 1.4), 4.4, -D / 2 - 3.6), V(0.6, 8.6, 0.6), TIMBER, WOOD)
	end
	local porch = cf * CFrame.new(0, 9.2, -D / 2 - 2.2) * CFrame.Angles(math.rad(-18), 0, 0)
	roofPart(Kit.part(model, { size = V(DOOR + 5, 0.45, 5), cf = porch, color = roof, mat = material, collide = false }))
	roofPart(Build.trim(model, porch * CFrame.new(0, -0.2, -2.5), V(DOOR + 5.2, 0.55, 0.3)))

	-- Some cottages have a dormer window in the roof.
	if index % 2 == 1 then
		local dormer = cf * CFrame.new(0, HEIGHT + rise * 0.42, -D * 0.3)
		local before = #model:GetChildren()
		roofPart(Kit.part(model, { size = V(5, 4, 4), cf = dormer, color = wall, mat = PLASTER, collide = false }))
		Build.window(model, dormer * CFrame.new(0, 0.1, -2.05), 2.4, 2.4, nil)
		for _, s in { -1, 1 } do
			Kit.part(model, { size = V(3.5, 0.45, 5), cf = dormer * CFrame.new(s * 1.45, 2.7, -0.2) * CFrame.Angles(0, 0, -s * math.rad(34)), color = roof, mat = material, collide = false })
		end
		for i, child in model:GetChildren() do
			if i > before and child:IsA("BasePart") then
				roofPart(child)
			end
		end
	end

	-- Ceiling lamp on a beam
	p(V(0, HEIGHT - 0.3, 0), V(W, 0.5, 0.6), TIMBER, WOOD, false)
	local bulb = Kit.part(model, { shape = Enum.PartType.Ball, size = Vector3.one * 1.1, cf = cf * CFrame.new(0, HEIGHT - 1.4, 0), color = C(255, 214, 150), mat = NEON, collide = false, shadow = false })
	local lampLight = Kit.light(bulb, C(255, 200, 130), 28, 1.4)
	table.insert(glows, bulb)

	-- Fireplace on the back wall; its mantel holds your trophies.
	p(V(0, 2.8, D / 2 - 1), V(8, 5, 1.3), STONE, Enum.Material.Brick)
	p(V(0, 1.9, D / 2 - 1.75), V(4.4, 2.8, 0.2), C(28, 20, 20), nil, false)
	p(V(0, 5.5, D / 2 - 1.2), V(12, 0.4, 2), TIMBER, WOOD, false)
	for i, turn in { 0.35, -0.35 } do
		Kit.part(model, { shape = Enum.PartType.Cylinder, size = V(3, 0.6, 0.6), cf = cf * CFrame.new(0, 0.75 + i * 0.2, D / 2 - 1.95) * CFrame.Angles(0, turn, 0), color = C(86, 56, 38), mat = WOOD, collide = false, shadow = false })
	end
	local embers = p(V(0, 0.62, D / 2 - 1.9), V(2.4, 0.18, 0.7), C(255, 130, 50), NEON, false)
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat = 3, 4
	fire.Parent = embers
	local fireLight = Kit.light(embers, C(255, 140, 60), 18, 1.2)
	ask(embers, "fire", "Put out fire", "owner")

	for _, x in { -3.4, 3.4 } do
		seat(V(x, 1.1, 3.6))
	end

	-- Bed
	local bed = p(V(W / 2 - 2.6, 1, -D / 2 + 5), V(4, 1.2, 6.4), TIMBER, WOOD)
	p(V(W / 2 - 2.6, 1.85, -D / 2 + 5), V(3.6, 0.6, 6), C(236, 228, 210), FABRIC, false)
	p(V(W / 2 - 2.6, 2.2, -D / 2 + 4), V(3.7, 0.35, 3.8), roof, FABRIC, false)
	p(V(W / 2 - 2.6, 2.4, -D / 2 + 7.4), V(2.8, 0.6, 1.3), C(250, 244, 230), FABRIC, false)
	p(V(W / 2 - 2.6, 2.6, -D / 2 + 8.4), V(4, 2.6, 0.4), TIMBER, WOOD, false)
	ask(bed, "rest", "Rest", "owner")

	-- Lamp switch beside the door
	local switch = p(V(DOOR / 2 + 1.4, 4, -D / 2 + 0.55), V(0.8, 1.2, 0.3), C(230, 190, 100), METAL, false)
	ask(switch, "lamps", "Lamps off", "owner")

	-- Porch and yard
	p(V(0, 0.15, -D / 2 - 2.2), V(DOOR + 7, 0.4, 3.8), C(150, 112, 76), PLANK)
	for i = 0, 2 do
		p(V((i % 2) * 0.5 - 0.25, 0.08, -D / 2 - 5.2 - i * 2), V(3.4, 0.14, 1.6), C(156, 148, 140), COBBLE, false)
	end
	for _, s in { -1, 1 } do
		local function corner(x: number, z: number): Vector3
			return (cf * CFrame.new(x, 0, z)).Position
		end
		Scenery.fence(model, corner(s * SIDE, -D / 2 - 0.6), corner(s * SIDE, -YARD + 0.4))
		Scenery.fence(model, corner(s * SIDE, -YARD + 0.4), corner(s * 4, -YARD + 0.4))
		p(V(s * 4, 2.2, -YARD + 0.4), V(0.8, 4.4, 0.8), TIMBER, WOOD)
	end

	-- Arrange post on the porch
	local post = p(V(-DOOR / 2 - 2.4, 1.6, -D / 2 - 2), V(0.8, 2.6, 0.8), TIMBER, WOOD)
	ask(post, "arrange", "Arrange furniture", "owner")

	-- Your spirit's pet house, beside the cottage and facing the road. Only you can use it.
	local spot = Layout.PetHouse
	local house = PetHouse.build(model, cf * CFrame.new(spot.x, 0, spot.z), index * 31)
	ask(house.nest, "cushion", "Let your spirit rest", "owner")
	ask(house.bowl, "feed", "Feed your spirit", "owner")
	ask(house.ball, "play", "Play", "owner")

	-- Mailbox by the gate
	p(V(-6.4, 1.6, -YARD - 0.2), V(0.4, 3.2, 0.4), TIMBER, WOOD)
	local mailbox = p(V(-6.4, 3.5, -YARD - 0.2), V(1.6, 1.2, 1.1), roof, METAL, false)
	p(V(-5.5, 4.2, -YARD - 0.2), V(0.14, 1, 0.5), C(200, 60, 60), METAL, false)
	ask(mailbox, "mail", "Check mail", "owner")

	-- Name sign beside the gate
	p(V(7, 1.4, -YARD + 0.4), V(0.4, 2.8, 0.4), TIMBER, WOOD)
	local board = Kit.part(model, { name = "NameBoard", size = V(7, 1.9, 0.35), cf = cf * CFrame.new(7.6, 3.4, -YARD + 0.1), color = TIMBER, mat = WOOD, collide = false })
	Kit.sign(board, "Empty cottage", Enum.NormalId.Front)
	-- Visitors leave their lantern at the name sign.
	ask(board, "lantern", "Leave a lantern", "visitor")

	local furnishings = Instance.new("Folder")
	furnishings.Name = "Furnishings"
	furnishings.Parent = model
	model.Parent = parent

	local lampsOn, fireOn = true, true
	return {
		index = index, cf = cf, model = model, prompts = prompts, furnishings = furnishings, lock = lock,
		label = (board:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui):FindFirstChildOfClass("TextLabel") :: TextLabel,
		denLabel = house.label,
		-- Where "go home" puts you: on the path, facing the door.
		front = (cf * CFrame.new(0, 0, -D / 2 - 7)).Position,
		door = (cf * CFrame.new(0, 0, -D / 2)).Position,
		cushion = house.cushion,
		cushionFace = house.face,
		lamps = function(on: boolean?): boolean
			lampsOn = if on == nil then not lampsOn else on
			lampLight.Enabled = lampsOn
			for _, glow in glows do
				glow.Material = if lampsOn then NEON else Enum.Material.Glass
				glow.Color = if lampsOn then C(255, 206, 130) else C(80, 86, 110)
			end
			prompts.lamps.ActionText = if lampsOn then "Lamps off" else "Lamps on"
			return lampsOn
		end,
		fire = function(on: boolean?): boolean
			fireOn = if on == nil then not fireOn else on
			fire.Enabled, fireLight.Enabled = fireOn, fireOn
			embers.Material = if fireOn then NEON else Enum.Material.Slate
			embers.Color = if fireOn then C(255, 130, 50) else C(60, 50, 50)
			prompts.fire.ActionText = if fireOn then "Put out fire" else "Light fire"
			return fireOn
		end,
	}
end

function Plots.build(parent: Instance)
	table.clear(plots)
	for index, plot in Layout.Plots do
		plots[index] = buildOne(parent, index, Layout.plotCFrame(plot))
	end
end

function Plots.get(index: number): any
	return plots[index]
end

-- Redraws one cottage for its owner (or empties it when `owner` is nil).
function Plots.render(index: number, owner: { userId: number, name: string }?, data: any?)
	local plot = plots[index]
	if not plot then
		return
	end
	local title = if owner then `{owner.name}'s cottage` else "Empty cottage"
	local hearts = data and data.hearts or 0
	local ownerId = if owner then owner.userId else 0
	plot.denLabel.Text = if owner and data and data.spiritName then `{data.spiritName}'s den  •  Bond {math.floor((data.bond or 0) / 10) + 1}` else "Spirit den"
	plot.lock:SetAttribute("Owner", ownerId)
	plot.model:SetAttribute("Owner", ownerId)
	plot.label.Text = if owner and hearts > 0 then `{title}  •  {hearts} lanterns` else title
	for _, prompt in plot.prompts do
		prompt.ObjectText = title
		prompt.Enabled = owner ~= nil
		prompt:SetAttribute("Owner", if owner then owner.userId else 0)
	end
	plot.furnishings:ClearAllChildren()
	if not owner or not data then
		plot.lamps(true)
		plot.fire(true)
		return
	end
	local floor = plot.cf * CFrame.new(0, 0.45, 0)
	for slot, id in data.den do
		local spot = SLOTS[tonumber(slot) or 0]
		if spot and furniture[id] then
			furniture[id](plot.furnishings, floor * CFrame.new(spot))
		end
	end
	for i, id in { "lantern", "sign", "seal" } do
		if data.trophies[id] then
			trophies[id](plot.furnishings, plot.cf * CFrame.new((i - 2) * 3.8, 6.6, D / 2 - 1.3))
		end
	end
end

return Plots
