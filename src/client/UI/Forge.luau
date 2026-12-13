-- The smithy's sword list, the card that tracks the order you have given Brann, and where to
-- walk for the next material.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Ranks = require(Shared.Config.Ranks)
local Remotes = require(Shared.Remotes)
local Swords = require(Shared.Config.Swords)
local ShopConfig = require(Shared.Config.Shop)
local SwordModels = require(Shared.SwordModels)
local Theme = require(script.Parent.Theme)

local make, panel, text, button = Theme.make, Theme.panel, Theme.text, Theme.button
local C = Color3.fromRGB
local Left = Enum.TextXAlignment.Left

local ForgeUI = {}

local TIER_COLORS = { C(190, 160, 120), C(176, 180, 192), C(150, 190, 255), C(120, 220, 160), C(255, 190, 90) }

local templates: { [string]: Model } = {}
local prices: { [number]: number } = {}
local emptied: { { position: Vector3, till: number } } = {}
local shown: ScrollingFrame? = nil
local card: any = nil

local function send(action: string, id: string)
	Remotes.get("Forge"):FireServer(action, id)
end

local function hex(color: Color3): string
	return "#" .. color:ToHex()
end

-- A little picture of the sword, leaning across its frame.
local function picture(parent: Instance, id: string, position: UDim2, size: UDim2)
	local view = make("ViewportFrame", {
		Position = position, Size = size, BackgroundColor3 = C(58, 48, 72), BackgroundTransparency = 0.25, BorderSizePixel = 0,
		Ambient = C(178, 176, 186), LightColor = C(255, 244, 226), LightDirection = Vector3.new(-0.5, -0.8, -1), ZIndex = 13, Parent = parent,
	}, { Theme.corner(8) })
	if not templates[id] then
		local holder = Instance.new("Folder")
		templates[id] = SwordModels.build(id, CFrame.Angles(0, 0, -math.pi / 4), holder)
	end
	local model = templates[id]:Clone()
	model.Parent = view
	-- Measured straight on: GetBoundingBox may follow the tilt of whichever wedge it meets.
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local cf, half = part.CFrame, part.Size / 2
			local r, u, l = cf.RightVector * half.X, cf.UpVector * half.Y, cf.LookVector * half.Z
			local reach = Vector3.new(math.abs(r.X) + math.abs(u.X) + math.abs(l.X), math.abs(r.Y) + math.abs(u.Y) + math.abs(l.Y), math.abs(r.Z) + math.abs(u.Z) + math.abs(l.Z))
			low, high = low:Min(cf.Position - reach), high:Max(cf.Position + reach)
		end
	end
	local centre, extent = (low + high) / 2, high - low
	local camera = Instance.new("Camera")
	camera.FieldOfView = 24
	local aspect = size.X.Offset / size.Y.Offset
	local distance = math.max(extent.X / aspect, extent.Y) / 2 / math.tan(math.rad(12)) * 1.04
	camera.CFrame = CFrame.lookAt(centre + Vector3.new(0, 0, distance), centre)
	camera.Parent = view
	view.CurrentCamera = camera
end

-- "Iron ore 3/8" for each thing the sword needs, green once you carry enough.
local function needs(info: any, profile: any, separator: string): (string, number, boolean)
	local parts, complete = {}, true
	local function add(name: string, have: number, need: number)
		local enough = have >= need
		complete = complete and enough
		table.insert(parts, `<font color="{hex(if enough then Theme.Green else C(232, 190, 150))}">{name} {math.min(have, need)}/{need}</font>`)
	end
	for _, material in Swords.MaterialOrder do
		local need = info.materials[material]
		if need then
			add(Swords.Materials[material].Name, (profile.materials or {})[material] or 0, need)
		end
	end
	if info.coin > 0 then
		add("Coin", profile.coin, info.coin)
	end
	return table.concat(parts, separator), #parts, complete
end

local function robuxButton(parent: Instance, info: any, position: UDim2, size: UDim2)
	local b = button({ Text = "Buy with Robux", TextSize = 12, BackgroundColor3 = C(52, 128, 82), Size = size, Position = position, ZIndex = 13, Parent = parent }, function()
		send("robux", info.id)
	end)
	if prices[info.pass] then
		b.Text = `R$ {prices[info.pass]}`
		return
	end
	task.spawn(function()
		local ok, product = pcall(MarketplaceService.GetProductInfo, MarketplaceService, info.pass, Enum.InfoType.GamePass)
		if ok and product and product.PriceInRobux then
			prices[info.pass] = product.PriceInRobux
			if b.Parent then
				b.Text = `R$ {product.PriceInRobux}`
			end
		end
	end)
