-- World 1, stage 2 (Drowned Archive, medium): the four private arenas of its missions. Everything
-- is built from parts in the arena's own local coordinates (x east, z south, y up from the ground)
-- and every moving piece belongs to the arena object. The step-by-step flow of each mission is in
-- src/server/Contracts/ (Ferry, Floodgates, Decoy, Vault).
--
-- A note on depth: the world sends anyone whose root drops below H - 14 back to the checkpoint, so
-- nothing a player is meant to stand on lies lower than about 10 studs below the ground.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Kit)
local Scenery = require(script.Parent.Scenery)
local Ground = require(script.Parent.Ground)

local H = Layout.H
local C = Color3.fromRGB
local Mat = Enum.Material
local WOOD, DARK, STONE = C(128, 92, 60), C(70, 48, 36), C(132, 130, 140)
local AMBER, TEAL, BRASS = C(255, 190, 90), C(110, 220, 220), C(224, 176, 80)
local WATER = C(54, 108, 128)
local CREAM = C(240, 226, 190)

local Stage2 = {}
Stage2.Builders = {}
local builders = Stage2.Builders

-- Local bounding boxes {minX, maxX, minZ, maxZ}, used to clear each arena's terrain afterwards.
Stage2.Extent = {
	ferry = { -140, 140, -75, 75 },
	floodgates = { -140, 100, -52, 52 },
	decoy = { -112, 112, -72, 90 },
	vault = { -92, 60, -50, 120 },
}

---------------------------------------------------------------------------- shared helpers

-- A standing lantern with three states: "off", "guide" (teal, the next one to reach) and "lit".
local function lamp(parent: Instance, position: Vector3, height: number?): (string) -> ()
	local h = height or 3.2
	local post = Kit.part(parent, { size = Vector3.new(0.5, h, 0.5), pos = position + Vector3.new(0, h / 2, 0), color = DARK, mat = Mat.Wood })
	post.CanQuery = false
	local glass = Kit.part(parent, { shape = Enum.PartType.Ball, size = Vector3.one * 1.5, pos = position + Vector3.new(0, h + 0.6, 0), color = C(74, 78, 96), mat = Mat.Glass, collide = false })
	local light = Kit.light(glass, AMBER, 20, 1.6)
	local function set(mode: string)
		if mode == "off" then
			glass.Material = Mat.Glass
			glass.Color = C(74, 78, 96)
			light.Enabled = false
		else
			glass.Material = Mat.Neon
			glass.Color = if mode == "guide" then TEAL else AMBER
			light.Color = glass.Color
			light.Enabled = true
		end
	end
	set("off")
	return set
end

local function waterBlock(parent: Instance, name: string, alpha: number?): Part
	local part = Kit.part(parent, { name = name, size = Vector3.one, pos = Vector3.zero, color = WATER, mat = Mat.Glass, alpha = alpha or 0.4, collide = false, shadow = false })
	part.CanQuery = false
	return part
end

-- A value that eases towards a goal and calls `apply` with every step. Used for the gates, the
-- flood and the walkway. It is parented to the arena, so it goes when the arena does.
local function animated(parent: Instance, initial: number, apply: (number) -> ())
	local value = Instance.new("NumberValue")
	value.Name = "Animated"
	value.Value = initial
	value.Parent = parent
	value.Changed:Connect(apply)
	apply(initial)
	local current: Tween? = nil
	local object = { value = value }
	function object.goTo(goal: number, seconds: number)
		if current then
			current:Cancel()
		end
		local tween = TweenService:Create(value, TweenInfo.new(math.max(seconds, 0.05), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Value = goal })
		current = tween
		tween:Play()
	end
	function object.snap(goal: number)
		if current then
			current:Cancel()
			current = nil
		end
		value.Value = goal
	end
	return object
end

-- A small wooden hull with its bow towards -Z about `base`. Returns the keel.
local function hull(parent: Instance, base: CFrame, length: number, width: number, sides: { number }?): Part
	local keel = Kit.part(parent, { name = "Hull", size = Vector3.new(width, 0.8, length), cf = base, color = DARK, mat = Mat.Wood })
	Kit.part(parent, { name = "Deck", size = Vector3.new(width - 0.6, 0.3, length - 0.6), cf = base * CFrame.new(0, 0.55, 0), color = WOOD, mat = Mat.WoodPlanks })
	for _, s in sides or { -1, 1 } do
		local edge = s * (width / 2 - 0.15)
		Kit.part(parent, { name = "Gunwale", size = Vector3.new(0.5, 1.4, length), cf = base * CFrame.new(edge, 0.9, 0), color = DARK, mat = Mat.Wood })
		local from = Vector3.new(edge, 0.9, -length / 2)
		local to = Vector3.new(0, 0.9, -length / 2 - 2.2)
		Kit.part(parent, { name = "Bow", size = Vector3.new(0.5, 1.4, (to - from).Magnitude + 0.3), cf = base * CFrame.lookAt((from + to) / 2, to), color = DARK, mat = Mat.Wood })
	end
	Kit.part(parent, { name = "Stern", size = Vector3.new(width, 1.4, 0.5), cf = base * CFrame.new(0, 0.9, length / 2), color = DARK, mat = Mat.Wood })
	return keel
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

---------------------------------------------------------------------------- The Ferry That Never Docked

local FERRY = {
	startX = -104, endX = 112, dockX = 102,
	waterY = -2.0, bedY = -5.5,
	amp = 34, period = 36, base = 13, gate = 7.5,
}
local GATE_XS = { -72, -38, -4, 30, 62, 92 }

-- The channel: a centre line that winds like a river and straightens out at the dock, a half
-- width that pinches at each pair of marker lanterns, and the sideways push of the current.
local Channel = { startX = FERRY.startX, endX = FERRY.endX, dockX = FERRY.dockX }

function Channel.center(x: number): number
	local easeIn = smooth((x - FERRY.startX) / 30)
	local easeOut = 1 - smooth((x - 66) / 40)
	return FERRY.amp * math.sin((x - FERRY.startX) / FERRY.period) * easeIn * easeOut
end

function Channel.width(x: number): number
	local w = FERRY.base
	for _, gx in GATE_XS do
		w -= (FERRY.base - FERRY.gate) * math.exp(-(((x - gx) / 7) ^ 2))
	end
	return w
end

