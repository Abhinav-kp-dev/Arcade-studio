-- Draws every actor from the server's state: model, procedural animation, attack telegraphs,
-- health bars, hit flashes and death.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Rigs = require(script.Parent.Parent.Visuals.Rigs)
local Pets = require(script.Parent.Parent.Visuals.Pets)
local Monsters = require(script.Parent.Parent.Visuals.Monsters)
local CryptMonsters = require(script.Parent.Parent.Visuals.CryptMonsters)
local Device = require(script.Parent.Parent.Visuals.Device)
local Assets = require(ReplicatedStorage:WaitForChild("Shared").Config.Assets)
local Balance = require(ReplicatedStorage.Shared.Config.Balance)

local ActorController = {}

local actors: { [BasePart]: any } = {}
local visuals: Folder

local A = CFrame.Angles
local sin, cos, clamp = math.sin, math.cos, math.clamp

-- Nearest enemy, used for aim assist.
function ActorController.nearest(position: Vector3, range: number): BasePart?
	local best, bestDist = nil, range
	for root, data in actors do
		if data.enemy and root.Parent and root:GetAttribute("State") ~= "dead" and root:GetAttribute("State") ~= "kneel" then
			local dist = (root.Position - position).Magnitude
			if dist < bestDist then
				best, bestDist = root, dist
			end
		end
	end
	return best
end

-- The boss near you; other squads' bosses are far away in their own arenas.
function ActorController.boss(): BasePart?
	local character = game:GetService("Players").LocalPlayer.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for root in actors do
		if root:GetAttribute("Boss") and hrp and (root.Position - hrp.Position).Magnitude < 220 then
			return root
		end
	end
	return nil
end

-- `hidden` labels go behind walls like the thing they name.
local function billboard(adornee: BasePart, height: number, text: string, color: Color3, withBar: boolean, hidden: boolean?)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(150, 38) -- a fixed size on screen, so it never fills the view up close
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.Adornee = adornee
	gui.MaxDistance = 80
	gui.AlwaysOnTop = not hidden
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, if withBar then 0.65 else 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui
	local fill = nil
	if withBar then
		local back = Instance.new("Frame")
		back.Position = UDim2.fromScale(0.1, 0.72)
		back.Size = UDim2.fromScale(0.8, 0.22)
		back.BackgroundColor3 = Color3.fromRGB(30, 20, 30)
		back.BorderSizePixel = 0
		back.Parent = gui
		fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(1, 1)
		fill.BackgroundColor3 = Color3.fromRGB(230, 70, 70)
		fill.BorderSizePixel = 0
		fill.Parent = back
	end
	gui.Parent = visuals
	return gui, fill
end

local function playAt(root: BasePart, id: string, speed: number, volume: number)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.PlaybackSpeed = speed
	sound.Volume = volume
	sound.RollOffMaxDistance = 90
	sound.Parent = root
	sound:Play()
	game:GetService("Debris"):AddItem(sound, 3)
end

