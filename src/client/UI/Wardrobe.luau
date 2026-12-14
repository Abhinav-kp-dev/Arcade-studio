-- The Silk & Spark window: every outfit on a little mannequin, what it gives, how worn it is,
-- and the button to buy, wear or mend it. The server checks every request.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Outfits = require(Shared.Config.Outfits)
local OutfitModels = require(Shared.OutfitModels)
local Ranks = require(Shared.Config.Ranks)
local Remotes = require(Shared.Remotes)
local Swords = require(Shared.Config.Swords)
local Theme = require(script.Parent.Theme)

local make, text, button = Theme.make, Theme.text, Theme.button
local C = Color3.fromRGB
local Left = Enum.TextXAlignment.Left

local WardrobeUI = {}

local function send(action: string, id: string)
	Remotes.get("Shop"):FireServer(action, id)
end

local function picture(parent: Instance, id: string, position: UDim2, size: UDim2)
	local view = make("ViewportFrame", {
		Position = position, Size = size, BackgroundColor3 = C(58, 48, 72), BackgroundTransparency = 0.2, BorderSizePixel = 0,
		Ambient = C(186, 182, 196), LightColor = C(255, 244, 226), LightDirection = Vector3.new(-0.4, -0.6, 1), ZIndex = 13, Parent = parent,
	}, { Theme.corner(8), Theme.stroke(Outfits.TierColors[Outfits.List[id].tier], 1.5, 0.2) })
	local model = Instance.new("Model")
	model.Parent = view
	local body = OutfitModels.mannequin(CFrame.identity, model)
	OutfitModels.dress(id, body, model, false)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(Vector3.new(-4.5, 4.2, -11), Vector3.new(0, 2.8, 0))
	camera.Parent = view
	view.CurrentCamera = camera
end

local function gives(info: any): string
	local parts = {}
	if info.defense > 0 then
		table.insert(parts, `Def {math.floor(info.defense * 100 + 0.5)}%`)
	end
	if info.health > 0 then
		table.insert(parts, `HP +{info.health}`)
	end
	if info.attack > 0 then
		table.insert(parts, `Atk +{math.floor(info.attack * 100 + 0.5)}%`)
	end
	if info.speed > 0 then
		table.insert(parts, `Speed +{info.speed}`)
	end
	return if #parts > 0 then table.concat(parts, " · ") else "No protection at all"
end

local function cost(info: any, profile: any): string
	local parts = { `{info.price} coin` }
	for _, material in Swords.MaterialOrder do
		local need = info.materials[material]
		if need then
			local have = (profile.materials or {})[material] or 0
			table.insert(parts, `{Swords.Materials[material].Name} {math.min(have, need)}/{need}`)
		end
	end
	return table.concat(parts, "  ·  ")
end

function WardrobeUI.open(window: any, row: any, profile: any, selectFirst: (GuiObject) -> ())
	local swordDamage = Swords.get(profile.sword).damage
	local list = window("Silk & Spark", `Lumi at your service.  {profile.coin} coin  •  your power {Outfits.power(profile, swordDamage)}`, 520)
	for i, id in Outfits.Order do
		local info = Outfits.List[id]
		local durability = (profile.outfits or {})[id]
		local r = row(list, 118, i)
		picture(r, id, UDim2.fromOffset(8, 8), UDim2.fromOffset(92, 102))
		local tier = make("TextLabel", { Text = info.tier, Font = Theme.Heavy, TextSize = 16, TextColor3 = C(30, 24, 40), BackgroundColor3 = Outfits.TierColors[info.tier], Position = UDim2.fromOffset(110, 9), Size = UDim2.fromOffset(24, 22), BorderSizePixel = 0, ZIndex = 13, Parent = r }, { Theme.corner(6) })
		tier.TextStrokeTransparency = 1
		text({ Text = info.name, Font = Theme.Bold, TextSize = 18, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(142, 8), Size = UDim2.new(1, -280, 0, 24), ZIndex = 13, Parent = r })
		text({ Text = info.about, TextSize = 12, TextColor3 = Theme.Muted, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(110, 34), Size = UDim2.new(1, -250, 0, 28), ZIndex = 13, Parent = r })
		text({ Text = gives(info), Font = Theme.Bold, TextSize = 13, TextXAlignment = Left, Position = UDim2.fromOffset(110, 64), Size = UDim2.new(1, -250, 0, 18), ZIndex = 13, Parent = r })

		if durability then
			local share = durability / info.durability
			local back = make("Frame", { BackgroundColor3 = C(48, 42, 66), BorderSizePixel = 0, Position = UDim2.fromOffset(110, 92), Size = UDim2.fromOffset(130, 8), ZIndex = 13, Parent = r }, { Theme.corner() })
			make("Frame", { BackgroundColor3 = if share > 0.5 then Theme.Green elseif share > 0.2 then Theme.Gold else Theme.Red, BorderSizePixel = 0, Size = UDim2.fromScale(math.max(share, 0.001), 1), ZIndex = 14, Parent = back }, { Theme.corner() })
			text({ Text = if durability <= 0 then "Torn" else `{durability}/{info.durability}`, TextSize = 12, TextColor3 = if durability <= 0 then Theme.Red else Theme.Cream, TextXAlignment = Left, Position = UDim2.fromOffset(248, 87), Size = UDim2.fromOffset(80, 18), ZIndex = 13, Parent = r })
		else
			text({ Text = cost(info, profile), TextSize = 12, TextColor3 = C(232, 204, 150), TextXAlignment = Left, Position = UDim2.fromOffset(110, 89), Size = UDim2.new(1, -250, 0, 18), ZIndex = 13, Parent = r })
		end

		-- the main button: buy, wear or take off
		local label, color, action = "Buy", C(176, 118, 52), "outfitBuy"
		local target = id
		if durability then
			if profile.outfit == id then
				label, color, action, target = "Take off", C(90, 82, 118), "outfitWear", ""
			else
				label, color, action = "Wear", C(72, 134, 96), "outfitWear"
			end
		elseif not Ranks.atLeast(profile.rank, info.rank) then
			label, color, action = `Rank {info.rank}`, C(66, 62, 82), ""
		else
			local short = profile.coin < info.price
			for material, need in info.materials do
				short = short or ((profile.materials or {})[material] or 0) < need
			end
			if short then
				color = C(110, 80, 70)
			end
		end
		local mendCost = if durability then Outfits.repairCost(id, durability) else 0
		local b = button({ Text = label, BackgroundColor3 = color, Size = UDim2.fromOffset(116, 40), Position = UDim2.new(1, -126, 0, if mendCost > 0 then 14 else 39), ZIndex = 13, Parent = r }, function()
			if action ~= "" then
				send(action, target)
			end
		end)
		if mendCost > 0 then
			button({ Text = `Mend  {mendCost}`, BackgroundColor3 = C(62, 108, 160), Size = UDim2.fromOffset(116, 40), Position = UDim2.new(1, -126, 0, 62), ZIndex = 13, Parent = r }, function()
				send("outfitMend", id)
			end)
		end
		if i == 1 then
			selectFirst(b)
		end
	end
end

return WardrobeUI
