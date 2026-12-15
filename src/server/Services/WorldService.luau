-- Builds the shared town once, hands out private mission arenas, and moves players between them.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)

local WorldFolder = script.Parent.Parent.World
local Kit = require(WorldFolder.Kit)
local Town = require(WorldFolder.Town)
local Arenas = require(WorldFolder.Arenas)
local Valley = require(WorldFolder.Valley)
local Ground = require(WorldFolder.Ground)
local Models = require(WorldFolder.Models)
local Landmarks = require(WorldFolder.Landmarks)

local H = Layout.H
local C = Color3.fromRGB

local World = {}

local usedSlots: { [string]: { [number]: boolean } } = {}
local travelling: { [Player]: boolean } = {}

-- Set by Missions: where a player who fell off the world should be put back.
World.fallTarget = function(_player: Player, _from: Vector3): Vector3
	return Layout.Spawn
end

local function setupLighting()
	Lighting.ClockTime = 16.2
	Lighting.GeographicLatitude = 32
	Lighting.Brightness = 2.4
	Lighting.Ambient = C(116, 110, 108)
	Lighting.OutdoorAmbient = C(150, 140, 136)
	Lighting.ColorShift_Top = C(255, 216, 168)
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.55
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	for _, child in Lighting:GetChildren() do
		if child:IsA("PostEffect") or child:IsA("Atmosphere") then
			child:Destroy()
		end
	end
	local function make(class: string, props: { [string]: any })
		local inst = Instance.new(class)
		for k, v in props do
			(inst :: any)[k] = v
		end
		inst.Parent = Lighting
	end
	make("Atmosphere", { Density = 0.3, Offset = 0.2, Color = C(236, 212, 174), Decay = C(150, 122, 96), Glare = 0.5, Haze = 1.9 })
	make("BloomEffect", { Intensity = 0.3, Size = 24, Threshold = 1.6 })
	make("ColorCorrectionEffect", { Saturation = 0.12, Contrast = 0.1, TintColor = C(255, 246, 234) })
	make("SunRaysEffect", { Intensity = 0.14, Spread = 0.9 })
	make("DepthOfFieldEffect", { FarIntensity = 0.06, FocusDistance = 40, InFocusRadius = 90, NearIntensity = 0 })
end

local function hidePlaceDefaults()
	-- Play session only: the Studio place itself is not changed.
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate.Transparency = 1
		baseplate.CanCollide = false
		for _, child in baseplate:GetChildren() do
			if child:IsA("Texture") then
				child.Transparency = 1
			end
		end
	end
	for _, d in Workspace:GetDescendants() do
		if d:IsA("SpawnLocation") then
			d.Enabled = false
			d.Transparency = 1
			d.CanCollide = false
			for _, c in d:GetChildren() do
				if c:IsA("Decal") then
					c.Transparency = 1
				end
			end
		end
	end
end

-- Twelve pads in a ring, so a full server does not spawn in one stack.
local function spawnPads(parent: Instance)
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		local position = Layout.Plaza + Vector3.new(math.cos(a) * 17, 0.2, -4 + math.sin(a) * 15)
		local pad = Instance.new("SpawnLocation")
		pad.Name = "GuildSpawn"
		pad.Size = Vector3.new(4, 0.4, 4)
		pad.CFrame = CFrame.lookAt(position, Vector3.new(0, position.Y, 60))
		pad.Anchored = true
		pad.Transparency = 1
		pad.CanCollide = false
		pad.CanQuery = false
		pad.Duration = 0
		pad.Parent = parent
	end
end

local function freshFolder(name: string): Folder
	local old = Workspace:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	return folder
end

