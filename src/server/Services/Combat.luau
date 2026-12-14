-- Server-validated sword combo, dodge and techniques. The client only asks; cooldowns, range,
-- arc and the character's state are checked here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Remotes = require(Shared.Remotes)
local Swords = require(Shared.Config.Swords)
local SwordModels = require(Shared.SwordModels)
local Actors = require(script.Parent.Actors)
local PlayerData = require(script.Parent.PlayerData)
local Wardrobe = require(script.Parent.Wardrobe)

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

-- The sword in your hand: one you are trying on a training ground, else the one you chose.
function Combat.swordId(player: Player): string
	local entry = PlayerData.get(player)
	if not entry then
		return "oath"
	end
	if entry.trial then
		return entry.trial
	end
	return if PlayerData.swords(player)[entry.data.sword] then entry.data.sword else "oath"
end

local function heal(player: Player, amount: number)
	local _, humanoid = body(player)
	if humanoid and humanoid.Health < humanoid.MaxHealth then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
	end
end

local function mayHit(player: Player, actor): boolean
	if actor.kind == "dummy" then
		return true
	end
	-- A sword borrowed from a training rack only ever cuts straw.
	local entry = PlayerData.get(player)
	if entry and entry.trial then
		return false
	end
	return actor.wild or canHit(player, actor)
end

local function hurt(player: Player, actor, amount: number, stagger: number): number
	local at = actor.root.Position
	local dealt = Actors.damage(actor, amount, stagger, player)
	if dealt > 0 then
		Remotes.fxNear(at, { kind = "hit", position = at + Vector3.new(0, if actor.kind == "orin" then 8 else 4, 0), amount = dealt, by = player.UserId })
	end
	return dealt
end

type Blow = {
	damage: number, stagger: number, range: number, minDot: number,
	staggeredBonus: number?, power: string?, burst: boolean?,
}

-- Land enough blows and your next third one breaks over everything around you.
local OATH_FULL, OATH_PER_HIT = 100, 7

