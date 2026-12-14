-- Draws the costume trail of every character you can see: ribbons and a few particles
-- (Config/Trails). Everything is made here on this client and nothing is sent.
-- It follows any model tagged "Trailed", reading its attributes Trail (outfit id) and TrailOn.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config.Trails)

local Trails = {}

local START, STOP = 10, 6 -- studs a second: trails begin above one and end below the other
local FAR = 120 -- not drawn beyond this
local RATE = if UserInputService.TouchEnabled then 0.5 else 1 -- half the particles on phones
local RIPPLE = 9 -- how fast the ribbons wave

local rigs: { [Model]: any } = {}

---------------------------------------------------------------- the rig
local function attachment(root: BasePart, name: string, at: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = at
	a.Parent = root
	return a
end

-- Takes away a character's trail at once: ribbons and particles.
local function strip(rig: any)
	for _, ribbon in rig.ribbons do
		ribbon:Clear()
		ribbon:Destroy()
	end
	if rig.emitter then
		rig.emitter:Clear()
		rig.emitter = nil
	end
	for _, a in rig.attachments do
		a:Destroy()
	end
	table.clear(rig.ribbons)
	table.clear(rig.attachments)
	table.clear(rig.waves)
	rig.built, rig.moving = nil, false
end

local function build(rig: any, root: BasePart, id: string)
	local style = Config.List[id]
	for i, r in style.ribbons do
		local height, half, side, color, seconds, clear = table.unpack(r)
		local top = attachment(root, "TrailTop" .. i, Vector3.new(side, height + half, 0.6))
		local low = attachment(root, "TrailLow" .. i, Vector3.new(side, height - half, 0.6))
		local ribbon = Instance.new("Trail")
		ribbon.Name = "CostumeTrail"
		ribbon.Attachment0, ribbon.Attachment1 = top, low
		ribbon.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.25), color)
		ribbon.Transparency = NumberSequence.new(clear, 1)
		ribbon.WidthScale = NumberSequence.new(1, 0.15)
		ribbon.Lifetime = seconds
		ribbon.MinLength = 0.1
		ribbon.FaceCamera = true
		ribbon.LightEmission = if id == "rags" then 0 else 0.7
		ribbon.LightInfluence = if id == "rags" then 1 else 0
		ribbon.Texture = Config.Textures["ribbon_" .. id] or ""
		ribbon.Enabled = false
		ribbon.Parent = root
		table.insert(rig.ribbons, ribbon)
		table.insert(rig.attachments, top)
		table.insert(rig.attachments, low)
		table.insert(rig.waves, { top, low, top.Position, low.Position })
	end
	local p = style.particle
	local mouth = attachment(root, "TrailSpray", Vector3.new(0, p.height, 0.8))
	local e = Instance.new("ParticleEmitter")
	e.Name = "CostumeParticles"
	e.Texture = Config.Textures["particle_" .. id] or p.texture
	e.Color = ColorSequence.new(p.color)
	e.Size = NumberSequence.new(p.from, p.to)
	e.Transparency = NumberSequence.new(p.clear or 0.1, 1)
	e.Lifetime = NumberRange.new(p.life * 0.6, p.life)
	e.Speed = NumberRange.new(p.speed * 0.4, p.speed)
	e.SpreadAngle = Vector2.new(70, 70)
	e.Acceleration = Vector3.new(0, -p.fall, 0)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-120, 120)
	e.LightEmission = p.glow
	e.Rate = p.rate * RATE
	e.Enabled = false
	e.Parent = mouth
	table.insert(rig.attachments, mouth)
	rig.emitter = e
	rig.built = id
end

local function watch(model: Instance)
	if not model:IsA("Model") or rigs[model] then
		return
	end
	rigs[model] = { ribbons = {}, attachments = {}, waves = {}, moving = false, speed = 0 }
end

local function forget(model: Instance)
	local rig = rigs[model :: Model]
	if not rig then
		return
	end
	strip(rig)
	rigs[model :: Model] = nil
end

-- Whether there is grass under a character. Cast for any character, not only your own, and
-- through anything you can walk through.
local function onGrass(root: BasePart): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = {}
	for model in rigs do
		table.insert(skip, model)
	end
	params.FilterDescendantsInstances = skip
	params.RespectCanCollide = true
	local hit = Workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params)
	return hit ~= nil and (hit.Material == Enum.Material.Grass or hit.Material == Enum.Material.LeafyGrass)
end

---------------------------------------------------------------- every frame
local function update(dt: number)
	local camera = Workspace.CurrentCamera
	local eye = camera.CFrame.Position
	local now = os.clock()
	for model, rig in rigs do
		if not model:IsDescendantOf(Workspace) then
			forget(model)
			continue
		end
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local id = model:GetAttribute("Trail") :: string?
		local want = if root and model:GetAttribute("TrailOn") == true and id and Config.List[id] then id else nil
		if rig.built and (rig.built ~= want or rig.root ~= root) then
			strip(rig) -- turned off, changed clothes, or a different body
		end
		if not root or not want then
			rig.root = root
			continue
		end
		if not rig.built then
			build(rig, root, want)
			rig.root, rig.last = root, root.Position
		end

		-- speed from where the body really went, smoothed over a few frames
		local moved = root.Position - rig.last
		rig.last = root.Position
		if moved.Magnitude > 12 then -- a teleport: no streak across the map
			for _, ribbon in rig.ribbons do
				ribbon:Clear()
			end
			rig.speed = 0
			continue
		end
		local velocity = moved / math.max(dt, 1 / 240)
		local flat = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		rig.speed += (flat - rig.speed) * math.min(1, dt * 12)

		local distance = (root.Position - eye).Magnitude
		local _, seen = camera:WorldToViewportPoint(root.Position)
		local shown = distance < FAR and (seen or distance < 25)
		if rig.moving then
			rig.moving = rig.speed > STOP
		else
			rig.moving = rig.speed > START
		end
		local emit = shown and rig.moving
		if emit and Config.List[rig.built].bareGround then
			if now >= (rig.looked or 0) then
				rig.looked = now + 0.1 -- a few looks a second is plenty
				rig.grass = onGrass(root)
			end
			emit = not rig.grass -- what is already in the air fades by itself
		end
		for _, ribbon in rig.ribbons do
			ribbon.Enabled = emit -- turned off, what is already drawn fades by itself
		end
		rig.emitter.Enabled = emit
		if emit then
			-- each ribbon rides its own slow wave, so they cross and part as you run
			local height = Config.List[rig.built].wave
			for i, w in rig.waves do
				local lift = Vector3.new(0, math.sin(now * RIPPLE + i * 2.1) * height, 0)
				w[1].Position, w[2].Position = w[3] + lift, w[4] + lift
			end
		end
	end
end

-- True while the local player's own character is leaving Dustbound's puffs.
function Trails.dusty(character: Model?): boolean
	return character ~= nil and character:GetAttribute("Trail") == "rags" and character:GetAttribute("TrailOn") == true
end

function Trails.start()
	CollectionService:GetInstanceAddedSignal("Trailed"):Connect(watch)
	CollectionService:GetInstanceRemovedSignal("Trailed"):Connect(forget)
	for _, model in CollectionService:GetTagged("Trailed") do
		watch(model)
	end
	RunService.RenderStepped:Connect(update)
end

return Trails
