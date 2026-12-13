-- Who lives where. A free cottage is claimed when a profile loads and freed when the player
-- leaves. Also handles everything you can do at a cottage, furniture, and Nera's trophy lore.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DenConfig = require(Shared.Config.Den)
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)
local World = require(script.Parent.WorldService)
local PlayerData = require(script.Parent.PlayerData)
local Spirits = require(script.Parent.Spirits)
local Plots = require(script.Parent.Parent.World.Plots)

local Homes = {}

local owners: { [number]: number } = {} -- plot index -> userId
local names: { [number]: string } = {} -- userId -> display name

local function plotIndex(userId: number): number?
	for index, owner in owners do
		if owner == userId then
			return index
		end
	end
	return nil
end

-- Keyed by userId so a full street can be tested without twelve players.
function Homes.claim(userId: number, name: string, data: any): number?
	local index = plotIndex(userId)
	if not index then
		for i = 1, #Layout.Plots do
			if not owners[i] then
				index = i
				break
			end
		end
	end
	if not index then
		return nil
	end
	owners[index] = userId
	names[userId] = name
	Plots.render(index, { userId = userId, name = name }, data)
	return index
end

function Homes.release(userId: number)
	local index = plotIndex(userId)
	names[userId] = nil
	if index then
		owners[index] = nil
		Plots.render(index, nil)
	end
end

function Homes.refresh(userId: number, data: any)
	local index = plotIndex(userId)
	if index then
		Plots.render(index, { userId = userId, name = names[userId] }, data)
	end
end

function Homes.plotOf(userId: number): any
	local index = plotIndex(userId)
	return index and Plots.get(index)
end

local function toast(player: Player, text: string)
	Remotes.get("Fx"):FireClient(player, { kind = "toast", text = text })
end

local function handle(player: Player, action: unknown, itemId: unknown, slot: unknown)
	local entry = PlayerData.get(player)
	if not entry or type(itemId) ~= "string" then
		return
	end
	if action == "buy" then
		local item = DenConfig.Items[itemId]
		if item and not entry.data.owned[itemId] and entry.data.coin >= item.Price then
			PlayerData.update(player, function(data)
				data.coin -= item.Price
				data.owned[itemId] = true
			end)
		end
	elseif action == "place" then
		if type(slot) ~= "number" or slot % 1 ~= 0 or slot < 1 or slot > DenConfig.Slots then
			return
		end
		if itemId ~= "" and not entry.data.owned[itemId] then
			return
		end
		PlayerData.update(player, function(data)
			for key, value in data.den do
				if value == itemId then
					data.den[key] = nil
				end
			end
			data.den[tostring(slot)] = if itemId == "" then nil else itemId
		end)
	end
end

---------------------------------------------------------------- things to do at home
local MAIL_EVERY = 20 * 60 * 60
local MAIL_GIFT = 15
local NOTES = {
	"Mira: \"Eat something. Heroes who skip breakfast get knocked down by husks.\"",
	"Nera: \"I traced another road on the old sheets. Come and see when you can.\"",
	"A child's drawing of your spirit, with far too many tails.",
	"Rook: \"I fought nine husks today. Just so you know.\"",
}

local resting: { [number]: boolean } = {} -- userId -> spirit is on the cushion
local thanked: { [string]: boolean } = {} -- visitor>owner, once per server
local played: { [number]: number } = {}