-- the direction of travel along the channel, as an angle from east towards south
function Channel.heading(x: number): number
	return math.atan2(Channel.center(x + 0.5) - Channel.center(x - 0.5), 1)
end

-- the current sets the boat towards the outer bank of each bend (studs per second, along z)
function Channel.push(x: number): number
	return 4.5 * Channel.center(x) / FERRY.amp
end

local function buildFerry(parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Ferry"
	local keel = hull(model, CFrame.new(0, 0, 0), 12, 6.4)
	model.PrimaryPart = keel

	local function seatAt(class: string, name: string, size: Vector3, offset: Vector3): any
		local seat = Instance.new(class)
		seat.Name = name
		seat.Size = size
		seat.CFrame = CFrame.new(offset)
		seat.Anchored = true
		seat.Color = C(150, 104, 70)
		seat.Material = Mat.WoodPlanks
		seat.TopSurface = Enum.SurfaceType.Smooth
		seat.BottomSurface = Enum.SurfaceType.Smooth
		seat.Parent = model
		return seat
	end
	local helm = seatAt("VehicleSeat", "Helm", Vector3.new(2.4, 0.7, 2.2), Vector3.new(0, 1.15, 2.6))
	local seats = {
		helm,
		seatAt("Seat", "SeatPort", Vector3.new(1.8, 0.7, 1.8), Vector3.new(-1.9, 1.15, -0.8)),
		seatAt("Seat", "SeatStarboard", Vector3.new(1.8, 0.7, 1.8), Vector3.new(1.9, 1.15, -0.8)),
		seatAt("Seat", "SeatBow", Vector3.new(1.8, 0.7, 1.8), Vector3.new(0, 1.15, -3.2)),
	}
	-- a lantern on a post at the bow and a smaller one astern
	Kit.part(model, { size = Vector3.new(0.3, 3.4, 0.3), pos = Vector3.new(0, 2.4, -5.4), color = DARK, mat = Mat.Wood, collide = false })
	local bowLamp = Kit.part(model, { shape = Enum.PartType.Ball, size = Vector3.one * 1.3, pos = Vector3.new(0, 4.4, -5.4), color = AMBER, mat = Mat.Neon, collide = false })
	Kit.light(bowLamp, AMBER, 26, 1.8)
	Kit.part(model, { size = Vector3.new(0.3, 2.4, 0.3), pos = Vector3.new(0, 1.9, 5.5), color = DARK, mat = Mat.Wood, collide = false })
	local sternLamp = Kit.part(model, { shape = Enum.PartType.Ball, size = Vector3.one * 0.9, pos = Vector3.new(0, 3.3, 5.5), color = AMBER, mat = Mat.Neon, collide = false })
	Kit.light(sternLamp, AMBER, 16, 1)
	-- the wake
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(0, -0.1, 6.2)
	attachment.Parent = keel
	local wake = Instance.new("ParticleEmitter")
	wake.Texture = "rbxasset://textures/particles/smoke_main.dds"
	wake.Color = ColorSequence.new(C(220, 236, 240))
	wake.Rate = 0
	wake.Lifetime = NumberRange.new(0.9, 1.4)
	wake.Speed = NumberRange.new(2, 5)
	wake.SpreadAngle = Vector2.new(30, 8)
	wake.EmissionDirection = Enum.NormalId.Back
	wake.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3) })
	wake.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	wake.Parent = attachment
	model.Parent = parent
	return model, helm, seats, wake
end

