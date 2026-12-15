-- Keeps each dungeon's entrance out of sight until THIS player holds its map. The server builds the
-- doors for everybody (World/Landmarks) and tags every entrance group and its prompt mark
-- "DungeonDoor" with a "Dungeon" attribute (the contract id); this file does the hiding, locally:
--   * parts: LocalTransparencyModifier = 1 (client only, so Transparency itself is never touched)
--   * decals and textures: Transparency = 1, remembered
--   * emitters, lights, beams, trails, guis: Enabled = false, remembered
--   * the Enter prompt: Enabled = false
-- Visible = the profile holds the map (MapRoutes.owned) AND the player is within SHOW studs of the
-- door; it hides again past HIDE studs, so far-away doors stay quiet. Showing fades the entrance in
-- over FADE seconds and lets a lantern glow flare at the door.
-- This is only cosmetic. The door's real lock is Missions.accept on the server (maps check).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Layout = require(Shared.Layout)
local MapRoutes = require(Shared.Config.MapRoutes)

local HiddenEntrances = {}

local TAG = "DungeonDoor"
local SHOW = 120 -- studs: reveal an owned entrance this close
local HIDE = 150 -- studs: and hide it again beyond this
local FADE = 1.2 -- seconds
local GLOW = 2.4 -- seconds the lantern glow takes to die down
local CHECK = 0.4 -- seconds between distance checks

local player = Players.LocalPlayer

type State = {
	id: string,
	roots: { [Instance]: boolean },
	visible: boolean,
	-- how far the fade has got: 0 hidden .. 1 fully shown. Only moves while `fading`.
	alpha: number,
	fading: boolean,
	fadeStart: number,
	-- what was changed, so it can be put back. Weak: streamed-out instances drop away.
	decals: { [Instance]: number }, -- decal / texture -> its own Transparency
	switched: { [Instance]: boolean }, -- emitters, lights, guis, prompts we turned off
	parts: { [BasePart]: boolean },
}

local states: { [string]: State } = {}
local profile: any = nil
local fadeLink: RBXScriptConnection? = nil

local function weak(): any
	return setmetatable({}, { __mode = "k" })
end

local function stateFor(id: string): State
	local state = states[id]
	if not state then
		state = {
			id = id, roots = {}, visible = false, alpha = 0, fading = false, fadeStart = 0,
			decals = weak(), switched = weak(), parts = weak(),
		}
		states[id] = state
	end
	return state
end

-- Things with a plain Enabled switch that should go dark with the entrance.
local function isSwitch(item: Instance): boolean
	return item:IsA("ParticleEmitter") or item:IsA("Light") or item:IsA("Beam") or item:IsA("Trail")
		or item:IsA("Fire") or item:IsA("Smoke") or item:IsA("Sparkles") or item:IsA("ProximityPrompt")
		or item:IsA("SurfaceGui") or item:IsA("BillboardGui")
end

-- Puts one instance into the state's current look (called for new arrivals and for a sweep).
local function apply(state: State, item: Instance)
	if item:IsA("BasePart") then
		state.parts[item] = true
		item.LocalTransparencyModifier = 1 - state.alpha
	elseif item:IsA("Decal") or item:IsA("Texture") then
		if state.decals[item] == nil then
			state.decals[item] = item.Transparency
		end
		item.Transparency = 1 - (1 - state.decals[item]) * state.alpha
	elseif isSwitch(item) then
		local on = (item :: any).Enabled
		if on and not state.visible then
			state.switched[item] = true
			(item :: any).Enabled = false
		elseif state.visible and state.switched[item] then
			(item :: any).Enabled = true
		end
	end
end

local function sweep(state: State)
	for root in state.roots do
		apply(state, root)
		for _, item in root:GetDescendants() do
			apply(state, item)
		end
	end
end

