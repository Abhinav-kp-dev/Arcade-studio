-- Sword swings, hit sparks, damage numbers, camera shake and cinematics, rain, music, pings.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Config.Assets)
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)

local EffectsController = {}

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local folder: Folder
local swings: { [Model]: { style: string, start: number } } = {}
local shake = 0
local cinematicToken = 0
local music: { [string]: Sound } = {}

local A = CFrame.Angles

function EffectsController.sound(name: string, volume: number?, speed: number?)
	local id = Assets[name]
	if not id then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume or 0.6
	sound.PlaybackSpeed = speed or 1
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 5)
end

local function particles(position: Vector3, color: Color3, count: number, texture: string, size: number, speed: number)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position
	anchor.Parent = folder
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(size, 0)
	emitter.Lifetime = NumberRange.new(0.3, 0.8)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 3
	emitter.LightEmission = 1
	emitter.Enabled = false
	emitter.Parent = anchor
	emitter:Emit(count)
	Debris:AddItem(anchor, 1.5)
end

local function floatText(position: Vector3, text: string, color: Color3, size: number)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position + Vector3.new(math.random() * 2 - 1, 0, math.random() * 2 - 1)
	anchor.Parent = folder
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(size * 2.4, size)
	gui.AlwaysOnTop = true
	gui.Adornee = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = gui
	gui.Parent = anchor
	TweenService:Create(anchor, TweenInfo.new(0.7), { Position = anchor.Position + Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 0.8)
end

-- Swing animation: override the arm and waist joints for the length of the swing.
function EffectsController.swing(character: Model, style: string)
	swings[character] = { style = style, start = os.clock() }
	local sword = character:FindFirstChild("OathSword")
	local blade = sword and sword:FindFirstChild("Blade")
	local trail = blade and blade:FindFirstChildOfClass("Trail")
	if trail then
		trail.Enabled = true
		task.delay(0.34, function()
			trail.Enabled = false
		end)
	end
	EffectsController.sound("Slash", 0.5, if style == "ash" then 0.75 elseif style == "combo3" then 0.9 else 1.15)
	if style == "ash" then
		local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			for i = -5, 5 do
				local at = hrp.CFrame * A(0, math.rad(i * 18), 0) * CFrame.new(0, -0.5, -9)
				task.delay(0.2 + (i + 5) * 0.012, particles, at.Position, Color3.fromRGB(255, 130, 70), 12, "rbxasset://textures/particles/fire_main.dds", 2.2, 7)
			end
		end
	end
end

local function swingPose(style: string, p: number): (CFrame, CFrame)
	local e = 1 - (1 - p) * (1 - p)
	if style == "combo1" then
		return A(1.55, -1.3 + 2.4 * e, 0), A(0, -0.5 + 1 * e, 0)
	elseif style == "combo2" then
		return A(1.55, 1.1 - 2.4 * e, 0), A(0, 0.5 - 1 * e, 0)
	elseif style == "combo3" then
		return A(2.9 - 2.5 * e, 0, 0), A(0.2 - 0.55 * e, 0, 0)
	elseif style == "ash" then
		return A(1.5, -2.2 + 4.4 * e, 0), A(0, -0.9 + 1.8 * e, 0)
	end
	return A(1.55, 0, 0), A(-0.3, 0, 0) -- reed: thrust
end

local function animateSwings()
	for character, swing in swings do
		local duration = if swing.style == "ash" then 0.55 elseif swing.style == "combo3" then 0.38 else 0.3
		local p = (os.clock() - swing.start) / duration
		if p >= 1 or not character.Parent then
			swings[character] = nil
			continue
		end
		local shoulder = character:FindFirstChild("RightShoulder", true) :: any
		local waist = character:FindFirstChild("Waist", true) :: any
		local arm, torso = swingPose(swing.style, p)
		if shoulder then
			shoulder.Transform = arm
		else
			local r6 = character:FindFirstChild("Right Shoulder", true) :: any
			if r6 then
				r6.Transform = A(0, 0, 1.55)
			end
		end
		if waist then
			waist.Transform = torso
		end
	end
end

local function afterimage(character: Model, color: Color3)
	for i = 0, 3 do
		task.delay(i * 0.055, function()
			local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not hrp then
				return
			end
			local ghost = Instance.new("Part")
			ghost.Anchored = true
			ghost.CanCollide = false
			ghost.CanQuery = false
			ghost.CastShadow = false
			ghost.Material = Enum.Material.Neon
			ghost.Color = color
			ghost.Transparency = 0.55
			ghost.Size = Vector3.new(1.8, 4.4, 0.9)
			ghost.CFrame = hrp.CFrame * CFrame.new(0, -0.3, 0)
			ghost.Parent = folder
			TweenService:Create(ghost, TweenInfo.new(0.3), { Transparency = 1, Size = Vector3.new(0.4, 3.5, 0.4) }):Play()
			Debris:AddItem(ghost, 0.35)
		end)
	end
end

function EffectsController.dash(character: Model, style: string)
	EffectsController.sound("Dodge", 0.5, if style == "reed" then 1.4 else 1.1)
	afterimage(character, if style == "reed" then Color3.fromRGB(130, 240, 170) else Color3.fromRGB(150, 200, 255))
end

function EffectsController.shake(amount: number)
	shake = math.max(shake, amount)
end

function EffectsController.cinematic(from: Vector3, to: Vector3, duration: number)
	cinematicToken += 1
	local mine = cinematicToken
	local start = camera.CFrame
	camera.CameraType = Enum.CameraType.Scriptable
	local goal = CFrame.lookAt(from, to)
	TweenService:Create(camera, TweenInfo.new(0.9, Enum.EasingStyle.Sine), { CFrame = goal }):Play()
	task.delay(0.9, function()
		if cinematicToken == mine then
			TweenService:Create(camera, TweenInfo.new(duration, Enum.EasingStyle.Sine), { CFrame = goal * CFrame.new(0, 0, -6) }):Play()
		end
	end)
	task.delay(0.9 + duration, function()
		if cinematicToken ~= mine then
			return
		end
		TweenService:Create(camera, TweenInfo.new(0.5, Enum.EasingStyle.Sine), { CFrame = start }):Play()
		task.delay(0.5, function()
			if cinematicToken == mine then
				camera.CameraType = Enum.CameraType.Custom
			end
		end)
	end)
end

local function vignette(color: Color3, strength: number)
	local gui = player:WaitForChild("PlayerGui")
	local screen = Instance.new("ScreenGui")
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 20
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1 - strength
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.Parent = screen
	screen.Parent = gui
	TweenService:Create(frame, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
	Debris:AddItem(screen, 0.45)
end

local function playMusic(name: string)
	for key, sound in music do
		TweenService:Create(sound, TweenInfo.new(1.5), { Volume = if key == name then 0.28 else 0 }):Play()
		if key == name and not sound.IsPlaying then
			sound:Play()
		end
	end
end

local function ping(data)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = data.position + Vector3.new(0, 5, 0)
	anchor.Parent = folder
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(170, 52)
	gui.AlwaysOnTop = true
	gui.Adornee = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = if data.label == "Danger" then Color3.fromRGB(150, 40, 40) else Color3.fromRGB(40, 60, 100)
	label.BackgroundTransparency = 0.2
	label.Font = Enum.Font.GothamBold
	label.TextSize = 18
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = `{data.label}!\n{data.name}`
	label.Parent = gui
	gui.Parent = anchor
	Debris:AddItem(anchor, 5)
	EffectsController.sound("Chime", 0.4, 1.3)
end

local function characterOf(userId: number): Model?
	local other = Players:GetPlayerByUserId(userId)
	return other and other.Character
end

local function onFx(data)
	local kind = data.kind
	if kind == "hit" then
		floatText(data.position, tostring(data.amount), if data.by == player.UserId then Color3.fromRGB(255, 226, 110) else Color3.new(1, 1, 1), 1.3)
		particles(data.position - Vector3.new(0, 1.5, 0), Color3.fromRGB(180, 225, 255), 14, "rbxasset://textures/particles/sparkles_main.dds", 0.9, 16)
		if data.by == player.UserId then
			EffectsController.sound("Hit", 0.35, 1.3)
			EffectsController.shake(0.25)
		end
	elseif kind == "swing" or kind == "dash" then
		if data.userId ~= player.UserId then
			local character = characterOf(data.userId)
			if character then
				if kind == "swing" then
					EffectsController.swing(character, data.style)
				else
					EffectsController.dash(character, data.style)
				end
			end
		end
	elseif kind == "hurt" then
		vignette(Color3.fromRGB(200, 20, 20), 0.35)
		EffectsController.shake(0.6)
		EffectsController.sound("Hit", 0.5, 0.8)
	elseif kind == "dodged" then
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			floatText((hrp :: BasePart).Position + Vector3.new(0, 3, 0), "DODGE!", Color3.fromRGB(150, 220, 255), 1.4)
		end
	elseif kind == "burst" then
		particles(data.position, data.color, 45, "rbxasset://textures/particles/sparkles_main.dds", 1.4, 18)
	elseif kind == "shake" then
		EffectsController.shake(data.amount)
	elseif kind == "sound" then
		EffectsController.sound(data.name, 0.7)
	elseif kind == "music" then
		playMusic(data.name)
	elseif kind == "cinematic" then
		EffectsController.cinematic(data.from, data.to, data.time)
		EffectsController.shake(0.3)
	elseif kind == "ping" then
		ping(data)
	elseif kind == "coin" then
		floatText(data.position, `+{data.amount} coin`, Color3.fromRGB(255, 214, 110), 1.2)
		EffectsController.sound("Chime", 0.2, 1.8)
	end
end

local function startAmbience()
	local cloud = Instance.new("Part")
	cloud.Size = Vector3.new(70, 1, 70)
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanQuery = false
	cloud.Transparency = 1
	cloud.Parent = folder
	local rain = Instance.new("ParticleEmitter")
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rain.Color = ColorSequence.new(Color3.fromRGB(176, 200, 255))
	rain.Size = NumberSequence.new(0.5)
	rain.Squash = NumberSequence.new(-2.5)
	rain.Transparency = NumberSequence.new(0.35)
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Lifetime = NumberRange.new(0.7, 0.9)
	rain.Speed = NumberRange.new(55, 65)
	rain.Rate = 0
	rain.Parent = cloud

	local rainSound = Instance.new("Sound")
	rainSound.SoundId = Assets.Rain
	rainSound.Looped = true
	rainSound.Volume = 0
	rainSound.Parent = SoundService
	rainSound:Play()

	local shade = Instance.new("ColorCorrectionEffect")
	shade.Name = "RainShade"
	shade.Parent = Lighting

	-- Each mission area has its own mood.
	local moods = {
		marker = Color3.fromRGB(222, 236, 255),
		warden = Color3.fromRGB(255, 218, 202),
		["Marker Highlands"] = Color3.fromRGB(226, 238, 255),
		["Old Bridge Gorge"] = Color3.fromRGB(255, 226, 208),
		["Lantern Marsh"] = Color3.fromRGB(214, 240, 220),
		Rainwood = Color3.fromRGB(255, 236, 204),
	}
	-- Lantern Night darkens the sky, for those out in the valley.
	local DAY, NIGHT = 16.2, 19.4
	local dusk = 0
	local tint = Color3.new(1, 1, 1)

	local wet = 0
	RunService.RenderStepped:Connect(function(dt)
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local area = player:GetAttribute("Area")
		local place = if area == "town" and hrp then Layout.regionAt((hrp :: BasePart).Position) else area
		-- Rain belongs to the Rain Trail set piece; out in Rainwood it is warm and clear.
		local goal = if hrp and place == "rain" then 1 else 0
		tint = tint:Lerp(moods[place] or Color3.new(1, 1, 1), math.min(1, dt * 1.5))
		-- The air thickens under the trees.
		local air = Lighting:FindFirstChildOfClass("Atmosphere")
		if air then
			local haze = if place == "Rainwood" or place == "Old Bridge Gorge" or place == "rain" then 0.42 else 0.3
			air.Density += (haze - air.Density) * math.min(1, dt * 0.8)
		end
		wet += (goal - wet) * math.min(1, dt * 1.5)
		dusk += ((if Workspace:GetAttribute("LanternNight") and area == "town" then 1 else 0) - dusk) * math.min(1, dt * 0.8)
		if Workspace:FindFirstChild("LanternOath") then
			Lighting.ClockTime = DAY + (NIGHT - DAY) * dusk
		end
		rain.Rate = if wet > 0.05 then 650 * wet else 0
		rainSound.Volume = 0.45 * wet
		shade.Brightness = 0.02 * wet
		shade.Saturation = -0.2 * wet
		shade.TintColor = tint:Lerp(Color3.fromRGB(200, 214, 255), wet)
		cloud.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 24, 0) + camera.CFrame.LookVector * Vector3.new(20, 0, 20))

		if shake > 0.01 and camera.CameraType == Enum.CameraType.Custom then
			camera.CFrame *= CFrame.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
		end
		shake *= math.max(0, 1 - dt * 8)
	end)
