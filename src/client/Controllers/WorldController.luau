-- Things only this player sees: name tags, the glow on the gate for your contract, a ring under
-- the enemy you will hit, and the restored bridge once you have unlocked it.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)

local Theme = require(script.Parent.Parent:WaitForChild("UI").Theme)
local ActorController = require(script.Parent.ActorController)

local WorldController = {}

local player = Players.LocalPlayer
local mission: any = { active = false }

local function nameTag(other: Player, character: Model)
	local head = character:WaitForChild("Head", 10) :: BasePart?
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not head or not humanoid then
		return
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local gui = Theme.make("BillboardGui", { Name = "NameTag", Size = UDim2.fromOffset(160, 30), StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0), MaxDistance = 70, Adornee = head, Parent = head })
	local label = Theme.text({ Text = "", Font = Theme.Bold, TextSize = 14, RichText = true, TextStrokeTransparency = 0.35, Size = UDim2.fromScale(1, 1), Parent = gui })
	local function write()
		label.Text = `<font color="#f5c86c">[{other:GetAttribute("Rank") or "E"}]</font> {other.DisplayName}`
	end
	other:GetAttributeChangedSignal("Rank"):Connect(write)
	write()
end

local function watch(other: Player)
	if other == player then
		return
	end
	other.CharacterAdded:Connect(function(character)
		nameTag(other, character)
	end)
	if other.Character then
		task.spawn(nameTag, other, other.Character)
	end
end

-- Built locally, so it is solid only for players the server says may cross.
local function buildBridge()
	if Workspace:FindFirstChild("MyBridge") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "MyBridge"
	local from, to = Layout.FarBridge.from, Layout.FarBridge.to
	local length = (to - from).Magnitude
	local count = math.ceil(length / 4)
	local function part(size: Vector3, position: Vector3, color: Color3, material: Enum.Material, collide: boolean)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size
		p.Position = position
		p.Color = color
		p.Material = material
		p.CanCollide = collide
		p.Parent = folder
		return p
	end
	for i = 0, count - 1 do
		local x = from.X + (i + 0.5) * length / count
		part(Vector3.new(length / count + 0.1, 1.2, Layout.FarBridge.width), Vector3.new(x, from.Y - 0.55, from.Z), Color3.fromRGB(128, 92, 60), Enum.Material.WoodPlanks, true)
		for _, side in { -1, 1 } do
			local z = from.Z + side * (Layout.FarBridge.width / 2 + 0.2)
			part(Vector3.new(0.5, 3, 0.5), Vector3.new(x, from.Y + 1.5, z), Color3.fromRGB(70, 48, 36), Enum.Material.Wood, true)
			part(Vector3.new(length / count, 0.25, 0.25), Vector3.new(x, from.Y + 2.9, z), Color3.fromRGB(255, 208, 130), Enum.Material.Neon, false)
		end
	end
	folder.Parent = Workspace
end