-- What drifts off each creature, by where it comes from.
local AURAS: { [string]: { color: Color3, texture: string, rise: number, size: number?, rate: number? } } = {
	husk = { color = Color3.fromRGB(255, 146, 70), texture = "rbxasset://textures/particles/fire_main.dds", rise = 3 },
	blot = { color = Color3.fromRGB(170, 104, 235), texture = "rbxasset://textures/particles/smoke_main.dds", rise = 2 },
	stoneling = { color = Color3.fromRGB(100, 180, 255), texture = "rbxasset://textures/particles/fire_main.dds", rise = 3 },
	bellbat = { color = Color3.fromRGB(100, 180, 255), texture = "rbxasset://textures/particles/sparkles_main.dds", rise = -1 },
	bellkeeper = { color = Color3.fromRGB(255, 190, 90), texture = "rbxasset://textures/particles/sparkles_main.dds", rise = 4 },
	sprite = { color = Color3.fromRGB(255, 184, 70), texture = "rbxasset://textures/particles/sparkles_main.dds", rise = -2, size = 0.6, rate = 8 },
	sentry = { color = Color3.fromRGB(255, 170, 60), texture = "rbxasset://textures/particles/sparkles_main.dds", rise = 2, size = 0.6, rate = 6 },
	warden = { color = Color3.fromRGB(255, 146, 60), texture = "rbxasset://textures/particles/sparkles_main.dds", rise = 3, size = 0.8, rate = 8 },
	ringer = { color = Color3.fromRGB(168, 108, 240), texture = "rbxasset://textures/particles/smoke_main.dds", rise = -2, size = 1.3, rate = 8 },
	wisp = { color = Color3.fromRGB(120, 232, 220), texture = "rbxasset://textures/particles/sparkles_main.dds", rise = 3 },
	jarcrab = { color = Color3.fromRGB(150, 236, 236), texture = "rbxasset://textures/particles/sparkles_main.dds", rise = 3 },
	archivist = { color = Color3.fromRGB(110, 226, 214), texture = "rbxasset://textures/particles/sparkles_main.dds", rise = 5 },
	sporeling = { color = Color3.fromRGB(190, 244, 110), texture = "rbxasset://textures/particles/sparkles_main.dds", rise = 2 },
	rootling = { color = Color3.fromRGB(176, 230, 100), texture = "rbxasset://textures/particles/sparkles_main.dds", rise = 2 },
	stag = { color = Color3.fromRGB(214, 150, 255), texture = "rbxasset://textures/particles/sparkles_main.dds", rise = 4 },
}

-- An unseen box round the creature that the motes come from; it follows the body each frame.
local function aura(model: Model, style, boss: boolean): any
	local box = Instance.new("Part")
	box.Name = "Aura"
	box.Anchored = true
	box.CanCollide = false
	box.CanQuery = false
	box.CanTouch = false
	box.Transparency = 1
	box.Size = if boss then Vector3.new(8, 9, 8) else Vector3.new(3, 3.5, 3)
	local e = Instance.new("ParticleEmitter")
	e.Texture = style.texture
	e.Color = ColorSequence.new(style.color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, style.size or (if boss then 2.8 else 1.4)), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.1, 1)
	e.Lifetime = NumberRange.new(0.6, 1.3)
	e.Rate = style.rate or (if boss then 34 else 14)
	e.Speed = NumberRange.new(math.abs(style.rise) * 0.4, math.abs(style.rise))
	e.EmissionDirection = if style.rise >= 0 then Enum.NormalId.Top else Enum.NormalId.Bottom
	e.SpreadAngle = Vector2.new(18, 18)
	e.LightEmission = 0.7
	e.Parent = box
	box.Parent = model
	return { box = box, emitter = e, up = if boss then 4.5 else 1.8, red = false }
end

