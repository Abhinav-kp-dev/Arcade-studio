-- The small movements of Lantern Gardens, drawn on each player's own screen: ducks paddling,
-- koi circling under the water, and your swing swaying while you sit on it. Ducks and koi use the
-- server's clock, so all players see them in the same places. Other players' swings stay still:
-- the server holds their riders at rest, so a moving copy would leave them hanging in the air.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GardenController = {}

local swimmers: { [Model]: boolean } = {}
local swings: { [Model]: any } = {}

local function watch(tag: string, add: (Model) -> (), remove: (Model) -> ())
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(remove)
	for _, model in CollectionService:GetTagged(tag) do
		add(model :: Model)
	end
end

local function addSwimmer(model: Model)
	swimmers[model] = true
end

local function removeSwimmer(model: Model)
	swimmers[model] = nil
end

local function addSwing(model: Model)
	local pivot = model:GetAttribute("Pivot")
	local seat = model:FindFirstChildWhichIsA("Seat")
	if not pivot or not seat then
		return
	end
	local hinge = CFrame.new(pivot)
	local rest = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			rest[part] = hinge:ToObjectSpace(part.CFrame)
		end
	end
	swings[model] = { hinge = hinge, rest = rest, seat = seat, swing = 0, moved = false }
end

function GardenController.start()
	watch("GardenDuck", addSwimmer, removeSwimmer)
	watch("GardenKoi", addSwimmer, removeSwimmer)
	watch("GardenSwing", addSwing, function(model)
		swings[model] = nil
	end)

	RunService.RenderStepped:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		local now = Workspace:GetServerTimeNow()
		for model in swimmers do
			local home = model:GetAttribute("Home")
			if not home or not model.PrimaryPart or not camera or (camera.CFrame.Position - home).Magnitude > 260 then
				continue
			end
			local radius, phase = model:GetAttribute("Radius"), model:GetAttribute("Phase")
			local angle = now * model:GetAttribute("Speed") + phase
			local position = home + Vector3.new(math.cos(angle) * radius, math.sin(now * 2.2 + phase) * 0.07, math.sin(angle) * radius)
			local ahead = Vector3.new(-math.sin(angle), 0, math.cos(angle))
			model:PivotTo(CFrame.lookAt(position, position + ahead) * CFrame.Angles(0, math.sin(now * 5 + phase) * 0.08, 0))
		end
		for _, swing in swings do
			local rider = swing.seat.Occupant
			local mine = rider ~= nil and rider.Parent == Players.LocalPlayer.Character
			local goal = if mine then 0.42 else 0
			if rider and not mine then
				swing.swing = 0.003 -- settle at once under someone else
			end
			swing.swing += (goal - swing.swing) * math.min(1, dt * 0.6)
			if swing.swing < 0.004 and goal == 0 then
				if not swing.moved then
					continue
				end
				swing.swing, swing.moved = 0, false
			else
				swing.moved = true
			end
			local tilt = CFrame.Angles(math.sin(now * 2) * swing.swing, 0, 0)
			for part, offset in swing.rest do
				part.CFrame = swing.hinge * tilt * offset
			end
		end
	end)
end

return GardenController