function builders.ferry(folder: Instance, origin: Vector3, rng: Random, arena)
	local p, ground = arena.helpers(origin)
	ground(-136, 136, -68, 68)

	-- carve the channel out of the plateau, a few studs at a time
	local x = FERRY.startX
	while x < FERRY.endX + 4 do
		local x1 = x + 4
		local c0, c1 = Channel.center(x), Channel.center(x1)
		local w = math.max(Channel.width(x), Channel.width(x1)) + 2
		Ground.clear(origin.X + x, origin.X + x1, H - 8, H + 3, origin.Z + math.min(c0, c1) - w, origin.Z + math.max(c0, c1) + w)
		x = x1
	end
	-- a bed to float over and a sheet of water on it (no terrain water, so nobody can swim)
	Kit.part(folder, { name = "Riverbed", size = Vector3.new(222, 1, 110), pos = p(4, FERRY.bedY - 0.5, 0), color = C(120, 106, 86), mat = Mat.Sand })
	local water = Kit.part(folder, { name = "Water", size = Vector3.new(222, 0.3, 110), pos = p(4, FERRY.waterY, 0), color = WATER, mat = Mat.Glass, alpha = 0.3, collide = false, shadow = false })
	water.CanQuery = false

	-- stone banks along both sides, turned to follow the channel
	for _, side in { -1, 1 } do
		local sx = FERRY.startX
		while sx < FERRY.endX do
			local xm = sx + 2
			local c, w, a = Channel.center(xm), Channel.width(xm), Channel.heading(xm)
			local normal = Vector3.new(-math.sin(a), 0, math.cos(a))
			local at = Vector3.new(xm, 0, c) + normal * side * (w + 1.7)
			Kit.part(folder, { name = "Bank", size = Vector3.new(4 / math.cos(a) + 1.4, 5.8, 3.4), cf = CFrame.new(p(at.X, -2.5, at.Z)) * CFrame.Angles(0, -a, 0), color = C(118, 114, 124), mat = Mat.Cobblestone })
			sx += 4
		end
	end
	-- the channel is shut at both ends
	for _, e in { { FERRY.startX - 1.7, -1 }, { FERRY.endX + 1.7, 1 } } do
		Kit.part(folder, { name = "EndWall", size = Vector3.new(3.4, 5.8, 2 * (FERRY.base + 3.4)), pos = p(e[1], -2.5, 0), color = C(118, 114, 124), mat = Mat.Cobblestone })
	end

	-- the marker lanterns, a pair at each gap
	arena.gates = {}
	for i, gx in GATE_XS do
		local c, w = Channel.center(gx), Channel.width(gx)
		local setters = {}
		for _, side in { -1, 1 } do
			table.insert(setters, lamp(folder, p(gx, 0.4, c + side * (w + 1.7)), 6))
		end
		arena.gates[i] = {
			x = gx,
			set = function(mode: string)
				for _, set in setters do
					set(mode)
				end
			end,
		}
	end

	-- the landing: a pier on the north bank, the ferry moored at its side
	Kit.part(folder, { name = "Pier", size = Vector3.new(28, 0.5, 9), pos = p(-104, 0.25, -17), color = WOOD, mat = Mat.WoodPlanks })
	for _, v in { { -117, -21 }, { -117, -13 }, { -91, -21 }, { -91, -13 } } do
		Kit.part(folder, { size = Vector3.new(0.8, 2.6, 0.8), pos = p(v[1], 1.3, v[2]), color = DARK, mat = Mat.Wood })
	end
	local landing = Kit.part(folder, { name = "LandingSign", size = Vector3.new(7, 1.6, 0.3), pos = p(-106, 3.4, -21.4), color = WOOD, mat = Mat.WoodPlanks, collide = false })
	Kit.sign(landing, "FERRY LANDING", Enum.NormalId.Back)
	Kit.sign(landing, "FERRY LANDING", Enum.NormalId.Front)
	Kit.part(folder, { size = Vector3.new(0.4, 3.4, 0.4), pos = p(-109, 1.7, -21.4), color = DARK, mat = Mat.Wood })
	Kit.part(folder, { size = Vector3.new(0.4, 3.4, 0.4), pos = p(-103, 1.7, -21.4), color = DARK, mat = Mat.Wood })
	Scenery.lantern(folder, p(-114, 0.5, -15), true)

	-- the ferry
	local model, helm, seats, wake = buildFerry(folder)
	local boat = { model = model, helm = helm, seats = seats, wake = wake }
	function boat.pose(bx: number, bz: number, a: number)
		local at = p(bx, FERRY.waterY + 0.1, bz)
		model:PivotTo(CFrame.lookAt(at, at + Vector3.new(math.cos(a), 0, math.sin(a))))
	end
	function boat.position(): Vector3
		return model.PrimaryPart.Position
	end
	boat.startX, boat.startZ = FERRY.startX + 6, -6
	boat.pose(boat.startX, boat.startZ, 0)
	arena.boat = boat
	arena.channel = Channel

	-- the archive dock: a quay across the end of the channel and a gate beyond it
	Kit.part(folder, { name = "Quay", size = Vector3.new(24, 0.6, 36), pos = p(124, 0.2, 0), color = C(140, 136, 146), mat = Mat.Cobblestone })
	for _, z in { -8, 8 } do
		Kit.part(folder, { size = Vector3.new(0.8, 2.2, 0.8), pos = p(113.5, 1.5, z * 1.9), color = DARK, mat = Mat.Wood })
	end
	local lanterns = { Scenery.lantern(folder, p(116, 0.5, -9), false), Scenery.lantern(folder, p(116, 0.5, 9), false) }
	function arena.dockLantern(on: boolean)
		for _, set in lanterns do
			set(on)
		end
	end
	for _, z in { -9, 9 } do
		Kit.pillar(folder, p(130, 6, z), 12, 3, C(150, 146, 160), Mat.Cobblestone)
	end
	local lintel = Kit.part(folder, { name = "ArchiveArch", size = Vector3.new(3, 3, 21), pos = p(130, 13.5, 0), color = C(150, 146, 160), mat = Mat.Cobblestone })
	Kit.sign(lintel, "ARCHIVE DOCK", Enum.NormalId.Left)
	local slow = Kit.part(folder, { name = "SlowSign", size = Vector3.new(0.3, 2.2, 8), pos = p(96, 4, -19.5), color = WOOD, mat = Mat.WoodPlanks, collide = false })
	Kit.sign(slow, "SLOW AT THE DOCK", Enum.NormalId.Left)
	Kit.part(folder, { size = Vector3.new(0.5, 4, 0.5), pos = p(96, 2, -22.8), color = DARK, mat = Mat.Wood })
	Kit.part(folder, { size = Vector3.new(0.5, 4, 0.5), pos = p(96, 2, -16.2), color = DARK, mat = Mat.Wood })
	arena.dockAt = p(FERRY.dockX, 0, 0)

	-- the land round about
	arena.forest(folder, p, rng, -130, 130, -66, -54, 14, 30)
	arena.forest(folder, p, rng, -130, 130, 54, 66, 14, 30)
	arena.forest(folder, p, rng, -132, -112, -8, 40, 6, 12)
	arena.forest(folder, p, rng, 132, 134, -40, 40, 2, 6)
	for _ = 1, 12 do
		local x2 = rng:NextNumber(-100, 100)
		local c = Channel.center(x2)
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		Scenery.rock(folder, p(x2, 0, c + side * (Channel.width(x2) + rng:NextNumber(7, 14))), rng:NextNumber(0.6, 1.3), rng)
	end
	arena.surroundings(origin, rng, Stage2.Extent.ferry)
end

---------------------------------------------------------------------------- Open the Floodgates

local WEST = { high = -1.0, low = -9.5, bed = -11 }
local EAST = { high = -0.9, low = -9.9, bed = -10 }

-- A hand wheel on a stone stand: the stand takes the prompt, the wheel turns, a lamp shows
-- whether its gate is open.
local function gateWheel(parent: Instance, position: Vector3, text: string)
	local stand = Kit.part(parent, { name = "WheelStand", size = Vector3.new(2, 3.6, 2), pos = position + Vector3.new(0, 1.8, 0), color = STONE, mat = Mat.Cobblestone })
	local top = Instance.new("Model")
	top.Name = "Wheel"
	local hub = Kit.part(top, { name = "Hub", size = Vector3.new(0.7, 0.7, 0.7), pos = position + Vector3.new(0, 4.1, 0), color = BRASS, mat = Mat.Metal, collide = false })
	Kit.pillar(top, position + Vector3.new(0, 4.1, 0), 0.35, 4.2, DARK, Mat.Wood).CanCollide = false
	Kit.part(top, { size = Vector3.new(4.4, 0.3, 0.3), pos = position + Vector3.new(0, 4.35, 0), color = BRASS, mat = Mat.Metal, collide = false })
	Kit.part(top, { size = Vector3.new(0.3, 0.3, 4.4), pos = position + Vector3.new(0, 4.35, 0), color = BRASS, mat = Mat.Metal, collide = false })
	top.PrimaryPart = hub
	top.Parent = parent
	local home = top:GetPivot()
	local lampPart = Kit.part(parent, { shape = Enum.PartType.Ball, size = Vector3.one * 1.1, pos = position + Vector3.new(0, 5.9, 0), color = C(200, 60, 50), mat = Mat.Neon, collide = false })
	Kit.light(lampPart, C(255, 255, 255), 14, 1)
	local board = Kit.part(parent, { name = "Board", size = Vector3.new(5, 1.1, 0.25), pos = position + Vector3.new(0, 7.4, 0), color = WOOD, mat = Mat.WoodPlanks, collide = false })
	Kit.sign(board, text, Enum.NormalId.Front)
	Kit.sign(board, text, Enum.NormalId.Back)

	local turns = 0
	local object = { stand = stand }
	function object.setOpen(open: boolean)
		lampPart.Color = if open then C(90, 220, 120) else C(200, 60, 50)
		turns += 1
		local mine = turns
		task.spawn(function()
			for i = 1, 20 do
				if turns ~= mine or not top.Parent then
					return
				end
				top:PivotTo(home * CFrame.Angles(0, math.rad(i * 9 * (if open then 1 else -1)), 0))
				task.wait(0.04)
			end
		end)
	end
	return object