local function add(root: Instance)
	if not root:IsA("BasePart") then
		return
	end
	local kind = root:GetAttribute("Kind")
	if not kind then
		return
	end
	local style = root:GetAttribute(if kind == "spirit" then "Species" else "Style")
	local rig = Rigs.build(kind, style, visuals)
	local data: any = {
		kind = kind, style = style, rig = rig, smooth = root.CFrame, seed = math.random() * 10,
		enemy = Balance.Enemies[kind] ~= nil or kind == "dummy", boss = root:GetAttribute("Boss") == true, telegraphs = {}, hitAt = root:GetAttribute("HitAt"),
		lastState = "", speed = 0, walk = 0, stride = 0, turn = 0, greet = 0, joints = {},
	}
	actors[root] = data
	-- Pose once at once, so a far-off actor is never left lying at the world origin.
	Rigs.pose(rig, root.CFrame, {})
	if data.enemy then
		-- one highlight does both: the dark drawn line round a creature, and the white of a hit
		local flash = Instance.new("Highlight")
		flash.FillColor = Color3.new(1, 1, 1)
		flash.FillTransparency = 1
		flash.OutlineColor = Color3.fromRGB(16, 8, 28)
		flash.OutlineTransparency = 0.05
		flash.DepthMode = Enum.HighlightDepthMode.Occluded
		flash.Enabled = false
		flash.Parent = rig.model
		data.flash = flash
		local style = AURAS[kind]
		if style then
			data.aura = aura(rig.model, style, data.boss)
		end
	end

	local name = root:GetAttribute("DisplayName")
	local level = root:GetAttribute("Level")
	if kind == "spirit" then
		data.billboard = billboard(root, 2.6, name or "", Color3.fromRGB(190, 232, 255), false)
		data.billboard.Size = UDim2.fromScale(3.4, 0.7)
		data.billboard.MaxDistance = 45
	elseif kind == "npc" then
		data.billboard = billboard(root, 6.2, name, Color3.fromRGB(255, 226, 160), false)
	elseif data.enemy and kind ~= "dummy" then
		local text = if level then `{name} • Lv. {level}` else name
		local height = CryptMonsters.barHeight[kind] or Monsters.barHeight[kind] or (if data.boss then 16 else 7)
		if data.boss then
			-- its health is on the screen's own boss bar, so the label carries only the name
			data.billboard = billboard(root, height + 2, `★ {text} ★`, Color3.fromRGB(255, 208, 96), false, true)
			data.billboard.Size = UDim2.fromOffset(230, 30)
			data.billboard.MaxDistance = 110
		else
			data.billboard, data.fill = billboard(root, height, text, Color3.fromRGB(255, 196, 196), true, true)
			data.billboard.MaxDistance = 60
		end
	end
end

local function clearTelegraph(data)
	for _, part in data.telegraphs do
		part:Destroy()
	end
	table.clear(data.telegraphs)
end

-- Red parts from a pool, for marks on the floor.
local function mark(pool, index: number, size: Vector3, cf: CFrame, alpha: number)
	local part = pool[index]
	if not part then
		part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromRGB(255, 52, 40)
		part.Parent = visuals
		pool[index] = part
	end
	part.Size = size
	part.CFrame = cf
	part.Transparency = alpha
end

local RING = 40

local function ring(pool, from: number, centre: Vector3, radius: number, width: number, alpha: number)
	local long = 2 * math.pi * radius / RING + 0.15
	for i = 1, RING do
		local turn = (i - 0.5) / RING * math.pi * 2
		local at = CFrame.new(centre) * A(0, -turn, 0) * CFrame.new(radius, 0, 0)
		mark(pool, from + i, Vector3.new(width, 0.16, long), at, alpha)
	end
end

local function clearPulse(data)
	if data.pulse then
		for _, part in data.pulse do
			part:Destroy()
		end
		data.pulse = nil
	end
end

-- The travelling ring of a tolling attack. Its edge is where the server catches you.
local function drawPulse(data, root: BasePart, server: number)
	local started = root:GetAttribute("PulseAt")
	if not started or root:GetAttribute("State") == "dead" then
		clearPulse(data)
		return
	end
	local radius = (server - started) * root:GetAttribute("PulseSpeed")
	if radius >= root:GetAttribute("PulseMax") then
		clearPulse(data)
		return
	end
	data.pulse = data.pulse or {}
	local centre = root:GetAttribute("PulseOrigin") + Vector3.new(0, 0.3, 0)
	ring(data.pulse, 0, centre, math.max(radius, 0.5), root:GetAttribute("PulseBand"), 0.3)
	ring(data.pulse, RING, centre + Vector3.new(0, 1.2, 0), math.max(radius, 0.5), 0.3, 0.55)
end

-- A short flash where a warned area attack lands.
local function burst(position: Vector3, radius: number)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(255, 160, 60)
	part.Transparency = 0.45
	part.Size = Vector3.one * radius
	part.CFrame = CFrame.new(position)
	part.Parent = visuals
	TweenService:Create(part, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Size = Vector3.one * radius * 2, Transparency = 1 }):Play()
	game:GetService("Debris"):AddItem(part, 0.35)
end

