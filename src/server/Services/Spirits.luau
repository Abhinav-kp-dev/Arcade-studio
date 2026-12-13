-- Spirit companions. Every player finds their own lost spirit and picks its species and name.
-- The server moves it and owns every command outcome; the client draws it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Layout = require(Shared.Layout)
local Species = require(Shared.Config.Spirits)
local PetModels = require(Shared.Config.PetModels)
local Remotes = require(Shared.Remotes)
local World = require(script.Parent.WorldService)
local PlayerData = require(script.Parent.PlayerData)
local Footing = require(script.Parent.Footing)

local Spirits = {}

type Flicker = { root: Part, hold: Vector3?, face: Vector3?, look: Vector3, walking: boolean, still: number }
local flickers: { [Player]: Flicker } = {}
local rescued: { [Player]: boolean } = {}
local lastCommand: { [Player]: number } = {}
local handlers: { (Player) -> boolean } = {}

-- Where each species keeps beside you, and how high its middle sits above the ground.
local FOLLOW = {
	fox = Vector3.new(3.4, 0, 2.6),
	owl = Vector3.new(3, 0, 1.5),
	hare = Vector3.new(-3.4, 0, 2.2),
	otter = Vector3.new(-3.4, 0, 2.6),
	deer = Vector3.new(3.6, 0, 2.6),
}
-- How far each walker's middle sits above its feet. The sculpted pets say for themselves; the
-- part-built ones (client/Visuals/Pets) are listed here, and of those the owl hovers.
local LIFT: { [string]: number } = { fox = 1.04, hare = 0.96, otter = 0.82, deer = 1.29 }
for species, model in PetModels do
	LIFT[species] = model.lift
end

-- A handler returns true if the command did something where the player stands.
function Spirits.addCommandHandler(handler: (Player) -> boolean)
	table.insert(handlers, handler)
end

-- Does nothing until the player has found a spirit of their own.
function Spirits.ensure(player: Player, at: Vector3?)
	local entry = PlayerData.get(player)
	local kind = entry and entry.data.spiritKind
	if flickers[player] or not kind then
		return
	end
	local root = Instance.new("Part")
	root.Name = "spirit"
	root.Size = Vector3.one
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	root.Position = at or (if hrp then (hrp :: BasePart).Position else Layout.Spawn)
	root:SetAttribute("Kind", "spirit")
	root:SetAttribute("Species", kind)
	root:SetAttribute("DisplayName", entry.data.spiritName)
	root:SetAttribute("Owner", player.UserId)
	root:SetAttribute("State", "idle")
	root.Parent = World.Actors
	flickers[player] = { root = root, hold = nil, face = nil, look = -Vector3.zAxis, walking = false, still = 0 }
end

function Spirits.despawn(player: Player)
	local flicker = flickers[player]
	if flicker then
		flickers[player] = nil
		flicker.root:Destroy()
	end
end

-- `face` is the way it looks while it waits there.
-- How much higher a resting pet sits in its nest, so the long-legged ones do not sink into it.
function Spirits.nestLift(species: string): Vector3
	return Vector3.new(0, math.max((LIFT[species] or 0) - 0.75, 0), 0)
end

function Spirits.holdAt(player: Player, position: Vector3?, face: Vector3?)
	local flicker = flickers[player]
	if flicker then
		flicker.hold, flicker.face = position, face
		flicker.root:SetAttribute("State", if position then "hold" else "idle")
	end
end