end

-- A flight of steps from (x, y) heading along (dx, dz): each step is a block down to `floorTop`.
local function steps(parent: Instance, p, x: number, z: number, dx: number, dz: number, count: number, tread: number, width: number, topFrom: number, rise: number, floorTop: number, color: Color3?)
	for i = 1, count do
		local top = topFrom + rise * i
		local height = top - floorTop
		local cx, cz = x + dx * tread * (i - 0.5), z + dz * tread * (i - 0.5)
		local size = if dx ~= 0 then Vector3.new(tread, height, width) else Vector3.new(width, height, tread)
		Kit.part(parent, { name = "Step", size = size, pos = p(cx, floorTop + height / 2, cz), color = color or C(150, 142, 150), mat = Mat.Slate })
	end
end

-- Two lock basins between three islands of ground. The west lock holds a flooded passage (and the
-- gate that shuts it while the water is high); the east basin is dry, with a walkway lying on its
-- bed that floats up as the basin fills.
function builders.floodgates(folder: Instance, origin: Vector3, rng: Random, arena)
	local p, ground, path = arena.helpers(origin)
	ground(-128, -96, -36, 36) -- the landing
	ground(-40, -12, -36, 36) -- the control platform
	ground(40, 72, -36, 36) -- the far platform
	path(-124, -98, -4, 4)
	path(-38, -14, -4, 4)
	path(42, 70, -4, 4)

	------------------------------------------------ the west lock
	Kit.part(folder, { name = "LockBed", size = Vector3.new(58, 1, 24), pos = p(-68, WEST.bed - 0.5, 0), color = C(96, 92, 100), mat = Mat.Slate })
	for _, s in { -1, 1 } do
		Kit.part(folder, { name = "LockWall", size = Vector3.new(58, 22, 4), pos = p(-68, 0, s * 12), color = C(120, 116, 128), mat = Mat.Cobblestone })
		Kit.part(folder, { name = "MouthWall", size = Vector3.new(2, 33, 9.5), pos = p(-96, 5.5, s * 9.25), color = C(120, 116, 128), mat = Mat.Cobblestone })
	end
	Kit.part(folder, { name = "MouthLintel", size = Vector3.new(2, 13, 9), pos = p(-96, 15.5, 0), color = C(110, 106, 120), mat = Mat.Slate })
	Kit.part(folder, { name = "Threshold", size = Vector3.new(2, 1, 9), pos = p(-96, -0.5, 0), color = STONE, mat = Mat.Cobblestone })
	-- stairs down at the mouth, the causeway, stairs up at the control platform
	steps(folder, p, -95, 0, 1, 0, 6, 1.6, 8, 0, -1, WEST.bed)
	steps(folder, p, -49.6, 0, 1, 0, 6, 1.6, 8, -7, 1, WEST.bed)
	Kit.part(folder, { name = "Causeway", size = Vector3.new(35.8, 4, 8), pos = p(-67.5, -9, 0), color = C(150, 142, 150), mat = Mat.Slate })
	-- the way back up from the lock's bed, for anyone who ends up down there
	steps(folder, p, -55.4, 7, 1, 0, 11, 1.4, 4, WEST.bed, 1, WEST.bed, C(170, 150, 110))

	-- the gate across the mouth: rises into the lintel as the water goes down
	local gate = Instance.new("Model")
	gate.Name = "Portcullis"
	local frame = Kit.part(gate, { name = "Frame", size = Vector3.new(0.4, 0.4, 0.4), pos = p(-96, 4.5, 0), alpha = 1, collide = false, shadow = false })
	frame.CanQuery = false
	for i = 0, 8 do
		Kit.part(gate, { size = Vector3.new(0.5, 9, 0.5), pos = p(-96, 4.5, -4 + i), color = C(60, 58, 66), mat = Mat.Metal })
	end
	for _, y in { 2, 6 } do
		Kit.part(gate, { size = Vector3.new(0.5, 0.5, 9), pos = p(-96, y, 0), color = C(60, 58, 66), mat = Mat.Metal })
	end
	gate.PrimaryPart = frame
	gate.Parent = folder
	local gateHome = gate:GetPivot()

	local waterW = waterBlock(folder, "WestWater")
	local function applyWest(level: number)
		local h = math.max(level - WEST.bed, 0.05)
		waterW.Size = Vector3.new(55, h, 20)
		waterW.Position = p(-67.5, WEST.bed + h / 2, 0)
		gate:PivotTo(gateHome + Vector3.new(0, 9.5 * math.clamp((WEST.high - level) / (WEST.high - WEST.low), 0, 1), 0))
	end
	local west = animated(folder, WEST.high, applyWest)
	arena.west = { open = false, wheels = {} }
	function arena.west.set(open: boolean)
		arena.west.open = open
		west.goTo(if open then WEST.low else WEST.high, 5)
		for _, wheel in arena.west.wheels do
			wheel.setOpen(open)
		end
	end
	function arena.west.level(): number
		return west.value.Value
	end

	------------------------------------------------ the east basin
	Kit.part(folder, { name = "BasinBed", size = Vector3.new(52, 1, 34), pos = p(14, EAST.bed - 0.5, 0), color = C(96, 92, 100), mat = Mat.Slate })
	for _, s in { -1, 1 } do
		Kit.part(folder, { name = "BasinWall", size = Vector3.new(52, 21, 4), pos = p(14, 0.5, s * 19), color = C(120, 116, 128), mat = Mat.Cobblestone })
	end
	-- stairs back up to the platform from the bed
	steps(folder, p, 2, 13, -1, 0, 10, 1.4, 4, EAST.bed, 1, EAST.bed, C(170, 150, 110))

	local walkway = Instance.new("Model")
	walkway.Name = "Walkway"
	local deck = Kit.part(walkway, { name = "Deck", size = Vector3.new(52.5, 0.8, 8), pos = p(14, EAST.low + 0.5, 0), color = WOOD, mat = Mat.WoodPlanks })
	for i = 0, 6 do
		for _, s in { -1, 1 } do
			Kit.part(walkway, { size = Vector3.new(0.4, 2, 0.4), pos = p(-8 + i * 8.5, EAST.low + 1.9, s * 3.8), color = DARK, mat = Mat.Wood, collide = false })
		end
	end
	for _, s in { -1, 1 } do
		Kit.part(walkway, { size = Vector3.new(51, 0.2, 0.2), pos = p(14.25, EAST.low + 2.6, s * 3.8), color = C(255, 208, 130), mat = Mat.Neon, collide = false })
	end
	walkway.PrimaryPart = deck
	walkway.Parent = folder
	local walkHome = walkway:GetPivot()

	local waterE = waterBlock(folder, "EastWater")
	local function applyEast(level: number)
		local h = math.max(level - EAST.bed, 0.05)
		waterE.Size = Vector3.new(52, h, 34)
		waterE.Position = p(14, EAST.bed + h / 2, 0)
		waterE.Transparency = if level <= EAST.low + 0.05 then 1 else 0.4
		walkway:PivotTo(walkHome + Vector3.new(0, level - EAST.low, 0))
	end
	local east = animated(folder, EAST.low, applyEast)
	arena.east = { open = false, wheels = {} }
	function arena.east.set(open: boolean)
		arena.east.open = open
		east.goTo(if open then EAST.high else EAST.low, 5)
		for _, wheel in arena.east.wheels do
			wheel.setOpen(open)
		end
	end
	function arena.east.level(): number
		return east.value.Value
	end
	-- the walkway is a walkway once it lies level with the platforms
	function arena.east.isUp(): boolean
		return east.value.Value >= EAST.high - 0.2
	end

	------------------------------------------------ the controls
	local westLanding = gateWheel(folder, p(-106, 0, 8), "WEST GATE")
	local westControl = gateWheel(folder, p(-30, 0, -10), "WEST GATE")
	local eastControl = gateWheel(folder, p(-22, 0, 10), "EAST GATE")
	arena.west.wheels = { westLanding, westControl }
	arena.east.wheels = { eastControl }
	arena.wheels = { west = { westLanding, westControl }, east = { eastControl } }
	arena.westWheelAt = p(-106, 0, 8)
	arena.controlAt = p(-26, 0, 0)
	arena.eastWheelAt = p(-22, 0, 10)

	-- the far platform and its lantern
	Kit.part(folder, { size = Vector3.new(8, 0.6, 8), pos = p(62, 0.3, 0), color = STONE, mat = Mat.Cobblestone, collide = false })
	arena.FarLantern = Scenery.lantern(folder, p(62, 0.6, 0), false)
	arena.farAt = p(62, 0, 0)
	-- a lamp to mark each of the ways back up
	lamp(folder, p(-38.5, 0, 7), 4)("lit")
	lamp(folder, p(-14, 0, 13), 4)("lit")
	Scenery.lantern(folder, p(-100, 0, -10), true)
	Scenery.lantern(folder, p(-36, 0, 16), true)

	arena.forest(folder, p, rng, -126, -98, -34, -14, 8, 14)
	arena.forest(folder, p, rng, -126, -98, 14, 34, 8, 14)
	arena.forest(folder, p, rng, -38, -14, -34, -16, 6, 12)
	arena.forest(folder, p, rng, -38, -14, 18, 34, 6, 12)
	arena.forest(folder, p, rng, 42, 70, -34, -10, 8, 14)
	arena.forest(folder, p, rng, 42, 70, 10, 34, 8, 14)
	for _ = 1, 8 do
		Scenery.rock(folder, p(rng:NextNumber(-124, 70), 0, if rng:NextNumber() < 0.5 then rng:NextNumber(-34, -22) else rng:NextNumber(22, 34)), rng:NextNumber(0.6, 1.3), rng)
	end
	arena.surroundings(origin, rng, Stage2.Extent.floodgates)
