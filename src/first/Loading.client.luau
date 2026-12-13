-- The loading screen and title. It runs before anything else has arrived, so it needs nothing
-- from the rest of the game. It lifts once the valley is built, you are standing in it and your
-- save has come through, and never later than GIVE_UP seconds.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local MIN_SHOW, GIVE_UP = 2.5, 30
local C = Color3.fromRGB
local INK, GOLD, CREAM, MUTED = C(16, 15, 26), C(245, 200, 108), C(247, 240, 224), C(170, 164, 190)

local player = Players.LocalPlayer
player:SetAttribute("Loading", true)
local gui = player:WaitForChild("PlayerGui")
-- The HUD is laid out for a phone held sideways.
pcall(function()
	gui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
end)

local function make(class: string, props: { [string]: any }): any
	local inst = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	inst.Parent = props.Parent
	return inst
end

local function ease(inst: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	local t = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), goal)
	t:Play()
	return t
end

local screen = make("ScreenGui", { Name = "LanternLoading", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 100, ScreenInsets = Enum.ScreenInsets.None })
local page = make("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BorderSizePixel = 0, Parent = screen })
make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = page }) -- swallows taps
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(255, 255, 255), C(150, 130, 190)), Parent = page })

local middle = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.8, 0, 0, 230), BackgroundTransparency = 1, Parent = page })
make("UISizeConstraint", { MaxSize = Vector2.new(560, 230), Parent = middle })
local function label(text: string, y: number, height: number, color: Color3, font: Enum.Font): TextLabel
	return make("TextLabel", { Text = text, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1, TextColor3 = color, Font = font, TextScaled = true, Parent = middle })
end

-- a little lantern that breathes while you wait
local lantern = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 26), Size = UDim2.fromOffset(26, 26), Rotation = 45, BackgroundColor3 = GOLD, BorderSizePixel = 0, Parent = middle })
make("UICorner", { CornerRadius = UDim.new(0, 5), Parent = lantern })
local glow = make("UIStroke", { Color = GOLD, Thickness = 6, Transparency = 0.75, Parent = lantern })
TweenService:Create(glow, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 16, Transparency = 0.93 }):Play()

label("LANTERN OATH", 62, 58, GOLD, Enum.Font.Antique)
label("Chapter 1  •  The Scattered Lights", 122, 20, MUTED, Enum.Font.GothamMedium)
local status = label("Waking the valley", 172, 18, CREAM, Enum.Font.GothamMedium)

local track = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 200), Size = UDim2.new(0.7, 0, 0, 8), BackgroundColor3 = C(52, 48, 74), BorderSizePixel = 0, Parent = middle })
make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
local fill = make("Frame", { Size = UDim2.fromScale(0.04, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0, Parent = track })
make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fill })

screen.Parent = gui
ReplicatedFirst:RemoveDefaultLoadingScreen()

local started = os.clock()
local function progress(amount: number, text: string)
	status.Text = text
	ease(fill, 0.5, { Size = UDim2.fromScale(amount, 1) })
end

local function waitFor(test: () -> boolean)
	while not test() and os.clock() - started < GIVE_UP do
		task.wait(0.1)
	end
end

local function root(): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

progress(0.15, "Waking the valley")
waitFor(function()
	return Workspace:GetAttribute("WorldReady") == true
end)
progress(0.45, "Finding your cottage")
waitFor(function()
	return root() ~= nil
end)
progress(0.65, "Lighting the lanterns")
waitFor(function()
	local hrp = root()
	if not hrp or not game:IsLoaded() then
		return false
	end
	-- the ground under your feet has streamed in
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character :: Instance }
	params.FilterType = Enum.RaycastFilterType.Exclude
	return Workspace:Raycast(hrp.Position, Vector3.new(0, -30, 0), params) ~= nil
end)

-- Fetch the meshes and textures around you, so they do not pop in as the screen lifts.
progress(0.8, "Lighting the lanterns")
local fetched = false
task.spawn(function()
	local hrp = root()
	if hrp then
		local wanted, seen = {}, {}
		for _, part in Workspace:GetPartBoundsInRadius(hrp.Position, 120) do
			if part:IsA("MeshPart") and not seen[part.MeshId] and #wanted < 60 then
				seen[part.MeshId] = true
				table.insert(wanted, part)
			end
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, wanted)
	end
	fetched = true
end)
local patience = os.clock() + 6
waitFor(function()
	return fetched or os.clock() > patience
end)

progress(0.95, "Reading your guild record")
waitFor(function()
	return player:GetAttribute("ProfileReady") == true and os.clock() - started >= MIN_SHOW
end)
progress(1, "Welcome to Wickrest")
task.wait(0.55)

player:SetAttribute("Loading", false)
ease(page, 0.8, { GroupTransparency = 1 }).Completed:Wait()
screen:Destroy()