local function land(root: BasePart)
	local shape = root:GetAttribute("Shape")
	if shape == "spots" then
		for i = 1, root:GetAttribute("ShapeB") or 0 do
			local spot = root:GetAttribute("Spot" .. i)
			if spot then
				burst(spot + Vector3.new(0, 0.5, 0), root:GetAttribute("ShapeA"))
			end
		end
	elseif shape == "circle" and root:GetAttribute("Boss") then
		burst(root:GetAttribute("Origin") + Vector3.new(0, 0.5, 0), root:GetAttribute("ShapeA"))
	end
end

local function remove(root: Instance)
	local data = actors[root :: BasePart]
	if not data then
		return
	end
	actors[root :: BasePart] = nil
	clearTelegraph(data)
	clearPulse(data)
	data.rig.model:Destroy()
	if data.billboard then
		data.billboard:Destroy()
	end
end

local function slab(data, index: number, size: Vector3, cf: CFrame, alpha: number, shape: Enum.PartType?)
	local part = data.telegraphs[index]
	if not part then
		part = Instance.new("Part")
		if shape then
			part.Shape = shape
		end
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromRGB(255, 52, 40)
		part.Parent = visuals
		data.telegraphs[index] = part
	end
	part.Size = size
	part.CFrame = cf
	part.Transparency = alpha
end

-- The red mark shows the exact area the server will test, and fills as the swing charges.
local function drawTelegraph(data, root: BasePart, progress: number)
	local shape = root:GetAttribute("Shape")
	if not shape or shape == "summon" or root:GetAttribute("State") ~= "windup" then
		clearTelegraph(data)
		return
	end
	local origin: Vector3 = root:GetAttribute("Origin") + Vector3.new(0, 0.22, 0)
	local dir: Vector3 = root:GetAttribute("Dir")
	local a: number, b: number = root:GetAttribute("ShapeA"), root:GetAttribute("ShapeB")
	local grow = math.max(progress, 0.05)
	if shape == "pulse" then
		-- the reach of the coming toll, and a ring filling out towards it
		ring(data.telegraphs, 0, origin, a, 0.5, 0.45)
		ring(data.telegraphs, RING, origin, math.max(a * grow, 0.5), 1, 0.6)
	elseif shape == "spots" then
		local flat = A(0, 0, math.pi / 2)
		for i = 1, math.floor(b) do
			local spot: Vector3? = root:GetAttribute("Spot" .. i)
			if spot then
				local at = CFrame.new(spot + Vector3.new(0, 0.22, 0)) * flat
				slab(data, i * 2 - 1, Vector3.new(0.1, a * 2, a * 2), at, 0.8, Enum.PartType.Cylinder)
				slab(data, i * 2, Vector3.new(0.14, a * 2 * grow, a * 2 * grow), at, 0.5, Enum.PartType.Cylinder)
				-- the mark of the bell inside it
				local on = CFrame.new(spot + Vector3.new(0, 0.36, 0))
				slab(data, 100 + i * 3, Vector3.new(a * 0.5, 0.1, a * 0.5), on * CFrame.new(0, 0, -a * 0.12) * flat * A(math.pi / 2, 0, 0), 0.05)
				slab(data, 101 + i * 3, Vector3.new(a * 0.8, 0.1, a * 0.14), on * CFrame.new(0, 0, a * 0.2), 0.05)
				slab(data, 102 + i * 3, Vector3.new(a * 0.18, 0.1, a * 0.18), on * CFrame.new(0, 0, a * 0.4) * A(0, math.pi / 4, 0), 0.05)
			end
		end
	elseif shape == "circle" then
		local flat = A(0, 0, math.pi / 2)
		slab(data, 1, Vector3.new(0.1, a * 2, a * 2), CFrame.new(origin) * flat, 0.8, Enum.PartType.Cylinder)
		slab(data, 2, Vector3.new(0.14, a * 2 * grow, a * 2 * grow), CFrame.new(origin) * flat, 0.5, Enum.PartType.Cylinder)
	elseif shape == "rect" then
		local base = CFrame.lookAt(origin, origin + dir)
		slab(data, 1, Vector3.new(a, 0.1, b), base * CFrame.new(0, 0, -b / 2), 0.8)
		slab(data, 2, Vector3.new(a, 0.14, b * grow), base * CFrame.new(0, 0, -b * grow / 2), 0.5)
	else
		local base = CFrame.lookAt(origin, origin + dir)
		local count = 12
		local step = math.rad(b) / count
		for i = 1, count do
			local turn = base * A(0, -math.rad(b) / 2 + (i - 0.5) * step, 0)
			local width = 2 * a * math.tan(step / 2) * 0.72
			slab(data, i, Vector3.new(width, 0.1, a * 0.75), turn * CFrame.new(0, 0, -a * 0.625), 0.75)
			slab(data, count + i, Vector3.new(width * 0.7, 0.14, a * 0.75 * grow), turn * CFrame.new(0, 0, -a * 0.25 - a * 0.375 * grow), 0.55)
		end
	end