end

---------------------------------------------------------------------------- The Archivist's Decoy

-- Five wax seals: a colour and an imprint each. Three of them are on the couriers' satchels.
local SEALS = {
	{ name = "red circle", color = C(184, 52, 52), colorName = "red", shape = "circle", shapeName = "circle" },
	{ name = "blue diamond", color = C(60, 100, 200), colorName = "blue", shape = "diamond", shapeName = "diamond" },
	{ name = "green cross", color = C(60, 150, 80), colorName = "green", shape = "cross", shapeName = "cross" },
	{ name = "gold square", color = C(214, 164, 50), colorName = "gold", shape = "square", shapeName = "square" },
	{ name = "violet bars", color = C(130, 70, 170), colorName = "violet", shape = "bars", shapeName = "bars" },
}
Stage2.Seals = SEALS

-- Draws a seal facing -Z, centred at `at`.
local function drawSeal(parent: Instance, at: Vector3, symbol, scale: number)
	local d = 2.2 * scale
	local face = CFrame.new(at) * CFrame.Angles(0, math.rad(90), 0)
	Kit.part(parent, { name = "Wax", shape = Enum.PartType.Cylinder, size = Vector3.new(0.25, d, d), cf = face, color = symbol.color, mat = Mat.SmoothPlastic, collide = false })
	local front = at + Vector3.new(0, 0, -0.2)
	local function box(w: number, h: number, dx: number, spin: number?)
		Kit.part(parent, { name = "Mark", size = Vector3.new(w * d, h * d, 0.2), cf = CFrame.new(front + Vector3.new(dx * d, 0, 0)) * CFrame.Angles(0, 0, spin or 0), color = CREAM, mat = Mat.SmoothPlastic, collide = false })
	end
	if symbol.shape == "circle" then
		Kit.part(parent, { name = "Mark", shape = Enum.PartType.Cylinder, size = Vector3.new(0.2, d * 0.5, d * 0.5), cf = CFrame.new(front) * CFrame.Angles(0, math.rad(90), 0), color = CREAM, mat = Mat.SmoothPlastic, collide = false })
	elseif symbol.shape == "square" then
		box(0.5, 0.5, 0)
	elseif symbol.shape == "diamond" then
		box(0.55, 0.55, 0, math.pi / 4)
	elseif symbol.shape == "cross" then
		box(0.7, 0.16, 0)
		box(0.16, 0.7, 0)
	else
		box(0.14, 0.6, -0.22)
		box(0.14, 0.6, 0)
		box(0.14, 0.6, 0.22)
	end