-- One frame of the fade-in: every part and decal follows the same alpha.
local function stepFade()
	local moving = false
	for _, state in states do
		if state.fading then
			local t = math.clamp((os.clock() - state.fadeStart) / FADE, 0, 1)
			local eased = t * t * (3 - 2 * t)
			state.alpha = eased
			for part in state.parts do
				if part.Parent then
					part.LocalTransparencyModifier = 1 - eased
				end
			end
			for decal, own in state.decals do
				if decal.Parent then
					(decal :: any).Transparency = 1 - (1 - own) * eased
				end
			end
			if t >= 1 then
				state.fading = false
			else
				moving = true
			end
		end
	end
	if not moving and fadeLink then
		fadeLink:Disconnect()
		fadeLink = nil
	end
end

-- A short flare of lantern light at the door, dying down to nothing.
local function glow(state: State)
	local gate = (Layout.Gates :: any)[state.id]
	local position = gate and gate.position
	if not position then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Name = "EntranceGlow"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.CFrame = CFrame.new(position + Vector3.new(0, 6, 0))
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 206, 120)
	light.Range = 48
	light.Brightness = 0
	light.Shadows = false
	light.Parent = anchor
	anchor.Parent = workspace
	local rise = TweenService:Create(light, TweenInfo.new(FADE * 0.6, Enum.EasingStyle.Sine), { Brightness = 3 })
	local fall = TweenService:Create(light, TweenInfo.new(GLOW, Enum.EasingStyle.Sine), { Brightness = 0 })
	rise.Completed:Connect(function()
		fall:Play()
	end)
	fall.Completed:Connect(function()
		anchor:Destroy()
	end)
	rise:Play()
end

local function setVisible(state: State, visible: boolean)
	if state.visible == visible then
		return
	end
	state.visible = visible
	if visible then
		-- show: switches back on at once, parts and decals fade in
		for item in state.switched do
			if item.Parent then
				(item :: any).Enabled = true
			end
		end
		state.alpha = 0
		state.fading = true
		state.fadeStart = os.clock()
		if not fadeLink then
			fadeLink = RunService.RenderStepped:Connect(stepFade)
		end
		glow(state)
	else
		-- hide: nobody is near enough to watch, so no fade
		state.fading = false
		state.alpha = 0
		for item in state.switched do
			if item.Parent then
				(item :: any).Enabled = false
			end
		end
		for part in state.parts do
			if part.Parent then
				part.LocalTransparencyModifier = 1
			end
		end
		for decal in state.decals do
			if decal.Parent then
				(decal :: any).Transparency = 1
			end
		end
		-- anything that streamed in while it was shown has not been recorded as switched yet
		sweep(state)
	end
end

local function addRoot(root: Instance)
	local id = root:GetAttribute("Dungeon")
	if type(id) ~= "string" then
		return
	end
	local state = stateFor(id)
	if state.roots[root] then
		return
	end
	state.roots[root] = true
	apply(state, root)
	for _, item in root:GetDescendants() do
		apply(state, item)
	end
	-- parts that stream in later join in whatever look the entrance has now
	root.DescendantAdded:Connect(function(item)
		apply(state, item)
	end)
	root.Destroying:Connect(function()
		state.roots[root] = nil
	end)
end

local function check()
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not (hrp and hrp:IsA("BasePart")) then
		return
	end
	local here = hrp.Position
	for id, state in states do
		local gate = (Layout.Gates :: any)[id]
		local owned = profile ~= nil and MapRoutes.owned(id, profile)
		local want = false
		if owned and gate then
			local flat = Vector3.new(here.X - gate.position.X, 0, here.Z - gate.position.Z).Magnitude
			want = flat < (if state.visible then HIDE else SHOW)
		end
		setVisible(state, want)
	end
end

function HiddenEntrances.start()
	Remotes.get("Profile").OnClientEvent:Connect(function(data)
		profile = data
		check()
	end)
	CollectionService:GetInstanceAddedSignal(TAG):Connect(addRoot)
	for _, root in CollectionService:GetTagged(TAG) do
		addRoot(root)
	end
	task.spawn(function()
		while true do
			check()
			task.wait(CHECK)
		end
	end)
end

return HiddenEntrances
