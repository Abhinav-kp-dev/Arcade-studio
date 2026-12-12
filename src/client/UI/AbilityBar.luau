-- The combat buttons: a large sword button with dodge and the three skills arced around it.
-- Each has a drawn icon, a sweeping cooldown with seconds left, a press pop and a ready flash.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local make = Theme.make

local AbilityBar = {}

local DEFS = {
	{ id = "attack", label = "ATTACK", key = "F", pad = "X", size = 108, x = 236, y = 204, color = Color3.fromRGB(176, 70, 62) },
	{ id = "dodge", label = "DODGE", key = "SHIFT", pad = "B", size = 80, x = 128, y = 222, color = Color3.fromRGB(62, 102, 168) },
	{ id = "reed", label = "REED", key = "R", pad = "Y", size = 70, x = 132, y = 126, color = Color3.fromRGB(56, 130, 92) },
	{ id = "ash", label = "ASH", key = "T", pad = "RB", size = 70, x = 222, y = 92, color = Color3.fromRGB(170, 96, 40) },
	{ id = "spirit", label = "SPIRIT", key = "Q", pad = "LB", size = 74, x = 46, y = 214, color = Color3.fromRGB(150, 104, 52) },
	{ id = "sprint", label = "RUN", key = "V", pad = "L3", size = 58, x = 52, y = 118, color = Color3.fromRGB(78, 74, 128) },
	{ id = "tonic", label = "TONIC", key = "H", pad = "UP", size = 54, x = 134, y = 38, color = Color3.fromRGB(168, 60, 96) },
}

local buttons: { [string]: any } = {}

-- Radial sweep: two clipped halves, each a disc masked by a rotating gradient.
local function sweep(parent: GuiObject)
	local halves = {}
	for i = 1, 2 do
		local clip = make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(0.5, 1), Position = UDim2.fromScale(if i == 1 then 0.5 else 0, 0), ZIndex = 4, Parent = parent })
		local disc = make("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(2, 1), Position = UDim2.fromScale(if i == 1 then -1 else 0, 0), ZIndex = 4, Parent = clip }, { Theme.corner() })
		local gradient = make("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.5, 0.35),
				NumberSequenceKeypoint.new(0.501, 1), NumberSequenceKeypoint.new(1, 1),
			}),
			Parent = disc,
		})
		halves[i] = { clip = clip, gradient = gradient }
	end
	-- fraction = how much of the cooldown is still to run
	return function(fraction: number)
		local angle = math.clamp(fraction, 0, 1) * 360
		halves[1].clip.Visible = angle > 0.5
		halves[2].clip.Visible = angle > 180
		halves[1].gradient.Rotation = math.clamp(angle, 0, 180)
		halves[2].gradient.Rotation = math.clamp(angle - 180, 0, 180) - 180
	end
end

local function build(def, parent: Instance, touch: boolean, onPress: () -> ())
	local size = def.size
	local scale = make("UIScale", {})
	local b = make("TextButton", {
		Name = def.id, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(def.x, def.y),
		Size = UDim2.fromOffset(size, size), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.04, BorderSizePixel = 0, ZIndex = 2, Parent = parent,
	}, {
		Theme.corner(), Theme.gradient(def.color:Lerp(Color3.new(1, 1, 1), 0.18), def.color:Lerp(Color3.new(0, 0, 0), 0.5)),
		Theme.stroke(Theme.Ink, 3, 0.1), scale,
	})
	local ring = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 8, 1, 8), ZIndex = 2, Parent = b }, { Theme.corner() })
	local ringStroke = make("UIStroke", { Color = Theme.Gold, Thickness = 2, Transparency = 0.35, Parent = ring })

	Icons.draw(def.id == "attack" and "sword" or def.id, b, UDim2.fromScale(0.55, 0.55), UDim2.fromScale(0.5, 0.43))
	Theme.text({ Text = def.label, Font = Theme.Heavy, TextSize = if size > 90 then 14 else 10, TextStrokeTransparency = 0.4, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0.73, -2), ZIndex = 5, Parent = b })
	local shade = sweep(b)
	local seconds = Theme.text({ Text = "", Font = Theme.Heavy, TextSize = if size > 90 then 30 else 22, TextStrokeTransparency = 0.2, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = b })
	local flash = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = b }, { Theme.corner() })

	if not touch then
		make("TextLabel", {
			Text = def.key, Font = Theme.Bold, TextSize = 10, TextColor3 = Theme.Ink, BackgroundColor3 = Theme.Cream, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 1, 1), Size = UDim2.fromOffset(if #def.key > 2 then 40 else 18, 15), ZIndex = 8, Parent = b,
		}, { Theme.corner(4) })
	end

	local function pop()
		scale.Scale = 0.86
		Theme.tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			onPress()
		end
	end)

	buttons[def.id] = { button = b, shade = shade, seconds = seconds, flash = flash, ring = ringStroke, pop = pop, left = 0 }
end

-- `actions` maps id -> function. `cooldown(id)` returns (fraction left, seconds left).
function AbilityBar.create(screen: ScreenGui, actions: { [string]: () -> () }, cooldown: (string) -> (number, number)): Frame
	local touch = UserInputService.TouchEnabled
	-- On touch screens the cluster sits left of Roblox's jump button.
	local frame = make("Frame", {
		Name = "Abilities", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, if touch then -128 else -18, 1, -14),
		Size = UDim2.fromOffset(296, 266), BackgroundTransparency = 1, Parent = screen,
	})
	for _, def in DEFS do
		build(def, frame, touch, actions[def.id])
	end

	RunService.RenderStepped:Connect(function()
		for id, entry in buttons do
			local fraction, left = cooldown(id)
			entry.shade(fraction)
			entry.seconds.Text = if left > 0.95 then tostring(math.ceil(left)) else ""
			-- Flash once when a longer cooldown finishes.
			if entry.left > 0 and left <= 0 and entry.long then
				entry.flash.BackgroundTransparency = 0.35
				Theme.tween(entry.flash, 0.35, { BackgroundTransparency = 1 })
			end
			if left > 1.5 then
				entry.long = true
			elseif left <= 0 then
				entry.long = false
			end
			entry.left = left
			entry.ring.Transparency = if fraction > 0 then 0.85 else 0.3
		end
	end)
	return frame
end

-- A small number on a button, such as how many tonics you carry.
function AbilityBar.count(id: string, value: number)
	local entry = buttons[id]
	if not entry then
		return
	end
	if not entry.badge then
		entry.badge = make("TextLabel", {
			Font = Theme.Heavy, TextSize = 13, TextColor3 = Theme.Ink, BackgroundColor3 = Theme.Gold, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(20, 18), ZIndex = 9, Parent = entry.button,
		}, { Theme.corner(6) })
	end
	entry.badge.Text = tostring(value)
end

function AbilityBar.press(id: string)
	if buttons[id] then
		buttons[id].pop()
	end
end

local sprinting = false
function AbilityBar.sprinting(on: boolean)
	sprinting = on
end

-- Highlights a button the current objective wants pressed.
function AbilityBar.hint(id: string?)
	for key, entry in buttons do
		if key == id then
			entry.ring.Thickness = 3 + math.abs(math.sin(os.clock() * 4)) * 3
			entry.ring.Color = Color3.fromRGB(255, 240, 180)
		elseif key == "sprint" and sprinting then
			entry.ring.Thickness = 4
			entry.ring.Color = Theme.Green
		else
			entry.ring.Thickness = 2
			entry.ring.Color = Theme.Gold
		end
	end
end

return AbilityBar
