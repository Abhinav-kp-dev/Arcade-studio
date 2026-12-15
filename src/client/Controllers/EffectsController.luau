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
local Swords = require(Shared.Config.Swords)
local Swings = require(script.Parent.Parent.Visuals.Swings)
local Slash = require(script.Parent.Parent.Visuals.Slash)
local Device = require(script.Parent.Parent.Visuals.Device)

local EffectsController = {}

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local folder: Folder
local swings: { [Model]: { move: any, start: number, duration: number, used: { [string]: any } } } = {}
local shake = 0
local cinematicToken = 0
local music: { [string]: Sound } = {}

local A = CFrame.Angles
-- Set by the input and HUD code.
EffectsController.onReady = function(_ability: string) end
EffectsController.onForged = function(_sword: string) end
EffectsController.onGathered = function(_position: Vector3, _seconds: number) end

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

-- Swing animation: each sword has its own three moves, played over the walking animation.
local JOINTS = { "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "Waist", "Root" }

-- Set by the HUD to count your blows.
function EffectsController.onHit() end

function EffectsController.swing(character: Model, style: string)
	local info = Swords.get(character:GetAttribute("Sword"))
	local index = tonumber(string.match(style, "^combo(%d)$"))
	local name = if index then info.moves[index] else style
	local move = Swings.get(name)
	local finisher = index == 3
	local duration = if index then (Swords.timing(info.id, index)) elseif style == "ash" then 0.55 else 0.3
	swings[character] = { move = move, start = os.clock(), duration = duration, used = {} }
	local sword = character:FindFirstChild("OathSword")
	local blade = sword and sword:FindFirstChild("Blade")
	local trail = blade and blade:FindFirstChildOfClass("Trail")
	if trail then
		trail.Enabled = true
		task.delay(duration + 0.04, function()
			trail.Enabled = false
		end)
	end
	-- the crescent of light, as the blade comes through
	task.delay(duration * 0.42, function()
		local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp and character.Parent then
			Slash.swing(hrp, name, info.trail, finisher)
		end
	end)
	-- Heavier swords cut the air lower.
	EffectsController.sound("Slash", 0.5, if style == "ash" then 0.75 else math.clamp(0.42 / info.cooldown, 0.72, 1.35) * (if finisher then 0.88 else 1))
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

local function animateSwings()
	for character, swing in swings do
		local p = (os.clock() - swing.start) / swing.duration
		if not character.Parent then
			swings[character] = nil
			continue
		end
		if p >= 1 then
			-- Put back whatever the walking animation does not drive.
			for _, joint in swing.used do
				joint.Transform = CFrame.identity
			end
			swings[character] = nil
			continue
		end
		local pose = Swings.pose(swing.move, p)
		for _, name in JOINTS do
			local transform = pose[name]
			if transform then
				local joint = swing.used[name] or character:FindFirstChild(name, true)
				-- Newer avatars join their limbs with AnimationConstraints, older ones with Motor6Ds.
				if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
					swing.used[name] = joint
					joint.Transform = transform
				end
			end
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

-- A somersault, seen on whoever dodges or jumps twice.
function EffectsController.flip(character: Model)
	swings[character] = { move = Swings.get("roll"), start = os.clock(), duration = 0.38, used = {} }
end

function EffectsController.dash(character: Model, style: string)
	if style == "jump" then
		EffectsController.flip(character)
		local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			Slash.ring(hrp.Position, Color3.fromRGB(214, 236, 255), 6, 0.3)
		end
		return
	elseif style == "dodge" then
		EffectsController.flip(character)
	end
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

---------------------------------------------------------------- sword powers
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local function shard(cf: CFrame, size: Vector3, color: Color3, goal: { [string]: any }, time: number)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = size
	part.CFrame = cf
	part.Parent = folder
	TweenService:Create(part, TweenInfo.new(time, Enum.EasingStyle.Quad), goal):Play()
	Debris:AddItem(part, time + 0.05)
	return part
end

-- A ring that rushes outward along the ground.
local function ring(center: Vector3, color: Color3, radius: number, time: number)
	for i = 0, 27 do
		local a = i / 28 * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local start = CFrame.lookAt(center + out * 2, center + out * 3)
		shard(start, Vector3.new(1, 0.35, 0.4), color, { CFrame = start + out * (radius - 2), Size = Vector3.new(radius * 0.23, 0.1, 0.25), Transparency = 1 }, time)
	end
end

local function bolt(from: Vector3, to: Vector3, color: Color3)
	local last = from
	for i = 1, 6 do
		local point = from:Lerp(to, i / 6)
		if i < 6 then
			point += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2.2
		end
		local length = (point - last).Magnitude
		if length > 0.05 then
			shard(CFrame.lookAt((last + point) / 2, point), Vector3.new(0.28, 0.28, length), color, { Transparency = 1, Size = Vector3.new(0.05, 0.05, length) }, 0.32)
		end
		last = point
	end
end

local powers: { [string]: (any) -> () } = {}
local up = Vector3.new(0, 3, 0)

function powers.grit(data)
	for _, at in data.targets do
		particles(at + up, Color3.fromRGB(230, 220, 200), 18, SPARK, 0.8, 14)
	end
end
function powers.heavy(data)
	powers.grit(data)
	for _, at in data.targets do
		ring(at - Vector3.new(0, 1.5, 0), Color3.fromRGB(220, 220, 230), 6, 0.3)
	end
end
function powers.oathlight(data)
	particles(data.position, Color3.fromRGB(255, 214, 130), 30, SPARK, 1, 6)
end
function powers.root(data)
	for _, at in data.targets do
		for i = 0, 6 do
			local a = i / 7 * math.pi * 2
			local base = at + Vector3.new(math.cos(a) * 1.8, -1, math.sin(a) * 1.8)
			local thorn = shard(CFrame.lookAt(base, at + up) * A(math.rad(-30), 0, 0), Vector3.new(0.45, 0.45, 0.2), Color3.fromRGB(96, 190, 60), { Size = Vector3.new(0.3, 0.3, 4.2) }, 0.25)
			task.delay(1.6, function()
				thorn:Destroy()
			end)
			Debris:AddItem(thorn, 2)
		end
		particles(at + up, Color3.fromRGB(150, 240, 90), 20, SPARK, 0.9, 7)
	end
end
function powers.tide(data)
	for i = 0, 2 do
		task.delay(i * 0.07, ring, data.position + data.look * (4 + i * 3) - Vector3.new(0, 1.8 - i * 0.4, 0), Color3.fromRGB(110, 224, 216), 6 + i * 2, 0.4)
	end
	for _, at in data.targets do
		particles(at + up, Color3.fromRGB(190, 250, 250), 26, SPARK, 1.3, 15)
	end
end
function powers.frost(data)
	for _, at in data.targets do
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local base = at + Vector3.new(math.cos(a) * 2, -0.5, math.sin(a) * 2)
			shard(CFrame.new(base) * A(math.sin(a) * 0.4, a, -math.cos(a) * 0.4), Vector3.new(0.5, 2.8, 0.5), Color3.fromRGB(180, 226, 255), { Transparency = 1 }, 1.1)
		end
		particles(at + up, Color3.fromRGB(200, 236, 255), 24, SPARK, 1, 8)
	end
	EffectsController.sound("Chime", 0.4, 2)
end
function powers.burn(data)
	for _, at in data.targets do
		particles(at + up, Color3.fromRGB(255, 130, 50), 30, FIRE, 2.4, 8)
		ring(at - Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 120, 40), 5, 0.35)
	end