function Spirits.start()
	Remotes.get("SpiritCommand").OnServerEvent:Connect(function(player)
		local t = os.clock()
		if not flickers[player] or t - (lastCommand[player] or 0) < Balance.Spirit.Cooldown then
			return
		end
		lastCommand[player] = t
		for _, handler in handlers do
			if handler(player) then
				return
			end
		end
		Remotes.get("Fx"):FireClient(player, { kind = "toast", text = "Your spirit finds nothing to light here." })
	end)

	-- A recruit without a spirit is sent looking for it. Only they can see where it hides.
	PlayerData.onReady(function(player)
		local entry = PlayerData.get(player)
		if not entry then
			return
		end
		if entry.data.spiritKind then
			Spirits.ensure(player)
		else
			local spots = Layout.LostSpirits
			player:SetAttribute("LostSpirit", spots[player.UserId % #spots + 1])
			Remotes.get("Fx"):FireClient(player, { kind = "dialogue", lines = {
				{ "Captain Mira", "Welcome to Wickrest, recruit. The cottage with your name on it is yours." },
				{ "Captain Mira", "The night the lanterns broke, the spirits scattered. One has been calling ever since." },
				{ "Captain Mira", "I think it is calling for you. Follow it west, into Rainwood." },
			} })
		end
	end)

	Remotes.get("Spirit").OnServerEvent:Connect(function(player, action: unknown, species: unknown, nameIndex: unknown)
		local entry = PlayerData.get(player)
		local spot = player:GetAttribute("LostSpirit")
		if not entry or entry.data.spiritKind or not spot then
			return
		end
		if action == "rescue" then
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if hrp and ((hrp :: BasePart).Position - spot).Magnitude <= 16 then
				rescued[player] = true
				Remotes.get("Fx"):FireClient(player, { kind = "spiritPicker" })
			end
		elseif action == "choose" and rescued[player] and type(species) == "string" and type(nameIndex) == "number" then
			local info = table.find(Species.Order, species) and (Species :: any)[species]
			local name = info and info.Names[nameIndex]
			if not name then
				return
			end
			player:SetAttribute("LostSpirit", nil)
			PlayerData.update(player, function(data)
				data.spirit, data.spiritKind, data.spiritName = true, species, name
			end)
			Spirits.ensure(player, spot + Vector3.new(0, 1, 0))
			Remotes.get("Fx"):FireClient(player, { kind = "burst", position = spot + Vector3.new(0, 3, 0), color = info.Color })
			Remotes.get("Fx"):FireClient(player, { kind = "dialogue", lines = {
				{ name, "(Presses close, warm as a lantern.)" },
				{ "You", `{name}. Let's get you home.` },
			} })
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		rescued[player] = nil
		lastCommand[player] = nil
		Spirits.despawn(player)
	end)

	RunService.Heartbeat:Connect(function(dt)
		for player, flicker in flickers do
			local character = player.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local species = flicker.root:GetAttribute("Species")
			local position = flicker.root.Position
			local goal = flicker.hold
			local ahead: Vector3
			if goal then
				ahead = flicker.face or -Vector3.zAxis
			else
				if not hrp then
					continue
				end
				ahead = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
				ahead = if ahead.Magnitude > 0.1 then ahead.Unit else flicker.look
				local offset = FOLLOW[species] or FOLLOW.fox
				local beside = (CFrame.lookAt(hrp.Position, hrp.Position + ahead) * CFrame.new(offset)).Position
				if not LIFT[species] then
					goal = beside + Vector3.new(0, 1.2, 0)
				else
					local ground = Footing.ground(Vector3.new(beside.X, hrp.Position.Y, beside.Z), 2, 12)
					goal = Vector3.new(beside.X, (ground or hrp.Position.Y - 3) + LIFT[species], beside.Z)
				end
			end

			local delta = (goal :: Vector3) - position
			local flat = Vector3.new(delta.X, 0, delta.Z)
			-- It waits until you have moved off a little, then trots after you.
			if flat.Magnitude > 2 or (flicker.hold and flat.Magnitude > 0.2) then
				flicker.walking = true
			elseif flat.Magnitude < 0.5 then
				flicker.walking = false
			end

			local nextPos = position
			local heading: Vector3? = nil
			if delta.Magnitude > 60 then
				nextPos = goal :: Vector3
			elseif flicker.walking and flat.Magnitude > 0.05 then
				local step = math.min(math.min(36, flat.Magnitude * 3.5 + 2) * dt, flat.Magnitude)
				heading = flat.Unit
				nextPos = position + flat.Unit * step
			end
			nextPos = Vector3.new(nextPos.X, position.Y + ((goal :: Vector3).Y - position.Y) * math.min(1, dt * 8), nextPos.Z)

			flicker.still = if heading then 0 else flicker.still + dt
			local wish = heading
			if not wish then
				wish = ahead
				-- Sitting a while, it turns to look up at you.
				if not flicker.hold and hrp and flicker.still > 2.5 then
					local to = Vector3.new(hrp.Position.X - nextPos.X, 0, hrp.Position.Z - nextPos.Z)
					wish = if to.Magnitude > 0.1 then to.Unit else ahead
				end
			end
			flicker.look = Footing.turn(flicker.look, wish :: Vector3, dt * 9)
			flicker.root.CFrame = CFrame.lookAt(nextPos, nextPos + flicker.look)
		end
	end)
	print("[Spirits] started")
end

return Spirits
