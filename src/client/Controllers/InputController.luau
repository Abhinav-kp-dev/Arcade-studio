-- Player actions: sword combo, dodge, techniques, spirit command and pings. Plays the local
-- animation at once; the server decides what actually happens.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Remotes = require(Shared.Remotes)
local ActorController = require(script.Parent.ActorController)
local EffectsController = require(script.Parent.EffectsController)

local InputController = {}

local player = Players.LocalPlayer
local readyAt: { [string]: number } = {}
local comboIndex, comboAt = 0, 0

local DURATION = { attack = Balance.Attack.Cooldown, dodge = Balance.Dodge.Cooldown, reed = Balance.ReedStep.Cooldown, ash = Balance.AshArc.Cooldown, spirit = Balance.Spirit.Cooldown }

-- Fraction of the cooldown still to run, for the HUD.
function InputController.cooldown(name: string): number
	local left = (readyAt[name] or 0) - os.clock()
	return math.clamp(left / (DURATION[name] or 1), 0, 1)
end

local function body(): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then
		return nil, nil, nil
	end
	return character, humanoid, root
end

local function use(name: string): boolean
	if os.clock() < (readyAt[name] or 0) or not body() then
		return false
	end
	readyAt[name] = os.clock() + DURATION[name]
	return true
end

local function faceNearest(range: number)
	local _, _, root = body()
	if not root then
		return
	end
	local target = ActorController.nearest(root.Position, range)
	if target then
		local at = Vector3.new(target.Position.X, root.Position.Y, target.Position.Z)
		if (at - root.Position).Magnitude > 0.5 then
			root.CFrame = CFrame.lookAt(root.Position, at)
		end
	end
end

-- Dashes only from the ground, so they cannot be chained across the gaps.
local function dash(speed: number, time: number)
	local _, humanoid, root = body()
	if not humanoid or not root or humanoid.FloorMaterial == Enum.Material.Air then
		return
	end
	local direction = humanoid.MoveDirection
	if direction.Magnitude < 0.1 then
		direction = root.CFrame.LookVector
	end
	direction = Vector3.new(direction.X, 0, direction.Z).Unit
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local velocity = Instance.new("LinearVelocity")
	velocity.Attachment0 = attachment
	velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	velocity.PrimaryTangentAxis = Vector3.xAxis
	velocity.SecondaryTangentAxis = Vector3.zAxis
	velocity.PlaneVelocity = Vector2.new(direction.X * speed, direction.Z * speed)
	velocity.MaxForce = 1e6
	velocity.Parent = root
	task.delay(time, function()
		velocity:Destroy()
		attachment:Destroy()
		if root.Parent then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X * 0.25, v.Y, v.Z * 0.25)
		end
	end)
end

function InputController.attack()
	if not use("attack") then
		return
	end
	faceNearest(13)
	local t = os.clock()
	comboIndex = if t - comboAt > Balance.Attack.ComboReset then 1 else comboIndex % 3 + 1
	comboAt = t
	EffectsController.swing(player.Character, "combo" .. comboIndex)
	Remotes.get("Attack"):FireServer()
end

function InputController.dodge()
	if not use("dodge") then
		return
	end
	EffectsController.dash(player.Character, "dodge")
	dash(Balance.Dodge.Speed, Balance.Dodge.Time)
	Remotes.get("Dodge"):FireServer()
end

function InputController.reed()
	if not use("reed") then
		return
	end
	faceNearest(22)
	EffectsController.swing(player.Character, "reed")
	EffectsController.dash(player.Character, "reed")
	Remotes.get("Technique"):FireServer("reed")
	dash(Balance.ReedStep.Speed, Balance.ReedStep.Time)
end

function InputController.ash()
	if not use("ash") then
		return
	end
	faceNearest(14)
	EffectsController.swing(player.Character, "ash")
	Remotes.get("Technique"):FireServer("ash")
end

function InputController.spirit()
	if not use("spirit") then
		return
	end
	Remotes.get("SpiritCommand"):FireServer()
end

function InputController.ping(kind: string)
	Remotes.get("Ping"):FireServer(kind)
end

function InputController.start()
	local keys = {
		[Enum.KeyCode.F] = InputController.attack,
		[Enum.KeyCode.LeftShift] = InputController.dodge,
		[Enum.KeyCode.LeftControl] = InputController.dodge,
		[Enum.KeyCode.R] = InputController.reed,
		[Enum.KeyCode.T] = InputController.ash,
		[Enum.KeyCode.Q] = InputController.spirit,
		[Enum.KeyCode.Z] = function()
			InputController.ping("Follow")
		end,
		[Enum.KeyCode.X] = function()
			InputController.ping("Danger")
		end,
		[Enum.KeyCode.C] = function()
			InputController.ping("Light Here")
		end,
		[Enum.KeyCode.ButtonX] = InputController.attack,
		[Enum.KeyCode.ButtonB] = InputController.dodge,
		[Enum.KeyCode.ButtonY] = InputController.reed,
		[Enum.KeyCode.ButtonR1] = InputController.ash,
		[Enum.KeyCode.ButtonL1] = InputController.spirit,
	}
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			InputController.attack()
		elseif keys[input.KeyCode] then
			keys[input.KeyCode]()
		end
	end)
end

return InputController
