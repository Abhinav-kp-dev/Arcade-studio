-- Swords: taking an order to the smithy, forging, equipping, buying with Robux, and trying
-- any of them on a training ground. Every request is checked here.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)
local Swords = require(Shared.Config.Swords)
local World = require(script.Parent.WorldService)
local PlayerData = require(script.Parent.PlayerData)
local Combat = require(script.Parent.Combat)

local Forge = {}

local lastAsk: { [Player]: number } = {}
-- The pass this server has just offered each player, so a purchase we never asked for is
-- ignored.
local offered: { [Player]: { [number]: string } } = {}

local function fx(player: Player, data: any)
	Remotes.get("Fx"):FireClient(player, data)
end
local function toast(player: Player, text: string)
	fx(player, { kind = "toast", text = text })
end

local function root(player: Player): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function atSmithy(player: Player): boolean
	local part = root(player)
	return part ~= nil and (part.Position - Layout.Shops.smith.position).Magnitude < 22
end

local function hold(player: Player, id: string)
	local entry = PlayerData.get(player)
	if not entry then
		return
	end
	entry.trial = nil
	PlayerData.update(player, function(data)
		data.sword = id
	end)
	Combat.refreshSword(player)
end

local function recipe(info): string
	local parts = {}
	for _, material in Swords.MaterialOrder do
		local count = info.materials[material]
		if count then
			table.insert(parts, `{count} {Swords.Materials[material].Name}`)
		end
	end
	table.insert(parts, `{info.coin} coin`)
	return table.concat(parts, ", ")
end

-- "Brann, I want that one": he tells you what to bring and where it is found.
local function order(player: Player, id: string)
	local entry, info = PlayerData.get(player), Swords.List[id]
	if not entry or PlayerData.swords(player)[id] then
		return
	end
	PlayerData.update(player, function(data)
		data.forging = id
	end)
	local lines = { { "Brann", `{info.name}, is it? Bring me {recipe(info)}, and I will forge it.` } }
	-- Say so now if the sword is still beyond them.
	local all = setmetatable({}, { __index = function() return math.huge end }) :: any
	if Swords.missing(id, PlayerData.swords(player), math.huge, all) then
		table.insert(lines, { "Brann", `But earn a {Swords.Tiers[info.tier - 1]} blade first. I do not forge {info.name} for a hand that is not ready.` })
	end
	for _, material in Swords.MaterialOrder do
		if info.materials[material] then
			local source = Swords.Materials[material]
			table.insert(lines, { "Brann", `{source.Name}: {source.Where}.` })
		end
	end
	fx(player, { kind = "dialogue", lines = lines })
end

local function forge(player: Player, id: string)
	local entry, info = PlayerData.get(player), Swords.List[id]
	local owns = PlayerData.swords(player)
	if not entry or owns[id] then
		return
	end
	local data = entry.data
	local why = Swords.missing(id, owns, data.coin, data.materials)
	if why then
		toast(player, why)
		return
	end
	entry.trial = nil
	PlayerData.update(player, function(d)
		d.coin -= info.coin
		for material, count in info.materials do
			d.materials[material] -= count
		end
		d.swords[id] = true
		d.sword = id
		if d.forging == id then
			d.forging = ""
		end
	end)
	Combat.refreshSword(player)
	fx(player, { kind = "sound", name = "Chime" })
	fx(player, { kind = "forged", sword = id })
end

local function sellForRobux(player: Player, id: string)
	local info = Swords.List[id]
	if info.pass <= 0 or PlayerData.swords(player)[id] then
		return
	end
	offered[player] = offered[player] or {}
	offered[player][info.pass] = id
	MarketplaceService:PromptGamePassPurchase(player, info.pass)
end

local function grantPass(player: Player, id: string)
	local entry = PlayerData.get(player)
	if not entry then
		return
	end
	entry.passes[id] = true
	PlayerData.push(player)
end

-- Ask Roblox which sword passes this player already owns.
local function loadPasses(player: Player)
	for id, info in Swords.List do
		if info.pass > 0 then
			local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, info.pass)
			if not player.Parent then
				return
			end
			if ok and owned then
				grantPass(player, id)
			end
		end
	end
	Combat.refreshSword(player)
end

local function onGround(position: Vector3): boolean
	local w, d = Layout.TrainingSize.width / 2 + 3, Layout.TrainingSize.depth / 2 + 3
	for _, ground in Layout.TrainingGrounds do
		if math.abs(position.X - ground.x) < w and math.abs(position.Z - ground.z) < d then
			return true
		end
	end
	return false
end

-- A sword off a training rack. It goes back the moment you leave the ground.
local function try(player: Player, id: string)
	local entry, part = PlayerData.get(player), root(player)
	if not entry or not part or not onGround(part.Position) then
		return
	end
	entry.trial = id
	Combat.refreshSword(player)
	PlayerData.push(player)
	local info = Swords.List[id]
	toast(player, `Trying {info.name}. {info.powerText} It goes back when you leave.`)
end

local function returnTrials()
	while true do
		task.wait(0.5)
		for _, player in Players:GetPlayers() do
			local entry, part = PlayerData.get(player), root(player)
			if entry and entry.trial and part and not onGround(part.Position) then
				entry.trial = nil
				Combat.refreshSword(player)
				PlayerData.push(player)
				toast(player, "You put the practice sword back.")
			end
		end
	end
end

function Forge.start()
	Remotes.get("Forge").OnServerEvent:Connect(function(player, action: unknown, id: unknown)
		if os.clock() - (lastAsk[player] or 0) < 0.2 then
			return
		end
		lastAsk[player] = os.clock()
		if type(id) ~= "string" or not Swords.List[id] then
			return
		end
		if action == "equip" then
			if PlayerData.swords(player)[id] then
				hold(player, id)
			end
		elseif action == "robux" then
			sellForRobux(player, id)
		elseif atSmithy(player) then
			if action == "order" then
				order(player, id)
			elseif action == "forge" then
				forge(player, id)
			end
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
		local id = offered[player] and offered[player][passId]
		if not id or not bought then
			return
		end
		offered[player][passId] = nil
		grantPass(player, id)
		hold(player, id)
		fx(player, { kind = "forged", sword = id })
	end)
	for _, rack in World.SwordRacks do
		rack.prompt.Triggered:Connect(function(player)
			try(player, rack.id)
		end)
	end
	PlayerData.onReady(loadPasses)
	Players.PlayerRemoving:Connect(function(player)
		lastAsk[player], offered[player] = nil, nil
	end)
	task.spawn(returnTrials)
	print("[Forge] started")
end

return Forge
