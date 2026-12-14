-- Life out in the valley: roaming enemies, things to gather, and Lantern Night, when the
-- whole server holds one of the roads together. Anyone may help, and everyone who helps is
-- paid. Nothing ever comes into the village itself.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)
local Swords = require(Shared.Config.Swords)
local World = require(script.Parent.WorldService)
local PlayerData = require(script.Parent.PlayerData)
local Bounties = require(script.Parent.Bounties)
local Actors = require(script.Parent.Actors)
local Kit = require(script.Parent.Parent.World.Kit)

local Wilds = {}

local at = Layout.at
local BOUNTY = { husk = 3, blot = 4, stoneling = 5, bellbat = 4, wisp = 6, jarcrab = 8 }
-- What the newer creatures carry; husks and ink blots are listed with the materials.
local DROPS = { stoneling = "husk", bellbat = "ink", wisp = "ink", jarcrab = "shell" }
local CAMP_WAKE, CAMP_SLEEP, CAMP_RESPAWN = 170, 270, 45
local GATHER_RESPAWN = 90
local NODE_RESPAWN = 75 -- per player, so nobody can strip a spot before you get there
local NODE_YIELD = 2
local NIGHT_FIRST, NIGHT_EVERY = 240, 600

local LETTERS = {
	"\"...the eastern lantern went dark in the third week. We stayed anyway.\"",
	"\"Mira, if this reaches you: the road is still here. Only the light is gone.\"",
	"\"My daughter's fox would not leave the ravine. I think it remembers.\"",
	"\"The Council's order was to put out four lamps. We counted nine.\"",
}

local function toast(player: Player, text: string)
	Remotes.get("Fx"):FireClient(player, { kind = "toast", text = text })
end

local function everyone(data)
	Remotes.get("Fx"):FireAllClients(data)
end

