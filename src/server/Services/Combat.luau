-- Server-validated sword combo, dodge and techniques. The client only asks; cooldowns, range,
-- arc and the character's state are checked here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Remotes = require(Shared.Remotes)
local ShopConfig = require(Shared.Config.Shop)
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
	local entry = PlayerData.get(player)
	local sword = ShopConfig.Items[entry and entry.data.sword or "oath"] or ShopConfig.Items.oath
	damage *= sword.Damage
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

-- How each sword looks: blade length, width and colour, a glowing edge, the guard and the trail.
local LOOKS = {
	oath = { length = 3, width = 0.34, blade = Color3.fromRGB(214, 226, 240), edge = Color3.fromRGB(150, 220, 255), guard = Color3.fromRGB(214, 172, 90), trail = Color3.fromRGB(180, 230, 255) },
	iron = { length = 3.7, width = 0.5, blade = Color3.fromRGB(150, 154, 164), guard = Color3.fromRGB(96, 92, 100), trail = Color3.fromRGB(230, 232, 240) },
	moonsteel = { length = 3.9, width = 0.42, blade = Color3.fromRGB(196, 214, 255), edge = Color3.fromRGB(120, 255, 240), guard = Color3.fromRGB(150, 160, 220), trail = Color3.fromRGB(140, 250, 250), light = Color3.fromRGB(140, 220, 255) },
	lantern = { length = 4.4, width = 0.66, blade = Color3.fromRGB(255, 214, 140), edge = Color3.fromRGB(255, 150, 50), guard = Color3.fromRGB(120, 60, 40), trail = Color3.fromRGB(255, 180, 80), light = Color3.fromRGB(255, 170, 80) },
}

-- A sword welded to the right hand: blade, guard, grip and a trail used while swinging.
local function giveSword(player: Player, character: Model)
	local hand = character:WaitForChild("RightHand", 5) or character:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") or character:FindFirstChild("OathSword") then
		return
	end
	local entry = PlayerData.get(player)
	local look = LOOKS[entry and entry.data.sword or "oath"] or LOOKS.oath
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
	local middle = 0.65 + look.length / 2
	piece("Grip", Vector3.new(0.25, 1, 0.25), Vector3.new(0, 0, 0), Color3.fromRGB(70, 44, 60), Enum.Material.Fabric)
	piece("Pommel", Vector3.new(0.36, 0.3, 0.36), Vector3.new(0, -0.6, 0), look.guard, Enum.Material.Metal)
	piece("Guard", Vector3.new(look.width * 3.2, 0.2, 0.35), Vector3.new(0, 0.58, 0), look.guard, Enum.Material.Metal)
	local blade = piece("Blade", Vector3.new(look.width, look.length, 0.09), Vector3.new(0, middle, 0), look.blade, Enum.Material.Metal)
	piece("Tip", Vector3.new(look.width * 0.6, 0.45, 0.085), Vector3.new(0, middle + look.length / 2 + 0.2, 0), look.blade, Enum.Material.Metal)
	if look.edge then
		piece("Edge", Vector3.new(0.09, look.length, 0.11), Vector3.new(look.width / 2 - 0.03, middle, 0), look.edge, Enum.Material.Neon)
	end
	if look.light then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = look.light, 10, 1
		light.Parent = blade
	end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, -look.length / 2 + 0.1, 0)
	a0.Parent = blade
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, look.length / 2, 0)
	a1.Parent = blade
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.16
	trail.Color = ColorSequence.new(look.trail)
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.LightEmission = 0.8
	trail.Enabled = false
	trail.Parent = blade
	sword.Parent = character
end

-- Swaps the sword in hand for the one now equipped.
function Combat.refreshSword(player: Player)
	local character = player.Character
	if character then
		local old = character:FindFirstChild("OathSword")
		if old then
			old:Destroy()
		end
		giveSword(player, character)
	end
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
