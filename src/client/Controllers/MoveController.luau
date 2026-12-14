-- How you move: a second jump in mid-air with a flip, dust at your heels when you run, a wider
-- view at speed, and a shock ring when you land from a height.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Visuals = script.Parent.Parent:WaitForChild("Visuals")
local Slash = require(Visuals.Slash)
local Trails = require(script.Parent.Parent.Visuals.Trails)
local EffectsController = require(script.Parent.EffectsController)
local InputController = require(script.Parent.InputController)

local MoveController = {}

local player = Players.LocalPlayer
local SECOND_JUMP = 52 -- studs a second upward
local WIND = Color3.fromRGB(214, 236, 255)

local doubled = false
local takeoff = 0
local asked = 0
local falling = 0 -- the fastest this fall has been

local function body(): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then
		return nil, nil, nil
	end
	return character, humanoid, root
end

local function airborne(state: Enum.HumanoidStateType): boolean
	return state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping
end

local function secondJump()
	local character, humanoid, root = body()
	-- A held button asks every frame: only a fresh press counts.
	local fresh = os.clock() - asked > 0.14
	asked = os.clock()
	if not character or not humanoid or not root or not fresh or doubled then
		return
	end
	if not airborne(humanoid:GetState()) or os.clock() - takeoff < 0.12 then
		return
	end
	doubled = true
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(v.X, SECOND_JUMP, v.Z)
	falling = 0
	EffectsController.flip(character)
	EffectsController.sound("Dodge", 0.5, 1.5)
	Slash.ring(root.Position, WIND, 6, 0.3)
	Remotes.get("Dodge"):FireServer("jump")
end

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	doubled = false
	humanoid.StateChanged:Connect(function(old, state)
		if airborne(state) and not airborne(old) then
			takeoff, falling = os.clock(), 0
		elseif state == Enum.HumanoidStateType.Landed or state == Enum.HumanoidStateType.Running then
			doubled = false
			InputController.landed()
			local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and falling > 58 then
				Slash.ring(root.Position, WIND, math.min(12, falling / 8), 0.35)
				Slash.dust(root.Position - Vector3.new(0, 2.6, 0), 2.4)
				EffectsController.shake(0.25)
			end
			falling = 0
		end
	end)
end

function MoveController.start()
	UserInputService.JumpRequest:Connect(secondJump)
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end

	local camera = Workspace.CurrentCamera
	local normal = camera.FieldOfView
	local puffed = 0
	RunService.RenderStepped:Connect(function(dt)
		local _, humanoid, root = body()
		local speed = 0
		if humanoid and root then
			local v = root.AssemblyLinearVelocity
			speed = Vector3.new(v.X, 0, v.Z).Magnitude
			falling = math.max(falling, -v.Y)
			if speed > 21 and humanoid.FloorMaterial ~= Enum.Material.Air and os.clock() - puffed > 0.17 and not Trails.dusty(root.Parent :: Model) then
				puffed = os.clock()
				Slash.dust(root.Position - Vector3.new(0, 2.7, 0) - Vector3.new(v.X, 0, v.Z).Unit, 1.2)
			end
		end
		-- the view opens up as you pick up speed, unless a cinematic has the camera
		if camera.CameraType == Enum.CameraType.Custom then
			local goal = normal + math.clamp((speed - 18) / 20, 0, 1) * 12
			camera.FieldOfView += (goal - camera.FieldOfView) * math.min(1, dt * 7)
		end
	end)
end

return MoveController
