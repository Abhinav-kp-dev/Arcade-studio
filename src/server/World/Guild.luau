-- The Wickrest guild hall: a big walk-in building with the contract board, Captain Mira's desk,
-- Nera's map table, a party table, seats by the fire and the roll of honour.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Kit)
local Build = require(script.Parent.Build)

local Guild = {}

local C = Color3.fromRGB
local V = Vector3.new
local WOOD, TIMBER, STONE = C(132, 94, 62), C(78, 52, 36), C(126, 122, 130)
local PLASTER, ROOF, CREAM, GOLD = C(230, 214, 184), C(84, 62, 140), C(236, 222, 186), C(255, 196, 100)
local BANNER = C(128, 40, 58)
local PLANK, COBBLE, METAL, FABRIC, NEON = Enum.Material.WoodPlanks, Enum.Material.Cobblestone, Enum.Material.Metal, Enum.Material.Fabric, Enum.Material.Neon

local DOOR = 14

function Guild.build(parent: Instance, out)
	local model = Instance.new("Model")
	model.Name = "GuildHall"
	local W, D, HEIGHT = Layout.GuildHall.width, Layout.GuildHall.depth, Layout.GuildHall.height
	-- Local space: floor centre at the origin, the door on -Z.
	local base = CFrame.new(Layout.Guild)

	local function p(offset: Vector3, size: Vector3, color: Color3, material: Enum.Material?, collide: boolean?): Part
		return Kit.part(model, { size = size, cf = base * CFrame.new(offset), color = color, mat = material, collide = collide })
	end
	local function roofPart(part: BasePart)
		part:SetAttribute("Building", "guild")
		CollectionService:AddTag(part, "FadeRoof")
	end
	local function lamp(offset: Vector3, range: number)
		local bulb = Kit.part(model, { shape = Enum.PartType.Ball, size = Vector3.one * 1.3, cf = base * CFrame.new(offset), color = C(255, 214, 150), mat = NEON, collide = false, shadow = false })
		Kit.light(bulb, C(255, 196, 120), range, 0.9)
		return bulb
	end
	local function seat(offset: Vector3, facing: number)
		local s = Instance.new("Seat")
		s.Size = V(3, 0.6, 2.2)
		s.CFrame = base * CFrame.new(offset) * CFrame.Angles(0, facing, 0)
		s.Color = WOOD
		s.Material = Enum.Material.Wood
		s.Anchored = true
		s.TopSurface = Enum.SurfaceType.Smooth
		s.Parent = model
		Kit.part(model, { size = V(3, 2.4, 0.4), cf = s.CFrame * CFrame.new(0, 1.4, 1.1), color = TIMBER, mat = Enum.Material.Wood, collide = false })
	end

	-- Floor and front steps
	p(V(0, 0.1, 0), V(W + 2, 0.5, D + 2), STONE, COBBLE)
	p(V(0, 0.32, 0), V(W, 0.3, D), C(150, 112, 78), PLANK)
	p(V(0, 0.12, -D / 2 - 3), V(DOOR + 6, 0.35, 5), STONE, COBBLE)
	p(V(0, 0.5, 2), V(10, 0.08, D - 8), BANNER, FABRIC, false)
	p(V(0, 0.52, 2), V(7, 0.08, D - 9), C(176, 130, 70), FABRIC, false)

	-- Walls: stone to waist height, plaster above, dark timber frame
	local function wall(offset: Vector3, size: Vector3)
		p(V(offset.X, HEIGHT / 2, offset.Z), V(size.X, HEIGHT, size.Z), PLASTER, Enum.Material.Plaster)
		p(V(offset.X, 1.8, offset.Z), V(size.X + 0.2, 3.2, size.Z + 0.2), STONE, COBBLE, false)
	end
	wall(V(0, 0, D / 2), V(W, 0, 1))
	wall(V(-W / 2, 0, 0), V(1, 0, D))
	wall(V(W / 2, 0, 0), V(1, 0, D))
	local side = (W - DOOR) / 2
	for _, s in { -1, 1 } do
		wall(V(s * (DOOR / 2 + side / 2), 0, -D / 2), V(side, 0, 1))
	end
	p(V(0, HEIGHT - 2.5, -D / 2), V(DOOR, 5, 1), PLASTER, Enum.Material.Plaster)
	for _, s in { -1, 1 } do
		-- Door posts, and the big doors standing open
		p(V(s * (DOOR / 2 + 0.3), (HEIGHT - 5) / 2, -D / 2), V(1.2, HEIGHT - 5, 1.6), TIMBER, Enum.Material.Wood)
		Kit.part(model, { size = V(6.6, HEIGHT - 5.4, 0.5), cf = base * CFrame.new(s * (DOOR / 2 + 0.9), (HEIGHT - 5.4) / 2 + 0.4, -D / 2 - 3.6) * CFrame.Angles(0, s * math.rad(78), 0), color = WOOD, mat = PLANK })
		for _, z in { -D / 2, D / 2 } do
			p(V(s * W / 2, HEIGHT / 2, z), V(2, HEIGHT + 0.4, 2), TIMBER, Enum.Material.Wood)
		end
		p(V(s * W / 2, HEIGHT / 2, 0), V(1.6, HEIGHT, 1.2), TIMBER, Enum.Material.Wood, false)
		-- Banners beside the door
		p(V(s * 8.8, 9, -D / 2 - 0.9), V(2.4, 7, 0.2), BANNER, FABRIC, false)
		p(V(s * 8.8, 10, -D / 2 - 1.05), V(1, 1.4, 0.1), GOLD, NEON, false)
	end
	for _, y in { HEIGHT, 5.5 } do
		p(V(0, y, D / 2), V(W + 1, 0.8, 1.4), TIMBER, Enum.Material.Wood, false)
		p(V(-W / 2, y, 0), V(1.4, 0.8, D + 1), TIMBER, Enum.Material.Wood, false)
		p(V(W / 2, y, 0), V(1.4, 0.8, D + 1), TIMBER, Enum.Material.Wood, false)
	end
	p(V(0, HEIGHT, -D / 2), V(W + 1, 0.8, 1.4), TIMBER, Enum.Material.Wood, false)
	local name = p(V(0, HEIGHT - 2.4, -D / 2 - 0.8), V(13, 2.6, 0.4), TIMBER, Enum.Material.Wood, false)
	Kit.sign(name, "WICKREST GUILD", Enum.NormalId.Front)

	-- Outer faces: framing, stone base and shuttered windows on two floors
	local back = base * CFrame.new(0, 0, D / 2 + 0.55) * CFrame.Angles(0, math.pi, 0)
	Build.frame(model, back, W, HEIGHT, 6)
	Build.plinth(model, back, W)
	for _, x in { -18, -6, 6, 18 } do
		Build.window(model, back * CFrame.new(x, 7, 0), 3.4, 4.4, ROOF)
	end
	for _, s in { -1, 1 } do
		local flank = base * CFrame.new(s * (W / 2 + 0.55), 0, 0) * CFrame.Angles(0, -s * math.pi / 2, 0)
		Build.frame(model, flank, D, HEIGHT, 4)
		Build.plinth(model, flank, D)
		for _, z in { -10, 10 } do
			Build.window(model, flank * CFrame.new(z, 7, 0), 3.4, 4.4, ROOF)
			Build.window(model, flank * CFrame.new(z, 13.2, 0), 2.4, 2.2, nil)
		end
		local front = base * CFrame.new(s * (DOOR / 2 + side / 2), 0, -D / 2 - 0.55)
		Build.frame(model, front, side, HEIGHT, 3)
		Build.plinth(model, front, side)
		for _, x in { -4.4, 4.4 } do
			Build.window(model, front * CFrame.new(x, 7, 0), 3, 4.4, ROOF, math.floor(x) + s * 3 + 20)
			Build.window(model, front * CFrame.new(x, 13, 0), 2.6, 2.4, nil)
		end
		Build.wallLantern(model, base * CFrame.new(s * (DOOR / 2 + 1.6), 8, -D / 2 - 0.55))
		-- Braces that round off the doorway, and the porch columns
		Build.beam(model, base, V(s * DOOR / 2, 7.4, -D / 2 - 0.5), V(s * (DOOR / 2 - 3.2), HEIGHT - 5, -D / 2 - 0.5), 0.7)
		p(V(s * (DOOR / 2 + 3.4), 0.9, -D / 2 - 5), V(2.6, 1.4, 2.6), STONE, COBBLE)
		p(V(s * (DOOR / 2 + 3.4), 6.6, -D / 2 - 5), V(1.3, 10.4, 1.3), TIMBER, Enum.Material.Wood)
		Build.beam(model, base, V(s * (DOOR / 2 + 3.4), 9, -D / 2 - 5), V(s * (DOOR / 2 + 0.8), 11.6, -D / 2 - 5), 0.5)
	end

	-- A great gabled roof that never blocks the camera and fades while you are inside, with a
	-- cross gable over the door and a bell turret on the ridge.
	local TILE = Enum.Material.RoofShingles
	Build.roof(model, base, W, D, HEIGHT, 13, ROOF, TILE, PLASTER, roofPart)
	Build.roof(model, base * CFrame.new(0, 0, -D / 2 + 4.4) * CFrame.Angles(0, math.pi / 2, 0), 9, 22, HEIGHT, 10, ROOF, TILE, PLASTER, roofPart)
	local ring = Kit.pillar(model, (base * CFrame.new(0, HEIGHT + 4.4, -D / 2 - 0.6)).Position, 0.4, 5, TIMBER, Enum.Material.Wood)
	ring.CFrame = base * CFrame.new(0, HEIGHT + 4.4, -D / 2 - 0.6) * CFrame.Angles(0, math.pi / 2, 0)
	local glass = Kit.pillar(model, ring.Position, 0.5, 4, C(255, 210, 140), NEON)
	glass.CFrame = ring.CFrame
	for _, angle in { 0, math.pi / 2 } do
		roofPart(Build.trim(model, base * CFrame.new(0, HEIGHT + 4.4, -D / 2 - 0.95) * CFrame.Angles(0, 0, angle), V(4.2, 0.25, 0.15)))
	end
	roofPart(ring)
	roofPart(glass)
	local porch = base * CFrame.new(0, 12.2, -D / 2 - 3.2) * CFrame.Angles(math.rad(-14), 0, 0)
	roofPart(Kit.part(model, { size = V(DOOR + 10, 0.5, 7), cf = porch, color = ROOF, mat = TILE, collide = false }))
	roofPart(Build.trim(model, porch * CFrame.new(0, -0.2, -3.5), V(DOOR + 10.2, 0.7, 0.4)))

	local tower = HEIGHT + 12
	for _, x in { -2.8, 2.8 } do
		for _, z in { -2.8, 2.8 } do
			roofPart(Build.trim(model, base * CFrame.new(x, tower + 3.4, z), V(0.8, 6.8, 0.8)))
		end
	end
	roofPart(Build.trim(model, base * CFrame.new(0, tower + 1.2, 0), V(7, 0.6, 7)))
	local bell = Kit.part(model, { shape = Enum.PartType.Ball, size = V(2.6, 2.6, 2.6), cf = base * CFrame.new(0, tower + 3.8, 0), color = C(214, 168, 80), mat = METAL, collide = false })
	roofPart(bell)
	Build.roof(model, base * CFrame.new(0, 0, 0), 5, 7, tower + 6.6, 5, ROOF, TILE, PLASTER, roofPart)
	Build.chimney(model, base, V(W * 0.34, HEIGHT + 5, D * 0.2), 9, roofPart)

	-- Rafters with hanging lamps
	for _, x in { -16, 0, 16 } do
		p(V(x, HEIGHT - 0.6, 0), V(0.9, 0.9, D), TIMBER, Enum.Material.Wood, false)
		p(V(x, HEIGHT - 2.4, 0), V(0.12, 3, 0.12), C(60, 54, 50), METAL, false)
		lamp(V(x, HEIGHT - 4.4, 0), 30)
	end

	-- Contract board on the west wall
	local boardAt = V(-W / 2 + 0.9, 5, 0)
	local board = Kit.part(model, { name = "GuildBoard", size = V(0.5, 6, 10), cf = base * CFrame.new(boardAt), color = WOOD, mat = PLANK })
	local header = p(boardAt + V(0.1, 3.8, 0), V(0.7, 1.4, 10.6), TIMBER, Enum.Material.Wood)
	Kit.sign(header, "CONTRACTS", Enum.NormalId.Right)
	local rng = Random.new(7)
	for i = 1, 9 do
		local col, row = (i - 1) % 3 - 1, math.floor((i - 1) / 3) - 1
		Kit.part(model, { size = V(0.1, 1.5, 2), cf = base * CFrame.new(boardAt + V(0.32, row * -1.8, col * 2.9)) * CFrame.Angles(rng:NextNumber(-0.12, 0.12), 0, 0), color = CREAM, collide = false })
	end
	out.BoardPrompt = Kit.prompt(board, "Contracts", "Guild board")
	out.BoardPrompt.MaxActivationDistance = 14

	-- Captain Mira's desk at the back, under a crest
	p(V(0, 1.9, D / 2 - 8), V(12, 3, 2.4), WOOD, PLANK)
	p(V(0, 3.55, D / 2 - 8), V(12.6, 0.3, 3), TIMBER, Enum.Material.Wood)
	p(V(-3, 3.8, D / 2 - 8), V(2.2, 0.2, 1.6), CREAM, nil, false)
	lamp(V(4.4, 4.6, D / 2 - 8), 14)
	p(V(0, 10, D / 2 - 0.8), V(7, 8, 0.2), BANNER, FABRIC, false)
	local crest = p(V(0, 11, D / 2 - 1), V(3, 3, 0.3), GOLD, METAL, false)
	crest.CFrame *= CFrame.Angles(0, 0, math.rad(45))

	-- Nera's map table
	local table_ = p(V(19, 2.4, 8), V(8, 0.5, 6), WOOD, PLANK)
	for _, x in { 16, 22 } do
		for _, z in { 6, 10 } do
			p(V(x, 1.2, z), V(0.6, 2, 0.6), TIMBER, Enum.Material.Wood)
		end
	end
	p(V(19, 2.72, 8), V(7, 0.1, 5), CREAM, nil, false)
	for i = 1, 5 do
		p(V(16.6 + i * 0.9, 2.8, 7 + (i % 3)), V(0.5, 0.2, 0.5), if i % 2 == 0 then C(80, 130, 200) else C(190, 70, 70), nil, false)
	end
	out.NeraPrompt = Kit.prompt(table_, "Show trophies", "Surveyor Nera")

	-- Party table with chairs
	local round = Kit.pillar(model, (base * CFrame.new(-15, 2.4, -9)).Position, 0.5, 7, WOOD, PLANK)
	Kit.pillar(model, (base * CFrame.new(-15, 1.2, -9)).Position, 2, 1, TIMBER, Enum.Material.Wood)
	lamp(V(-15, 3.6, -9), 12)
	out.PartyPrompt = Kit.prompt(round, "Form a party", "Party table")
	seat(V(-15, 1.2, -14.4), math.pi)
	seat(V(-15, 1.2, -3.6), 0)
	seat(V(-20.4, 1.2, -9), -math.pi / 2)
	seat(V(-9.6, 1.2, -9), math.pi / 2)

	-- Fireplace on the east wall, with benches to warm yourself
	p(V(W / 2 - 1.6, 4, -6), V(2.4, 8, 9), STONE, Enum.Material.Brick)
	p(V(W / 2 - 3, 2.2, -6), V(0.6, 3.6, 5), C(30, 22, 22), nil, false)
	p(V(W / 2 - 3, 8.2, -6), V(1.6, 0.6, 10), TIMBER, Enum.Material.Wood, false)
	for i, turn in { 0.35, -0.35 } do
		Kit.part(model, { shape = Enum.PartType.Cylinder, size = V(3.6, 0.7, 0.7), cf = base * CFrame.new(W / 2 - 3.3, 0.8 + i * 0.25, -6) * CFrame.Angles(0, math.pi / 2 + turn, 0), color = C(86, 56, 38), mat = Enum.Material.Wood, collide = false, shadow = false })
	end
	local embers = p(V(W / 2 - 3.2, 0.65, -6), V(0.8, 0.2, 2.8), C(255, 130, 50), NEON, false)
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat = 4, 6
	fire.Parent = embers
	Kit.light(embers, C(255, 140, 60), 24, 1.4)
	seat(V(W / 2 - 9, 1.2, -10), -math.pi / 2)
	seat(V(W / 2 - 9, 1.2, -2), -math.pi / 2)

	-- Roll of honour: who is in town, and their rank
	local roll = p(V(-W / 2 + 0.9, 7, 13), V(0.4, 9, 8), TIMBER, Enum.Material.Wood, false)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Right
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.Antique
	text.TextSize = 26
	text.TextColor3 = CREAM
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.Text = "ROLL OF HONOUR"
	text.Parent = gui
	gui.Parent = roll
	out.RollOfHonour = text

	-- Crates, barrels and a plant in the corners
	for _, v in { { -W / 2 + 3, D / 2 - 3 }, { -W / 2 + 6, D / 2 - 3 } } do
		Kit.pillar(model, (base * CFrame.new(v[1], 1.8, v[2])).Position, 3, 2.4, WOOD, PLANK)
	end
	p(V(W / 2 - 3, 1.5, D / 2 - 3), V(2.6, 2.4, 2.6), WOOD, PLANK)

	model.Parent = parent
end

return Guild