end
function powers.chain(data)
	local from = data.position + Vector3.new(0, 1, 0)
	for _, at in data.targets do
		bolt(from, at + up, Color3.fromRGB(130, 190, 255))
		particles(at + up, Color3.fromRGB(170, 210, 255), 14, SPARK, 0.9, 14)
		from = at + up
	end
	if data.targets[1] then
		bolt(data.targets[1] + Vector3.new(0, 24, 0), data.targets[1] + up, Color3.fromRGB(200, 230, 255))
	end
end
function powers.twin(data)
	for i, tilt in { 0.6, -0.6 } do
		task.delay((i - 1) * 0.16, function()
			for j = -5, 5 do
				local cf = CFrame.lookAt(data.position, data.position + data.look) * A(0, 0, tilt) * A(0, math.rad(j * 14), 0) * CFrame.new(0, 0, -6.5)
				shard(cf, Vector3.new(1.7, 0.18, 0.3), Color3.fromRGB(224, 214, 255), { Transparency = 1, Size = Vector3.new(0.4, 0.05, 0.1) }, 0.28)
			end
		end)
	end
end
function powers.drain(data)
	for _, at in data.targets do
		for i = 0, 3 do
			local orb = shard(CFrame.new(at + up + Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5) * 2), Vector3.one * 0.6, Color3.fromRGB(180, 110, 255), {}, 0.6)
			task.delay(i * 0.05, function()
				TweenService:Create(orb, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Position = data.position + Vector3.new(0, 1, 0), Size = Vector3.one * 0.15 }):Play()
			end)
		end
		particles(at + up, Color3.fromRGB(150, 80, 220), 16, SPARK, 1, 9)
	end