end

local COURIERS = {
	{ name = "Courier Pell", style = "nera", x = -44 },
	{ name = "Courier Hale", style = "rook", x = 0 },
	{ name = "Courier Wren", style = "lumi", x = 44 },
}
Stage2.Couriers = COURIERS

-- A harbour: a ledger on a lectern ashore, a jetty, and three moored boats, one courier on each.
function builders.decoy(folder: Instance, origin: Vector3, rng: Random, arena)
	local p, ground, path = arena.helpers(origin)
	ground(-100, 100, -64, 28)
	path(-4, 4, -60, 28)

	-- the harbour water: a shallow bed, a sheet over it, and walls so nobody wanders off
	Kit.part(folder, { name = "HarbourBed", size = Vector3.new(206, 1, 58), pos = p(0, -5, 57), color = C(120, 106, 86), mat = Mat.Sand })
	local water = Kit.part(folder, { name = "HarbourWater", size = Vector3.new(206, 0.3, 58), pos = p(0, -1.2, 57), color = WATER, mat = Mat.Glass, alpha = 0.3, collide = false, shadow = false })
	water.CanQuery = false
	Kit.part(folder, { name = "SeaWall", size = Vector3.new(210, 14, 3), pos = p(0, 1.2, 87.5), color = C(118, 114, 124), mat = Mat.Cobblestone })
	for _, s in { -1, 1 } do
		Kit.part(folder, { name = "SeaWall", size = Vector3.new(3, 14, 60), pos = p(s * 104.5, 1.2, 57), color = C(118, 114, 124), mat = Mat.Cobblestone })
	end

	-- the jetty along the shore, with a lantern or two
	Kit.part(folder, { name = "Jetty", size = Vector3.new(150, 0.5, 8), pos = p(0, 0.25, 31), color = WOOD, mat = Mat.WoodPlanks })
	for _, x in { -72, -48, -24, 0, 24, 48, 72 } do
		Kit.part(folder, { size = Vector3.new(0.8, 2.4, 0.8), pos = p(x, 1.2, 34.6), color = DARK, mat = Mat.Wood })
	end
	for _, x in { -60, -22, 22, 60 } do
		Scenery.lantern(folder, p(x, 0.5, 28.8), true, true)
	end

	-- the boats and their couriers: a boat, a crate, a satchel, and a seal that the contract sets
	arena.couriers = {}
	for i, info in COURIERS do
		local base = CFrame.new(p(info.x, -1.0, 42)) * CFrame.Angles(0, math.rad(90), 0)
		hull(folder, base, 11, 5, { -1 })
		Kit.part(folder, { name = "Gangway", size = Vector3.new(3, 0.3, 5.6), pos = p(info.x, 0.15, 37.2), color = WOOD, mat = Mat.WoodPlanks })
		local deckY = -0.3
		Kit.part(folder, { name = "Crate", size = Vector3.new(3.8, 1.4, 2.2), pos = p(info.x - 2.4, deckY + 0.7, 41.4), color = WOOD, mat = Mat.WoodPlanks })
		local satchelAt = p(info.x - 2.4, deckY + 1.4 + 1.3, 41.4)
		Kit.part(folder, { name = "Satchel", size = Vector3.new(3.4, 2.6, 1.6), pos = satchelAt, color = C(120, 78, 50), mat = Mat.Fabric })
		Kit.part(folder, { name = "Flap", size = Vector3.new(3.5, 0.5, 1.7), pos = satchelAt + Vector3.new(0, 1.2, 0), color = C(90, 58, 38), mat = Mat.Fabric, collide = false })
		local sealFolder = Instance.new("Folder")
		sealFolder.Name = "Seal"
		sealFolder.Parent = folder
		local sealAt = satchelAt + Vector3.new(0, 0.1, -0.95)
		-- a prompt part by the courier, invisible
		local talk = Kit.part(folder, { name = "Talk", size = Vector3.new(3, 5, 3), pos = p(info.x + 2.5, deckY + 2.5, 42), alpha = 1, collide = false, shadow = false })
		talk.CanQuery = false
		arena.couriers[i] = {
			name = info.name, style = info.style, talk = talk, seal = sealFolder, symbol = nil,
			feet = p(info.x + 2.5, deckY, 42),
		}
		local plaque = Kit.part(folder, { name = "Nameplate", size = Vector3.new(4.6, 1, 0.25), pos = p(info.x, 5.6, 39.6), color = WOOD, mat = Mat.WoodPlanks, collide = false })
		Kit.sign(plaque, info.name, Enum.NormalId.Front)
		Kit.part(folder, { size = Vector3.new(0.3, 5.6, 0.3), pos = p(info.x - 2, 2.8, 39.6), color = DARK, mat = Mat.Wood, collide = false })
		Kit.part(folder, { size = Vector3.new(0.3, 5.6, 0.3), pos = p(info.x + 2, 2.8, 39.6), color = DARK, mat = Mat.Wood, collide = false })
		arena.couriers[i].sealAt = sealAt
	end
	-- (re)draws the seal on one satchel
	function arena.setSeal(i: number, symbol)
		local courier = arena.couriers[i]
		courier.seal:ClearAllChildren()
		courier.symbol = symbol
		drawSeal(courier.seal, courier.sealAt, symbol, 1)
	end
	arena.boatsAt = p(0, 0, 40)

	-- the ledger, on a lectern where the jetty meets the shore
	local deskAt = p(0, 0, 12)
	Kit.part(folder, { size = Vector3.new(1.2, 3.6, 1.2), pos = deskAt + Vector3.new(0, 1.8, 0), color = DARK, mat = Mat.Wood })
	arena.ledger = Kit.part(folder, { name = "Ledger", size = Vector3.new(4, 0.5, 3), cf = CFrame.new(deskAt + Vector3.new(0, 3.9, 0)) * CFrame.Angles(math.rad(-18), 0, 0), color = C(236, 214, 160), mat = Mat.Fabric })
	Kit.part(folder, { size = Vector3.new(4.3, 0.3, 3.3), cf = CFrame.new(deskAt + Vector3.new(0, 3.65, 0)) * CFrame.Angles(math.rad(-18), 0, 0), color = C(110, 60, 40), mat = Mat.Wood, collide = false })
	local board = Kit.part(folder, { name = "LedgerSign", size = Vector3.new(5, 1.2, 0.25), pos = deskAt + Vector3.new(0, 6.2, 1.5), color = WOOD, mat = Mat.WoodPlanks, collide = false })
	Kit.sign(board, "DOCK LEDGER", Enum.NormalId.Front)
	Kit.sign(board, "DOCK LEDGER", Enum.NormalId.Back)
	Kit.part(folder, { size = Vector3.new(0.3, 3, 0.3), pos = deskAt + Vector3.new(-2.2, 4.6, 1.5), color = DARK, mat = Mat.Wood, collide = false })
	Kit.part(folder, { size = Vector3.new(0.3, 3, 0.3), pos = deskAt + Vector3.new(2.2, 4.6, 1.5), color = DARK, mat = Mat.Wood, collide = false })
	arena.ledgerAt = deskAt

	-- cargo and a warehouse
	for _, v in { { -14, 8 }, { 14, 8 }, { -20, 18 }, { 18, 20 }, { -30, 14 } } do
		if rng:NextNumber() < 0.5 then
			Scenery.barrel(folder, p(v[1], 0, v[2]), rng)
		else
			Scenery.crate(folder, p(v[1], 0, v[2]), rng)
		end
	end
	Scenery.house(folder, CFrame.new(p(-56, 0, -14)) * CFrame.Angles(0, math.rad(90), 0), 12, 10, C(120, 116, 130), C(60, 62, 82), "cottage2")
	Scenery.house(folder, CFrame.new(p(60, 0, -20)) * CFrame.Angles(0, math.rad(-90), 0), 12, 10, C(120, 116, 130), C(60, 62, 82), "cottage2")
	arena.forest(folder, p, rng, -98, -66, -62, -34, 10, 20)
	arena.forest(folder, p, rng, 66, 98, -62, -34, 10, 20)
	arena.forest(folder, p, rng, -20, 20, -62, -48, 5, 12)
	arena.forest(folder, p, rng, -98, -66, 0, 24, 5, 10)
	arena.forest(folder, p, rng, 66, 98, 0, 24, 5, 10)
	Scenery.lantern(folder, p(-8, 0, -30), true)
	Scenery.lantern(folder, p(8, 0, -30), true)
	arena.surroundings(origin, rng, Stage2.Extent.decoy)
