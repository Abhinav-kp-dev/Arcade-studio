-- Icons drawn with rounded frames, so the HUD needs no uploaded images.
-- Every shape is placed on a 100 x 100 grid and scales with its holder.
local Theme = require(script.Parent.Theme)
local make = Theme.make

local Icons = {}

local function shape(parent: Instance, x: number, y: number, w: number, h: number, rotation: number?, radius: number?, color: Color3?)
	local frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x / 100, y / 100), Size = UDim2.fromScale(w / 100, h / 100),
		Rotation = rotation or 0, BackgroundColor3 = color or Theme.Cream, BorderSizePixel = 0, ZIndex = parent:IsA("GuiObject") and parent.ZIndex + 1 or 2, Parent = parent,
	})
	if radius ~= 0 then
		make("UICorner", { CornerRadius = UDim.new(radius or 0.5, 0), Parent = frame })
	end
	return frame
end

local draw = {}

function draw.sword(p)
	shape(p, 56, 42, 14, 66, 45, 0.45) -- blade
	shape(p, 33, 66, 40, 9, 45, 0.5, Theme.Gold) -- guard
	shape(p, 23, 77, 10, 22, 45, 0.3, Theme.Gold) -- grip
	shape(p, 15, 85, 14, 14, 0, 0.5, Theme.Gold)
end

function draw.dodge(p)
	for i, x in { 38, 64 } do
		local color = if i == 1 then Theme.Muted else Theme.Cream
		shape(p, x, 37, 36, 11, 42, 0.5, color)
		shape(p, x, 63, 36, 11, -42, 0.5, color)
	end
	shape(p, 16, 50, 20, 7, 0, 0.5, Theme.Muted)
end

function draw.reed(p)
	shape(p, 50, 50, 90, 8, -40, 0.5)
	shape(p, 36, 36, 56, 6, -40, 0.5, Theme.Muted)
	shape(p, 64, 66, 56, 6, -40, 0.5, Theme.Muted)
	shape(p, 80, 24, 18, 18, 45, 0.2, Theme.Gold)
end

function draw.tonic(p)
	shape(p, 50, 62, 56, 56, 0, 0.5, Color3.fromRGB(255, 120, 150))
	shape(p, 50, 30, 20, 26, 0, 0.15)
	shape(p, 50, 14, 30, 12, 0, 0.3, Theme.Gold)
	shape(p, 38, 56, 12, 12, 0, 0.5)
end

function draw.ash(p)
	shape(p, 50, 62, 52, 52, 0, 0.5, Color3.fromRGB(255, 150, 70))
	shape(p, 50, 44, 34, 34, 45, 0.18, Color3.fromRGB(255, 150, 70))
	shape(p, 66, 40, 16, 16, 45, 0.2, Color3.fromRGB(255, 150, 70))
	shape(p, 50, 69, 26, 28, 0, 0.5, Color3.fromRGB(255, 226, 140))
end

-- A little flame-wisp, which suits a fox, an owl or a hare.
function draw.spirit(p)
	local glow = Color3.fromRGB(150, 224, 255)
	shape(p, 50, 60, 56, 56, 0, 0.5, glow)
	shape(p, 50, 40, 36, 36, 45, 0.18, glow)
	shape(p, 50, 66, 28, 30, 0, 0.5)
	shape(p, 18, 30, 13, 13, 45, 0.2, Theme.Cream)
	shape(p, 82, 24, 16, 16, 45, 0.2, Theme.Cream)
	shape(p, 84, 70, 10, 10, 45, 0.2, Theme.Cream)
end

function draw.party(p)
	shape(p, 50, 30, 26, 26)
	shape(p, 50, 68, 40, 34, 0, 0.45)
	for _, x in { 18, 82 } do
		shape(p, x, 42, 19, 19, 0, 0.5, Theme.Muted)
		shape(p, x, 70, 26, 24, 0, 0.45, Theme.Muted)
	end
end

function draw.help(p)
	local label = make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Theme.Heavy, TextScaled = true, TextColor3 = Theme.Cream, Text = "?", ZIndex = 3, Parent = p })
	return label
end

function draw.gear(p)
	for _, turn in { 0, 45, 90, 135 } do
		shape(p, 50, 50, 18, 82, turn, 0.2)
	end
	shape(p, 50, 50, 58, 58, 0, 0.5)
	shape(p, 50, 50, 24, 24, 0, 0.5, Theme.Ink)
end

function draw.travel(p)
	shape(p, 50, 34, 46, 46, 45, 0.12, Theme.Gold) -- roof
	shape(p, 50, 62, 56, 44, 0, 0.12)
	shape(p, 50, 72, 16, 26, 0, 0.2, Theme.Ink)
end

function draw.sprint(p)
	for i, x in { 34, 62 } do
		local color = if i == 1 then Theme.Muted else Theme.Cream
		shape(p, x, 36, 40, 11, 45, 0.5, color)
		shape(p, x, 64, 40, 11, -45, 0.5, color)
	end
end

function draw.flag(p)
	shape(p, 30, 52, 8, 78, 0, 0.5, Theme.Gold)
	shape(p, 57, 30, 46, 30, 0, 0.12, Theme.Red)
end

function draw.map(p)
	for i, x in { 26, 50, 74 } do
		shape(p, x, if i == 2 then 54 else 46, 23, 68, 0, 0.1, if i == 2 then Theme.Muted else Theme.Cream)
	end
	shape(p, 66, 40, 18, 6, 45, 0.5, Theme.Red)
	shape(p, 66, 40, 18, 6, -45, 0.5, Theme.Red)
end

function draw.coin(p)
	shape(p, 50, 50, 90, 90, 0, 0.5, Theme.Gold)
	shape(p, 50, 50, 64, 64, 0, 0.5, Theme.GoldDeep)
	shape(p, 50, 50, 22, 22, 45, 0.1, Theme.Gold)
end

function Icons.draw(name: string, parent: GuiObject, size: UDim2, position: UDim2): Frame
	local holder = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = size, BackgroundTransparency = 1, ZIndex = parent.ZIndex + 1, Parent = parent }, {
		make("UIAspectRatioConstraint", {}),
	})
	if draw[name] then
		draw[name](holder)
	end
	return holder
end

return Icons