end
function powers.flare(data)
	local floor = data.position - Vector3.new(0, 1.8, 0)
	ring(floor, Color3.fromRGB(255, 226, 140), 13, 0.45)
	task.delay(0.08, ring, floor + Vector3.new(0, 1.6, 0), Color3.fromRGB(255, 190, 90), 11, 0.4)
	shard(CFrame.new(data.position), Vector3.one * 2, Color3.fromRGB(255, 240, 190), { Size = Vector3.one * 12, Transparency = 1 }, 0.3).Shape = Enum.PartType.Ball
end
function powers.guide(data)
	local floor = data.position - Vector3.new(0, 1.8, 0)
	ring(floor, Color3.fromRGB(255, 190, 90), 20, 0.7)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local at = floor + Vector3.new(math.cos(a) * 7, 1, math.sin(a) * 7)
		shard(CFrame.new(at), Vector3.new(0.7, 0.9, 0.7), Color3.fromRGB(255, 200, 100), { Position = at + Vector3.new(0, 7, 0), Transparency = 1 }, 1)
	end
end
function powers.shatter(data)
	local floor = data.position - Vector3.new(0, 2.2, 0)
	ring(floor, Color3.fromRGB(180, 100, 255), 14, 0.5)
	task.delay(0.1, ring, floor, Color3.fromRGB(230, 180, 90), 11, 0.45)
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local at = floor + Vector3.new(math.cos(a), 0, math.sin(a)) * (4 + i % 3 * 3)
		local rock = shard(CFrame.new(at) * A(a, i, 0.3), Vector3.one * (0.7 + i % 3 * 0.4), Color3.fromRGB(96, 80, 90), { CFrame = CFrame.new(at + Vector3.new(0, 2.5 + i % 4, 0)) * A(a + 1, i + 2, 1), Transparency = 1 }, 0.55)
		rock.Material = Enum.Material.Slate
	end
	if (camera.CFrame.Position - data.position).Magnitude < 60 then
		EffectsController.shake(0.7)
	end
end

