-- The combat buttons: a sword button with dodge and the skills arced around it, all dark glass
-- with a drawn icon, a sweeping cooldown with seconds left, a press pop and a ready flash.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local make = Theme.make

local AbilityBar = {}

-- No button is under 60 units, which stays a comfortable tap at the smallest phone scale.
local DEFS = {
	{ id = "attack", icon = "sword", key = "F", size = 100, x = 232, y = 206 },
	{ id = "dodge", icon = "dodge", key = "SHIFT", size = 70, x = 132, y = 220 },
	{ id = "reed", icon = "reed", key = "R", size = 64, x = 140, y = 138 },
	{ id = "ash", icon = "ash", key = "T", size = 60, x = 214, y = 90 },
	{ id = "spirit", icon = "spirit", key = "Q", size = 68, x = 52, y = 220 },
	{ id = "sprint", icon = "sprint", key = "V", size = 60, x = 58, y = 140 },
	{ id = "tonic", icon = "tonic", key = "H", size = 60, x = 96, y = 64 },
}

local buttons: { [string]: any } = {}

-- On a touch screen the cluster takes the very corner. Roblox's jump button moves into it, above
-- the sword, so the ash button steps aside.
local TOUCH_SPOTS = { ash = Vector2.new(176, 64) }
local JUMP_SPOT, JUMP_SIZE = Vector2.new(252, 90), 74

local function seatJump(slot: GuiObject)
	local gui = Players.LocalPlayer:FindFirstChild("PlayerGui")
	local touchGui = gui and gui:FindFirstChild("TouchGui") :: ScreenGui?
	local holder = touchGui and touchGui:FindFirstChild("TouchControlFrame") :: GuiObject?
	local jump = holder and holder:FindFirstChild("JumpButton") :: GuiObject?
	local scale = slot.Parent and slot.Parent:FindFirstChildOfClass("UIScale")
	if not holder or not jump or not scale then
		return
	end
	local size = math.floor(JUMP_SIZE * scale.Scale)
	local target = slot.AbsolutePosition - holder.AbsolutePosition - Vector2.new(size, size) / 2
	local now = Vector2.new(jump.Position.X.Offset, jump.Position.Y.Offset)
	if jump.Size.X.Offset ~= size or jump.Position.X.Scale ~= 0 or jump.Position.Y.Scale ~= 0 or (now - target).Magnitude > 1 then
		jump.Size = UDim2.fromOffset(size, size)
		jump.AnchorPoint = Vector2.zero
		jump.Position = UDim2.fromOffset(target.X, target.Y)
	end
end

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
		Size = UDim2.fromOffset(size, size), ZIndex = 2, Parent = parent,
	}, { scale })
	Theme.glass(b)
	-- shows only when a button is wanted: a hint, or sprint switched on
	local ring = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 8, 1, 8), ZIndex = 2, Parent = b }, { Theme.corner() })
	local ringStroke = make("UIStroke", { Color = Theme.Gold, Thickness = 2, Transparency = 1, Parent = ring })

	Icons.draw(def.icon, b, UDim2.fromScale(0.52, 0.52), UDim2.fromScale(0.5, 0.5))
	local shade = sweep(b)
	local seconds = Theme.text({ Text = "", Font = Theme.Heavy, TextSize = if size > 90 then 30 else 22, TextStrokeTransparency = 0.2, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = b })
	local flash = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = b }, { Theme.corner() })

	if not touch then
		make("TextLabel", {
			Text = def.key, Font = Theme.Bold, TextSize = 11, TextColor3 = Theme.Cream, BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.3, AnchorPoint = Vector2.new(0.5, 0.5),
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
	local frame = make("Frame", {
		Name = "Abilities", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, if touch then -4 else -18, 1, if touch then -4 else -14),
		Size = UDim2.fromOffset(296, 266), BackgroundTransparency = 1, Parent = screen,
	})
	for _, def in DEFS do
		build(def, frame, touch, actions[def.id])
		local spot = touch and TOUCH_SPOTS[def.id]
		if spot then
			buttons[def.id].button.Position = UDim2.fromOffset(spot.X, spot.Y)
		end
	end
	local slot = make("Frame", { Name = "JumpSlot", Position = UDim2.fromOffset(JUMP_SPOT.X, JUMP_SPOT.Y), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Parent = frame })

	RunService.RenderStepped:Connect(function()
		if touch then
			seatJump(slot) -- Roblox rebuilds and repositions it as it pleases, so keep it seated
		end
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
	if id == "tonic" then
		entry.button.Visible = value > 0 -- nothing to drink, nothing on screen
	end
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
			entry.ring.Transparency = 0.1
		elseif key == "sprint" and sprinting then
			entry.ring.Thickness = 3
			entry.ring.Color = Theme.Green
			entry.ring.Transparency = 0.1
		else
			entry.ring.Transparency = 1
		end
	end
end

return AbilityBar
