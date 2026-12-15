-- Gives the town fountain a little life near the camera: the bubble bobs, the water shimmers and
-- drifts toward light aqua, the light breathes. The streams and splashes are beams and emitters
-- inside the model (Scenery.fountain), so they need nothing from here. Nothing is allocated per frame.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Device = require(script.Parent.Device)

local Fountain = {}

local RANGE = if Device.handheld then 110 else 140
local STEP = if Device.handheld then 2 else 1 -- phones animate every second frame
local DEEP = Color3.fromRGB(60, 200, 190)
local PALE = Color3.fromRGB(140, 232, 226)

type Entry = {
	model: Model,
	centre: Vector3,
	bubble: BasePart?,
	bubbleHome: CFrame?,
	water: BasePart?,
	light: PointLight?,
	lightBase: number,
	phase: number,
}

local fountains: { [Model]: Entry } = {}
local count = 0
local link: RBXScriptConnection? = nil
local frame = 0

local function resolve(entry: Entry)
	local model = entry.model
	local bubble = model:FindFirstChild("bubble")
	if bubble and bubble:IsA("BasePart") and not entry.bubble then
		entry.bubble = bubble
		entry.bubbleHome = bubble.CFrame
	end
	local water = model:FindFirstChild("water")
	if water and water:IsA("BasePart") then
		entry.water = water
	end
	local light = model:FindFirstChildWhichIsA("PointLight", true)
	if light then
		entry.light = light
		entry.lightBase = light.Brightness
	end
end

local function step()
	frame += 1
	if frame % STEP ~= 0 then
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local now = os.clock()
	for _, entry in fountains do
		if (entry.centre - eye).Magnitude < RANGE then
			if not (entry.bubble and entry.water and entry.light) then
				resolve(entry)
			end
			local t = now + entry.phase
			local bubble, home = entry.bubble, entry.bubbleHome
			if bubble and home then
				bubble.CFrame = home + Vector3.new(0, math.sin(t * (2 * math.pi / 3)) * 0.12, 0)
			end
			local water = entry.water
			if water then
				local wave = 0.5 + 0.5 * math.sin(t * 1.3 + math.sin(t * 0.7))
				water.Transparency = 0.25 + 0.13 * wave
				water.Color = DEEP:Lerp(PALE, 0.35 * wave)
			end
			local light = entry.light
			if light then
				light.Brightness = entry.lightBase * (1 + 0.15 * math.sin(t * 2.1))
			end
		end
	end
end

local function add(model: Instance)
	if not model:IsA("Model") or fountains[model] then
		return
	end
	local entry: Entry = {
		model = model,
		centre = model:GetPivot().Position + Vector3.new(0, 5, 0),
		bubble = nil,
		bubbleHome = nil,
		water = nil,
		light = nil,
		lightBase = 1,
		phase = math.random() * 6,
	}
	resolve(entry)
	fountains[model] = entry
	count += 1
	if not link then
		link = RunService.RenderStepped:Connect(step)
	end
end

local function remove(model: Instance)
	if fountains[model :: Model] then
		fountains[model :: Model] = nil
		count -= 1
		if count == 0 and link then
			link:Disconnect()
			link = nil
		end
	end
end

function Fountain.start()
	CollectionService:GetInstanceAddedSignal("Fountain"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Fountain"):Connect(remove)
	for _, model in CollectionService:GetTagged("Fountain") do
		add(model)
	end
end

return Fountain