end

local function swordRow(list: Instance, row: any, info: any, profile: any, order: number): GuiObject?
	local owned = profile.swords[info.id]
	local r = row(list, 120, order)
	picture(r, info.id, UDim2.fromOffset(8, 8), UDim2.fromOffset(92, 104))
	text({ Text = info.name, Font = Theme.Bold, TextSize = 16, TextColor3 = TIER_COLORS[info.tier], TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Position = UDim2.fromOffset(110, 6), Size = UDim2.new(1, -240, 0, 20), ZIndex = 13, Parent = r })
	text({ Text = `Damage ×{info.damage}   {string.format("%.1f", 1 / info.cooldown)} swings/s   Reach {info.range}`, TextSize = 12, TextColor3 = Theme.Muted, TextXAlignment = Left, Position = UDim2.fromOffset(110, 28), Size = UDim2.new(1, -240, 0, 16), ZIndex = 13, Parent = r })
	text({ Text = `<b>{info.powerName}.</b> {info.powerText}`, RichText = true, TextSize = 12, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(110, 46), Size = UDim2.new(1, -240, 0, 30), ZIndex = 13, Parent = r })

	local gate = if owned then nil else Swords.missing(info.id, profile.swords, math.huge, setmetatable({}, { __index = function() return math.huge end }) :: any)
	local costs, _, complete = needs(info, profile, "   ")
	text({ Text = if owned then info.about else gate or costs, RichText = true, TextSize = 12, Font = Theme.Bold, TextColor3 = if owned then Theme.Muted else C(232, 190, 150), TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(110, 80), Size = UDim2.new(1, -240, 0, 36), ZIndex = 13, Parent = r })

	local x = UDim.new(1, -120)
	local wide = UDim2.fromOffset(112, 32)
	if owned then
		local inHand = profile.sword == info.id
		return button({ Text = if inHand then "In hand" else "Equip", BackgroundColor3 = if inHand then C(66, 62, 82) else Theme.Raised, Size = UDim2.fromOffset(112, 40), Position = UDim2.new(x, UDim.new(0.5, -20)), ZIndex = 13, Parent = r }, function()
			if not inHand then
				send("equip", info.id)
			end
		end)
	end
	local ready = complete and not gate
	local forge = button({ Text = "Forge", BackgroundColor3 = if ready then C(176, 118, 52) else C(96, 74, 70), Size = wide, Position = UDim2.new(x, UDim.new(0, 8)), ZIndex = 13, Parent = r }, function()
		send("forge", info.id)
	end)
	local tracking = profile.forging == info.id
	button({ Text = if tracking then "Ordered ✔" else "Ask Brann", TextSize = 13, BackgroundColor3 = if tracking then C(70, 96, 130) else Theme.Raised, Size = UDim2.fromOffset(112, 30), Position = UDim2.new(x, UDim.new(0, 45)), ZIndex = 13, Parent = r }, function()
		send("order", info.id)
	end)
	if info.pass > 0 then
		robuxButton(r, info, UDim2.new(x, UDim.new(0, 80)), UDim2.fromOffset(112, 30))
	end
	return forge
end

-- `window` and `row` are the HUD's own window builders.
function ForgeUI.open(window: any, row: any, profile: any, selectFirst: (GuiObject) -> ())
	local scroll = if shown and shown.Parent then shown.CanvasPosition else nil
	local list = window("The Anvil", `Brann at your service.  You have {profile.coin} coin.`, 560)
	shown = list

	local satchel = {}
	for _, material in Swords.MaterialOrder do
		local source = Swords.Materials[material]
		table.insert(satchel, `<font color="{hex(source.Color)}">{source.Name}</font> {(profile.materials or {})[material] or 0}`)
	end
	local top = row(list, 44, 0)
	text({ Text = "Your satchel:   " .. table.concat(satchel, "   "), RichText = true, TextSize = 12, Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 1, -8), ZIndex = 13, Parent = top })

	local order, tier = 0, 0
	for _, id in Swords.Order do
		local info = Swords.List[id]
		if info.tier ~= tier then
			tier = info.tier
			order += 1
			local head = make("Frame", { Size = UDim2.new(1, -10, 0, 22), BackgroundTransparency = 1, LayoutOrder = order, ZIndex = 12, Parent = list })
			text({ Text = `TIER {tier}  •  {string.upper(Swords.Tiers[tier])}`, Font = Theme.Heavy, TextSize = 13, TextColor3 = TIER_COLORS[tier], TextXAlignment = Left, Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 1, -4), ZIndex = 13, Parent = head })
		end
		order += 1
		local first = swordRow(list, row, info, profile, order)
		if order == 2 and first then
			selectFirst(first)
		end
	end

	-- The smithy still sells the guard vest for coin.
	local vest = ShopConfig.Items.vest
	local r = row(list, 62, order + 1)
	text({ Text = vest.Name, Font = Theme.Bold, TextSize = 17, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -250, 0, 22), ZIndex = 13, Parent = r })
	text({ Text = vest.About, TextSize = 13, TextColor3 = Theme.Muted, TextXAlignment = Left, Position = UDim2.fromOffset(14, 33), Size = UDim2.new(1, -250, 0, 18), ZIndex = 13, Parent = r })
	button({ Text = if profile.vest then "Owned" else `{vest.Price} coin`, BackgroundColor3 = if profile.vest then C(66, 62, 82) else C(176, 118, 52), Size = UDim2.fromOffset(112, 40), Position = UDim2.new(1, -122, 0.5, -20), ZIndex = 13, Parent = r }, function()
		if not profile.vest then
			Remotes.get("Shop"):FireServer("buy", "vest")
		end
	end)

	if scroll then
		task.defer(function()
			if list.Parent then
				list.CanvasPosition = scroll
			end
		end)
	end
