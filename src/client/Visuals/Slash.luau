-- Anime strokes of light: the crescent a sword leaves, the star where it lands, ground cracks,
-- shock rings and dust. Everything is a short-lived part on this client only, and there is a
-- hard limit on how many can exist at once.
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Slash = {}

local LIMIT = 340 -- live parts, however many players are fighting
local RANGE = 140 -- beyond this nobody would see it
local WHITE = Color3.fromRGB(255, 250, 236)
local live = 0
local folder: Folder? = nil
local rng = Random.new()

local function home(): Folder
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "LanternStrokes"
		folder.Parent = Workspace
	end
	return folder :: Folder
end

local function seen(position: Vector3): boolean
	return (Workspace.CurrentCamera.CFrame.Position - position).Magnitude < RANGE
end

-- One part that tweens to `goal` over `time` and is gone.
local function stroke(cf: CFrame, size: Vector3, color: Color3, goal: { [string]: any }, time: number, alpha: number?, shape: Enum.PartType?)
	if live >= LIMIT then
		return
	end
	live += 1
	local part = Instance.new("Part")
	if shape then
		part.Shape = shape
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = alpha or 0
	part.Size = size
	part.CFrame = cf
	part.Parent = home()
	TweenService:Create(part, TweenInfo.new(time, Enum.EasingStyle.Quad), goal):Play()
	task.delay(time + 0.03, function()
		live -= 1
		part:Destroy()
	end)
end

-- An arc in front of `cf` (which faces -Z), thick in the middle and sharp at both ends.
local function crescent(cf: CFrame, color: Color3, radius: number, sweep: number, width: number, time: number)
	local count = math.max(5, math.floor(sweep / 15))
	local step = math.rad(sweep) / count
	for i = 0, count - 1 do
		local angle = -math.rad(sweep) / 2 + (i + 0.5) * step
		local taper = math.sin(math.pi * (i + 0.5) / count)
		local length = radius * step * 1.18
		for layer = 1, 2 do
			local white = layer == 2
			local r = if white then radius + width * 0.45 * taper else radius
			local wide = (if white then width * 0.22 else width) * taper + 0.08
			local at = cf * CFrame.Angles(0, -angle, 0) * CFrame.new(0, 0, -r)
			stroke(at, Vector3.new(length, 0.09, wide), if white then WHITE else color,
				{ CFrame = at * CFrame.new(0, 0, -1.3), Size = Vector3.new(length * 1.25, 0.03, wide * 0.2), Transparency = 1 }, time, if white then 0.05 else 0.3)
		end
	end
end

local function lance(cf: CFrame, color: Color3, length: number)
	for i, v in { { 0, 0, 0.34 }, { 0.5, 0.25, 0.12 }, { -0.5, -0.2, 0.12 } } do
		local at = cf * CFrame.new(v[1], v[2], -length / 2 - 1.5)
		stroke(at, Vector3.new(v[3], v[3], length), if i == 1 then WHITE else color,
			{ CFrame = at * CFrame.new(0, 0, -2.4), Size = Vector3.new(0.02, 0.02, length * 1.35), Transparency = 1 }, 0.2, 0.1)
	end
end

-- The height of the ground under a point.
local function ground(position: Vector3): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { home() }
	for _, player in game:GetService("Players"):GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(position + Vector3.new(0, 1, 0), Vector3.new(0, -12, 0), params)
	return if hit then hit.Position.Y else position.Y - 3
end

-- A ring that rushes outward along the ground.
function Slash.ring(position: Vector3, color: Color3, radius: number, time: number?)
	if not seen(position) then
		return
	end
	local centre = Vector3.new(position.X, ground(position) + 0.15, position.Z)
	local count = 26
	for i = 0, count - 1 do
		local angle = i / count * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local start = CFrame.lookAt(centre + out * 1.5, centre + out * 3)
		stroke(start, Vector3.new(0.9, 0.2, 0.5), color,
			{ CFrame = start + out * (radius - 1.5), Size = Vector3.new(radius * 0.25, 0.05, 0.25), Transparency = 1 }, time or 0.35, 0.15)
	end
end

-- Glowing splits in the ground that cool away.
function Slash.cracks(position: Vector3, color: Color3, radius: number)
	if not seen(position) then
		return
	end
	local y = ground(position) + 0.08
	for i = 0, 7 do
		local angle = i / 8 * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
		local from = Vector3.new(position.X, y, position.Z)
		for k = 1, 3 do
			angle += rng:NextNumber(-0.55, 0.55)
			local to = from + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius / 3 * rng:NextNumber(0.7, 1.15)
			local at = CFrame.lookAt((from + to) / 2, to)
			local wide = 0.5 - k * 0.12
			stroke(at, Vector3.new(wide, 0.08, (to - from).Magnitude + 0.1), color,
				{ Transparency = 1, Size = Vector3.new(0.02, 0.05, (to - from).Magnitude) }, 0.75, 0.05)
			from = to
		end
	end
