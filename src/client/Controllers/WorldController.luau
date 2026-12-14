-- Things only this player sees: name tags, the glow on the gate for your contract, a ring under
-- the enemy you will hit, and the restored bridge once you have unlocked it.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Ranks = require(Shared.Config.Ranks)
local Contracts = require(Shared.Config.Contracts)
local Remotes = require(Shared.Remotes)

local Theme = require(script.Parent.Parent:WaitForChild("UI").Theme)
local ActorController = require(script.Parent.ActorController)
local Device = require(script.Parent.Parent.Visuals.Device)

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
		local power = other:GetAttribute("Power")
		local ready = if power then `  <font color="#9fe0ff">⚔{power}</font>` else ""
		label.Text = `<font color="#f5c86c">[{other:GetAttribute("Rank") or "E"}]</font> {other.DisplayName}{ready}`
	end
	other:GetAttributeChangedSignal("Rank"):Connect(write)
	other:GetAttributeChangedSignal("Power"):Connect(write)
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

-- The ward walls round the lands you have not earned yet. Built only in your own game, so they
-- are solid for you and gone for those who may pass. The server checks too.
local function wards()
	local built: { [string]: Folder } = {}
	local WARD = Color3.fromRGB(150, 190, 255)

	local function segment(folder: Instance, from: Vector2, to: Vector2, name: string)
		local length = (to - from).Magnitude
		local count = math.ceil(length / 30)
		for i = 0, count - 1 do
			local a, b = from:Lerp(to, i / count), from:Lerp(to, (i + 1) / count)
			local mid = (a + b) / 2
			-- The ground steps up to the north, so each stretch stands on its own height.
			local base = Layout.H + Layout.heightAt(mid.X, mid.Y)
			local cf = CFrame.lookAt(Vector3.new(a.X, base, a.Y), Vector3.new(b.X, base, b.Y))
			local span = (b - a).Magnitude
			local function part(size: Vector3, offset: CFrame, color: Color3, material: Enum.Material, alpha: number, solid: boolean): Part
				local p = Instance.new("Part")
				p.Anchored = true
				p.Size = size
				p.CFrame = cf * offset
				p.Color = color
				p.Material = material
				p.Transparency = alpha
				p.CanCollide = solid
				p.CanQuery = false
				p.CanTouch = false
				p.CastShadow = false
				p.Parent = folder
				return p
			end
			part(Vector3.new(1, 90, span + 0.4), CFrame.new(0, 25, -span / 2), WARD, Enum.Material.SmoothPlastic, 1, true)
			part(Vector3.new(0.3, 9, span), CFrame.new(0, 4.5, -span / 2), WARD, Enum.Material.ForceField, 0.35, false)
			part(Vector3.new(0.8, 11, 0.8), CFrame.new(0, 5, 0), Color3.fromRGB(62, 54, 74), Enum.Material.Wood, 0, false)
			part(Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 11, 0), WARD, Enum.Material.Neon, 0, false)
			if i % 4 == 1 then
				local board = part(Vector3.new(0.3, 2, 14), CFrame.new(0, 10, -span / 2), Color3.fromRGB(36, 30, 52), Enum.Material.SmoothPlastic, 0.3, false)
				for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
					local gui = Theme.make("SurfaceGui", { Face = face, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 30, Parent = board })
					local label = Theme.text({ Text = name, Font = Theme.Bold, TextColor3 = Color3.fromRGB(224, 236, 255), Size = UDim2.fromScale(1, 1), Parent = gui })
					label.TextScaled = true
				end
			end
		end
	end

	Remotes.get("Profile").OnClientEvent:Connect(function(profile)
		for _, land in Ranks.Lands do
			local open = Ranks.open(land, profile)
			if open and built[land.id] then
				built[land.id]:Destroy()
				built[land.id] = nil
			elseif not open and not built[land.id] then
				local folder = Instance.new("Folder")
				folder.Name = "Ward_" .. land.id
				local x0, x1, z0, z1 = table.unpack(land.box)
				local label = `{land.name}: {land.why}`
				local lo, hi = Layout.ValleyMin, Layout.ValleyMax
				if x0 > lo.X then
					segment(folder, Vector2.new(x0, z0), Vector2.new(x0, z1), label)
				end
				if x1 < hi.X then
					segment(folder, Vector2.new(x1, z0), Vector2.new(x1, z1), label)
				end
				if z0 > lo.Z then
					segment(folder, Vector2.new(x0, z0), Vector2.new(x1, z0), label)
				end
				if z1 < hi.Z then
					segment(folder, Vector2.new(x0, z1), Vector2.new(x1, z1), label)
				end
				folder.Parent = Workspace
				built[land.id] = folder
			end
		end
	end)