-- One blow of a sword. `power` is set on the third blow of the combo (and on every blow for
-- the riposte), and changes who it reaches and what it leaves behind.
local function strike(player: Player, blow: Blow)
	local root = body(player)
	if not root then
		return
	end
	local sword = Swords.get(Combat.swordId(player))
	local damage = blow.damage * sword.damage * (1 + Wardrobe.stats(player).attack)
	local stagger = blow.stagger * sword.stagger
	local range, minDot, power = blow.range, blow.minDot, blow.power
	local bonus = blow.staggeredBonus
	if power == "grit" then
		stagger *= 1.5
	elseif power == "heavy" then
		stagger *= 2
	elseif power == "riposte" then
		bonus = math.max(bonus or 1, 1.5)
	elseif power == "tide" then
		range, minDot = range + 3, -0.25
	elseif power == "flare" then
		range, minDot = 13, -1
	elseif power == "shatter" then
		range, minDot = 14, -1
		damage *= 1.2
		stagger *= 2.5
	end

	local origin, look = root.Position, root.CFrame.LookVector
	if power == "drain" then
		for _, actor in Actors.inRange(origin, look, range + 5, 0.2) do
			if mayHit(player, actor) then
				local away = (actor.root.Position - origin) * Vector3.new(1, 0, 1)
				if away.Magnitude > 4 then
					Actors.push(actor, -away.Unit, math.min(6, away.Magnitude - 4))
				end
			end
		end
	end

	local struck, total, places = {}, 0, {}
	for _, actor in Actors.inRange(origin, look, range, minDot) do
		if mayHit(player, actor) then
			local amount = damage
			if bonus and actor.state == "staggered" then
				amount *= bonus
			end
			local at = actor.root.Position
			local dealt = hurt(player, actor, amount, stagger)
			if dealt > 0 then
				struck[actor] = true
				total += dealt
				table.insert(places, at)
				local away = (at - origin) * Vector3.new(1, 0, 1)
				if power == "root" then
					Actors.slow(actor, 0, 2)
					heal(player, 4)
				elseif power == "frost" then
					Actors.slow(actor, 0.5, 3)
				elseif power == "burn" then
					Actors.burn(actor, 6, 5, player)
				elseif power == "tide" and away.Magnitude > 0.5 then
					Actors.push(actor, away.Unit, 9)
				end
			end
		end
	end

	-- Leaps from foe to foe, so it needs one blow to have landed first.
	if power == "chain" and places[1] then
		local from, links = places[1], 0
		for _, actor in Actors.inRange(from, look, 16, -1) do
			if links >= 3 then
				break
			end
			if not struck[actor] and mayHit(player, actor) then
				local at = actor.root.Position
				if hurt(player, actor, damage * 0.6, stagger * 0.5) > 0 then
					struck[actor] = true
					links += 1
					table.insert(places, at)
				end
			end
		end
	end

	-- every blow that lands fills your oath
	if #places > 0 and not blow.burst then
		player:SetAttribute("Oath", math.min(OATH_FULL, (player:GetAttribute("Oath") or 0) + #places * OATH_PER_HIT))
	end

	if total > 0 then
		if power == "oathlight" then
			heal(player, 8)
		elseif power == "drain" then
			heal(player, total / 3)
		end
	end
	if power == "guide" then
		for _, other in Players:GetPlayers() do
			local theirs = body(other)
			if theirs and (theirs.Position - origin).Magnitude <= 20 then
				heal(other, 15)
			end
		end
	end
	if power and power ~= "riposte" then
		Remotes.fxNear(origin, { kind = "power", power = power, position = origin, look = look, targets = places, userId = player.UserId })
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
	local sword = Swords.get(Combat.swordId(player))
	if not body(player) or not offCooldown(player, "attack", sword.cooldown) then
		return
	end
	local c = combo[player] or { index = 0, at = 0 }
	local t = os.clock()
	c.index = if t - c.at > Balance.Attack.ComboReset + sword.cooldown then 1 else c.index % 3 + 1
	c.at = t
	combo[player] = c
	swing(player, "combo" .. c.index)
	local duration, impact = Swords.timing(sword.id, c.index)
	if c.index == 3 then
		ready[player].attack = t + duration * 0.9
	end
	local power = if c.index == 3 or sword.power == "riposte" then sword.power else nil
	local blow: Blow = {
		damage = Balance.Attack.Damage[c.index], stagger = Balance.Attack.Stagger[c.index], range = sword.range, minDot = 0.25, power = power,
	}
	if c.index == 3 and (player:GetAttribute("Oath") or 0) >= OATH_FULL then
		player:SetAttribute("Oath", 0)
		blow.burst = true
		blow.damage *= 3
		blow.stagger *= 2
		blow.range, blow.minDot = 15, -1
	end
	task.delay(impact, function()
		-- The sword may have been put away between the swing and the landing.
		if Swords.get(Combat.swordId(player)) ~= sword then
			return
		end
		if blow.burst then
			local root = body(player)
			if root then
				nearby(player, { kind = "oath", userId = player.UserId, position = root.Position })
			end
		end
		strike(player, blow)
		if power == "twin" then
			task.wait(0.16)
			strike(player, { damage = blow.damage, stagger = blow.stagger, range = blow.range, minDot = blow.minDot })
			local list = ready[player]
			if list then
				list.dodge = 0
				Remotes.get("Fx"):FireClient(player, { kind = "ready", ability = "dodge" })
			end
		end
	end)
end

local function dodge(player: Player, kind: unknown)
	if kind == "jump" then
		-- nothing to decide here: just let the others see the somersault
		if body(player) and offCooldown(player, "leap", 0.5) then
			nearby(player, { kind = "dash", userId = player.UserId, style = "jump" })
		end
		return
	end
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
		strike(player, { damage = cfg.Damage, stagger = cfg.Stagger, range = cfg.Range, minDot = 0.6 })
	elseif name == "ash" then
		local cfg = Balance.AshArc
		if not offCooldown(player, "ash", cfg.Cooldown) then
			return
		end
		swing(player, "ash")
		task.delay(0.25, strike, player, { damage = cfg.Damage, stagger = cfg.Stagger, range = cfg.Range, minDot = -0.35, staggeredBonus = cfg.StaggeredBonus })
	end
end

-- The sword is welded into the right hand, with a clear spine along the blade for the trail.
local function giveSword(player: Player, character: Model)
	local hand = character:WaitForChild("RightHand", 5) or character:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") or character:FindFirstChild("OathSword") then
		return
	end
	local info = Swords.get(Combat.swordId(player))
	local grip = hand.CFrame * CFrame.new(0, -0.15, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	local sword = SwordModels.build(info.id, grip, character)
	sword.Name = "OathSword"

	local blade = Instance.new("Part")
	blade.Name = "Blade"
	blade.Size = Vector3.new(0.05, 4, 0.05)
	blade.Transparency = 1
	blade.CanCollide = false
	blade.CanQuery = false
	blade.CanTouch = false
	blade.Massless = true
	blade.CFrame = grip * CFrame.new(0, 3, 0)
	blade.Parent = sword
	for _, part in sword:GetChildren() do
		if part:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hand
			weld.Part1 = part
			weld.Parent = part
			part.Anchored = false
		end
	end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, -1.9, 0)
	a0.Parent = blade
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, 1.9, 0)
	a1.Parent = blade
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.16
	trail.Color = ColorSequence.new(info.trail)
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.LightEmission = 0.8
	trail.Enabled = false
	trail.Parent = blade
	character:SetAttribute("Sword", info.id)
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
		player:SetAttribute("Oath", 0)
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