local actions: { [string]: (Player, any) -> () } = {
	arrange = function(player)
		Remotes.get("Fx"):FireClient(player, { kind = "den" })
	end,
	rest = function(player)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			Remotes.get("Fx"):FireClient(player, { kind = "fade" })
			humanoid.Health = humanoid.MaxHealth
			toast(player, "You rest a while. Health restored.")
		end
	end,
	fire = function(_player, plot)
		plot.fire()
	end,
	lamps = function(_player, plot)
		plot.lamps()
	end,
	cushion = function(player, plot)
		local entry = PlayerData.get(player)
		if not entry or not entry.data.spiritKind then
			toast(player, "You have not found your spirit yet.")
			return
		end
		local nowResting = not resting[player.UserId]
		resting[player.UserId] = nowResting or nil
		Spirits.holdAt(player, if nowResting then plot.cushion + Spirits.nestLift(entry.data.spiritKind) else nil, plot.cushionFace)
		plot.prompts.cushion.ActionText = if nowResting then "Call your spirit" else "Let your spirit rest"
		toast(player, `{entry.data.spiritName} {if nowResting then "curls up in the den." else "hops up and follows."}`)
	end,
	feed = function(player)
		local entry = PlayerData.get(player)
		if not entry or not entry.data.spiritKind then
			toast(player, "You have not found your spirit yet.")
			return
		end
		if (entry.data.treats or 0) < 1 then
			toast(player, "No treats left. Wickrest Goods sells them.")
			return
		end
		PlayerData.update(player, function(data)
			data.treats -= 1
			data.bond = (data.bond or 0) + 3
		end)
		Remotes.get("Fx"):FireClient(player, { kind = "sound", name = "Chime" })
		toast(player, `{entry.data.spiritName} enjoys the treat. Bond {math.floor(entry.data.bond / 10) + 1}`)
	end,
	play = function(player)
		local entry = PlayerData.get(player)
		if not entry or not entry.data.spiritKind then
			toast(player, "You have not found your spirit yet.")
			return
		end
		if os.clock() - (played[player.UserId] or -60) < 60 then
			toast(player, `{entry.data.spiritName} is catching their breath.`)
			return
		end
		played[player.UserId] = os.clock()
		PlayerData.update(player, function(data)
			data.bond = (data.bond or 0) + 1
		end)
		Remotes.get("Fx"):FireClient(player, { kind = "sound", name = "Chime" })
		toast(player, `{entry.data.spiritName} bats the ball around. Bond {math.floor(entry.data.bond / 10) + 1}`)
	end,
	mail = function(player)
		local entry = PlayerData.get(player)
		if not entry then
			return
		end
		if os.time() - (entry.data.lastMail or 0) < MAIL_EVERY then
			toast(player, "The mailbox is empty. Try again tomorrow.")
			return
		end
		PlayerData.update(player, function(data)
			data.lastMail = os.time()
			data.coin += MAIL_GIFT
		end)
		Remotes.get("Fx"):FireClient(player, { kind = "dialogue", lines = { { "Your mail", NOTES[math.random(#NOTES)] } } })
		toast(player, `A guild stipend was in the mailbox: +{MAIL_GIFT} coin`)
	end,
	lantern = function(visitor, plot)
		local ownerId = owners[plot.index]
		local owner = ownerId and Players:GetPlayerByUserId(ownerId)
		if not owner or owner == visitor then
			return
		end
		local key = `{visitor.UserId}>{ownerId}`
		if thanked[key] then
			toast(visitor, "You already left a lantern here.")
			return
		end
		thanked[key] = true
		PlayerData.update(owner, function(data)
			data.hearts = (data.hearts or 0) + 1
		end)
		toast(visitor, `You left a lantern for {owner.DisplayName}.`)
		toast(owner, `{visitor.DisplayName} left a lantern at your door.`)
	end,
}

-- A spirit on its cushion gets up as soon as its owner leaves home, however they leave.
local function wakeSpirits()
	for userId in resting do
		local player = Players:GetPlayerByUserId(userId)
		local plot = Homes.plotOf(userId)
		local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if player and plot and root and (root.Position - plot.front).Magnitude > 32 then
			resting[userId] = nil
			Spirits.holdAt(player, nil)
			plot.prompts.cushion.ActionText = "Let your spirit rest"
		end
	end
end

-- Nobody but the owner stays inside a cottage, however they got there.
local warned: { [Player]: number } = {}

local function guardDoors()
	local size = Layout.Cottage
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			continue
		end
		for index = 1, #Layout.Plots do
			if owners[index] == player.UserId then
				continue
			end
			local plot = Plots.get(index)
			local at = plot.cf:PointToObjectSpace(root.Position)
			if math.abs(at.X) < size.width / 2 and math.abs(at.Z) < size.depth / 2 and at.Y > -3 and at.Y < 16 then
				World.travel(player, plot.front, plot.door)
				if os.clock() - (warned[player] or 0) > 4 then
					warned[player] = os.clock()
					toast(player, "That is not your cottage.")
				end
			end
		end
	end
end

function Homes.start()
	Remotes.get("Den").OnServerEvent:Connect(handle)
	task.spawn(function()
		while true do
			task.wait(0.5)
			wakeSpirits()
			guardDoors()
		end
	end)

	for index = 1, #Layout.Plots do
		local plot = Plots.get(index)
		for id, prompt in plot.prompts do
			prompt.Triggered:Connect(function(player)
				local mine = owners[index] == player.UserId
				local audience = prompt:GetAttribute("Audience")
				if owners[index] == nil or (audience == "owner" and not mine) or (audience == "visitor" and mine) then
					return
				end
				actions[id](player, plot)
			end)
		end
	end

	PlayerData.onReady(function(player)
		local entry = PlayerData.get(player)
		if not entry or not player.Parent then
			return
		end
		if not Homes.claim(player.UserId, player.DisplayName, entry.data) then
			toast(player, "Every cottage is taken on this server.")
		end
	end)
	PlayerData.onChange(function(player, data)
		Homes.refresh(player.UserId, data)
	end)
	Players.PlayerRemoving:Connect(function(player)
		resting[player.UserId], played[player.UserId] = nil, nil
		local plot = Homes.plotOf(player.UserId)
		if plot then
			plot.prompts.cushion.ActionText = "Let your spirit rest"
		end
		Homes.release(player.UserId)
	end)

	World.NeraPrompt.Triggered:Connect(function(player)
		local entry = PlayerData.get(player)
		if not entry then
			return
		end
		local lines = {}
		for _, id in DenConfig.TrophyOrder do
			if entry.data.trophies[id] then
				local lore = DenConfig.Trophies[id].Lore:gsub("^Nera: ", "")
				table.insert(lines, { "Surveyor Nera", lore })
			end
		end
		if #lines == 0 then
			lines = { { "Surveyor Nera", "Bring me something from the roads and I will tell you what the maps will not." } }
		end
		Remotes.get("Fx"):FireClient(player, { kind = "dialogue", lines = lines })
	end)
	print("[Homes] started")
end

return Homes
