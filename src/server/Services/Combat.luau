-- Server-validated sword combo, dodge and techniques. The client only asks; cooldowns, range,
-- arc and the character's state are checked here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Remotes = require(Shared.Remotes)
local Actors = require(script.Parent.Actors)
local PlayerData = require(script.Parent.PlayerData)

local Combat = {}

local ready: { [Player]: { [string]: number } } = {}
local combo: { [Player]: { index: number, at: number } } = {}
local canHit: (Player, any) -> boolean = function()
	return false
end

function Combat.setTargetRule(rule: (Player, any) -> boolean)
	canHit = rule
end

local function body(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then
		return nil, nil
	end
	return root, humanoid
end

local function offCooldown(player: Player, name: string, seconds: number): boolean
	local list = ready[player] or {}
	ready[player] = list
	local t = os.clock()
	if t < (list[name] or 0) then
		return false
	end
	list[name] = t + seconds * 0.9 -- small allowance for network jitter
	return true
end

local function strike(player: Player, damage: number, stagger: number, range: number, minDot: number, staggeredBonus: number?)
	local root = body(player)
	if not root then
		return
	end
	for _, actor in Actors.inRange(root.Position, root.CFrame.LookVector, range, minDot) do
		if actor.kind == "dummy" or actor.wild or canHit(player, actor) then
			local amount = damage
			if staggeredBonus and actor.state == "staggered" then
				amount *= staggeredBonus
			end
			local at = actor.root.Position
			local dealt = Actors.damage(actor, amount, stagger, player)
			if dealt > 0 then
				Remotes.fxNear(at, { kind = "hit", position = at + Vector3.new(0, if actor.kind == "orin" then 8 else 4, 0), amount = dealt, by = player.UserId })
			end
		end
	end
end

local function nearby(player: Player, data: any)
	local root = body(player)
	if root then
		Remotes.fxNear(root.Position, data)
	end
end

local function swing(player: Player, style: string)
	nearby(player, { kind = "swing", userId = player.UserId, style = style })
end

local function attack(player: Player)
	if not body(player) or not offCooldown(player, "attack", Balance.Attack.Cooldown) then
		return
	end
	local c = combo[player] or { index = 0, at = 0 }
	local t = os.clock()
	c.index = if t - c.at > Balance.Attack.ComboReset then 1 else c.index % 3 + 1
	c.at = t
	combo[player] = c
	swing(player, "combo" .. c.index)
	task.delay(0.12, strike, player, Balance.Attack.Damage[c.index], Balance.Attack.Stagger[c.index], Balance.Attack.Range, 0.25)
end

local function dodge(player: Player)
	if not body(player) or not offCooldown(player, "dodge", Balance.Dodge.Cooldown) then
		return
	end
	Actors.setInvulnerable(player, Balance.Dodge.Invuln)
	nearby(player, { kind = "dash", userId = player.UserId, style = "dodge" })
end

local function technique(player: Player, name: unknown)
	local root = body(player)
	if not root then
		return
	end
	if name == "reed" then
		local cfg = Balance.ReedStep
		if not offCooldown(player, "reed", cfg.Cooldown) then
			return
		end
		Actors.setInvulnerable(player, cfg.Invuln)
		nearby(player, { kind = "dash", userId = player.UserId, style = "reed" })
		swing(player, "reed")
		strike(player, cfg.Damage, cfg.Stagger, cfg.Range, 0.6)
	elseif name == "ash" then
		local cfg = Balance.AshArc
		if not offCooldown(player, "ash", cfg.Cooldown) then
			return
		end
		swing(player, "ash")
		task.delay(0.25, strike, player, cfg.Damage, cfg.Stagger, cfg.Range, -0.35, cfg.StaggeredBonus)
	end
end

-- A sword welded to the right hand: blade, guard, grip and a trail used while swinging.
local function giveSword(player: Player, character: Model)
	local hand = character:WaitForChild("RightHand", 5) or character:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") or character:FindFirstChild("OathSword") then
		return
	end
	local sword = Instance.new("Model")
	sword.Name = "OathSword"
	local grip = hand.CFrame * CFrame.new(0, -0.15, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	local function piece(name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Color = color
		part.Material = material
		part.CanCollide = false
		part.CanQuery = false
		part.Massless = true
		part.CFrame = grip * CFrame.new(offset)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = part
		weld.Parent = part
		part.Parent = sword
		return part
	end
	piece("Grip", Vector3.new(0.25, 1, 0.25), Vector3.new(0, 0, 0), Color3.fromRGB(70, 44, 60), Enum.Material.Fabric)
	piece("Guard", Vector3.new(1.1, 0.2, 0.35), Vector3.new(0, 0.58, 0), Color3.fromRGB(214, 172, 90), Enum.Material.Metal)
	local blade = piece("Blade", Vector3.new(0.34, 3, 0.09), Vector3.new(0, 2.15, 0), Color3.fromRGB(214, 226, 240), Enum.Material.Metal)
	piece("Edge", Vector3.new(0.08, 3, 0.11), Vector3.new(0.14, 2.15, 0), Color3.fromRGB(150, 220, 255), Enum.Material.Neon)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, -1.4, 0)
	a0.Parent = blade
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, 1.5, 0)
	a1.Parent = blade
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.16
	trail.Color = ColorSequence.new(Color3.fromRGB(180, 230, 255))
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.LightEmission = 0.8
	trail.Enabled = false
	trail.Parent = blade
	sword.Parent = character
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character)
		giveSword(player, character)
	end)
	if player.Character then
		task.spawn(giveSword, player, player.Character)
	end
end

function Combat.start()
	Remotes.get("Attack").OnServerEvent:Connect(attack)
	Remotes.get("Dodge").OnServerEvent:Connect(dodge)
	Remotes.get("Technique").OnServerEvent:Connect(technique)
	PlayerData.onReady(watch)
	Players.PlayerRemoving:Connect(function(player)
		ready[player] = nil
		combo[player] = nil
	end)
	print("[Combat] started")
end

return Combat
