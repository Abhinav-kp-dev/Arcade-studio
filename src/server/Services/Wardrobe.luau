-- Outfits: buying, wearing and mending them at Silk & Spark, dressing the character, and the
-- wear that each blow leaves (docs/ANIME_UPDATE.md). Every request is checked here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Outfits = require(Shared.Config.Outfits)
local OutfitModels = require(Shared.OutfitModels)
local Ranks = require(Shared.Config.Ranks)
local Remotes = require(Shared.Remotes)
local Swords = require(Shared.Config.Swords)
local PlayerData = require(script.Parent.PlayerData)
local Trails = require(script.Parent.Trails)

local Wardrobe = {}

local BASE_HEALTH, VEST_HEALTH = 100, 40
local lastAsk: { [Player]: number } = {}
local worn: { [Player]: true } = {} -- durability changed since the client last heard

local function toast(player: Player, text: string)
	Remotes.get("Fx"):FireClient(player, { kind = "toast", text = text })
end

local function humanoidOf(player: Player): Humanoid?
	return player.Character and player.Character:FindFirstChildOfClass("Humanoid")
end

local function profile(player: Player): any?
	local entry = PlayerData.get(player)
	return entry and entry.data
end

function Wardrobe.stats(player: Player): any
	return Outfits.stats(profile(player))
end

-- Maximum health comes from the vest and the outfit. The share of health you have is kept, so
-- changing clothes never heals.
function Wardrobe.health(player: Player)
	local data, humanoid = profile(player), humanoidOf(player)
	if not data or not humanoid or humanoid.Health <= 0 then
		return
	end
	local goal = BASE_HEALTH + (if data.vest then VEST_HEALTH else 0) + Outfits.stats(data).health
	if humanoid.MaxHealth ~= goal then
		local share = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
		humanoid.MaxHealth = goal
		humanoid.Health = goal * share
	end
end

-- Puts the outfit you chose onto your character, in place of whatever was there.
function Wardrobe.dress(player: Player)
	local character = player.Character
	if not character then
		return
	end
	task.spawn(function()
		local started = os.clock()
		while player.Character == character and not player:HasAppearanceLoaded() and os.clock() - started < 8 do
			task.wait(0.2)
		end
		if player.Character ~= character or not character:WaitForChild("HumanoidRootPart", 10) then
			return
		end
		local data = profile(player)
		Trails.tag(player) -- the trail goes with whatever is now worn
		local old = character:FindFirstChild("LanternOutfit")
		if old then
			old:Destroy()
		end
		local id = data and data.outfit
		if not id or not Outfits.List[id] then
			return
		end
		local model = OutfitModels.dress(id, OutfitModels.bodyOf(character), character, true)
		if model and (data.outfits[id] or 0) <= 0 then
			for _, d in model:GetDescendants() do
				-- a torn outfit loses its glow
				if d:IsA("ParticleEmitter") then
					d.Enabled = false
				elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon then
					d.Material = Enum.Material.SmoothPlastic
				end
			end
		end
	end)
end

local function refresh(player: Player)
	Wardrobe.dress(player)
	Wardrobe.health(player)
end

-- A blow that lands wears the outfit down. Kept out of PlayerData.update on purpose: that sends
-- the whole profile, far too much for every hit.
function Wardrobe.struck(player: Player, amount: number?)
	local entry = PlayerData.get(player)
	local data = entry and entry.data
	local id = data and data.outfit
	local left = id and data.outfits[id]
	if not left or left <= 0 then
		return
	end
	data.outfits[id] = math.max(0, left - (amount or 1))
	entry.dirty = true
	worn[player] = true
	if data.outfits[id] == 0 then
		worn[player] = nil
		toast(player, `Your {Outfits.List[id].name} is torn. Take it to Silk & Spark to be mended.`)
		PlayerData.push(player)
		refresh(player)
	end
end

local function atBoutique(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and (root.Position - Layout.Shops.boutique.position).Magnitude < 24
end

local function buy(player: Player, data: any, id: string)
	local info = Outfits.List[id]
	if data.outfits[id] then
		return
	end
	if not Ranks.atLeast(data.rank, info.rank) then
		toast(player, `Lumi only tailors the {info.name} for rank {info.rank} and above.`)
		return
	end
	if data.coin < info.price then
		toast(player, `You need {info.price - data.coin} more coin for the {info.name}.`)
		return
	end
	for material, count in info.materials do
		local short = count - (data.materials[material] or 0)
		if short > 0 then
			toast(player, `Lumi still needs {short} {Swords.Materials[material].Name}.`)
			return
		end
	end
	PlayerData.update(player, function(d)
		d.coin -= info.price
		for material, count in info.materials do
			d.materials[material] -= count
		end
		d.outfits[id] = info.durability
		d.outfit = id
	end)
	refresh(player)
	Remotes.get("Fx"):FireClient(player, { kind = "sound", name = "Victory" })
	toast(player, `The {info.name} is yours.`)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		Remotes.fxNear(root.Position, { kind = "outfit", position = root.Position, color = info.color })
	end
end

local function wear(player: Player, data: any, id: string)
	if id ~= "" and not data.outfits[id] then
		return
	end
	if data.outfit == id then
		return
	end
	PlayerData.update(player, function(d)
		d.outfit = id
	end)
	refresh(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and id ~= "" then
		Remotes.fxNear(root.Position, { kind = "outfit", position = root.Position, color = Outfits.List[id].color })
	end
end

local function mend(player: Player, data: any, id: string)
	local left = data.outfits[id]
	if not left then
		return
	end
	local cost = Outfits.repairCost(id, left)
	if cost <= 0 then
		return
	end
	if data.coin < cost then
		toast(player, `Mending costs {cost} coin.`)
		return
	end
	PlayerData.update(player, function(d)
		d.coin -= cost
		d.outfits[id] = Outfits.List[id].durability
	end)
	refresh(player)
	Remotes.get("Fx"):FireClient(player, { kind = "sound", name = "Chime" })
	toast(player, `Lumi mended your {Outfits.List[id].name}.`)
end

function Wardrobe.start()
	Remotes.get("Shop").OnServerEvent:Connect(function(player, action: unknown, id: unknown)
		if action ~= "outfitBuy" and action ~= "outfitWear" and action ~= "outfitMend" then
			return
		end
		if type(id) ~= "string" or os.clock() - (lastAsk[player] or 0) < 0.25 then
			return
		end
		lastAsk[player] = os.clock()
		local data = profile(player)
		if not data or not atBoutique(player) or (id ~= "" and not Outfits.List[id]) then
			return
		end
		if action == "outfitWear" then
			wear(player, data, id)
		elseif id ~= "" then
			if action == "outfitBuy" then
				buy(player, data, id)
			else
				mend(player, data, id)
			end
		end
	end)
	PlayerData.onReady(function(player)
		local function joined(character: Model)
			local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
			if not humanoid then
				return
			end
			humanoid.Died:Connect(function()
				Wardrobe.struck(player, 5)
			end)
			refresh(player)
		end
		player.CharacterAdded:Connect(joined)
		if player.Character then
			task.spawn(joined, player.Character)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAsk[player], worn[player] = nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(2)
			for player in worn do
				worn[player] = nil
				PlayerData.push(player)
			end
		end
	end)
	print("[Wardrobe] started")
end

return Wardrobe