end

local function poseFor(data, state: string, pose: string?, t: number, progress: number, since: number)
	local angles: { [string]: CFrame } = {}
	local offset = CFrame.identity
	local moving = state == "move"
	-- How much it is walking (0 to 1) and how far round the stride, both from distance covered.
	local walk, stride = data.walk, data.stride
	local breathe = sin(t * 2 + data.seed) * 0.03
	local kind = data.kind

	if kind == "dummy" then
		local since2 = data.hitSince or 9
		local wobble = math.max(0, 1 - since2 * 1.6)
		angles.body = A(sin(since2 * 22) * wobble * 0.28, 0, sin(since2 * 17) * wobble * 0.16)
	elseif kind == "spirit" then
		return Pets.pose(data.style, { t = t, seed = data.seed, walk = walk, stride = stride, turn = data.turn, idle = data.idle, look = data.greet, scale = data.rig.scale, sculpted = data.rig.mesh })
	elseif kind == "bellbat" or kind == "wisp" or kind == "jarcrab" or kind == "sporeling" or kind == "rootling" or kind == "stag" then
		return Monsters.pose(kind, { t = t, seed = data.seed, walk = walk, stride = stride }, state, pose, progress, since)
	elseif CryptMonsters.specs[kind] then
		return CryptMonsters.pose(kind, { t = t, seed = data.seed, walk = walk, stride = stride }, state, pose, progress, since)
	elseif kind == "npc" then
		angles.torso = A(breathe, 0, 0)
		angles.head = A(0, sin(t * 0.6 + data.seed) * 0.35, 0)
		angles.armL = A(0.05 + breathe, 0, -0.08)
		angles.armR = A(0.05 - breathe, 0, 0.08)
	elseif kind == "blot" then
		local puff = if state == "windup" then progress else 0
		offset = CFrame.new(0, sin(t * 2.4 + data.seed) * 0.45 + puff * 0.8, 0)
		angles.body = A(if moving then -0.25 else 0, 0, sin(t * 1.5) * 0.1) * CFrame.new(sin(t * 40) * puff * 0.15, 0, 0)
		for i = 1, 4 do
			angles["scrap" .. i] = A(0, t * (1.4 + puff * 6) + i * math.pi / 2, sin(t * 2 + i) * 0.3)
		end
		if state == "staggered" then
			offset = CFrame.new(0, -1.4, 0) * A(0, 0, sin(t * 14) * 0.2)
		end
	else
		local heavy = kind == "orin" or kind == "bellkeeper" or kind == "archivist"
		local rest = if heavy then 0 else -0.25
		local gait = sin(stride * (if heavy then 0.55 else 1)) * walk
		angles.torso = A(rest - 0.12 * walk + breathe, gait * 0.12, 0)
		angles.head = A(0.1 * walk, -gait * 0.1, 0)
		angles.armL = A(0.15 + breathe * 2 - gait * 0.55, 0, -0.12)
		angles.armR = A((if heavy then 0.45 else 0.15 - breathe * 2) + gait * (if heavy then 0.2 else 0.55), 0, 0.12)
		angles.legL = A(gait * 0.7, 0, 0)
		angles.legR = A(-gait * 0.7, 0, 0)
		offset = CFrame.new(0, math.abs(cos(stride * (if heavy then 0.55 else 1))) * 0.18 * walk * (if heavy then 2 else 1), 0)
		if state == "windup" then
			local e = clamp(progress * 1.4, 0, 1)
			local shake = sin(t * 45) * 0.04 * progress
			if pose == "sweep" then
				angles.torso = A(rest, -1.0 * e + shake, 0)
				angles.armR = A(1.4 * e, -1.1 * e, 0.3 * e)
				angles.armL = A(0.8 * e, -0.4 * e, -0.3 * e)
			elseif pose == "ring" then
				offset = CFrame.new(0, -1.2 * e, 0)
				angles.torso = A(-0.3 * e + shake, 0, 0)
				angles.armR = A(2.6 * e, 0, 0.5 * e)
				angles.armL = A(2.6 * e, 0, -0.5 * e)
				angles.legL = A(0.5 * e, 0, -0.2 * e)
				angles.legR = A(-0.5 * e, 0, 0.2 * e)
			elseif pose == "charge" then
				angles.torso = A(-0.55 * e + shake, 0, 0)
				angles.armR = A(-0.8 * e, 0, 0.4 * e)
				angles.armL = A(-0.8 * e, 0, -0.4 * e)
				angles.head = A(0.35 * e, 0, 0)
			elseif pose == "cast" then
				angles.armR = A(2 * e, 0, 0.6 * e)
				angles.armL = A(2 * e, 0, -0.6 * e)
			else
				angles.torso = A(0.35 * e + shake, 0, 0)
				angles.armR = A(2.95 * e, 0, 0.1)
				angles.armL = A(2.95 * e, 0, -0.1)
				angles.head = A(0.3 * e, 0, 0)
			end
		elseif state == "recover" then
			local e = clamp(1 - (since - 0.35) * 1.6, 0, 1) -- hold the follow-through, then rise
			if pose == "charge" then
				angles.torso = A(-0.8 * e, 0, 0)
				angles.armR = A(1.6 * e, 0, 0.2)
				angles.armL = A(1.6 * e, 0, -0.2)
			elseif pose == "sweep" then
				angles.torso = A(rest, 1.1 * e, 0)
				angles.armR = A(1.45 * e, 1.0 * e, 0)
			else
				-- Down hard from overhead, throwing its weight forward.
				local down = clamp(since / 0.12, 0, 1)
				angles.torso = A(rest + 0.3 * (1 - down) - 0.65 * down * e, 0, 0)
				angles.armR = A((2.95 - 2.3 * down) * e, 0, 0.1)
				angles.armL = A((2.95 - 2.3 * down) * e, 0, -0.1)
				angles.legL = A(0.5 * down * e, 0, 0)
				angles.legR = A(-0.35 * down * e, 0, 0)
				offset = CFrame.new(0, -0.7 * down * e, -1.1 * down * e)
			end
		elseif state == "staggered" or state == "kneel" then
			local drop = if heavy then 1.9 else 0.8
			offset = CFrame.new(0, -drop, 0)
			angles.torso = A(-0.5 + sin(t * 3) * 0.05, 0, if state == "staggered" then sin(t * 6) * 0.08 else 0)
			angles.head = A(-0.45, 0, 0)
			angles.legL = A(1.25, 0, 0)
			angles.legR = A(-0.55, 0, 0)
			angles.armL = A(0.5, 0, -0.2)
			angles.armR = A(if state == "kneel" then 0.05 else 0.3, 0, 0.35)
		elseif state == "dead" then
			local e = clamp(since / 0.6, 0, 1)
			offset = CFrame.new(0, -e * 1.2, e * 2) * A(e * 1.4, 0, 0)
		end
		if kind == "bellkeeper" then
			-- The cape streams when it walks and billows as the hammer comes down.
			local swing = if state == "recover" then clamp(1 - (since - 0.35) * 1.6, 0, 1) else 0
			angles.cape = A(-0.12 * walk - 0.35 * walk * math.abs(sin(stride * 0.55)) - 0.5 * swing + sin(t * 1.7) * 0.03, 0, 0)
		end
		if kind == "archivist" then
			-- The tail sways, and whips round with a sweep.
			local whip = if pose == "sweep" and state == "windup" then -clamp(progress * 1.4, 0, 1) elseif pose == "sweep" and state == "recover" then clamp(1 - (since - 0.3) * 1.8, 0, 1) * 1.3 else 0
			angles.tail = A(0, sin(t * 1.4) * 0.25 + whip, 0)
			angles.tail2 = A(0, sin(t * 1.4 - 1) * 0.3 + whip * 0.8, 0)
			angles.tail3 = A(0, 0, sin(t * 1.8) * 0.15)
		end
	end
	return offset, angles
