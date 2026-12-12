--!strict
-- Builds the greybox world as BaseParts under Workspace.Prototype at server start.
-- Names are stable so the frontend can later swap in real art under the same names:
-- GroundNear, GroundFar, GuildBoard, LanternSocket, Bridge, FarAnchor.
-- Layout (studs, along X): guild 0 -> lantern 35 -> ravine 40..90 -> far anchor 95.
-- Everything is raised to HEIGHT so the place's Baseplate cannot fill in the ravine.

local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local HEIGHT = 40 -- ground surface height in studs

local World = {}

World.Folder = nil :: Folder?
World.BoardPrompt = (nil :: any) :: ProximityPrompt
World.FarAnchorPrompt = (nil :: any) :: ProximityPrompt
World.FarAnchorPosition = Vector3.new(95, HEIGHT + 2, 0)
World.SocketPosition = Vector3.new(35, HEIGHT + 2, 0)
World.HuskSpawn = Vector3.new(20, HEIGHT + 2.5, 0)

local root: Folder
local bridge: Part
local lamp: Part
local lampLight: PointLight

local function makePart(name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = root
	return part
end

local function addPrompt(part: BasePart, action: string, object: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.MaxActivationDistance = 12
	prompt.HoldDuration = 0.3
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	return prompt
end

function World.start()
	local existing = Workspace:FindFirstChild("Prototype")
	if existing then
		existing:Destroy()
	end
	root = Instance.new("Folder")
	root.Name = "Prototype"
	World.Folder = root

	makePart("GroundNear", Vector3.new(80, 1, 60), Vector3.new(0, HEIGHT - 0.5, 0), Color3.fromRGB(95, 130, 80), Enum.Material.Grass)
	makePart("GroundFar", Vector3.new(60, 1, 60), Vector3.new(120, HEIGHT - 0.5, 0), Color3.fromRGB(95, 130, 80), Enum.Material.Grass)

	local board = makePart("GuildBoard", Vector3.new(6, 7, 1), Vector3.new(0, HEIGHT + 3.5, -12), Color3.fromRGB(120, 85, 50), Enum.Material.Wood)
	World.BoardPrompt = addPrompt(board, "Accept / claim contract", "Guild board")

	lamp = makePart("LanternSocket", Vector3.new(3, 4, 3), World.SocketPosition, Color3.fromRGB(70, 70, 80), Enum.Material.Slate)
	lampLight = Instance.new("PointLight")
	lampLight.Range = 25
	lampLight.Brightness = 3
	lampLight.Color = Color3.fromRGB(255, 190, 90)
	lampLight.Enabled = false
	lampLight.Parent = lamp

	bridge = makePart("Bridge", Vector3.new(50, 1, 10), Vector3.new(65, HEIGHT - 0.5, 0), Color3.fromRGB(150, 110, 70), Enum.Material.Wood)
	bridge.Transparency = 1
	bridge.CanCollide = false

	local far = makePart("FarAnchor", Vector3.new(3, 4, 3), World.FarAnchorPosition, Color3.fromRGB(70, 70, 80), Enum.Material.Slate)
	World.FarAnchorPrompt = addPrompt(far, "Seal the crossing", "Far anchor")

	-- Falling off anywhere resets the character; the run continues after respawn.
	local catch = makePart("FallCatch", Vector3.new(260, 1, 160), Vector3.new(55, HEIGHT - 15, 0), Color3.new())
	catch.Transparency = 1
	catch.CanCollide = false
	catch.Touched:Connect(function(hit: BasePart)
		local model = hit:FindFirstAncestorOfClass("Model")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Health = 0
		end
	end)

	-- Spawn on the raised ground. Other spawns are disabled for this play session only.
	for _, descendant in Workspace:GetDescendants() do
		if descendant:IsA("SpawnLocation") then
			descendant.Enabled = false
		end
	end
	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "GuildSpawn"
	spawnPad.Size = Vector3.new(8, 1, 8)
	spawnPad.Position = Vector3.new(-15, HEIGHT + 0.5, 10)
	spawnPad.Anchored = true
	spawnPad.Parent = root

	root.Parent = Workspace
	for _, player in Players:GetPlayers() do
		if player.Character then
			task.spawn(player.LoadCharacter, player)
		end
	end
	print("[PrototypeWorld] built")
end

function World.lightLantern()
	lamp.Color = Color3.fromRGB(255, 190, 90)
	lamp.Material = Enum.Material.Neon
	lampLight.Enabled = true
end

function World.revealBridge()
	bridge.CanCollide = true
	TweenService:Create(bridge, TweenInfo.new(1.5), { Transparency = 0 }):Play()
end

-- Back to the unlit, bridgeless state (used when a run is abandoned).
function World.reset()
	lamp.Color = Color3.fromRGB(70, 70, 80)
	lamp.Material = Enum.Material.Slate
	lampLight.Enabled = false
	bridge.CanCollide = false
	bridge.Transparency = 1
end

return World