local function buildTown(parent: Instance)
	local valley = Instance.new("Folder")
	valley.Name = "Valley"
	valley.Parent = parent
	World.Lanterns = Valley.build(valley)
	World.DungeonDoors = Landmarks.build(valley)
	require(WorldFolder.NightFerry).build(valley)

	local town = Instance.new("Folder")
	town.Name = "Town"
	town.Parent = parent
	local out = Town.build(town)
	World.BoardPrompt, World.NeraPrompt = out.BoardPrompt, out.NeraPrompt
	World.PartyPrompt, World.RollOfHonour = out.PartyPrompt, out.RollOfHonour
	World.ShopPrompts = out.ShopPrompts
	World.Garden = out.Garden
	World.Dummies = out.Dummies
	World.SwordRacks = out.SwordRacks
end

-- Takes a free slot and builds that contract's private area.
function World.acquireArena(kind: string): any?
	usedSlots[kind] = usedSlots[kind] or {}
	for slot = 1, Layout.ArenaSlots do
		if not usedSlots[kind][slot] then
			usedSlots[kind][slot] = true
			if kind == "crypt" then
				Models.awaitCrypt(15)
			end
			local ok, arena = pcall(Arenas.create, World.Folder, kind, slot)
			if not ok then
				usedSlots[kind][slot] = nil
				warn(`[World] arena {kind} failed: {arena}`)
				return nil
			end
			return arena
		end
	end
	return nil
end

function World.releaseArena(arena)
	if arena.released then
		return
	end
	arena.released = true
	arena.destroy()
	usedSlots[arena.kind][arena.slot] = nil
end

-- Fade out, make sure the destination has streamed in, move, then tell the screen to fade back.
function World.travel(player: Player, position: Vector3, lookAt: Vector3?)
	if travelling[player] then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return
	end
	travelling[player] = true
	Remotes.get("Fx"):FireClient(player, { kind = "fade", place = Layout.regionAt(position) })
	root.Anchored = true
	task.wait(0.3)
	pcall(function()
		player:RequestStreamAroundAsync(position, 4)
	end)
	if root.Parent then
		local from = position + Vector3.new(0, 3.5, 0)
		local target = lookAt and Vector3.new(lookAt.X, from.Y, lookAt.Z)
		character:PivotTo(if target and (target - from).Magnitude > 0.5 then CFrame.lookAt(from, target) else CFrame.new(from))
		root.AssemblyLinearVelocity = Vector3.zero
		task.wait(0.2)
		root.Anchored = false
	end
	travelling[player] = nil
	Remotes.get("Fx"):FireClient(player, { kind = "arrived" })
end

-- Edit-mode preview only: the town, without touching lighting, spawns or the Baseplate.
function World.preview(): Folder
	local folder = freshFolder("LanternOathPreview")
	World.Folder = folder
	Models.load()
	Ground.style()
	buildTown(folder)
	Kit.lighten(folder)
	folder.Parent = Workspace
	return folder
end

function World.start()
	for _, name in { "LanternOathPreview", "LanternOath" } do
		local old = Workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local folder = freshFolder("LanternOath")
	local actors = Instance.new("Folder")
	actors.Name = "Actors"
	actors.Parent = folder
	World.Folder, World.Actors = folder, actors

	Models.load()
	Ground.style()
	buildTown(folder)
	setupLighting()
	hidePlaceDefaults()
	spawnPads(folder)
	Kit.keepLight(folder)
	folder.Parent = Workspace

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.2 then
			return
		end
		elapsed = 0
		for _, player in Players:GetPlayers() do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and root.Position.Y < H - 14 and not travelling[player] then
				task.spawn(World.travel, player, World.fallTarget(player, root.Position))
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		travelling[player] = nil
	end)

	print("[World] built")
end

local opened = false

-- Gives everyone a character, in the finished village, and from now on lets them respawn.
function World.open()
	if opened then
		return
	end
	opened = true
	Players.CharacterAutoLoads = true
	Workspace:SetAttribute("WorldReady", true)
	for _, player in Players:GetPlayers() do
		if not player.Character then
			task.spawn(function()
				pcall(player.RequestStreamAroundAsync, player, Layout.Plaza, 4)
				if player.Parent and not player.Character then
					player:LoadCharacter()
				end
			end)
		end
	end
end

return World