end

function ActorController.start()
	visuals = Instance.new("Folder")
	visuals.Name = "ActorVisuals"
	visuals.Parent = Workspace

	local folder = Workspace:WaitForChild("LanternOath", 120):WaitForChild("Actors", 120)
	folder.ChildAdded:Connect(function(child)
		task.defer(add, child)
	end)
	folder.ChildRemoved:Connect(remove)
	for _, child in folder:GetChildren() do
		add(child)
	end

	local frame = 0
	RunService.RenderStepped:Connect(function(frameTime)
		frame += 1
		local server = Workspace:GetServerTimeNow()
		local t = os.clock()
		local eye = Workspace.CurrentCamera.CFrame.Position
		-- Roblox draws only about thirty highlights at once, so the drawn line round a creature
		-- is kept for the ones close by. A hit flash always gets one.
		local outlines = 0
		local turn = 0
		for root, data in actors do
			turn += 1
			-- Skip animation for anything too far away to see.
			local far = (root.Position - eye).Magnitude
			if far > Device.animateRange then
				data.owed = 0
				if data.flash then
					data.flash.Enabled = false
				end
				continue
			end
			local state = root:GetAttribute("State") or "idle"
			-- Further off, step less often; never one that is winding up or ringing.
			data.owed = math.min((data.owed or 0) + frameTime, 0.1)
			if far > Device.slowBeyond and (frame + turn) % 3 ~= 0 and state ~= "windup" and not root:GetAttribute("PulseAt") then
				continue
			end
			local dt = data.owed
			data.owed = 0
			local since = server - (root:GetAttribute("StateStart") or server)
			local duration = root:GetAttribute("StateDur") or 0
			local progress = if duration > 0 then clamp(since / duration, 0, 1) else 0

			local target = root.CFrame
			data.smooth = if (data.smooth.Position - target.Position).Magnitude > 20 then target else data.smooth:Lerp(target, clamp(dt * 14, 0, 1))
			data.hitSince = server - (root:GetAttribute("HitAt") or 0)
			-- Measure what is really moving on screen, so feet keep pace with the ground.
			local here, look = data.smooth.Position, data.smooth.LookVector
			local moved = here - (data.lastAt or here)
			moved = Vector3.new(moved.X, 0, moved.Z)
			data.lastAt = here
			local speed = math.min(moved.Magnitude / math.max(dt, 1 / 240), 40)
			data.speed += (speed - data.speed) * clamp(dt * 8, 0, 1)
			data.walk = clamp((data.speed - 0.4) / 5, 0, 1)
			data.stride += math.min(moved.Magnitude, 2) * (if data.kind == "spirit" then 1.35 else 0.95)
			data.idle = if data.walk < 0.1 then (data.idle or 0) + dt else 0
			local previous = data.lastLook or look
			data.turn += (math.asin(clamp(previous:Cross(look).Y, -1, 1)) / math.max(dt, 1 / 240) - data.turn) * clamp(dt * 6, 0, 1)
			data.lastLook = look

			-- A companion standing still turns its head to its owner.
			if data.kind == "spirit" then
				local owner = game:GetService("Players"):GetPlayerByUserId(root:GetAttribute("Owner") or 0)
				local you = owner and owner.Character and owner.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local wish = 0
				if you and (you.Position - root.Position).Magnitude < 18 then
					local rel = data.smooth:PointToObjectSpace(you.Position)
					wish = math.atan2(-rel.X, -rel.Z)
					wish = if math.abs(wish) < 1.9 then clamp(wish, -0.9, 0.9) else 0
				end
				data.greet += (wish - data.greet) * clamp(dt * 3, 0, 1)
			end
			local offset, angles = poseFor(data, state, root:GetAttribute("Pose"), t, progress, since)
			-- Villagers turn to whoever walks up to them.
			if data.kind == "npc" then
				local character = game:GetService("Players").LocalPlayer.Character
				local you = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local wish = 0
				if you and (you.Position - root.Position).Magnitude < 16 then
					local rel = data.smooth:PointToObjectSpace(you.Position)
					wish = clamp(math.atan2(-rel.X, -rel.Z), -1.9, 1.9)
				end
				data.greet += (wish - data.greet) * clamp(dt * 4, 0, 1)
				offset = A(0, data.greet, 0) * offset
			end
			-- Ease every joint into its pose instead of snapping.
			local ease = clamp(dt * (if state == "recover" then 34 else 16), 0, 1)
			for _, joint in data.rig.joints do
				local name = joint.name
				local goal = angles[name] or CFrame.identity
				local at = data.joints[name]
				data.joints[name] = if at and name ~= "lids" and not string.find(name, "scrap") then at:Lerp(goal, ease) else goal
				angles[name] = data.joints[name]
			end
			Rigs.pose(data.rig, data.smooth * offset, angles)
			local glow = data.aura
			if glow then
				glow.box.CFrame = data.smooth * offset * CFrame.new(0, glow.up, 0)
				if not glow.red and root:GetAttribute("Enraged") then
					-- a boss's last stand burns red
					glow.red = true
					glow.emitter.Color = ColorSequence.new(Color3.fromRGB(255, 70, 50))
					glow.emitter.Rate *= 2
				end
				glow.emitter.Enabled = root:GetAttribute("State") ~= "dead"
			end

			if state ~= data.lastState then
				data.lastState = state
				if state == "windup" then
					playAt(root, Assets.Growl, if data.boss then 0.7 else 1.5, if data.boss then 1 else 0.35)
					if root:GetAttribute("Shape") == "pulse" then
						playAt(root, Assets.Bell, if data.boss then 0.6 else 1.1, 0.9)
					end
				elseif state == "staggered" then
					playAt(root, Assets.Bell, 0.8, 0.8)
				elseif state == "recover" and data.boss then
					playAt(root, Assets.Rumble, 1.6, 0.6)
				end
				if state == "recover" and data.enemy then
					land(root)
				end
			end

			if data.enemy then
				drawTelegraph(data, root, progress)
				drawPulse(data, root, server)
				local hit = root:GetAttribute("HitAt")
				local struck = hit ~= nil and server - hit < 0.1
				local lined = data.kind ~= "dummy" and state ~= "dead" and outlines < Device.outlines and far < 90
				if lined then
					outlines += 1
				end
				data.flash.Enabled = lined or struck
				data.flash.FillTransparency = if struck then 0.4 else 1
				data.flash.OutlineTransparency = if lined then 0.05 else 1
				-- only while fading out, or coming back from it
				if state == "dead" or data.faded then
					data.faded = state == "dead"
					for _, part in data.rig.parts do
						local base = data.rig.alphas[part]
						part.Transparency = if state == "dead" then base + (1 - base) * clamp(since / 0.6, 0, 1) else base
					end
				end
				if data.fill then
					local health = root:GetAttribute("Health") or 0
					data.fill.Size = UDim2.fromScale(clamp(health / (root:GetAttribute("MaxHealth") or 1), 0, 1), 1)
				end
			end
		end
	end)
end

return ActorController