end

---------------------------------------------------------------------------- Find the Archivist's Map

-- The vault is a walled pit with a stair that winds up through it: a long flight, a landing, a
-- second flight north, a landing, and a third flight east to a dry ledge. The floor and every step
-- stand on the pit's floor. The door is in the south wall, the stair down to the stand inside it.
local VAULT = { floor = -10, ledge = 12, maxWater = 9, x0 = -64, x1 = 24, z0 = -24, z1 = 52 }
Stage2.Vault = VAULT

function builders.vault(folder: Instance, origin: Vector3, rng: Random, arena)
	local p, ground, path = arena.helpers(origin)
	local V = VAULT
	ground(-60, 60, 56, 116)
	path(-4, 4, 56, 104)

	-- floor and walls of the pit
	Kit.part(folder, { name = "VaultFloor", size = Vector3.new(88, 1, 76), pos = p(-20, V.floor - 0.5, 14), color = C(84, 82, 96), mat = Mat.Slate })
	local wallColor = C(112, 108, 120)
	Kit.part(folder, { name = "WestWall", size = Vector3.new(3, 38.5, 82), pos = p(-65.5, 8.75, 14), color = wallColor, mat = Mat.Cobblestone })
	Kit.part(folder, { name = "EastWall", size = Vector3.new(3, 38.5, 82), pos = p(25.5, 8.75, 14), color = wallColor, mat = Mat.Cobblestone })
	Kit.part(folder, { name = "NorthWall", size = Vector3.new(94, 38.5, 3), pos = p(-20, 8.75, -25.5), color = wallColor, mat = Mat.Cobblestone })
	Kit.part(folder, { name = "SouthWallW", size = Vector3.new(61, 38.5, 3), pos = p(-36.5, 8.75, 53.5), color = wallColor, mat = Mat.Cobblestone })
	Kit.part(folder, { name = "SouthWallE", size = Vector3.new(21, 38.5, 3), pos = p(16.5, 8.75, 53.5), color = wallColor, mat = Mat.Cobblestone })
	local lintel = Kit.part(folder, { name = "DoorLintel", size = Vector3.new(12, 19, 3), pos = p(0, 18.5, 53.5), color = C(104, 100, 114), mat = Mat.Slate })
	Kit.part(folder, { name = "Threshold", size = Vector3.new(12, 1, 4), pos = p(0, -0.5, 54), color = STONE, mat = Mat.Cobblestone })
	local plaque = Kit.part(folder, { name = "VaultSign", size = Vector3.new(9, 2, 0.3), pos = p(0, 13, 55.15), color = WOOD, mat = Mat.WoodPlanks, collide = false })
	Kit.sign(plaque, "ARCHIVE VAULT", Enum.NormalId.Back)
	lintel.CanQuery = false
	for _, x in { -8, 8 } do
		Kit.pillar(folder, p(x, 5, 57), 10, 2.6, C(150, 146, 160), Mat.Cobblestone)
	end

	-- the door's portcullis, up in the lintel until the map is lifted
	local door = Instance.new("Model")
	door.Name = "VaultGate"
	local frame = Kit.part(door, { name = "Frame", size = Vector3.new(0.4, 0.4, 0.4), pos = p(0, 4.5, 53.5), alpha = 1, collide = false, shadow = false })
	frame.CanQuery = false
	for i = 0, 8 do
		Kit.part(door, { size = Vector3.new(0.5, 9, 0.6), pos = p(-5.5 + i * 1.375, 4.5, 53.5), color = C(60, 58, 66), mat = Mat.Metal })
	end
	for _, y in { 2, 6 } do
		Kit.part(door, { size = Vector3.new(12, 0.5, 0.6), pos = p(0, y, 53.5), color = C(60, 58, 66), mat = Mat.Metal })
	end
	door.PrimaryPart = frame
	door.Parent = folder
	local doorHome = door:GetPivot()
	local gate = animated(folder, 1, function(open: number)
		door:PivotTo(doorHome + Vector3.new(0, 10 * open, 0))
	end)
	arena.gate = {
		open = function(slow: boolean?)
			if slow then
				gate.goTo(1, 1.2)
			else
				gate.snap(1)
			end
		end,
		close = function()
			gate.goTo(0, 0.6)
		end,
	}

	-- the stair down from the door to the vault's floor
	steps(folder, p, 0, 52, 0, -1, 9, 1.6, 8, 0, -1, V.floor, C(170, 160, 150))

	-- the stand: a low dais, a plinth, the map
	local standAt = p(-12, 0, 28)
	Kit.pillar(folder, p(-12, V.floor + 0.5, 28), 1, 5.4, C(120, 116, 130), Mat.Slate)
	local plinth = Kit.pillar(folder, p(-12, V.floor + 2.5, 28), 3, 2.2, C(150, 146, 160), Mat.Cobblestone)
	plinth.Name = "MapStand"
	Kit.light(plinth, TEAL, 22, 1.4)
	arena.stand = plinth
	arena.standAt = p(-12, V.floor + 4, 28)
	arena.map = Kit.part(folder, { name = "Map", size = Vector3.new(1.8, 0.3, 2.6), cf = CFrame.new(p(-12, V.floor + 4.2, 28)) * CFrame.Angles(0, math.rad(20), 0), color = CREAM, mat = Mat.Fabric, collide = false })
	arena.mapStandAt = standAt

	-- the winding stair: markers stand beside it and light when the map is taken
	local markers = {}
	local function mark(x: number, y: number, z: number)
		table.insert(markers, lamp(folder, p(x, y, z), 3.4))
	end
	local stone = C(150, 142, 150)
	-- flight one: west from the stand
	steps(folder, p, -20, 28, -1, 0, 7, 2.2, 8, V.floor, 1, V.floor, stone)
	mark(-25.5, -7, 31.2)
	mark(-32.1, -4, 31.2)
	-- landing one
	Kit.part(folder, { name = "LandingOne", size = Vector3.new(12, -3 - V.floor, 12), pos = p(-41.4, V.floor + (-3 - V.floor) / 2, 28), color = C(170, 160, 150), mat = Mat.Cobblestone })
	mark(-45, -3, 32)
	-- flight two: north from landing one
	steps(folder, p, -41.4, 22, 0, -1, 7, 2.2, 8, -3, 1, V.floor, stone)
	mark(-44.6, 0, 16.5)
	mark(-44.6, 3, 9.9)
	-- landing two
	Kit.part(folder, { name = "LandingTwo", size = Vector3.new(12, 4 - V.floor, 12), pos = p(-41.4, V.floor + (4 - V.floor) / 2, 0.6), color = C(170, 160, 150), mat = Mat.Cobblestone })
	mark(-45, 4, -3.5)
	-- flight three: east to the dry ledge
	steps(folder, p, -35.4, 0.6, 1, 0, 8, 2.2, 8, 4, 1, V.floor, stone)
	mark(-30, 7, -2.8)
	mark(-23.3, 10, -2.8)
	-- the dry ledge
	Kit.part(folder, { name = "DryLedge", size = Vector3.new(27.8, 1, 17), pos = p(-3.9, V.ledge - 0.5, 0.5), color = C(170, 160, 150), mat = Mat.Cobblestone })
	for _, v in { { -16, -7 }, { -16, 8 }, { 8, -7 }, { 8, 8 } } do
		Kit.pillar(folder, p(v[1], (V.ledge + V.floor) / 2 - 0.5, v[2]), V.ledge - V.floor - 1, 2, C(130, 126, 140), Mat.Cobblestone)
	end
	arena.ledgeLantern = Scenery.lantern(folder, p(2, V.ledge, 0.5), false)
	arena.ledgeAt = p(-6, V.ledge, 0.5)
	arena.markers = function(on: boolean)
		for _, set in markers do
			set(if on then "lit" else "off")
		end
	end
	arena.markers(false)

	-- the flood
	local water = waterBlock(folder, "Flood", 0.45)
	function arena.setWater(level: number)
		local h = math.max(level - V.floor, 0.05)
		water.Size = Vector3.new(87, h, 75)
		water.Position = p(-20, V.floor + h / 2, 14)
		water.Transparency = if level <= V.floor + 0.05 then 1 else 0.45
	end
	arena.setWater(V.floor)

	-- stacks of old shelves down the east side, and a few stone seats
	for i, z in { -16, -4, 8, 20, 32 } do
		Kit.part(folder, { name = "Shelf", size = Vector3.new(3, 14, 7), pos = p(21, V.floor + 7, z), color = C(96, 70, 52), mat = Mat.Wood })
		for k = 1, 3 do
			Kit.part(folder, { size = Vector3.new(0.4, 1.4, 5.6), pos = p(19.3, V.floor + 2.5 + k * 3.4, z), color = if (i + k) % 2 == 0 then C(150, 60, 56) else C(70, 90, 140), mat = Mat.Fabric, collide = false })
		end
	end

	-- outside the door
	Scenery.lantern(folder, p(-12, 0, 62), true)
	Scenery.lantern(folder, p(12, 0, 62), true)
	arena.forest(folder, p, rng, -58, -14, 62, 112, 12, 24)
	arena.forest(folder, p, rng, 14, 58, 62, 112, 12, 24)
	for _ = 1, 8 do
		Scenery.rock(folder, p(rng:NextNumber(-56, 56), 0, rng:NextNumber(66, 112)), rng:NextNumber(0.6, 1.3), rng)
	end
	arena.surroundings(origin, rng, Stage2.Extent.vault)
end

return Stage2