-- Buildings: fade the roof you are standing under, offer each cottage prompt only to the
-- people it is for, and swing doors open as you walk up.
local function homes()
	local inside = ""
	local function roofs(building: string, amount: number)
		for _, part in CollectionService:GetTagged("FadeRoof") do
			if part:GetAttribute("Building") == building then
				-- A part may say how far it fades; see Cottage.
				local to = if amount > 0 then part:GetAttribute("FadeTo") or amount else 0
				(part :: BasePart).LocalTransparencyModifier = to :: number
			end
		end
	end

	local function offer(prompt: Instance)
		local owner, audience = prompt:GetAttribute("Owner"), prompt:GetAttribute("Audience")
		local mine = owner == player.UserId
		local wanted = owner ~= 0 and (audience == "all" or (audience == "owner" and mine) or (audience == "visitor" and not mine))
		local shown = prompt :: ProximityPrompt
		if shown.Enabled ~= wanted then
			shown.Enabled = wanted
		end
	end
	local watched: { [Instance]: boolean } = {}
	local opened: { [Instance]: number } = {} -- door leaf -> how far open
	local function watchPrompt(prompt: Instance)
		if not watched[prompt] then
			watched[prompt] = true
			prompt:GetAttributeChangedSignal("Owner"):Connect(function()
				offer(prompt)
			end)
			prompt:GetPropertyChangedSignal("Enabled"):Connect(function()
				offer(prompt)
			end)
		end
		offer(prompt)
	end
	CollectionService:GetInstanceRemovedSignal("HomePrompt"):Connect(function(prompt)
		watched[prompt] = nil
	end)
	CollectionService:GetInstanceRemovedSignal("HomeDoor"):Connect(function(part)
		opened[part] = nil
	end)
	CollectionService:GetInstanceAddedSignal("HomePrompt"):Connect(watchPrompt)
	for _, prompt in CollectionService:GetTagged("HomePrompt") do
		watchPrompt(prompt)
	end

	local function whereAmI(position: Vector3): string
		local hall = Layout.GuildHall
		local local_ = position - Layout.Guild
		if math.abs(local_.X) < hall.width / 2 and math.abs(local_.Z) < hall.depth / 2 and local_.Y > -2 and local_.Y < hall.height + 4 then
			return "guild"
		end
		local size = Layout.Cottage
		for index, plot in Layout.Plots do
			local at = Layout.plotCFrame(plot):PointToObjectSpace(position)
			if math.abs(at.X) < size.width / 2 and math.abs(at.Z) < size.depth / 2 + 1 and at.Y > -2 and at.Y < 16 then
				return "plot" .. index
			end
		end
		return ""
	end
	task.spawn(function()
		while true do
			task.wait(0.2)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local now = if root then whereAmI(root.Position) else ""
			if inside ~= "" and inside ~= now then
				roofs(inside, 0)
			end
			if now ~= "" then
				roofs(now, 0.9)
			end
			inside = now
		end
	end)

	-- Doors open for their owner only. Your own lock is lifted in your game, so you walk
	-- through while everyone else's stays solid.
	task.spawn(function()
		while true do
			for _, lock in CollectionService:GetTagged("HomeLock") do
				local part = lock :: BasePart
				part.CanCollide = part:GetAttribute("Owner") ~= player.UserId
			end
			task.wait(0.3)
		end
	end)

	local function ownerRoot(part: Instance): BasePart?
		local model = part.Parent
		local ownerId = model and model:GetAttribute("Owner")
		local owner = ownerId and ownerId ~= 0 and Players:GetPlayerByUserId(ownerId :: number)
		local character = owner and owner.Character
		return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	end

	-- Each leaf turns about its hinge. 0 is shut, 1 is open.
	RunService.RenderStepped:Connect(function(dt)
		for _, part in CollectionService:GetTagged("HomeDoor") do
			local hinge = part:GetAttribute("Hinge") :: CFrame
			local root = ownerRoot(part)
			local near = root ~= nil and ((root :: BasePart).Position - hinge.Position).Magnitude < 12
			local from = opened[part] or 0
			local goal = if near then 1 else 0
			if from ~= goal then
				local now = if near then math.min(1, from + dt * 3) else math.max(0, from - dt * 3)
				opened[part] = now
				local turn = CFrame.Angles(0, math.rad(105) * now * (part:GetAttribute("Swing") :: number), 0)
				local leaf = part :: BasePart
				leaf.CFrame = hinge * turn * (part:GetAttribute("Closed") :: CFrame)
			end
		end
	end)
end

-- Great lanterns burn only on the screen of someone who has relit them.
local function lanterns()
	local lit: { [string]: boolean } = {}
	local function paint(glass: Instance)
		local part = glass :: BasePart
		local on = lit[part:GetAttribute("Lantern") :: string] == true
		part.Material = if on then Enum.Material.Neon else Enum.Material.Glass
		part.Color = if on then Color3.fromRGB(255, 190, 100) else Color3.fromRGB(74, 80, 104)
		part.Transparency = if on then 0.05 else 0.25
		local light = part:FindFirstChildOfClass("PointLight")
		if light then
			light.Enabled = on
		end
	end
	CollectionService:GetInstanceAddedSignal("GreatLantern"):Connect(paint)
	Remotes.get("Profile").OnClientEvent:Connect(function(data)
		lit = data.lanterns or {}
		for _, glass in CollectionService:GetTagged("GreatLantern") do
			paint(glass)
		end
	end)
end

function WorldController.start()
	homes()
	lanterns()
	player.CameraMaxZoomDistance = 36
	Players.PlayerAdded:Connect(watch)
	for _, other in Players:GetPlayers() do
		watch(other)
	end

	Remotes.get("Profile").OnClientEvent:Connect(function(data)
		if data.routes and data.routes.oldBridge then
			buildBridge()
		end
	end)
	Remotes.get("MissionState").OnClientEvent:Connect(function(data)
		mission = data
	end)

	local ring = Instance.new("Part")
	ring.Name = "TargetRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 214, 120)
	ring.Transparency = 1
	ring.Parent = Workspace

	local veils: { [string]: BasePart } = {}
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local target = root and ActorController.nearest(root.Position, 15)
		if target then
			local size = if target:GetAttribute("Kind") == "orin" then 11 else 5.5
			ring.Size = Vector3.new(0.05, size + math.sin(t * 6) * 0.3, size + math.sin(t * 6) * 0.3)
			ring.CFrame = CFrame.new(target.Position + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			ring.Transparency = 0.72
		else
			ring.Transparency = 1
		end

		local world = Workspace:FindFirstChild("LanternOath")
		local town = world and world:FindFirstChild("Town")
		for kind in Layout.Gates do
			local veil = veils[kind]
			if not veil or not veil.Parent then
				veil = town and town:FindFirstChild("Veil_" .. kind, true) :: BasePart?
				veils[kind] = veil :: any
			end
			if veil then
				local wanted = mission.active and mission.contract == kind and not mission.inside
				veil.Color = if wanted then Color3.fromRGB(255, 206, 110) else Color3.fromRGB(120, 170, 230)
				veil.Transparency = if wanted then 0.2 + math.sin(t * 3) * 0.1 else 0.8
			end
		end
	end)
end

return WorldController
