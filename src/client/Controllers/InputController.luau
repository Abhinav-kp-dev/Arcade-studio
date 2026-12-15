-- Player actions: sword combo, dodge, techniques, spirit command and pings. Plays the local
-- animation at once; the server decides what actually happens.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local ShopConfig = require(Shared.Config.Shop)
local Remotes = require(Shared.Remotes)
local Swords = require(Shared.Config.Swords)
local ActorController = require(script.Parent.ActorController)
local EffectsController = require(script.Parent.EffectsController)

local InputController = {}

local player = Players.LocalPlayer
local readyAt: { [string]: number } = {}
local comboIndex, comboAt = 0, 0

local DURATION = { attack = Balance.Attack.Cooldown, dodge = Balance.Dodge.Cooldown, reed = Balance.ReedStep.Cooldown, ash = Balance.AshArc.Cooldown, spirit = Balance.Spirit.Cooldown, tonic = ShopConfig.TonicCooldown }

-- Set by the HUD so keys and gamepad buttons animate the on-screen buttons too.
InputController.onPress = function(_id: string) end

-- Fraction of the cooldown still to run and the seconds left, for the HUD.
function InputController.cooldown(name: string): (number, number)
	local left = math.max(0, (readyAt[name] or 0) - os.clock())
	return math.clamp(left / (DURATION[name] or 1), 0, 1), left
end

-- The sword now in hand; the server writes its name on your character.
local function sword()
	return Swords.get(player.Character and player.Character:GetAttribute("Sword"))
end

local function comboLasts(): number
	return Balance.Attack.ComboReset + sword().cooldown
end

-- Current step of the sword combo (0 once it has lapsed).
function InputController.combo(): number
	return if os.clock() - comboAt < comboLasts() then comboIndex else 0
end

-- A power has refreshed an ability.
function EffectsController.onReady(name: string)
	readyAt[name] = 0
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

local queued: { [string]: boolean } = {}

local function use(name: string, again: () -> ()): boolean
	local left = (readyAt[name] or 0) - os.clock()
	if not body() then
		return false
	end
	if left > 0 then
		-- A press just before the cooldown ends still counts, so combos feel responsive.
		if left < 0.2 and not queued[name] then
			queued[name] = true
			task.delay(left + 0.01, function()
				queued[name] = nil
				again()
			end)
		end
		return false
	end
	readyAt[name] = os.clock() + DURATION[name]
	InputController.onPress(name)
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

-- One dash in the air for each jump. None in the story contracts, whose broken bridges are
-- meant to be crossed the proper way.
local airDashed = false
local STORY = { rain = true, marker = true, warden = true, ford = true, grove = true, floodgates = true }

function InputController.landed()
	airDashed = false
end

local function dash(speed: number, time: number)
	local _, humanoid, root = body()
	if not humanoid or not root then
		return
	end
	local airborne = humanoid.FloorMaterial == Enum.Material.Air
	if airborne then
		if airDashed or STORY[player:GetAttribute("Area")] then
			return
		end
		airDashed = true
	else
		airDashed = false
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
	if airborne then
		-- hold your height for the length of the dash
		velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		velocity.VectorVelocity = direction * speed
	else
		velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		velocity.PrimaryTangentAxis = Vector3.xAxis
		velocity.SecondaryTangentAxis = Vector3.zAxis
		velocity.PlaneVelocity = Vector2.new(direction.X * speed, direction.Z * speed)
	end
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
	DURATION.attack = sword().cooldown
	if not use("attack", InputController.attack) then
		return
	end
	faceNearest(sword().range + 3)
	local t = os.clock()
	comboIndex = if t - comboAt > comboLasts() then 1 else comboIndex % 3 + 1
	comboAt = t
	if comboIndex == 3 then
		-- Let the finisher finish.
		DURATION.attack = Swords.timing(sword().id, 3)
		readyAt.attack = t + DURATION.attack
	end
	EffectsController.swing(player.Character, "combo" .. comboIndex)
	Remotes.get("Attack"):FireServer()
end

function InputController.dodge()
	if not use("dodge", InputController.dodge) then
		return
	end
	EffectsController.dash(player.Character, "dodge")
	dash(Balance.Dodge.Speed, Balance.Dodge.Time)
	Remotes.get("Dodge"):FireServer()
end

function InputController.reed()
	if not use("reed", InputController.reed) then
		return
	end
	faceNearest(22)
	EffectsController.swing(player.Character, "reed")
	EffectsController.dash(player.Character, "reed")
	Remotes.get("Technique"):FireServer("reed")
	dash(Balance.ReedStep.Speed, Balance.ReedStep.Time)
end

function InputController.ash()
	if not use("ash", InputController.ash) then
		return
	end
	faceNearest(14)
	EffectsController.swing(player.Character, "ash")
	Remotes.get("Technique"):FireServer("ash")
end

function InputController.spirit()
	if not use("spirit", InputController.spirit) then
		return
	end
	Remotes.get("SpiritCommand"):FireServer()
end

-- Set from your profile, so the button only cools down when there is something to drink.
InputController.tonics = 0

function InputController.tonic()
	local _, humanoid = body()
	if not humanoid then
		return
	end
	if InputController.tonics > 0 and humanoid.Health < humanoid.MaxHealth and not use("tonic", InputController.tonic) then
		return
	end
	Remotes.get("Shop"):FireServer("use")
end

local WALK, RUN = 16, 25
local running = false
local bonus = 0 -- extra speed from the outfit you wear

local function pace(humanoid: Humanoid)
	humanoid.WalkSpeed = (if running then RUN else WALK) + bonus
end

function InputController.outfitSpeed(value: number)
	if value == bonus then
		return
	end
	bonus = value
	local _, humanoid = body()
	if humanoid then
		pace(humanoid)
	end
end

-- Sprint is a toggle, so it works the same with a key, a thumb or a gamepad stick.
function InputController.sprint()
	running = not running
	InputController.onPress("sprint")
	local _, humanoid = body()
	if humanoid then
		pace(humanoid)
	end
end

function InputController.sprinting(): boolean
	return running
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
		[Enum.KeyCode.V] = InputController.sprint,
		[Enum.KeyCode.H] = InputController.tonic,
		[Enum.KeyCode.DPadUp] = InputController.tonic,
		[Enum.KeyCode.ButtonL3] = InputController.sprint,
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
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		if humanoid then
			pace(humanoid)
		end
	end)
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
