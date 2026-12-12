-- The village shops: buying, changing swords and drinking tonics. Every request is checked
-- here: the price, what you already own, and that you are standing at the right counter.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)
local ShopConfig = require(Shared.Config.Shop)
local DenConfig = require(Shared.Config.Den)
local World = require(script.Parent.WorldService)
local PlayerData = require(script.Parent.PlayerData)
local Combat = require(script.Parent.Combat)

local Shops = {}

local lastAsk: { [Player]: number } = {}
local lastDrink: { [Player]: number } = {}
local BASE_HEALTH = 100

local function toast(player: Player, text: string)
	Remotes.get("Fx"):FireClient(player, { kind = "toast", text = text })
end

local function humanoidOf(player: Player): Humanoid?
	return player.Character and player.Character:FindFirstChildOfClass("Humanoid")
end

-- Armour is worn as extra maximum health.
local function wear(player: Player)
	local entry, humanoid = PlayerData.get(player), humanoidOf(player)
	if not entry or not humanoid then
		return
	end
	local goal = BASE_HEALTH + (if entry.data.vest then ShopConfig.Items.vest.Health else 0)
	if humanoid.MaxHealth ~= goal then
		local gained = math.max(0, goal - humanoid.MaxHealth)
		humanoid.MaxHealth = goal
		humanoid.Health = math.min(goal, humanoid.Health + gained)
	end
end

-- The counter of a shop that sells this item, if the player is standing at it.
local function atCounter(player: Player, itemId: string): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	for id, shop in ShopConfig.Shops do
		if table.find(shop.Items, itemId) and (root.Position - Layout.Shops[id].position).Magnitude < 22 then
			return true
		end
	end
	return false
end

local function buy(player: Player, itemId: string)
	local entry = PlayerData.get(player)
	local item = ShopConfig.Items[itemId]
	if not entry or not item or not atCounter(player, itemId) then
		return
	end
	local data = entry.data
	local price = if item.Kind == "furniture" then DenConfig.Items[itemId].Price else item.Price
	if item.Kind == "sword" and data.swords[itemId] then
		return
	elseif item.Kind == "armor" and data.vest then
		return
	elseif item.Kind == "furniture" and data.owned[itemId] then
		return
	elseif item.Kind == "stack" and (data[item.Field] or 0) >= item.Max then
		toast(player, "You cannot carry any more of those.")
		return
	end
	if data.coin < price then
		toast(player, `You need {price - data.coin} more coin for the {item.Name}.`)
		return
	end
	PlayerData.update(player, function(d)
		d.coin -= price
		if item.Kind == "sword" then
			d.swords[itemId] = true
			d.sword = itemId
		elseif item.Kind == "armor" then
			d.vest = true
		elseif item.Kind == "stack" then
			d[item.Field] = (d[item.Field] or 0) + 1
		else
			d.owned[itemId] = true
		end
	end)
	if item.Kind == "sword" then
		Combat.refreshSword(player)
	end
	wear(player)
	Remotes.get("Fx"):FireClient(player, { kind = "sound", name = "Chime" })
	toast(player, `Bought: {item.Name}`)
end

local function equip(player: Player, itemId: string)
	local entry = PlayerData.get(player)
	if not entry or not entry.data.swords[itemId] or entry.data.sword == itemId then
		return
	end
	PlayerData.update(player, function(data)
		data.sword = itemId
	end)
	Combat.refreshSword(player)
end

local function drink(player: Player)
	local entry, humanoid = PlayerData.get(player), humanoidOf(player)
	if not entry or not humanoid or humanoid.Health <= 0 then
		return
	end
	if (entry.data.tonics or 0) < 1 then
		toast(player, "No tonics left. Wickrest Goods sells them.")
		return
	end
	if humanoid.Health >= humanoid.MaxHealth or os.clock() - (lastDrink[player] or 0) < ShopConfig.TonicCooldown then
		return
	end
	lastDrink[player] = os.clock()
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth / 2)
	PlayerData.update(player, function(data)
		data.tonics -= 1
	end)
	Remotes.get("Fx"):FireClient(player, { kind = "sound", name = "Chime" })
end

function Shops.start()
	Remotes.get("Shop").OnServerEvent:Connect(function(player, action: unknown, itemId: unknown)
		if os.clock() - (lastAsk[player] or 0) < 0.2 then
			return
		end
		lastAsk[player] = os.clock()
		if action == "use" then
			drink(player)
		elseif type(itemId) == "string" and ShopConfig.Items[itemId] then
			if action == "buy" then
				buy(player, itemId)
			elseif action == "equip" then
				equip(player, itemId)
			end
		end
	end)
	for id, prompt in World.ShopPrompts do
		prompt.Triggered:Connect(function(player)
			Remotes.get("Fx"):FireClient(player, { kind = "shop", shop = id })
		end)
	end
	PlayerData.onReady(function(player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("Humanoid", 10)
			wear(player)
		end)
		wear(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAsk[player], lastDrink[player] = nil, nil
	end)
	print("[Shops] started")
end

return Shops
