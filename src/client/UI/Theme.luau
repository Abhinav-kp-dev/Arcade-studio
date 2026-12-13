-- One place for HUD colours, fonts and the small building blocks every screen uses.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Theme = {}

local C = Color3.fromRGB
Theme.Ink = C(16, 15, 26)
Theme.Panel = C(29, 27, 44)
Theme.PanelTop = C(44, 40, 64)
Theme.Raised = C(58, 52, 86)
Theme.Gold = C(245, 200, 108)
Theme.GoldDeep = C(176, 126, 54)
Theme.Cream = C(247, 240, 224)
Theme.Muted = C(170, 164, 190)
Theme.Red = C(232, 82, 84)
Theme.Green = C(100, 204, 126)
Theme.Blue = C(108, 176, 255)

Theme.Title = Enum.Font.Antique
Theme.Heavy = Enum.Font.GothamBlack
Theme.Bold = Enum.Font.GothamBold
Theme.Body = Enum.Font.GothamMedium

function Theme.make(class: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	inst.Parent = props.Parent
	return inst
end

local make = Theme.make

function Theme.corner(radius: number?)
	return make("UICorner", { CornerRadius = if radius then UDim.new(0, radius) else UDim.new(1, 0) })
end

function Theme.stroke(color: Color3, thickness: number?, transparency: number?)
	return make("UIStroke", { Color = color, Thickness = thickness or 1.5, Transparency = transparency or 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function Theme.gradient(top: Color3, bottom: Color3, rotation: number?)
	return make("UIGradient", { Color = ColorSequence.new(top, bottom), Rotation = rotation or 90 })
end

function Theme.padding(px: number)
	local d = UDim.new(0, px)
	return make("UIPadding", { PaddingTop = d, PaddingBottom = d, PaddingLeft = d, PaddingRight = d })
end

-- A rounded card with a soft vertical gradient and a thin gold edge.
function Theme.panel(props: { [string]: any }): Frame
	local radius = props.Radius
	props.Radius = nil
	props.BackgroundColor3 = Color3.new(1, 1, 1)
	props.BackgroundTransparency = props.BackgroundTransparency or 0.08
	props.BorderSizePixel = 0
	return make("Frame", props, {
		Theme.corner(radius or 12),
		Theme.gradient(Theme.PanelTop, Theme.Ink),
		Theme.stroke(Theme.Gold, 1.2, 0.55),
	})
end

-- A faint shadow to set words on, with no box around them: darkest at the left, or in the
-- middle when `centred`, fading to nothing.
function Theme.shade(props: { [string]: any }, centred: boolean?): Frame
	local radius = props.Radius
	props.Radius = nil
	props.BackgroundColor3 = Theme.Ink
	props.BackgroundTransparency = 0
	props.BorderSizePixel = 0
	local keys = if centred
		then { NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, 0.4), NumberSequenceKeypoint.new(0.78, 0.4), NumberSequenceKeypoint.new(1, 1) }
		else { NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.55, 0.65), NumberSequenceKeypoint.new(1, 1) }
	return make("Frame", props, {
		Theme.corner(radius or 8),
		make("UIGradient", { Transparency = NumberSequence.new(keys) }),
	})
end

-- The dark see-through look of the round HUD buttons.
function Theme.glass(button: GuiObject)
	button.BackgroundColor3 = Theme.Ink
	button.BackgroundTransparency = 0.45
	button.BorderSizePixel = 0
	Theme.corner().Parent = button
	Theme.stroke(Theme.Cream, 1.5, 0.55).Parent = button
end

function Theme.text(props: { [string]: any }): TextLabel
	props.BackgroundTransparency = 1
	props.Font = props.Font or Theme.Body
	props.TextColor3 = props.TextColor3 or Theme.Cream
	props.TextSize = props.TextSize or 15
	if props.TextWrapped == nil then
		props.TextWrapped = true
	end
	return make("TextLabel", props)
end

function Theme.tween(inst: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?, direction: Enum.EasingDirection?)
	local tween = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

local click: Sound? = nil
function Theme.click()
	if not click then
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxasset://sounds/clickfast.wav"
		sound.Volume = 0.35
		sound.Parent = SoundService
		click = sound
	end
	(click :: Sound):Play()
end

-- A button that grows on hover and dips on press.
function Theme.button(props: { [string]: any }, onClick: () -> ()): TextButton
	local color = props.BackgroundColor3 or Theme.Raised
	props.BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.08)
	props.BorderSizePixel = 0
	props.AutoButtonColor = false
	props.TextColor3 = props.TextColor3 or Theme.Cream
	props.Font = props.Font or Theme.Bold
	props.TextSize = props.TextSize or 15
	local scale = make("UIScale", {})
	local b: TextButton = make("TextButton", props, {
		Theme.corner(9),
		Theme.gradient(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 196)),
		Theme.stroke(color:Lerp(Color3.new(1, 1, 1), 0.45), 1, 0.45),
		scale,
	})
	b.MouseEnter:Connect(function()
		Theme.tween(scale, 0.12, { Scale = 1.05 })
	end)
	b.MouseLeave:Connect(function()
		Theme.tween(scale, 0.12, { Scale = 1 })
	end)
	b.MouseButton1Down:Connect(function()
		Theme.tween(scale, 0.07, { Scale = 0.93 })
	end)
	b.Activated:Connect(function()
		Theme.click()
		scale.Scale = 0.93
		Theme.tween(scale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		onClick()
	end)
	return b
end

return Theme
