-- Moves whatever the world tagged "Afloat": floating bells and books, turning rune circles.
-- Only what is near the camera, and only on this client.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Ambient = {}

local RANGE = 220
local parts: { [BasePart]: any } = {}

local function add(part: Instance)
	if part:IsA("BasePart") then
		parts[part] = {
			home = part.CFrame,
			pivot = part:GetAttribute("Pivot") or part.Position,
			amp = part:GetAttribute("Amp") or 0.5,
			speed = part:GetAttribute("Speed") or 1,
			phase = part:GetAttribute("Phase") or 0,
			spin = part:GetAttribute("Spin") or 0,
		}
	end
end

function Ambient.start()
	CollectionService:GetInstanceAddedSignal("Afloat"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Afloat"):Connect(function(part)
		parts[part :: BasePart] = nil
	end)
	for _, part in CollectionService:GetTagged("Afloat") do
		add(part)
	end
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local eye = Workspace.CurrentCamera.CFrame.Position
		for part, info in parts do
			if (info.pivot - eye).Magnitude < RANGE then
				local turn = CFrame.new(info.pivot) * CFrame.Angles(0, now * info.spin, 0) * CFrame.new(-info.pivot)
				part.CFrame = turn * info.home + Vector3.new(0, math.sin(now * info.speed + info.phase) * info.amp, 0)
			end
		end
	end)
end

return Ambient
