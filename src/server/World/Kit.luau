-- Small helpers for building low-poly models from parts.
local Kit = {}

local function apply(part: BasePart, parent: Instance, p: { [string]: any })
	part.Name = p.name or part.ClassName
	part.Size = p.size
	part.CFrame = p.cf or CFrame.new(p.pos)
	part.Color = p.color or Color3.fromRGB(128, 128, 128)
	part.Material = p.mat or Enum.Material.SmoothPlastic
	part.Transparency = p.alpha or 0
	part.Anchored = true
	part.CanCollide = p.collide ~= false
	part.CastShadow = p.shadow ~= false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
end

-- Eases the load on phones: nothing here listens for touches (seats aside, which need them to
-- be sat on), and a shadow from something tiny is never seen.
local function lightenPart(item: Instance)
	if item:IsA("BasePart") and not item:IsA("Seat") and not item:IsA("VehicleSeat") then
		item.CanTouch = false
		local size = item.Size
		if item.CastShadow and size.X * size.Y * size.Z < 6 then
			item.CastShadow = false
		end
	end
end

function Kit.lighten(root: Instance)
	for _, item in root:GetDescendants() do
		lightenPart(item)
	end
end

-- The same for whatever is built under `root` from now on (arenas, home plots).
function Kit.keepLight(root: Instance)
	Kit.lighten(root)
	root.DescendantAdded:Connect(lightenPart)
end

function Kit.part(parent: Instance, p: { [string]: any }): Part
	local part = Instance.new("Part")
	if p.shape then
		part.Shape = p.shape
	end
	apply(part, parent, p)
	return part
end

function Kit.wedge(parent: Instance, p: { [string]: any }): WedgePart
	local part = Instance.new("WedgePart")
	apply(part, parent, p)
	return part
end

-- Upright cylinder: height along Y.
function Kit.pillar(parent: Instance, pos: Vector3, height: number, diameter: number, color: Color3, mat: Enum.Material?): Part
	return Kit.part(parent, {
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(height, diameter, diameter),
		cf = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
		color = color,
		mat = mat,
	})
end

function Kit.light(parent: Instance, color: Color3, range: number, brightness: number?): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness or 2
	light.Parent = parent
	return light
end

function Kit.sign(part: BasePart, text: string, face: Enum.NormalId)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.5
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Antique
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 230, 180)
	label.Text = text
	label.Parent = gui
	gui.Parent = part
end

function Kit.prompt(part: Instance, action: string, object: string, hold: number?): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = hold or 0.25
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	-- the pad's X is the sword and Y the reed, so interacting takes the right trigger
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonR2
	prompt.Parent = part
	return prompt
end

return Kit