end

-- Each dungeon has its own light and air, seen only while you are inside it.
local function ambience()
	local looks = {
		crypt = { clock = 18.2, ambient = Color3.fromRGB(172, 162, 170), air = Color3.fromRGB(146, 134, 164), density = 0.2 },
		archive = { clock = 20.4, ambient = Color3.fromRGB(150, 196, 204), air = Color3.fromRGB(110, 196, 204), density = 0.3 },
		rootvault = { clock = 18.1, ambient = Color3.fromRGB(182, 158, 208), air = Color3.fromRGB(200, 160, 220), density = 0.28 },
	}
	-- The clock and haze are redrawn every frame by EffectsController, which reads them from
	-- these attributes while you are inside.
	local saved: any = nil
	local function apply(id: string?)
		local look = id and (looks :: any)[id]
		local air = Lighting:FindFirstChildOfClass("Atmosphere")
		Lighting:SetAttribute("DungeonClock", look and look.clock)
		Lighting:SetAttribute("DungeonHaze", look and look.density)
		if look and air then
			saved = saved or { ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient, color = air.Color, decay = air.Decay }
			-- a phone is often played somewhere bright, so its dungeons are lit a little higher
			local ambient = if Device.handheld then look.ambient:Lerp(Color3.new(1, 1, 1), 0.22) else look.ambient
			Lighting.Ambient, Lighting.OutdoorAmbient = ambient, ambient
			air.Color, air.Decay = look.air, look.ambient
		elseif saved and air then
			Lighting.Ambient, Lighting.OutdoorAmbient = saved.ambient, saved.outdoor
			air.Color, air.Decay = saved.color, saved.decay
			saved = nil
		end
	end
	Remotes.get("MissionState").OnClientEvent:Connect(function(data)
		apply(if data.active and data.inside then data.contract else nil)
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
	wards()
	ambience()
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
	-- Some doors have no veil. Searching the whole town for one every frame is dear on a phone,
	-- so a miss is left alone for a few seconds.
	local lookAgain: { [string]: number } = {}
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local target = root and ActorController.nearest(root.Position, 15)
		if target then
			local size = if target:GetAttribute("Boss") then 11 else 5.5
			ring.Size = Vector3.new(0.05, size + math.sin(t * 6) * 0.3, size + math.sin(t * 6) * 0.3)
			ring.CFrame = CFrame.new(target.Position + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			ring.Transparency = 0.72
		else
			ring.Transparency = 1
		end

		local world = Workspace:FindFirstChild("LanternOath")
		local town = world and world:FindFirstChild("Town")
		for _, kind in Contracts.Order do
			local veil = veils[kind]
			if (not veil or not veil.Parent) and t >= (lookAgain[kind] or 0) then
				veil = town and town:FindFirstChild("Veil_" .. kind, true) :: BasePart?
				veils[kind] = veil :: any
				if not veil then
					lookAgain[kind] = t + 3
				end
			end
			if veil and veil.Parent then
				local wanted = mission.active and mission.contract == kind and not mission.inside
				veil.Color = if wanted then Color3.fromRGB(255, 206, 110) else Color3.fromRGB(120, 170, 230)
				veil.Transparency = if wanted then 0.2 + math.sin(t * 3) * 0.1 else 0.8
			end
		end
	end)
end

return WorldController