end

-- The flash where a blow lands: a burst of thin spikes round a white core.
function Slash.star(position: Vector3, color: Color3, size: number)
	if not seen(position) then
		return
	end
	stroke(CFrame.new(position), Vector3.one * size * 0.28, WHITE, { Size = Vector3.one * size * 0.75, Transparency = 1 }, 0.14, 0.15, Enum.PartType.Ball)
	for i = 1, 6 do
		local at = CFrame.new(position) * CFrame.Angles(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), 0)
		local long = size * (if i % 2 == 0 then 0.6 else 1)
		stroke(at, Vector3.new(0.18, 0.18, long), if i % 2 == 0 then color else WHITE,
			{ Size = Vector3.new(0.02, 0.02, long * 2.3), Transparency = 1 }, 0.17, 0.05)
	end
end

function Slash.dust(position: Vector3, size: number)
	if not seen(position) then
		return
	end
	for _ = 1, 3 do
		local at = position + Vector3.new(rng:NextNumber(-0.8, 0.8), rng:NextNumber(0, 0.4), rng:NextNumber(-0.8, 0.8))
		stroke(CFrame.new(at), Vector3.one * size * 0.5, Color3.fromRGB(186, 164, 132),
			{ Size = Vector3.one * size * 1.5, Transparency = 1, CFrame = CFrame.new(at + Vector3.new(0, 0.7, 0)) }, 0.4, 0.75, Enum.PartType.Ball)
	end
end

-- How each sword move cuts the air: the tilt of its arc (90 is straight up and down), how far
-- round it goes, and whether it splits the ground.
local CUTS: { [string]: any } = {
	slashR = { roll = -6 }, slashL = { roll = 8 }, chop = { roll = 90 }, diagDown = { roll = 42 }, diagUp = { roll = -42 },
	thrust = { lance = true }, doubleThrust = { lance = true, twice = true }, reed = { lance = true },
	backhand = { roll = -14 }, uppercut = { roll = -78 }, flourish = { roll = 28, sweep = 250 }, cross = { roll = 45, cross = true },
	spin = { sweep = 355 }, doubleSpin = { sweep = 355, twice = true }, whirl = { roll = 12, sweep = 355 },
	slam = { roll = 90, ground = true }, cleave = { roll = 70, ground = true }, cleaveBack = { roll = -70 },
	reap = { roll = -18, sweep = 250 }, leap = { roll = 88 }, leapSlam = { roll = 90, ground = true }, ash = { sweep = 210 },
}

-- The stroke for one swing by the character whose root this is.
function Slash.swing(root: BasePart, move: string, color: Color3, finisher: boolean)
	if not seen(root.Position) then
		return
	end
	local cut = CUTS[move] or CUTS.slashR
	local base = root.CFrame * CFrame.new(0, 0.35, 0)
	local radius = if finisher then 7 else 5.6
	local width = if finisher then 1.9 else 1.25
	local function draw(extra: number)
		if not root.Parent then
			return
		end
		if cut.lance then
			lance(base * CFrame.Angles(0, extra, 0), color, if finisher then 8 else 6)
			return
		end
		crescent(base * CFrame.Angles(0, 0, math.rad((cut.roll or 0) + extra * 60)), color, radius, cut.sweep or 165, width, 0.22)
		if cut.cross then
			crescent(base * CFrame.Angles(0, 0, math.rad(-(cut.roll or 0))), color, radius, cut.sweep or 165, width, 0.22)
		end
	end
	draw(0)
	if cut.twice then
		task.delay(0.12, draw, 0.18)
	end
	if finisher or cut.ground then
		local front = root.Position + root.CFrame.LookVector * 4
		if cut.ground then
			Slash.cracks(front, color, 8)
		end
		Slash.ring(front, color, if cut.ground then 9 else 7)
	end
end

-- The oath let loose: two great circles, the ground splitting and a star at the heart of it.
function Slash.burst(root: BasePart, color: Color3)
	if not seen(root.Position) then
		return
	end
	local centre = root.Position
	for i, v in { { 0, 11 }, { 28, 8 }, { -28, 8 } } do
		task.delay((i - 1) * 0.06, function()
			crescent(CFrame.new(centre) * CFrame.Angles(0, i * 2.1, math.rad(v[1])), color, v[2], 355, 2.4, 0.34)
		end)
	end
	Slash.ring(centre, color, 17, 0.5)
	Slash.ring(centre, WHITE, 11, 0.4)
	Slash.cracks(centre, color, 13)
	Slash.star(centre + Vector3.new(0, 1, 0), color, 7)
end

return Slash