end

-- Leaves that would hide your character fade out, so the camera never sits inside a tree.
local function fadeFoliage()
	local faded: { [BasePart]: true } = {}
	local elapsed = 0
	RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if elapsed < 0.1 or not hrp then
			return
		end
		elapsed = 0
		local eye = camera.CFrame.Position
		local blocking: { [BasePart]: true } = {}
		for _, part in workspace:GetPartBoundsInRadius(eye, 5) do
			if part:HasTag("Foliage") then
				blocking[part] = true
			end
		end
		for _, part in camera:GetPartsObscuringTarget({ hrp.Position }, {}) do
			if part:HasTag("Foliage") then
				blocking[part] = true
			end
		end
		for part in blocking do
			part.LocalTransparencyModifier = 0.85
			faded[part] = true
		end
		for part in faded do
			if not blocking[part] then
				part.LocalTransparencyModifier = 0
				faded[part] = nil
			end
		end
	end)
end

function EffectsController.start()
	folder = Instance.new("Folder")
	folder.Name = "Effects"
	folder.Parent = Workspace

	for _, name in { "VillageMusic", "BossMusic" } do
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = Assets[name]
		sound.Looped = true
		sound.Volume = 0
		sound.Parent = SoundService
		music[name] = sound
	end
	playMusic("VillageMusic")
	startAmbience()
	fadeFoliage()

	RunService.PreSimulation:Connect(animateSwings)
	Remotes.get("Fx").OnClientEvent:Connect(onFx)
end

return EffectsController