end

---------------------------------------------------------------- the order card
function ForgeUI.tracker(column: Instance, layoutOrder: number)
	local holder = Theme.shade({ Size = UDim2.fromOffset(250, 90), LayoutOrder = layoutOrder, Visible = false, Parent = column })
	card = {
		holder = holder,
		title = text({ Text = "", Font = Theme.Title, TextSize = 17, TextColor3 = Theme.Gold, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -20, 0, 20), Parent = holder }),
		needs = text({ Text = "", RichText = true, TextSize = 12, Font = Theme.Bold, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(12, 28), Parent = holder }),
		foot = text({ Text = "", TextSize = 11, TextColor3 = Theme.Muted, TextXAlignment = Left, Position = UDim2.new(0, 12, 1, -20), Size = UDim2.new(1, -20, 0, 14), Parent = holder }),
	}
end

function ForgeUI.update(profile: any)
	local info = profile.forging and Swords.List[profile.forging]
	card.holder.Visible = info ~= nil and not profile.swords[info.id]
	if not info then
		return
	end
	local lines, count, complete = needs(info, profile, "\n")
	card.title.Text = "Forging " .. info.name
	card.needs.Text = lines
	card.needs.Size = UDim2.new(1, -20, 0, count * 15)
	card.holder.Size = UDim2.fromOffset(250, 52 + count * 15)
	card.foot.Text = if complete then "All gathered. Take it to Brann." else "Follow the ⚒ to the next one."
end

-- A node you have just emptied, so the waypoint moves on.
function ForgeUI.emptied(position: Vector3, seconds: number)
	table.insert(emptied, { position = position, till = os.clock() + seconds })
end

local function isEmpty(position: Vector3): boolean
	for i = #emptied, 1, -1 do
		if os.clock() > emptied[i].till then
			table.remove(emptied, i)
		elseif ((emptied[i].position - position) * Vector3.new(1, 0, 1)).Magnitude < 5 then
			return true
		end
	end
	return false
end

-- Where to go next for the order: the nearest source of the first thing still missing, or
-- the smithy once you have it all. Nil with no order.
function ForgeUI.target(profile: any, root: BasePart): Vector3?
	local info = profile.forging and Swords.List[profile.forging]
	if not info or profile.swords[info.id] then
		return nil
	end
	local wanted
	for _, material in Swords.MaterialOrder do
		if ((profile.materials or {})[material] or 0) < (info.materials[material] or 0) then
			wanted = material
			break
		end
	end
	if not wanted then
		return if profile.coin >= info.coin then Layout.Shops.smith.position else nil
	end
	local best, bestDistance = nil, math.huge
	local function consider(position: Vector3)
		local distance = (position - root.Position).Magnitude
		local land = Ranks.landAt(position.X, position.Z)
		if distance < bestDistance and not isEmpty(position) and (not land or Ranks.open(land, profile)) then
			best, bestDistance = position, distance
		end
	end
	local enemy = Swords.Materials[wanted].enemy
	if enemy then
		for _, camp in Layout.Camps do
			if table.find(camp[4], enemy) then
				consider(Layout.at(camp[1], camp[3] + 2, camp[2]))
			end
		end
	else
		local kind = if wanted == "leaf" then "herb" else wanted
		for _, spot in Layout.Gather do
			if spot[4] == kind then
				consider(Layout.at(spot[1], spot[3] + 2, spot[2]))
			end
		end
	end
	return best
end

return ForgeUI
