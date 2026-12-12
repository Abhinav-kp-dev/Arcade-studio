-- Spirit companions. Every player finds their own lost spirit and picks its species and name.
-- The server moves it and owns every command outcome; the client draws it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Layout = require(Shared.Layout)
local Species = require(Shared.Config.Spirits)
local Remotes = require(Shared.Remotes)
local World = require(script.Parent.WorldService)
local PlayerData = require(script.Parent.PlayerData)

local Spirits = {}

local flickers: { [Player]: { root: Part, hold: Vector3? } } = {}
local rescued: { [Player]: boolean } = {}
local lastCommand: { [Player]: number } = {}
local handlers: { (Player) -> boolean } = {}

local FOLLOW = {
	fox = Vector3.new(3.2, -1.6, 2.5),
	owl = Vector3.new(3, 1.2, 1.5),
	hare = Vector3.new(-3.2, -2.1, 2),
}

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
	flickers[player] = { root = root, hold = nil }
end

function Spirits.despawn(player: Player)
	local flicker = flickers[player]
	if flicker then
		flickers[player] = nil
		flicker.root:Destroy()
	end
end

function Spirits.holdAt(player: Player, position: Vector3?)
	local flicker = flickers[player]
	if flicker then
		flicker.hold = position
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
			local goal = flicker.hold
			local look: Vector3
			if goal then
				look = goal + Vector3.new(0, 0, -1)
			else
				if not hrp then
					continue
				end
				goal = (hrp.CFrame * CFrame.new(FOLLOW[flicker.root:GetAttribute("Species")] or FOLLOW.fox)).Position
				look = (goal :: Vector3) + hrp.CFrame.LookVector
			end
			local pos = flicker.root.Position:Lerp(goal :: Vector3, math.min(1, dt * 5))
			if (pos - (goal :: Vector3)).Magnitude > 60 then
				pos = goal :: Vector3
			end
			local flatLook = Vector3.new(look.X, pos.Y, look.Z)
			flicker.root.CFrame = if (flatLook - pos).Magnitude > 0.1 then CFrame.lookAt(pos, flatLook) else CFrame.new(pos)
		end
	end)
	print("[Spirits] started")
end

return Spirits
