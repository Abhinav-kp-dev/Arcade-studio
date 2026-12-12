--!strict
-- Minimal server-validated combat for the prototype: cooldown, range, HP. The client only
-- requests an attack. One husk per owner. Owner: backend.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Config = require(Shared.Config.OldBridge)
local World = require(script.Parent.PrototypeWorld)

type Enemy = {
	owner: Player,
	body: Part,
	health: number,
	lastContact: number,
	onDefeated: () -> (),
}

local Combat = {}

local enemies: { [Player]: Enemy } = {}
local lastAttack: { [Player]: number } = {}

local function getRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function getHumanoid(player: Player): Humanoid?
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChildOfClass("Humanoid")
end

function Combat.spawnEnemy(owner: Player, onDefeated: () -> ())
	Combat.removeEnemy(owner)

	local body = Instance.new("Part")
	body.Name = "Husk"
	body.Size = Vector3.new(4, 5, 4)
	body.Position = World.HuskSpawn
	body.Color = Color3.fromRGB(110, 40, 50)
	body.Material = Enum.Material.Slate
	body.Anchored = true
	body:SetAttribute("Health", Config.Enemy.Health)
	body.Parent = World.Folder

	enemies[owner] = {
		owner = owner,
		body = body,
		health = Config.Enemy.Health,
		lastContact = 0,
		onDefeated = onDefeated,
	}
end

function Combat.removeEnemy(owner: Player)
	local enemy = enemies[owner]
	if enemy then
		enemies[owner] = nil
		enemy.body:Destroy()
	end
end

local function handleAttack(player: Player)
	local now = os.clock()
	if now - (lastAttack[player] or 0) < Config.Attack.Cooldown then
		return
	end
	lastAttack[player] = now

	local enemy = enemies[player]
	local root = getRoot(player)
	local humanoid = getHumanoid(player)
	if not enemy or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	if (root.Position - enemy.body.Position).Magnitude > Config.Attack.Range then
		return
	end

	enemy.health -= Config.Attack.Damage
	enemy.body:SetAttribute("Health", math.max(enemy.health, 0))

	if enemy.health <= 0 then
		local onDefeated = enemy.onDefeated
		Combat.removeEnemy(player)
		onDefeated()
	else
		local original = enemy.body.Color
		enemy.body.Color = Color3.fromRGB(255, 255, 255)
		task.delay(0.1, function()
			if enemy.body.Parent then
				enemy.body.Color = original
			end
		end)
	end
end

function Combat.start()
	Remotes.get("Attack").OnServerEvent:Connect(handleAttack)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastAttack[player] = nil
		Combat.removeEnemy(player)
	end)

	-- Husk AI: walk toward the owner, hurt on contact.
	RunService.Heartbeat:Connect(function(dt: number)
		local cfg = Config.Enemy
		for owner, enemy in enemies do
			local root = getRoot(owner)
			if not root then
				continue
			end
			local delta = root.Position - enemy.body.Position
			local flat = Vector3.new(delta.X, 0, delta.Z)
			local dist = flat.Magnitude

			if dist < cfg.AggroRange and dist > 4 then
				local move = flat.Unit * math.min(cfg.Speed * dt, dist - 4)
				local target = enemy.body.Position + move
				target = Vector3.new(math.clamp(target.X, cfg.MinX, cfg.MaxX), target.Y, target.Z)
				enemy.body.CFrame = CFrame.lookAt(target, target + flat.Unit)
			end

			local now = os.clock()
			if delta.Magnitude <= cfg.ContactRange and now - enemy.lastContact >= cfg.ContactCooldown then
				local humanoid = getHumanoid(owner)
				if humanoid and humanoid.Health > 0 then
					enemy.lastContact = now
					humanoid:TakeDamage(cfg.ContactDamage)
				end
			end
		end
	end)

	print("[Combat] started")
end

return Combat
