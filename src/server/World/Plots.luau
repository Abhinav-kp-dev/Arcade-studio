-- The twelve player cottages: identical walk-in houses with a yard. Each has a locked door, a
-- bed, a fireplace, chairs, lamps, a mailbox and a pet house for your spirit. The server builds the
-- furniture and trophies, so visitors see exactly what the owner arranged.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local DenConfig = require(ReplicatedStorage.Shared.Config.Den)
local Kit = require(script.Parent.Kit)
local Cottage = require(script.Parent.Cottage)
local Scenery = require(script.Parent.Scenery)
local PetHouse = require(script.Parent.PetHouse)

local Plots = {}

local C = Color3.fromRGB
local V = Vector3.new
local WOOD, FABRIC, METAL = Enum.Material.Wood, Enum.Material.Fabric, Enum.Material.Metal
local COBBLE, NEON = Enum.Material.Cobblestone, Enum.Material.Neon

local TIMBER, STONE = C(82, 56, 40), C(128, 126, 134)
local ACCENT = C(140, 62, 54) -- quilt, cushions and mailbox

local D = Layout.Cottage.depth
local HEIGHT, FLOOR = Cottage.wallTop, Cottage.floor
local DOOR_X, DOOR = Cottage.doorX, Cottage.doorWidth
local LIFT = FLOOR - 0.45 -- how far the room sits above the ground-level floor it was laid out on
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
		piece(f, at, V(1.6, 1.1, 0.2), V(0, -0.2, 0), C(128, 92, 60), WOOD)
		piece(f, at, V(0.9, 0.15, 0.1), V(0, -0.1, -0.15), C(40, 30, 30))
		piece(f, at, V(0.4, 0.4, 0.1), V(0.45, -0.45, -0.15), C(212, 168, 86), METAL)
	end,
	bellcharm = function(f, at)
		piece(f, at, V(0.9, 0.9, 0.9), V(0, 0.3, 0), C(206, 210, 220), METAL, Enum.PartType.Ball)
		piece(f, at, V(1.2, 0.25, 1.2), V(0, -0.15, 0), C(206, 210, 220), METAL)
		piece(f, at, V(0.3, 0.6, 0.3), V(0, -0.5, 0), C(186, 120, 255), NEON)
	end,
	tidelantern = function(f, at)
		local glow = piece(f, at, V(0.8, 1.1, 0.8), V(0, 0, 0), C(90, 232, 220), NEON)
		piece(f, at, V(1.1, 0.25, 1.1), V(0, 0.7, 0), C(202, 160, 80), METAL)
		piece(f, at, V(1.1, 0.25, 1.1), V(0, -0.7, 0), C(202, 160, 80), METAL)
		Kit.light(glow, C(90, 232, 220), 8, 0.6)
	end,
	heartleaf = function(f, at)
		piece(f, at, V(0.9, 1.1, 0.9), V(0, -0.35, 0), C(140, 240, 130), NEON, Enum.PartType.Ball)
		piece(f, at, V(0.8, 0.18, 0.4), V(0.3, 0.25, 0), C(96, 150, 64), WOOD)
		piece(f, at, V(0.15, 0.7, 0.15), V(0, 0.4, 0), C(116, 80, 52), WOOD)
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
	local roof = ACCENT
	local prompts = {}
	local glows, lock = Cottage.build(model, cf, index)
	local room = cf * CFrame.new(0, LIFT, 0)
	local W = Layout.Cottage.width

	local function p(offset: Vector3, size: Vector3, color: Color3, material: Enum.Material?, collide: boolean?): Part
		return Kit.part(model, { size = size, cf = cf * CFrame.new(offset), color = color, mat = material, collide = collide })
	end
	-- A part placed on the room's floor.
	local function r(offset: Vector3, size: Vector3, color: Color3, material: Enum.Material?, collide: boolean?): Part
		return p(offset + V(0, LIFT, 0), size, color, material, collide)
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
		chair.CFrame = room * CFrame.new(offset) * CFrame.Angles(0, math.pi, 0) -- faces the fire
		chair.Color = C(110, 76, 52)
		chair.Material = WOOD
		chair.Anchored = true
		chair.TopSurface = Enum.SurfaceType.Smooth
		chair.Parent = model
		Kit.part(model, { size = V(2.4, 2.4, 0.35), cf = chair.CFrame * CFrame.new(0, 1.35, 1.1), color = TIMBER, mat = WOOD, collide = false })
		piece(model, chair.CFrame, V(2, 0.18, 1.8), V(0, 0.34, 0), roof, FABRIC)
	end

	-- Ceiling lamp on a beam
	p(V(0, HEIGHT - 0.3, 0), V(W, 0.55, 0.6), TIMBER, WOOD, false)
	local bulb = Kit.part(model, { shape = Enum.PartType.Ball, size = Vector3.one * 1.1, cf = cf * CFrame.new(0, HEIGHT - 1.4, 0), color = C(255, 214, 150), mat = NEON, collide = false, shadow = false })
	local lampLight = Kit.light(bulb, C(255, 200, 130), 28, 1.4)
	table.insert(glows, bulb)

	-- Fireplace on the back wall; its mantel holds your trophies.
	r(V(0, 2.8, D / 2 - 1), V(8, 5, 1.3), STONE, Enum.Material.Brick)
	r(V(0, 1.9, D / 2 - 1.75), V(4.4, 2.8, 0.2), C(28, 20, 20), nil, false)
	r(V(0, 5.5, D / 2 - 1.2), V(12, 0.4, 2), TIMBER, WOOD, false)
	for i, turn in { 0.35, -0.35 } do
		Kit.part(model, { shape = Enum.PartType.Cylinder, size = V(3, 0.6, 0.6), cf = room * CFrame.new(0, 0.75 + i * 0.2, D / 2 - 1.95) * CFrame.Angles(0, turn, 0), color = C(86, 56, 38), mat = WOOD, collide = false, shadow = false })
	end
	local embers = r(V(0, 0.62, D / 2 - 1.9), V(2.4, 0.18, 0.7), C(255, 130, 50), NEON, false)
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat = 3, 4
	fire.Parent = embers
	local fireLight = Kit.light(embers, C(255, 140, 60), 18, 1.2)
	ask(embers, "fire", "Put out fire", "owner")

	for _, x in { -3.4, 3.4 } do
		seat(V(x, 1.1, 3.6))
	end

	-- Bed
	local bed = r(V(W / 2 - 2.6, 1, -D / 2 + 5), V(4, 1.2, 6.4), TIMBER, WOOD)
	r(V(W / 2 - 2.6, 1.85, -D / 2 + 5), V(3.6, 0.6, 6), C(236, 228, 210), FABRIC, false)
	r(V(W / 2 - 2.6, 2.2, -D / 2 + 4), V(3.7, 0.35, 3.8), roof, FABRIC, false)
	r(V(W / 2 - 2.6, 2.4, -D / 2 + 7.4), V(2.8, 0.6, 1.3), C(250, 244, 230), FABRIC, false)
	r(V(W / 2 - 2.6, 2.6, -D / 2 + 8.4), V(4, 2.6, 0.4), TIMBER, WOOD, false)
	ask(bed, "rest", "Rest", "owner")

	-- Lamp switch beside the door
	local switch = r(V(DOOR_X - DOOR / 2 - 1.2, 4, -D / 2 + 0.55), V(0.8, 1.2, 0.3), C(230, 190, 100), METAL, false)
	ask(switch, "lamps", "Lamps off", "owner")

	-- Yard: stepping stones from the gate to the steps, and a fence
	for i = 0, 3 do
		p(V(DOOR_X + (i % 2) * 0.5 - 0.25, 0.08, -D / 2 - 4.2 - i * 2.4), V(3.4, 0.14, 1.8), C(156, 148, 140), COBBLE, false)
	end
	for _, s in { -1, 1 } do
		local function corner(x: number, z: number): Vector3
			return (cf * CFrame.new(x, 0, z)).Position
		end
		Scenery.fence(model, corner(s * SIDE, -D / 2 - 0.6), corner(s * SIDE, -YARD + 0.4))
		Scenery.fence(model, corner(s * SIDE, -YARD + 0.4), corner(s * 4, -YARD + 0.4))
		p(V(s * 4, 2.2, -YARD + 0.4), V(0.8, 4.4, 0.8), TIMBER, WOOD)
	end

	-- Arrange post beside the path
	local post = p(V(9, 1.6, -D / 2 - 4), V(0.8, 2.6, 0.8), TIMBER, WOOD)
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
		front = (cf * CFrame.new(DOOR_X, 0, -D / 2 - 7)).Position,
		door = (cf * CFrame.new(DOOR_X, 0, -D / 2)).Position,
		cushion = house.cushion,
		cushionFace = house.face,
		lamps = function(on: boolean?): boolean
			lampsOn = if on == nil then not lampsOn else on
			lampLight.Enabled = lampsOn
			for _, glow in glows do
				glow.Material = if lampsOn then NEON else Enum.Material.Glass
				glow.Color = if lampsOn then Cottage.amber else C(80, 86, 110)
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
	local floor = plot.cf * CFrame.new(0, FLOOR, 0)
	for slot, id in data.den do
		local spot = SLOTS[tonumber(slot) or 0]
		if spot and furniture[id] then
			furniture[id](plot.furnishings, floor * CFrame.new(spot))
		end
	end
	for i, id in DenConfig.TrophyOrder do
		if data.trophies[id] then
			trophies[id](plot.furnishings, plot.cf * CFrame.new((i - 3.5) * 1.9, 6.6 + LIFT, D / 2 - 1.3))
		end
	end
end

return Plots