-- Players out in the shared world (not inside a story set piece).
local function outside(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Area") == "town" then
			table.insert(list, player)
		end
	end
	return list
end

local function rootOf(player: Player): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function pay(player: Player, coin: number, reputation: number?, position: Vector3?)
	if not player.Parent or not PlayerData.get(player) then
		return
	end
	PlayerData.update(player, function(data)
		data.coin += coin
		data.reputation += reputation or 0
	end)
	if position then
		Remotes.get("Fx"):FireClient(player, { kind = "coin", position = position, amount = coin })
	end
end

-- Forging materials go into the player's satchel.
local function give(player: Player, material: string, count: number, position: Vector3)
	if not player.Parent or not PlayerData.get(player) then
		return
	end
	PlayerData.update(player, function(data)
		data.materials[material] = (data.materials[material] or 0) + count
	end)
	Remotes.get("Fx"):FireClient(player, { kind = "material", position = position, material = material, amount = count })
end

local function loot(dead, player: Player)
	local position = dead.root.Position + Vector3.new(0, 5.5, 0)
	for id, material in Swords.Materials do
		if material.enemy == dead.kind or DROPS[dead.kind] == id then
			give(player, id, 1, position)
		end
	end
end

---------------------------------------------------------------- camps
local function spawnCamp(camp)
	local x, z, y, kinds = camp.spot[1], camp.spot[2], camp.spot[3], camp.spot[4]
	for i, kind in kinds do
		local position = at(x + (i - 1) * 8 - (#kinds - 1) * 4, y, z)
		local actor
		actor = Actors.spawn(kind, position, {
			wild = true, targets = outside, bounds = { x - 26, x + 26, z - 26, z + 26 },
			onDeath = function(dead)
				for player in dead.hitters do
					pay(player, BOUNTY[dead.kind], 0, dead.root.Position + Vector3.new(0, 4, 0))
					loot(dead, player)
				end
			end,
		})
		table.insert(camp.actors, actor)
	end
end

local function runCamps()
	local camps = {}
	for _, spot in Layout.Camps do
		table.insert(camps, { spot = spot, actors = {}, readyAt = 0, position = at(spot[1], spot[3], spot[2]) })
	end
	while true do
		task.wait(1)
		local players = outside()
		for _, camp in camps do
			local nearest = math.huge
			for _, player in players do
				local root = rootOf(player)
				if root then
					nearest = math.min(nearest, (root.Position - camp.position).Magnitude)
				end
			end
			local alive = false
			for _, actor in camp.actors do
				alive = alive or actor.alive
			end
			if #camp.actors > 0 and not alive then
				table.clear(camp.actors)
				camp.readyAt = os.clock() + CAMP_RESPAWN
			elseif alive and nearest > CAMP_SLEEP then
				for _, actor in camp.actors do
					Actors.remove(actor)
				end
				table.clear(camp.actors)
			elseif #camp.actors == 0 and nearest < CAMP_WAKE and os.clock() >= camp.readyAt then
				spawnCamp(camp)
			end
		end
	end
end

---------------------------------------------------------------- gathering
local C = Color3.fromRGB
local taken: { [Player]: { [Instance]: number } } = {}

-- The height of the ground at a spot, so nodes sit on slopes and banks.
local function floorAt(position: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local hit = Workspace:Raycast(position + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0), params)
	return if hit then Vector3.new(position.X, hit.Position.Y, position.Z) else position
end

-- Each kind of thing: what it looks like. Returns the part that carries the prompt.
local looks: { [string]: (Model, CFrame) -> BasePart } = {}

function looks.herb(model, base)
	local position = base.Position
	local main = Kit.part(model, { shape = Enum.PartType.Ball, size = Vector3.one * 1.1, pos = position + Vector3.new(0, 1.7, 0), color = C(170, 236, 255), mat = Enum.Material.Neon, collide = false })
	Kit.light(main, C(150, 220, 255), 10, 1)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		Kit.part(model, {
			size = Vector3.new(0.5, 1.8, 0.14),
			cf = CFrame.new(position + Vector3.new(math.cos(a) * 0.5, 0.8, math.sin(a) * 0.5)) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -0.45),
			color = C(86, 150, 110), mat = Enum.Material.Grass, collide = false,
		})
	end
	return main
end

function looks.letter(model, base)
	local position = base.Position
	Kit.part(model, { size = Vector3.new(1.4, 1.2, 1.4), pos = position + Vector3.new(0, 0.6, 0), color = C(120, 118, 130), mat = Enum.Material.Slate })
	local main = Kit.part(model, { size = Vector3.new(1.3, 0.12, 0.9), cf = CFrame.new(position + Vector3.new(0, 1.3, 0)) * CFrame.Angles(0, 0.5, 0), color = C(240, 226, 188), collide = false })
	Kit.part(model, { shape = Enum.PartType.Ball, size = Vector3.one * 0.3, pos = position + Vector3.new(0, 1.4, 0), color = C(190, 60, 60), mat = Enum.Material.Neon, collide = false })
	return main
end

function looks.wood(model, base)
	local lying = base * CFrame.new(0, 0.9, 0)
	local main = Kit.part(model, { shape = Enum.PartType.Cylinder, size = Vector3.new(6, 1.8, 1.8), cf = lying, color = C(150, 126, 100), mat = Enum.Material.Wood })
	for _, s in { -1, 1 } do
		Kit.part(model, { shape = Enum.PartType.Cylinder, size = Vector3.new(0.12, 1.5, 1.5), cf = lying * CFrame.new(s * 3.02, 0, 0), color = C(226, 190, 136), mat = Enum.Material.Wood, collide = false })
	end
	Kit.part(model, { size = Vector3.new(0.5, 2.2, 0.5), cf = lying * CFrame.new(-1, 1.2, 0.2) * CFrame.Angles(0.5, 0, 0.6), color = C(132, 108, 86), mat = Enum.Material.Wood, collide = false })
	-- an axe left standing in it
	Kit.part(model, { size = Vector3.new(0.25, 2.4, 0.25), cf = lying * CFrame.new(1.4, 1.8, 0) * CFrame.Angles(0, 0, -0.35), color = C(112, 76, 50), mat = Enum.Material.Wood, collide = false })
	Kit.part(model, { size = Vector3.new(1, 0.6, 0.18), cf = lying * CFrame.new(1.2, 0.95, 0) * CFrame.Angles(0, 0, -0.35), color = C(170, 172, 180), mat = Enum.Material.Metal, collide = false })
	return main
end

local function outcrop(model: Model, base: CFrame, rock: Color3): BasePart
	local main = Kit.part(model, { size = Vector3.new(3.2, 1.8, 2.8), cf = base * CFrame.new(0, 0.7, 0) * CFrame.Angles(0.08, 0.5, -0.1), color = rock, mat = Enum.Material.Slate })
	Kit.part(model, { size = Vector3.new(2, 2.2, 1.8), cf = base * CFrame.new(-0.7, 0.9, 0.5) * CFrame.Angles(-0.15, 1.1, 0.2), color = rock:Lerp(C(0, 0, 0), 0.15), mat = Enum.Material.Slate })
	Kit.part(model, { size = Vector3.new(1.6, 1.2, 1.6), cf = base * CFrame.new(1.4, 0.5, -0.6) * CFrame.Angles(0.2, 0.3, 0.15), color = rock:Lerp(C(255, 255, 255), 0.08), mat = Enum.Material.Slate })
	return main
end

function looks.iron(model, base)
	local main = outcrop(model, base, C(104, 98, 100))
	for i, spot in { Vector3.new(0.3, 1.8, -0.9), Vector3.new(-1, 2, 0.1), Vector3.new(1.5, 1.2, -1), Vector3.new(0.8, 1.7, 0.6) } do
		Kit.part(model, { size = Vector3.one * (0.55 + i % 2 * 0.2), cf = base * CFrame.new(spot) * CFrame.Angles(0.6, i, 0.5), color = if i % 2 == 0 then C(186, 118, 82) else C(196, 198, 210), mat = Enum.Material.Metal, collide = false })
	end
	return main
end

function looks.crystal(model, base)
	local main = outcrop(model, base, C(120, 126, 146))
	for i, spot in { { 0, 2.6, 0, 0, 3 }, { -0.9, 2.1, 0.3, 0.45, 2.1 }, { 0.9, 1.9, -0.2, -0.5, 2.2 }, { 0.3, 1.7, -1, -0.15, 1.6 } } do
		local shard = Kit.part(model, { size = Vector3.new(0.55, spot[5], 0.55), cf = base * CFrame.new(spot[1], spot[2], spot[3]) * CFrame.Angles(0, i, spot[4]) * CFrame.Angles(0, math.pi / 4, 0), color = C(168, 214, 255), mat = Enum.Material.Neon, collide = false })
		shard.Transparency = 0.15
		if i == 1 then
			Kit.light(shard, C(150, 200, 255), 12, 1)
		end
	end
	return main
end

function looks.ember(model, base)
	local main = outcrop(model, base, C(62, 48, 46))
	for i, spot in { Vector3.new(0.2, 1.75, -0.9), Vector3.new(-0.9, 2, 0.3), Vector3.new(1.4, 1.2, -0.9), Vector3.new(0.6, 1.8, 0.5), Vector3.new(-0.3, 2.2, -0.2) } do
		local stone = Kit.part(model, { size = Vector3.one * (0.5 + i % 3 * 0.15), cf = base * CFrame.new(spot) * CFrame.Angles(i, 0.7, 0.4), color = C(255, 120, 40), mat = Enum.Material.Neon, collide = false })
		if i == 2 then
			Kit.light(stone, C(255, 130, 50), 12, 1)
		end
	end
	return main
end

function looks.shell(model, base)
	local main = Kit.part(model, { shape = Enum.PartType.Cylinder, size = Vector3.new(0.3, 4.2, 4.2), cf = base * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.pi / 2), color = C(206, 186, 140), mat = Enum.Material.Sand })
	for i, spot in { { 0, 0 }, { 1.2, 0.6 }, { -1.1, 0.8 }, { -0.4, -1.2 }, { 1, -0.9 } } do
		local at = base * CFrame.new(spot[1], 0.45, spot[2]) * CFrame.Angles(0, i * 1.7, 0)
		for j = -2, 2 do
			Kit.part(model, { size = Vector3.new(0.22, 0.16, 0.9), cf = at * CFrame.Angles(0, j * 0.36, 0) * CFrame.new(0, 0, -0.35), color = if j % 2 == 0 then C(236, 214, 198) else C(198, 160, 160), collide = false })
		end
		local pearl = Kit.part(model, { shape = Enum.PartType.Ball, size = Vector3.one * 0.32, cf = at * CFrame.new(0, 0.12, 0), color = C(130, 236, 214), mat = Enum.Material.Neon, collide = false })
		if i == 1 then
			Kit.light(pearl, C(120, 230, 210), 10, 1)
		end
	end
	return main
end

local function gatherable(parent: Instance, spot)
	local kind = spot[4]
	local position = floorAt(at(spot[1], spot[3], spot[2]))
	local material = Swords.Materials[if kind == "herb" then "leaf" else kind]
	local model = Instance.new("Model")
	model.Name = if kind == "herb" then "Moonleaf" elseif kind == "letter" then "LostLetter" else "Node_" .. kind
	local main = looks[kind](model, CFrame.new(position) * CFrame.Angles(0, (spot[1] * 7 + spot[2] * 3) % 628 / 100, 0))
	local action = if kind == "letter" then "Read" else material.node
	local prompt = Kit.prompt(main, action, if kind == "letter" then "Lost letter" else material.Name, if material and kind ~= "herb" then 1 else nil)
	model.Parent = parent

	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			parts[d] = d.Transparency
		end
	end
	-- Letters are one to a valley: whoever reads it takes it for a while.
	local function show(on: boolean)
		prompt.Enabled = on
		for part, alpha in parts do
			part.Transparency = if on then alpha else 1
			local light = part:FindFirstChildOfClass("PointLight")
			if light then
				light.Enabled = on
			end
		end
	end

	prompt.Triggered:Connect(function(player)
		if not prompt.Enabled then
			return
		end
		local root = rootOf(player)
		if not root or (root.Position - main.Position).Magnitude > prompt.MaxActivationDistance + 6 then
			return
		end
		if kind == "letter" then
			show(false)
			pay(player, 7, 0, main.Position)
			Remotes.get("Fx"):FireClient(player, { kind = "dialogue", lines = { { "A lost letter", LETTERS[math.random(#LETTERS)] } } })
			task.delay(GATHER_RESPAWN, show, true)
			return
		end
		-- Herbs and ores are yours alone: they empty for you and nobody else.
		local mine = taken[player] or {}
		taken[player] = mine
		if os.clock() < (mine[model] or 0) then
			toast(player, "Nothing left here for you yet.")
			return
		end
		mine[model] = os.clock() + NODE_RESPAWN
		if kind == "herb" then
			pay(player, 4, 0, main.Position)
		end
		give(player, if kind == "herb" then "leaf" else kind, NODE_YIELD, main.Position + Vector3.new(0, 2, 0))
		Bounties.record(player, "gather", if kind == "herb" then "leaf" else kind, NODE_YIELD)
		Remotes.get("Fx"):FireClient(player, { kind = "gathered", model = model, seconds = NODE_RESPAWN })
	end)
end

---------------------------------------------------------------- Lantern Night
local function setNight(text: string?)
	Workspace:SetAttribute("LanternNight", text)
end

local function lanternNight()
	local front = Layout.NightFronts[math.random(#Layout.NightFronts)]
	local centre = front.position
	setNight(`A bell is ringing. Husks are massing on the {front.name}!`)
	everyone({ kind = "toast", text = `🔔 Lantern Night begins in 20 seconds. Hold the {front.name}, outside the village!` })
	everyone({ kind = "sound", name = "Bell" })
	task.wait(20)

	local helpers: { [Player]: true } = {}
	local won = true
	for wave = 1, 3 do
		local count = math.clamp(2 + #outside(), 3, 10) + wave - 1
		local actors = {}
		for i = 1, count do
			local a = i / count * math.pi * 2 + wave
			local position = centre + Vector3.new(math.cos(a) * 22, 0, math.sin(a) * 22)
			table.insert(actors, Actors.spawn(if i % 3 == 0 then "blot" else "husk", position, {
				wild = true, targets = outside, aggro = 90, bounds = { centre.X - 34, centre.X + 34, centre.Z - 34, centre.Z + 34 },
				onDeath = function(dead)
					for player in dead.hitters do
						helpers[player] = true
						pay(player, BOUNTY[dead.kind], 0, dead.root.Position + Vector3.new(0, 4, 0))
						loot(dead, player)
					end
				end,
			}))
		end
		local deadline = os.clock() + 75
		while os.clock() < deadline do
			local left = 0
			for _, actor in actors do
				if actor.alive then
					left += 1
				end
			end
			if left == 0 then
				break
			end
			setNight(`Wave {wave} of 3 on the {front.name}. Husks left: {left}`)
			task.wait(0.5)
		end
		for _, actor in actors do
			if actor.alive then
				won = false
				Actors.remove(actor)
			end
		end
		task.wait(3)
	end

	for player in helpers do
		pay(player, if won then 25 else 10, if won then 5 else 2)
		if player.Parent then
			toast(player, if won then "The road is held! +25 coin, +5 reputation" else "The lanterns held, barely. +10 coin")
		end
	end
	everyone({ kind = "sound", name = "Chime" })
	setNight(nil)
end

local function runNights()
	local nextAt = os.clock() + NIGHT_FIRST
	while true do
		task.wait(1)
		-- Studio testers can set this attribute on the server to start a night at once.
		local forced = Workspace:GetAttribute("StartLanternNight")
		if (os.clock() >= nextAt and #outside() > 0) or forced then
			Workspace:SetAttribute("StartLanternNight", nil)
			local ok, err = pcall(lanternNight)
			if not ok then
				warn("[Wilds] Lantern Night failed:", err)
				setNight(nil)
			end
			nextAt = os.clock() + NIGHT_EVERY
		end
	end
end

function Wilds.start()
	local folder = Instance.new("Folder")
	folder.Name = "Gather"
	folder.Parent = World.Folder
	for _, spot in Layout.Gather do
		gatherable(folder, spot)
	end
	Players.PlayerRemoving:Connect(function(player)
		taken[player] = nil
	end)
	task.spawn(runCamps)
	task.spawn(runNights)
	print("[Wilds] started")
end

return Wilds