local function onFx(data)
	local kind = data.kind
	if kind == "hit" then
		floatText(data.position, tostring(data.amount), if data.by == player.UserId then Color3.fromRGB(255, 226, 110) else Color3.new(1, 1, 1), 1.3)
		particles(data.position - Vector3.new(0, 1.5, 0), Color3.fromRGB(180, 225, 255), 14, "rbxasset://textures/particles/sparkles_main.dds", 0.9, 16)
		if data.by == player.UserId then
			EffectsController.sound("Hit", 0.35, 1.3)
			EffectsController.shake(0.3)
			local character = player.Character
			local colour = Swords.get(character and character:GetAttribute("Sword")).trail
			Slash.star(data.position - Vector3.new(0, 1.5, 0), colour, 3.4)
			-- the blade bites: your swing holds still for an instant
			local swinging = character and swings[character]
			if swinging and os.clock() - (swinging.held or 0) > 0.2 then
				swinging.held = os.clock()
				swinging.start += 0.07
			end
			EffectsController.onHit()
		end
	elseif kind == "oath" then
		local character = characterOf(data.userId)
		local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp then
			local colour = Swords.get((character :: Model):GetAttribute("Sword")).trail
			Slash.burst(hrp, colour)
			floatText(hrp.Position + Vector3.new(0, 5, 0), "OATH BURST!", Color3.fromRGB(255, 214, 110), 3)
			if data.userId == player.UserId then
				vignette(Color3.fromRGB(255, 190, 70), 0.3)
				EffectsController.shake(1.3)
				EffectsController.sound("Rumble", 0.8, 1.3)
				EffectsController.sound("Victory", 0.5, 1.2)
			end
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
	elseif kind == "enrage" then
		-- a boss's last stand
		particles(data.position, Color3.fromRGB(255, 80, 60), 70, "rbxasset://textures/particles/sparkles_main.dds", 1.6, 26)
		EffectsController.shake(0.9)
		EffectsController.sound("Rumble", 0.8, 0.9)
		floatText(data.position + Vector3.new(0, 4, 0), "LAST STAND", Color3.fromRGB(255, 110, 90), 2.6)
	elseif kind == "outfit" then
		-- someone changed clothes: a swirl of the new colour
		for i = 0, 2 do
			task.delay(i * 0.08, particles, data.position + Vector3.new(0, i * 1.6 - 1.5, 0), data.color, 16, "rbxasset://textures/particles/sparkles_main.dds", 1.1, 9)
		end
		EffectsController.sound("Chime", 0.6, 1.2)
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
	elseif kind == "power" then
		local play = powers[data.power]
		if play then
			play(data)
		end
	elseif kind == "burn" then
		floatText(data.position, tostring(data.amount), Color3.fromRGB(255, 140, 60), 1)
		particles(data.position - Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 130, 50), 8, FIRE, 1.6, 5)
	elseif kind == "material" then
		local material = Swords.Materials[data.material]
		floatText(data.position, `+{data.amount} {material.Name}`, material.Color, 1.1)
		EffectsController.sound("Chime", 0.2, 1.3)
	elseif kind == "gathered" then
		local model = data.model
		if model then
			-- Empty for you only; the next adventurer still finds it.
			local hidden = {}
			for _, d in model:GetDescendants() do
				if d:IsA("ProximityPrompt") then
					d.Enabled = false
					table.insert(hidden, d)
				elseif d:IsA("BasePart") then
					d.LocalTransparencyModifier = 0.85
					table.insert(hidden, d)
				elseif d:IsA("PointLight") then
					d.Enabled = false
					table.insert(hidden, d)
				end
			end
			local main = model:FindFirstChildWhichIsA("BasePart", true)
			if main then
				EffectsController.onGathered(main.Position, data.seconds)
			end
			task.delay(data.seconds, function()
				for _, d in hidden do
					if d:IsA("BasePart") then
						d.LocalTransparencyModifier = 0
					elseif d:IsA("ProximityPrompt") or d:IsA("PointLight") then
						d.Enabled = true
					end
				end
			end)
		end
	elseif kind == "ready" then
		EffectsController.onReady(data.ability)
	elseif kind == "forged" then
		EffectsController.onForged(data.sword)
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
		-- World 1, stage 1: the northern road and its bell tower
		signs = Color3.fromRGB(226, 238, 255),
		watch = Color3.fromRGB(255, 226, 196),
		belfry = Color3.fromRGB(214, 226, 255),
		-- stage 2: the marsh and the drowned archive
		ferry = Color3.fromRGB(214, 240, 228),
		floodgates = Color3.fromRGB(206, 232, 236),
		decoy = Color3.fromRGB(234, 228, 214),
		vault = Color3.fromRGB(212, 224, 238),
		-- stage 3: deep Rainwood
		grove = Color3.fromRGB(236, 248, 214),
		wards = Color3.fromRGB(226, 240, 222),
		stag = Color3.fromRGB(255, 232, 200),
		rootmap = Color3.fromRGB(240, 236, 210),
		["Marker Highlands"] = Color3.fromRGB(226, 238, 255),
		["Old Bridge Gorge"] = Color3.fromRGB(255, 226, 208),
		["Lantern Marsh"] = Color3.fromRGB(214, 240, 220),
		Rainwood = Color3.fromRGB(255, 236, 204),
	}
	-- The set pieces that are fought in the rain, and those under the heavy trees.
	local WET = { rain = true, ford = true }
	local HEAVY = { Rainwood = true, ["Old Bridge Gorge"] = true, rain = true, ford = true, grove = true, wards = true, stag = true, rootmap = true }
	-- Lantern Night darkens the sky, for those out in the valley.
	local DAY, NIGHT = 16.2, 19.4
	local dusk = 0
	local tint = Color3.new(1, 1, 1)

	local wet = 0
	RunService.RenderStepped:Connect(function(dt)
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local area = player:GetAttribute("Area")
		local place = if area == "town" and hrp then Layout.regionAt((hrp :: BasePart).Position) else area
		-- Rain belongs to its set pieces (the Ford); out in Rainwood it is warm and clear.
		local goal = if hrp and place and WET[place] then 1 else 0
		tint = tint:Lerp(moods[place] or Color3.new(1, 1, 1), math.min(1, dt * 1.5))
		-- The air thickens under the trees.
		local air = Lighting:FindFirstChildOfClass("Atmosphere")
		if air then
			local haze = if place and HEAVY[place] then 0.42 else 0.3
			haze = Lighting:GetAttribute("DungeonHaze") or haze
			air.Density += (haze - air.Density) * math.min(1, dt * 0.8)
		end
		wet += (goal - wet) * math.min(1, dt * 1.5)
		dusk += ((if Workspace:GetAttribute("LanternNight") and area == "town" then 1 else 0) - dusk) * math.min(1, dt * 0.8)
		if Workspace:FindFirstChild("LanternOath") then
			Lighting.ClockTime = Lighting:GetAttribute("DungeonClock") or DAY + (NIGHT - DAY) * dusk
		end
		rain.Rate = if wet > 0.05 then 650 * wet * Device.particles else 0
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
