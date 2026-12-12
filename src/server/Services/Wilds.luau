-- Life out in the valley: roaming enemies, things to gather, and Lantern Night, when the
-- whole server holds one of the roads together. Anyone may help, and everyone who helps is
-- paid. Nothing ever comes into the village itself.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)
local World = require(script.Parent.WorldService)
local PlayerData = require(script.Parent.PlayerData)
local Actors = require(script.Parent.Actors)
local Kit = require(script.Parent.Parent.World.Kit)

local Wilds = {}

local at = Layout.at
local BOUNTY = { husk = 3, blot = 4 }
local CAMP_WAKE, CAMP_SLEEP, CAMP_RESPAWN = 170, 270, 45
local GATHER_RESPAWN = 90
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
local function gatherable(parent: Instance, spot)
	local kind = spot[4]
	local position = at(spot[1], spot[3], spot[2])
	local model = Instance.new("Model")
	model.Name = if kind == "herb" then "Moonleaf" else "LostLetter"
	local main: BasePart
	if kind == "herb" then
		main = Kit.part(model, { shape = Enum.PartType.Ball, size = Vector3.one * 1.1, pos = position + Vector3.new(0, 1.7, 0), color = Color3.fromRGB(170, 236, 255), mat = Enum.Material.Neon, collide = false })
		Kit.light(main, Color3.fromRGB(150, 220, 255), 10, 1)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			Kit.part(model, {
				size = Vector3.new(0.5, 1.8, 0.14),
				cf = CFrame.new(position + Vector3.new(math.cos(a) * 0.5, 0.8, math.sin(a) * 0.5)) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -0.45),
				color = Color3.fromRGB(86, 150, 110), mat = Enum.Material.Grass, collide = false,
			})
		end
	else
		Kit.part(model, { size = Vector3.new(1.4, 1.2, 1.4), pos = position + Vector3.new(0, 0.6, 0), color = Color3.fromRGB(120, 118, 130), mat = Enum.Material.Slate })
		main = Kit.part(model, { size = Vector3.new(1.3, 0.12, 0.9), cf = CFrame.new(position + Vector3.new(0, 1.3, 0)) * CFrame.Angles(0, 0.5, 0), color = Color3.fromRGB(240, 226, 188), collide = false })
		Kit.part(model, { shape = Enum.PartType.Ball, size = Vector3.one * 0.3, pos = position + Vector3.new(0, 1.4, 0), color = Color3.fromRGB(190, 60, 60), mat = Enum.Material.Neon, collide = false })
	end
	local prompt = Kit.prompt(main, if kind == "herb" then "Pick" else "Read", if kind == "herb" then "Moonleaf" else "Lost letter")
	model.Parent = parent

	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			parts[d] = d.Transparency
		end
	end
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
		show(false)
		pay(player, if kind == "herb" then 4 else 7, 0, main.Position)
		if kind == "letter" then
			Remotes.get("Fx"):FireClient(player, { kind = "dialogue", lines = { { "A lost letter", LETTERS[math.random(#LETTERS)] } } })
		end
		task.delay(GATHER_RESPAWN, show, true)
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
	task.spawn(runCamps)
	task.spawn(runNights)
	print("[Wilds] started")
end

return Wilds
