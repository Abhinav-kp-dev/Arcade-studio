-- Enemies, boss and NPCs. The server only moves an invisible root and publishes state as
-- attributes; each client draws the model, animation and attack telegraphs from those.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Remotes = require(Shared.Remotes)
local Wardrobe = require(script.Parent.Wardrobe)
local Bounties = require(script.Parent.Bounties)
local Layout = require(Shared.Layout)
local World = require(script.Parent.WorldService)
local Footing = require(script.Parent.Footing)

local Actors = {}

local active: { [any]: true } = {}
local areaBusy: { [string]: number } = {} -- run id -> when its current area attack is over
local invulnUntil: { [Player]: number } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Actors.setInvulnerable(player: Player, seconds: number)
	invulnUntil[player] = math.max(invulnUntil[player] or 0, os.clock() + seconds)
end

function Actors.hurt(player: Player, amount: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	if (invulnUntil[player] or 0) > os.clock() then
		Remotes.get("Fx"):FireClient(player, { kind = "dodged" })
		return
	end
	humanoid:TakeDamage(amount * (1 - Wardrobe.stats(player).defense))
	Wardrobe.struck(player)
	Remotes.get("Fx"):FireClient(player, { kind = "hurt" })
end

local function makeRoot(kind: string, position: Vector3): Part
	local root = Instance.new("Part")
	root.Name = kind
	root.Size = Vector3.one
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CFrame = CFrame.new(position)
	root:SetAttribute("Kind", kind)
	root:SetAttribute("State", "idle")
	root:SetAttribute("StateStart", now())
	root:SetAttribute("StateDur", 0)
	return root
end

local function setState(actor, state: string, duration: number?)
	actor.state = state
	actor.stateEnd = now() + (duration or 0)
	actor.root:SetAttribute("State", state)
	actor.root:SetAttribute("StateStart", now())
	actor.root:SetAttribute("StateDur", duration or 0)
end
Actors.setState = setState

function Actors.npc(name: string, position: Vector3, look: Vector3, style: string): Part
	local root = makeRoot("npc", position)
	root.CFrame = CFrame.lookAt(position, position + flat(look))
	root:SetAttribute("DisplayName", name)
	root:SetAttribute("Style", style)
	root.Parent = World.Actors
	return root
end

-- kind: a key of Balance.Enemies. `targets` returns the players this actor may fight.
function Actors.spawn(kind: string, position: Vector3, options: { [string]: any })
	local cfg = Balance.Enemies[kind]
	local health = math.floor(cfg.Health * (options.scale or 1))
	local root = makeRoot(kind, position)
	root:SetAttribute("Health", health)
	root:SetAttribute("MaxHealth", health)
	root:SetAttribute("Stagger", 0)
	root:SetAttribute("MaxStagger", cfg.StaggerMax)
	root:SetAttribute("DisplayName", cfg.Name)
	root:SetAttribute("RunId", options.runId)
	if cfg.Boss then
		root:SetAttribute("Boss", true)
	end
	root:SetAttribute("Level", cfg.Level)
	root.Parent = World.Actors

	local actor = {
		kind = kind, cfg = cfg, root = root, health = health, maxHealth = health, stagger = 0,
		alive = true, passive = false, state = "idle", stateEnd = 0, nextAttack = now() + 1.2,
		bounds = options.bounds, targets = options.targets, home = position,
		phase = 1, pattern = 0, staggerCount = 0, onDeath = options.onDeath, attack = nil,
		wild = options.wild == true, aggro = options.aggro or cfg.Aggro, hitters = {}, runId = options.runId,
	}
	active[actor] = true
	return actor
end

function Actors.remove(actor)
	if not active[actor] then
		return
	end
	active[actor] = nil
	actor.alive = false
	actor.root:Destroy()
end

local function livingTargets(actor)
	local list = {}
	for _, player in actor.targets() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		-- A leashed creature only minds those inside its own hall (with a few studs to spare),
		-- so it is never followed or struck from, or into, the next room.
		local b = actor.cfg.Leash and actor.bounds
		local within = not b
			or (hrp and hrp.Position.X > b[1] - 8 and hrp.Position.X < b[2] + 8 and hrp.Position.Z > b[3] - 8 and hrp.Position.Z < b[4] + 8)
		if humanoid and hrp and within and humanoid.Health > 0 and not Layout.inTown(hrp.Position, 2) then
			table.insert(list, { player = player, position = hrp.Position })
		end
	end
	return list
end

-- A practice target in a training ground. It never moves or attacks.
function Actors.dummy(position: Vector3, look: string, face: Vector3)
	local root = makeRoot("dummy", position)
	root:SetAttribute("DisplayName", "Training dummy")
	root:SetAttribute("Style", look)
	root.CFrame = CFrame.lookAt(position, position + face)
	root.Parent = World.Actors
	active[{ kind = "dummy", cfg = {}, root = root, alive = true, passive = true, state = "idle", stateEnd = 0 }] = true
end

-- Called by Combat after server validation.
function Actors.damage(actor, amount: number, stagger: number, by: Player?)
	if not actor.alive or (actor.passive and actor.kind ~= "dummy") then
		return 0
	end
	-- Practice dummies take hits forever.
	if actor.kind == "dummy" then
		actor.root:SetAttribute("HitAt", now())
		if by then
			Bounties.record(by, "strike", "dummy")
		end
		return math.floor(amount)
	end
	if actor.state == "staggered" then
		amount *= 1.5
	elseif actor.cfg.Boss and actor.state == "recover" then
		amount *= 1.25
		stagger *= 2 -- punish window after a committed swing
	end
	amount = math.floor(amount)
	-- The warden kneels; he does not die.
	local floor = if actor.cfg.Kneels then 1 else 0
	if by and actor.hitters then
		actor.hitters[by] = true
	end
	actor.health = math.max(floor, actor.health - amount)
	actor.root:SetAttribute("Health", actor.health)
	actor.root:SetAttribute("HitAt", now())

	-- Every dungeon boss has a last stand below a quarter of its health.
	if actor.cfg.Boss and not actor.cfg.Kneels and not actor.enraged and actor.health > 0 and actor.health < actor.maxHealth / 4 then
		actor.enraged = true
		actor.root:SetAttribute("Enraged", true)
		Remotes.fxNear(actor.root.Position, { kind = "enrage", position = actor.root.Position + Vector3.new(0, 5, 0), name = actor.cfg.Name }, 220)
	end

	if actor.health <= 0 then
		actor.alive = false
		active[actor] = nil
		setState(actor, "dead", 0.6)
		local root = actor.root
		task.delay(0.7, function()
			root:Destroy()
		end)
		if actor.onDeath then
			task.spawn(actor.onDeath, actor)
		end
		for player in actor.hitters or {} do
			task.spawn(Bounties.record, player, "kill", actor.kind)
		end
		return amount
	end

	if actor.state ~= "staggered" then
		actor.stagger += stagger
		if actor.stagger >= actor.cfg.StaggerMax then
			actor.stagger = 0
			actor.staggerCount += 1
			actor.attack = nil
			actor.root:SetAttribute("Shape", nil)
			setState(actor, "staggered", actor.cfg.StaggerTime)
		end
		actor.root:SetAttribute("Stagger", actor.stagger)
	end
	return amount
end

-- What sword powers leave behind. The warden is too great to be held or thrown.
function Actors.slow(actor, factor: number, seconds: number)
	if not actor.alive or actor.passive then
		return
	end
	if actor.cfg.Boss then
		factor = math.max(factor, 0.7)
	end
	actor.slowFactor, actor.slowUntil = factor, now() + seconds
	if actor.nextAttack then
		actor.nextAttack = math.max(actor.nextAttack, now() + seconds * 0.4)
	end
end

function Actors.burn(actor, damage: number, ticks: number, by: Player)
	if actor.alive then
		actor.burn = { damage = damage, ticks = ticks, next = now() + 0.8, by = by }
	end
end

function Actors.push(actor, direction: Vector3, distance: number)
	if not actor.alive or actor.passive or actor.kind == "dummy" or actor.cfg.Boss then
		return
	end
	local pos = actor.root.Position
	local travelled = 0
	while travelled < distance do
		local step = math.min(1.5, distance - travelled)
		local heading = Footing.steer(pos, direction, step + 1.6)
		-- Stop at a wall rather than sliding round it.
		if not heading or heading:Dot(direction) < 0.95 then
			break
		end
		local nextPos = pos + direction * step
		local b = actor.bounds
		if b and (nextPos.X < b[1] or nextPos.X > b[2] or nextPos.Z < b[3] or nextPos.Z > b[4]) then
			break
		end
		if actor.wild and Layout.inTown(nextPos, 8) then
			break
		end
		pos = nextPos
		travelled += step
	end
	local ground = Footing.ground(pos, 3, 4)
	if ground then
		pos = Vector3.new(pos.X, ground, pos.Z)
	end
	actor.root.CFrame = CFrame.new(pos) * actor.root.CFrame.Rotation
end

function Actors.inRange(origin: Vector3, look: Vector3, range: number, minDot: number)
	local found = {}
	for actor in active do
		local delta = flat(actor.root.Position - origin)
		local reach = range + (if actor.cfg and actor.cfg.Boss then actor.cfg.Size - 0.5 else 0)
		if delta.Magnitude <= reach and math.abs(actor.root.Position.Y + 3 - origin.Y) < 10 then
			if delta.Magnitude < 4 or delta.Unit:Dot(flat(look).Unit) >= minDot then
				table.insert(found, actor)
			end
		end
	end
	return found
end

local function telegraph(actor, shape: string, origin: Vector3, direction: Vector3, a: number, b: number)
	local root = actor.root
	root:SetAttribute("Origin", origin)
	root:SetAttribute("Dir", direction)
	root:SetAttribute("ShapeA", a)
	root:SetAttribute("ShapeB", b)
	root:SetAttribute("Shape", shape)
end

local function shapeHits(attack, position: Vector3): boolean
	local delta = flat(position - attack.origin)
	if attack.shape == "spots" then
		for _, spot in attack.spots do
			if flat(position - spot).Magnitude <= attack.a + 1 then
				return true
			end
		end
		return false
	elseif attack.shape == "circle" then
		return delta.Magnitude <= attack.a + 1
	elseif attack.shape == "arc" then
		return delta.Magnitude <= attack.a + 1 and (delta.Magnitude < 2 or delta.Unit:Dot(attack.dir) >= math.cos(math.rad(attack.b / 2)))
	end
	-- rect: a = width, b = length, starting at origin along dir
	local along = delta:Dot(attack.dir)
	local side = (delta - attack.dir * along).Magnitude
	return along >= -1 and along <= attack.b + 1 and side <= attack.a / 2 + 1
end

-- Whether nothing solid stands between a creature and a point. Creatures and players do not count.
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
sight.RespectCanCollide = true
local function blocked(from: Vector3, to: Vector3): RaycastResult?
	local skip: { Instance } = { World.Actors }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(skip, player.Character)
		end
	end
	sight.FilterDescendantsInstances = skip
	return Workspace:Raycast(from, to - from, sight)
end

local function canSee(actor, position: Vector3): boolean
	return not actor.cfg.Sight or blocked(actor.root.Position + Vector3.new(0, 3, 0), Vector3.new(position.X, math.max(position.Y, actor.root.Position.Y + 2), position.Z)) == nil
end

-- A ring of sound spreading over the floor. It catches each player once, as its edge reaches
-- them; a dodge at that moment, or a jump over it, lets it pass.
local function spread(actor)
	local pulse = actor.pulse
	local radius = (now() - pulse.start) * pulse.speed
	for _, t in livingTargets(actor) do
		if not pulse.passed[t.player] then
			local far = flat(t.position - pulse.origin).Magnitude
			if math.abs(far - radius) <= pulse.band / 2 + 0.5 then
				pulse.passed[t.player] = true
				local hidden = actor.cfg.Sight and blocked(pulse.origin + Vector3.new(0, 3, 0), t.position) ~= nil
				if t.position.Y - pulse.origin.Y < 5.5 and not hidden then
					Actors.hurt(t.player, pulse.damage)
				end
			end
		end
	end
	if radius >= pulse.max then
		actor.pulse = nil
		actor.root:SetAttribute("PulseAt", nil)
	end
end

local function resolve(actor, attack)
	if attack.shape == "summon" then
		if actor.summon then
			task.spawn(actor.summon, actor)
		end
		return
	elseif attack.shape == "pulse" then
		actor.pulse = { origin = attack.origin, start = now(), speed = attack.speed, max = attack.a, band = attack.b, damage = attack.damage, passed = {} }
		actor.root:SetAttribute("PulseOrigin", attack.origin)
		actor.root:SetAttribute("PulseSpeed", attack.speed)
		actor.root:SetAttribute("PulseMax", attack.a)
		actor.root:SetAttribute("PulseBand", attack.b)
		actor.root:SetAttribute("PulseAt", now())
		return
	end
	for _, t in livingTargets(actor) do
		if shapeHits(attack, t.position) and math.abs(t.position.Y - actor.root.Position.Y) < 12 and canSee(actor, t.position) then
			Actors.hurt(t.player, attack.damage)
		end
	end
end

-- Keeps enemies from standing inside one another.
local function crowding(actor, position: Vector3): Vector3
	local push = Vector3.zero
	local mine = actor.cfg.Size or 1.8
	for other in active do
		if other ~= actor and other.alive and other.kind ~= "dummy" then
			local away = flat(position - other.root.Position)
			local room = mine + (other.cfg.Size or 1.8)
			local gap = away.Magnitude
			if gap < room and gap > 0.05 then
				push += away.Unit * (room - gap)
			end
		end
	end
	return push
end

local function move(actor, goal: Vector3, speed: number, dt: number, face: Vector3)
	-- Slowed by frost, or held fast by thorns (a factor of 0).
	if actor.slowUntil and now() < actor.slowUntil then
		speed *= actor.slowFactor
	end
	local pos = actor.root.Position
	local delta = flat(goal - pos)
	local nextPos = pos
	local heading: Vector3? = nil
	if delta.Magnitude > 0.2 then
		local step = math.min(speed * dt, delta.Magnitude)
		local direction = Footing.steer(pos, delta.Unit, step + (if actor.cfg.Boss then 3 else 1.6))
		if direction then
			nextPos = pos + direction * step
			-- Going round something: look where you are going.
			if direction:Dot(delta.Unit) < 0.9 then
				heading = direction
			end
		end
	end
	nextPos += crowding(actor, nextPos) * math.min(1, dt * 4)
	local b = actor.bounds
	if b then
		nextPos = Vector3.new(math.clamp(nextPos.X, b[1], b[2]), nextPos.Y, math.clamp(nextPos.Z, b[3], b[4]))
	end
	-- Never into the village or its gardens: push back out across the nearest open edge.
	if actor.wild and Layout.inTown(nextPos, 8) then
		nextPos = Layout.keepOut(nextPos, 8)
	end
	-- Walk on the slope underfoot, without stepping up walls or off drops.
	local ground = Footing.ground(nextPos, 3, 4)
	if ground then
		nextPos = Vector3.new(nextPos.X, pos.Y + (ground - pos.Y) * math.min(1, dt * 12), nextPos.Z)
	end
	local look = heading or flat(face - nextPos)
	if look.Magnitude > 0.1 then
		local facing = Footing.turn(flat(actor.root.CFrame.LookVector), look.Unit, dt * (if actor.cfg.Boss then 5 else 10))
		actor.root.CFrame = CFrame.lookAt(nextPos, nextPos + facing)
	else
		actor.root.CFrame = CFrame.new(nextPos) * actor.root.CFrame.Rotation
	end
end

-- With nobody to chase, a camp's creatures drift about their patch.
local function wander(actor, dt: number)
	local t = now()
	if t >= (actor.wanderAt or 0) then
		actor.wanderAt = t + math.random(30, 70) / 10
		local angle = math.random() * math.pi * 2
		actor.wanderGoal = actor.home + Vector3.new(math.cos(angle), 0, math.sin(angle)) * math.random(2, 8)
	end
	local goal = actor.wanderGoal
	if goal and flat(goal - actor.root.Position).Magnitude > 1 then
		move(actor, goal, actor.cfg.Speed * 0.35, dt, goal)
		if actor.state ~= "move" then
			setState(actor, "move")
		end
	elseif actor.state ~= "idle" then
		setState(actor, "idle")
	end
end

-- Marked places for a "spots" attack: under each foe first, then scattered around them.
local function spotsFor(actor, count: number, radius: number): { Vector3 }
	local spots = {}
	local targets = livingTargets(actor)
	for _, t in targets do
		if #spots < count then
			table.insert(spots, Vector3.new(t.position.X, actor.root.Position.Y, t.position.Z))
		end
	end
	local b = actor.bounds
	local i = 0
	while #spots < count and #targets > 0 do
		i += 1
		local around = targets[(i - 1) % #targets + 1].position
		local angle, far = math.random() * math.pi * 2, radius * (1.3 + math.random() * 1.6)
		local x, z = around.X + math.cos(angle) * far, around.Z + math.sin(angle) * far
		if b then
			x, z = math.clamp(x, b[1], b[2]), math.clamp(z, b[3], b[4])
		end
		table.insert(spots, Vector3.new(x, actor.root.Position.Y, z))
	end
	return spots
end

local function startAttack(actor, target)
	local pos = actor.root.Position
	local dir = flat(target.position - pos)
	dir = if dir.Magnitude > 0.1 then dir.Unit else actor.root.CFrame.LookVector
	local cfg = actor.cfg

	local name = "hit"
	if cfg.Phases then
		actor.pattern += 1
		local cycle = cfg.Phases[math.min(actor.phase, #cfg.Phases)]
		name = cycle[(actor.pattern - 1) % #cycle + 1]
		-- nothing left to call: go on to the next move
		if cfg.Attacks[name].shape == "summon" and not (actor.canSummon and actor.canSummon()) then
			actor.pattern += 1
			name = cycle[(actor.pattern - 1) % #cycle + 1]
		end
	end
	local move = cfg.Attacks[name]
	if move.area and actor.runId then
		-- one area attack at a time, so there is always somewhere safe to stand
		if (areaBusy[actor.runId] or 0) > now() then
			if cfg.Phases then
				actor.pattern -= 1
			end
			actor.nextAttack = now() + 0.4
			return
		end
		areaBusy[actor.runId] = now() + move.windup + (if move.shape == "pulse" then move.a / move.speed else 0.35)
	end
	local attack = {
		shape = move.shape, origin = pos, dir = dir, a = move.a, b = move.b or 0, spots = {},
		windup = move.windup, recover = move.recover, damage = cfg.Damage * (move.mult or 1), pose = move.pose, dash = move.dash,
		speed = move.speed,
	}
	if move.at == "front" then
		attack.origin = pos + dir * 3.5
	elseif move.at == "target" then
		attack.origin = Vector3.new(target.position.X, pos.Y, target.position.Z)
	end
	if move.travel then
		attack.windup += (target.position - pos).Magnitude / move.travel
	end
	if move.shape == "spots" then
		-- The second half of a boss fight marks one more place.
		local count = move.count + (if cfg.Boss and actor.phase > 1 then 1 else 0)
		attack.spots = spotsFor(actor, count, move.a)
		for i, spot in attack.spots do
			actor.root:SetAttribute("Spot" .. i, spot)
		end
		attack.b = #attack.spots
	end
	if cfg.Resets and actor.phase > 1 then
		attack.windup *= 0.9
	end
	if actor.enraged then
		attack.windup *= 0.85
		attack.recover *= 0.8
	end

	actor.attack = attack
	actor.root.CFrame = CFrame.lookAt(pos, pos + dir)
	telegraph(actor, attack.shape, attack.origin, attack.dir, attack.a, attack.b)
	actor.root:SetAttribute("Pose", attack.pose)
	setState(actor, "windup", attack.windup)
end

-- A charge carries the attacker along the line it marked.
local function dash(actor, attack)
	local from = actor.root.Position
	local to = from + attack.dir * attack.dash
	if actor.cfg.Sight then
		local hit = blocked(from + Vector3.new(0, 2, 0), to + Vector3.new(0, 2, 0))
		if hit then
			to = from + attack.dir * math.max(0, flat(hit.Position - from).Magnitude - 2)
		end
	end
	local b = actor.bounds
	if b then
		to = Vector3.new(math.clamp(to.X, b[1], b[2]), to.Y, math.clamp(to.Z, b[3], b[4]))
	end
	actor.dash = { from = from, to = to, start = now(), time = 0.35 }
end

local function step(actor, dt: number)
	local t = now()
	local burn = actor.burn
	if burn and t >= burn.next then
		burn.next = t + 0.8
		burn.ticks -= 1
		if burn.ticks <= 0 then
			actor.burn = nil
		end
		local at = actor.root.Position
		local dealt = Actors.damage(actor, burn.damage, 0, burn.by)
		if dealt > 0 then
			Remotes.fxNear(at, { kind = "burn", position = at + Vector3.new(0, 4, 0), amount = dealt })
		end
		if not actor.alive then
			return
		end
	end
	if actor.kind == "dummy" then
		return
	end
	if actor.pulse then
		spread(actor)
	end
	local moving = actor.dash
	if moving then
		local k = math.clamp((t - moving.start) / moving.time, 0, 1)
		actor.root.CFrame = CFrame.new(moving.from:Lerp(moving.to, k)) * actor.root.CFrame.Rotation
		if k >= 1 then
			actor.dash = nil
		end
	end
	if actor.state == "windup" then
		if t >= actor.stateEnd then
			local attack = actor.attack
			resolve(actor, attack)
			if attack.dash then
				dash(actor, attack)
			end
			actor.root:SetAttribute("Shape", nil)
			actor.root:SetAttribute("StrikeAt", t)
			setState(actor, "recover", attack.recover)
		end
		return
	elseif actor.state == "recover" or actor.state == "staggered" then
		if t >= actor.stateEnd then
			actor.nextAttack = t + 0.4
			setState(actor, "idle")
		end
		return
	end

	if actor.passive then
		return
	end

	local best, bestDist = nil, actor.aggro
	for _, target in livingTargets(actor) do
		local dist = flat(target.position - actor.root.Position).Magnitude
		if dist < bestDist then
			best, bestDist = target, dist
		end
	end

	if not best then
		-- A dungeon boss with nobody left standing recovers, so it cannot be worn down by falling.
		if actor.cfg.Resets and (actor.health < actor.maxHealth or actor.pattern > 0) then
			actor.health, actor.stagger = actor.maxHealth, 0
			actor.enraged = nil -- the last stand is earned again
			actor.root:SetAttribute("Enraged", nil)
			actor.root:SetAttribute("Health", actor.health)
			actor.root:SetAttribute("Stagger", 0)
			actor.phase, actor.pattern, actor.pulse = 1, 0, nil
			actor.root:SetAttribute("PulseAt", nil)
			if actor.onReset then
				task.spawn(actor.onReset, actor)
			end
		end
		if actor.wild and flat(actor.home - actor.root.Position).Magnitude <= 10 then
			wander(actor, dt)
		elseif flat(actor.home - actor.root.Position).Magnitude > 1 then
			move(actor, actor.home, actor.cfg.Speed, dt, actor.home)
			if actor.state ~= "move" then
				setState(actor, "move")
			end
		elseif actor.state ~= "idle" then
			setState(actor, "idle")
		end
		return
	end

	local pos = actor.root.Position
	local attackRange, keep = actor.cfg.Range, actor.cfg.Keep
	local goal = best.position
	local seen = canSee(actor, best.position)
	if keep and bestDist < keep then
		goal = pos + flat(pos - best.position).Unit * 6
	end

	if bestDist <= attackRange and t >= actor.nextAttack and seen then
		startAttack(actor, best)
		return
	end

	local wantsMove = not seen or bestDist > attackRange - 1.5 or (keep ~= nil and bestDist < keep)
	-- Pushing at something and getting nowhere: step off to one side for a moment.
	if actor.cfg.Unstick and wantsMove then
		if t >= (actor.checkAt or 0) then
			if actor.checkPos and flat(pos - actor.checkPos).Magnitude < actor.cfg.Speed * 0.25 then
				local side = flat(best.position - pos).Unit:Cross(Vector3.yAxis) * (if math.random() < 0.5 then 1 else -1)
				actor.detour, actor.detourUntil = pos + side * 10, t + 1
			end
			actor.checkAt, actor.checkPos = t + 1.5, pos
		end
		if t < (actor.detourUntil or 0) then
			goal = actor.detour
		end
	end
	move(actor, if wantsMove then goal else pos, actor.cfg.Speed * (if actor.enraged then 1.25 else 1), dt, best.position)
	local state = if wantsMove then "move" else "idle"
	if actor.state ~= state then
		setState(actor, state)
	end
end

function Actors.start()
	RunService.Heartbeat:Connect(function(dt)
		for actor in active do
			step(actor, dt)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		invulnUntil[player] = nil
	end)
	print("[Actors] started")
end

return Actors
