-- The HUD: menu buttons, quest tracker, party frames, compass, boss and health bars, combat
-- buttons, dialogue, guild windows, rewards and waypoints.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bounties = require(Shared.Config.Bounties)
local Contracts = require(Shared.Config.Contracts)
local DenConfig = require(Shared.Config.Den)
local Maps = require(Shared.Config.Maps)
local MapRoutes = require(Shared.Config.MapRoutes)
local Ranks = require(Shared.Config.Ranks)
local ShopConfig = require(Shared.Config.Shop)
local Swords = require(Shared.Config.Swords)
local SpiritConfig = require(Shared.Config.Spirits)
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)

local UI = script.Parent.Parent:WaitForChild("UI")
local Theme = require(UI.Theme)
local Icons = require(UI.Icons)
local AbilityBar = require(UI.AbilityBar)
local ForgeUI = require(UI.Forge)
local MapView = require(UI.MapView)
local Outfits = require(Shared.Config.Outfits)
local WardrobeUI = require(UI.Wardrobe)
local Trails = require(Shared.Config.Trails)
local ActorController = require(script.Parent.ActorController)
local InputController = require(script.Parent.InputController)
local EffectsController = require(script.Parent.EffectsController)

local make, panel, text, tween, button = Theme.make, Theme.panel, Theme.text, Theme.tween, Theme.button
local shade = Theme.shade
local C = Color3.fromRGB
local Left = Enum.TextXAlignment.Left

local UIController = {}

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local profile: any = nil
local party: any = { members = {} }
local mission: any = { active = false }
local scales: { UIScale } = {}
local hud: any = {}
local screen: ScreenGui

-- How far along this rank's work a profile is: done, total and the next rank.
local function rankProgress(data: any): (number, number, string?)
	local step = data and Ranks.Ladder[data.rank]
	if not step then
		return 1, 1, nil
	end
	local done = 0
	for _, id in step.needs do
		if data.completed[id] then
			done += 1
		end
	end
	return done, #step.needs, step.next
end

-- The dungeon you hold a map to and have not cleared yet, if any.
local function quarry(): string?
	if profile and profile.maps then
		for _, id in Maps.Order do
			if profile.maps[id] and not profile.completed[id] then
				return id
			end
		end
	end
	return nil
end

local function send(name: string, ...)
	Remotes.get(name):FireServer(...)
end

local function scaled(inst: Instance): UIScale
	local scale = make("UIScale", { Parent = inst })
	table.insert(scales, scale)
	return scale
end

function UIController.refreshScale()
	local view = camera.ViewportSize
	-- A phone is small and held close: scale less, so words and buttons stay readable.
	local factor = if UserInputService.TouchEnabled
		then math.clamp(math.min(view.X / 940, view.Y / 500), 0.75, 1.15)
		else math.clamp(math.min(view.X / 1180, view.Y / 660), 0.56, 1.15)
	for i = #scales, 1, -1 do
		if scales[i].Parent then
			scales[i].Scale = factor
		else
			table.remove(scales, i)
		end
	end
end

-- The HUD shrinks to three quarters on a small phone, so its smallest figures start bigger there.
local SMALL = if UserInputService.TouchEnabled then 15 else 12

local function bar(parent: Instance, position: UDim2, size: UDim2, color: Color3): (Frame, (number) -> ())
	local back = make("Frame", { Position = position, Size = size, BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, ClipsDescendants = true, Parent = parent }, { Theme.corner(), Theme.stroke(Color3.new(1, 1, 1), 1, 0.85) })
	-- The pale "ghost" lags behind, so a big hit is easy to read.
	local ghost = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(255, 236, 200), BorderSizePixel = 0, ZIndex = 2, Parent = back }, { Theme.corner() })
	local fill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3, Parent = back }, {
		Theme.corner(), Theme.gradient(color:Lerp(Color3.new(1, 1, 1), 0.25), color:Lerp(Color3.new(0, 0, 0), 0.2)),
	})
	local shown = -1
	return back, function(fraction: number)
		fraction = math.clamp(fraction, 0, 1)
		if math.abs(fraction - shown) < 0.001 then
			return
		end
		local dropping = fraction < shown
		shown = fraction
		tween(fill, 0.12, { Size = UDim2.fromScale(fraction, 1) })
		if dropping then
			tween(ghost, 0.7, { Size = UDim2.fromScale(fraction, 1) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		else
			ghost.Size = UDim2.fromScale(fraction, 1)
		end
	end
end

---------------------------------------------------------------- windows
local trailRow: (Instance, number) -> TextButton
local modal: GuiObject? = nil

local function close()
	if modal then
		modal:Destroy()
		modal = nil
		GuiService.SelectedObject = nil
	end
	hud.denOpen = false
	hud.shopOpen = nil
end

local function window(title: string, subtitle: string, height: number): ScrollingFrame
	close()
	local dim = make("TextButton", { Name = "Modal", Text = "", AutoButtonColor = false, BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = screen })
	modal = dim
	dim.Activated:Connect(close)
	tween(dim, 0.2, { BackgroundTransparency = 0.45 })

	local frame = panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(580, height), ZIndex = 11, Radius = 16, Parent = dim })
	frame.Active = true
	local pop = scaled(frame)
	UIController.refreshScale()
	local goal = pop.Scale
	-- never taller than the screen: the list inside scrolls
	frame.Size = UDim2.fromOffset(580, math.min(height, math.floor((screen.AbsoluteSize.Y - 8) / goal)))
	pop.Scale = goal * 0.9
	tween(pop, 0.22, { Scale = goal }, Enum.EasingStyle.Back)
	tween(frame, 0.22, { Position = UDim2.fromScale(0.5, 0.5) })

	text({ Text = title, Font = Theme.Title, TextSize = 30, TextColor3 = Theme.Gold, Position = UDim2.fromOffset(22, 10), Size = UDim2.new(1, -80, 0, 34), TextXAlignment = Left, ZIndex = 12, Parent = frame })
	text({ Text = subtitle, TextSize = 13, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(23, 44), Size = UDim2.new(1, -80, 0, 18), TextXAlignment = Left, ZIndex = 12, Parent = frame })
	button({ Text = "X", BackgroundColor3 = C(130, 60, 70), Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -48, 0, 14), ZIndex = 13, Parent = frame }, close)
	make("Frame", { BackgroundColor3 = Theme.Gold, BackgroundTransparency = 0.6, BorderSizePixel = 0, Position = UDim2.fromOffset(22, 68), Size = UDim2.new(1, -44, 0, 1), ZIndex = 12, Parent = frame })
	return make("ScrollingFrame", {
		Position = UDim2.fromOffset(16, 78), Size = UDim2.new(1, -28, 1, -90), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
		ScrollBarImageColor3 = Theme.Gold, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 12, Parent = frame,
	}, { make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
end

local function row(list: Instance, height: number, order: number): Frame
	return make("Frame", { Size = UDim2.new(1, -10, 0, height), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.2, BorderSizePixel = 0, LayoutOrder = order, ZIndex = 12, Parent = list }, { Theme.corner(10), Theme.stroke(Color3.new(1, 1, 1), 1, 0.9) })
end

local function selectFirst(object: GuiObject)
	if UserInputService.GamepadEnabled then
		GuiService.SelectedObject = object
	end
end

local RANK_COLOR = { E = C(168, 162, 150), D = C(120, 200, 120), C = C(100, 190, 240), B = C(236, 110, 100) }
local STAGE_COLOR = { C(176, 132, 60), C(60, 140, 160), C(84, 140, 92) }

-- The repeatable jobs for your rank, under the contracts.
local function bountyRows(list: Instance, bounties: { any }, order: number)
	local holding = 0
	for _, info in bounties do
		if info.progress then
			holding += 1
		end
	end
	local head = row(list, 34, order)
	text({ Text = `Bounties for your rank   ({holding}/{Bounties.Limit} held)`, Font = Theme.Bold, TextSize = 15, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(14, 7), Size = UDim2.new(1, -20, 0, 20), ZIndex = 13, Parent = head })
	-- held ones first, then the highest rank you can take
	table.sort(bounties, function(a, b)
		if (a.progress ~= nil) ~= (b.progress ~= nil) then
			return a.progress ~= nil
		end
		return table.find(Bounties.Order, a.id) :: number > table.find(Bounties.Order, b.id) :: number
	end)
	for i, info in bounties do
		local r = row(list, 62, order + i)
		local color = RANK_COLOR[info.rank] or Theme.Raised
		make("TextLabel", { Text = info.rank, Font = Theme.Heavy, TextSize = 15, TextColor3 = C(30, 24, 40), BackgroundColor3 = color, Position = UDim2.fromOffset(10, 19), Size = UDim2.fromOffset(24, 24), BorderSizePixel = 0, ZIndex = 13, Parent = r }, { Theme.corner(6) })
		text({ Text = info.title, Font = Theme.Bold, TextSize = 16, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(44, 7), Size = UDim2.new(1, -180, 0, 20), ZIndex = 13, Parent = r })
		local goal = if info.progress then `{info.goal}:  {info.progress}/{info.count}` else `{info.goal} ({info.count})`
		text({ Text = goal, TextSize = 12, TextColor3 = if info.progress then C(150, 220, 140) else Theme.Cream, TextXAlignment = Left, Position = UDim2.fromOffset(44, 27), Size = UDim2.new(1, -180, 0, 16), ZIndex = 13, Parent = r })
		text({ Text = `{info.coin} coin    ★ {info.reputation}`, TextSize = 12, TextColor3 = Theme.Muted, TextXAlignment = Left, Position = UDim2.fromOffset(44, 43), Size = UDim2.new(1, -180, 0, 14), ZIndex = 13, Parent = r })
		local label, tint, action = "Take", C(176, 118, 52), "bounty"
		if info.progress then
			label, tint, action = "Drop", C(130, 70, 78), "dropBounty"
		elseif info.wait > 0 then
			label, tint, action = `Back in {math.ceil(info.wait / 60)}m`, C(66, 62, 82), ""
		elseif holding >= Bounties.Limit then
			tint = C(90, 80, 76)
		end
		button({ Text = label, BackgroundColor3 = tint, Size = UDim2.fromOffset(108, 36), Position = UDim2.new(1, -120, 0.5, -18), ZIndex = 13, Parent = r }, function()
			if action ~= "" then
				send("Board", action, info.id)
			end
		end)
	end
end

local function openBoard(contracts, bounties)
	local rank = profile and profile.rank or "E"
	local power = if profile then Outfits.power(profile, Swords.get(profile.sword).damage) else 200
	local list = window("Guild contracts", `Your rank: {rank}  •  your power: {power}. Each squad gets its own path.`, 500)
	-- What stands between you and the next rank. The last rank of World 1 has no next step: it
	-- shows what is left of the world instead.
	local step = Ranks.Ladder[rank]
	local routes = if profile then profile.routes else nil
	if step then
		local path = row(list, 34 + #step.needs * 20, 0)
		text({ Text = `Your path to rank {step.next}`, Font = Theme.Bold, TextSize = 15, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -20, 0, 20), ZIndex = 13, Parent = path })
		for i, id in step.needs do
			local info = (Contracts :: any)[id]
			local done = profile ~= nil and profile.completed[id] ~= nil
			local note = if not info.Dungeon then "guild contract" elseif profile and Maps.owned(id, profile) then "dungeon, map in hand" else "dungeon, its map comes from the stage's map contract"
			if info.Power then
				note ..= `, power {info.Power}`
			end
			text({ Text = `{if done then "✓" else "○"}  {info.Title}   ({note})`, TextSize = 13, TextColor3 = if done then C(150, 220, 140) else Theme.Cream, TextXAlignment = Left, Position = UDim2.fromOffset(18, 8 + i * 20), Size = UDim2.new(1, -24, 0, 18), ZIndex = 13, Parent = path })
		end
	elseif routes and routes.keystone then
		local done = row(list, 58, 0)
		text({ Text = "✓  World 1 complete: Portal Keystone", Font = Theme.Bold, TextSize = 16, TextColor3 = C(150, 220, 140), TextXAlignment = Left, Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -20, 0, 20), ZIndex = 13, Parent = done })
		text({ Text = "Take it to the ruined gate on the Far Shore. World 2 is coming.", TextSize = 13, TextColor3 = Theme.Cream, TextXAlignment = Left, Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -20, 0, 20), ZIndex = 13, Parent = done })
	elseif rank == "C" then
		local last = row(list, 58, 0)
		text({ Text = "Rank C: the last of World 1", Font = Theme.Bold, TextSize = 15, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -20, 0, 20), ZIndex = 13, Parent = last })
		text({ Text = "Clear the Rainwood Rootvault to claim the Portal Keystone.", TextSize = 13, TextColor3 = Theme.Cream, TextXAlignment = Left, Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -20, 0, 20), ZIndex = 13, Parent = last })
	end
	local selected = false
	for i, info in contracts do
		if info.header then
			-- a stage heading, with its boss under it
			local head = row(list, 54, i)
			text({ Text = info.title, Font = Theme.Title, TextSize = 20, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(14, 5), Size = UDim2.new(1, -20, 0, 24), ZIndex = 13, Parent = head })
			text({ Text = info.note or "", TextSize = 13, TextColor3 = Theme.Muted, TextXAlignment = Left, Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -20, 0, 18), ZIndex = 13, Parent = head })
			continue
		end
		local r = row(list, 130, i)
		make("Frame", { BackgroundColor3 = STAGE_COLOR[info.stage] or Theme.Raised, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 10), Size = UDim2.new(0, 6, 1, -20), ZIndex = 13, Parent = r }, { Theme.corner() })
		text({ Text = `{if info.done then "✓  " else ""}{info.title}`, Font = Theme.Bold, TextSize = 19, TextColor3 = if info.locked then Theme.Muted else Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(24, 8), Size = UDim2.new(1, -160, 0, 22), ZIndex = 13, Parent = r })
		text({ Text = `{info.kind}{if info.done then "  •  completed" else ""}`, TextSize = 12, TextColor3 = Theme.Muted, TextXAlignment = Left, Position = UDim2.fromOffset(24, 32), Size = UDim2.new(1, -160, 0, 16), ZIndex = 13, Parent = r })
		text({ Text = if info.locked then (info.why or "Not yet.") else info.summary, TextSize = 13, TextColor3 = if info.locked then C(236, 150, 120) else Theme.Cream, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(24, 52), Size = UDim2.new(1, -170, 0, 50), ZIndex = 13, Parent = r })
		local coin = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 106), Size = UDim2.fromOffset(16, 16), ZIndex = 13, Parent = r })
		Icons.draw("coin", coin, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
		text({ Text = `{info.coin} coin    ★ {info.reputation} reputation`, TextSize = 13, TextXAlignment = Left, Position = UDim2.fromOffset(46, 105), Size = UDim2.new(1, -180, 0, 18), ZIndex = 13, Parent = r })
		local available = not info.locked
		local b = button({ Text = if info.locked then "Locked" elseif info.done then "Replay" else "Accept", BackgroundColor3 = if available then C(176, 118, 52) else C(66, 62, 82), Size = UDim2.fromOffset(120, 46), Position = UDim2.new(1, -134, 0.5, -23), ZIndex = 13, Parent = r }, function()
			if available then
				send("Board", "accept", info.id)
				close()
			end
		end)
		if not selected and available then
			selected = true
			selectFirst(b)
		end
	end
	hud.board = { contracts = contracts, list = list }
	bountyRows(list, table.clone(bounties or {}), 100)
end

local function openParty()
	local list = window("Party", `Up to 4 adventurers per squad  •  {#Players:GetPlayers()}/12 in this town`, 470)
	local order = 0
	local inParty = {}
	for _, member in party.members do
		inParty[member.userId] = true
		order += 1
		local r = row(list, 40, order)
		text({ Text = member.name .. (if member.userId == party.leader then "  ★ leader" else ""), Font = Theme.Bold, Size = UDim2.fromScale(1, 1), ZIndex = 13, Parent = r })
	end
	if #party.members > 0 then
		order += 1
		button({ Text = "Leave party", BackgroundColor3 = C(130, 60, 70), Size = UDim2.new(1, -10, 0, 38), LayoutOrder = order, ZIndex = 13, Parent = list }, function()
			send("Party", "leave")
			close()
		end)
	end
	local others = 0
	for _, other in Players:GetPlayers() do
		if other ~= player and not inParty[other.UserId] then
			others += 1
			order += 1
			local r = row(list, 48, order)
			text({ Text = `[{other:GetAttribute("Rank") or "E"}]  {other.DisplayName}`, TextXAlignment = Left, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -140, 1, 0), ZIndex = 13, Parent = r })
			local invite
			invite = button({ Text = "Invite", Size = UDim2.fromOffset(106, 34), Position = UDim2.new(1, -116, 0.5, -17), ZIndex = 13, Parent = r }, function()
				send("Party", "invite", other.UserId)
				invite.Text = "Sent ✓"
			end)
		end
	end
	if others == 0 then
		order += 1
		text({ Text = "No one else is in this server yet. Parties are for players in the same server.", TextColor3 = Theme.Muted, Size = UDim2.new(1, -10, 0, 50), LayoutOrder = order, ZIndex = 13, Parent = list })
	end
end

local function openDen()
	if not profile then
		return
	end
	local list = window("Your cottage", `{profile.coin} coin  •  {DenConfig.Slots} places to decorate. Visitors can see it.`, 500)
	local used = {}
	for slot, id in profile.den do
		used[id] = slot
	end
	for i, id in DenConfig.Order do
		local item = DenConfig.Items[id]
		local r = row(list, 46, i)
		text({ Text = item.Name .. (if item.Price > 0 and not profile.owned[id] then `   •   {item.Price} coin` else ""), TextXAlignment = Left, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -150, 1, 0), ZIndex = 13, Parent = r })
		local label = if not profile.owned[id] then "Buy" elseif used[id] then "Put away" else "Place"
		button({ Text = label, BackgroundColor3 = if label == "Buy" then C(176, 118, 52) else Theme.Raised, Size = UDim2.fromOffset(116, 34), Position = UDim2.new(1, -126, 0.5, -17), ZIndex = 13, Parent = r }, function()
			if not profile.owned[id] then
				send("Den", "buy", id)
			elseif used[id] then
				send("Den", "place", "", tonumber(used[id]))
			else
				for slot = 1, DenConfig.Slots do
					if not profile.den[tostring(slot)] then
						send("Den", "place", id, slot)
						return
					end
				end
				UIController.toast("All six places are full. Put something away first.")
			end
		end)
	end
	hud.denOpen = true
end

local function openHelp()
	local list = window("How to play", "Red marks on the ground show where an enemy is about to strike.", 480)
	local touch = UserInputService.TouchEnabled
	local lines = {
		{ "Attack", if touch then "The big sword button  •  three-hit combo, the third hits hardest" else "Click or F  •  three-hit combo, the third hits hardest", "sword" },
		{ "Dodge", if touch then "Brief invulnerability, use it on the red marks" else "Shift  •  brief invulnerability, use it on the red marks", "dodge" },
		{ "Reed Step", if touch then "A dash that cuts through enemies" else "R  •  a dash that cuts through enemies", "reed" },
		{ "Ash Arc", if touch then "Wide burning sweep, double damage on staggered foes" else "T  •  wide burning sweep, double damage on staggered foes", "ash" },
		{ "Spirit", if touch then "Light a glowing ring with your spirit" else "Q  •  light a glowing ring with your spirit", "spirit" },
		{ "Interact", if touch then "Tap the prompt at boards, lanterns and people" else "Hold E at boards, lanterns and people" },
		{ "Sprint", if touch then "Run; the valley is big" else "V  •  run; the valley is big", "sprint" },
		{ "Contracts", "Take one at the board, then walk to its gate out in the region" },
		{ "Ranks", "Finish a stage's three missions, win its map, then search for the boss's door" },
		{ "Wards", "Blue walls open as you progress. Each says what it needs" },
		{ "Travel", "Relight great lanterns, then travel from the house button", "travel" },
		{ "Shops", "The smithy forges swords; Wickrest Goods sells tonics and treats" },
		{ "Tonic", if touch then "Drink to restore half your health" else "H  •  drink to restore half your health", "tonic" },
		{ "Your den", "Rest, feed and play with your spirit beside your cottage" },
		{ "Safety", "Nothing can attack you inside the village" },
		{ "Practice", "Take any sword off the racks in the training grounds and try it on the dummies" },
		{ "Forging", "Ask Brann for a sword, gather what he names, then forge it at the smithy" },
		{ "Phones", "Use the round buttons at the bottom right" },
	}
	if not touch then
		table.insert(lines, 6, { "Pings", "Z follow  •  X danger  •  C light here" })
	end
	for i, line in lines do
		local r = row(list, 36, i)
		if line[3] then
			local holder = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(26, 26), ZIndex = 13, Parent = r })
			Icons.draw(line[3], holder, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
		end
		text({ Text = line[1], Font = Theme.Bold, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(38, 0), Size = UDim2.new(0, 100, 1, 0), ZIndex = 13, Parent = r })
		text({ Text = line[2], TextSize = 14, TextXAlignment = Left, Position = UDim2.fromOffset(136, 0), Size = UDim2.new(1, -144, 1, 0), ZIndex = 13, Parent = r })
	end
end

-- The Costume Trail switch: a row used by Settings and by the dress shop.
function trailRow(list: Instance, order: number): TextButton
	local r = row(list, 62, order)
	local worn = Trails.List[profile.outfit or ""]
	text({ Text = "Costume Trail", Font = Theme.Bold, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(14, 9), Size = UDim2.new(1, -150, 0, 20), ZIndex = 13, Parent = r })
	text({ Text = if worn then `{worn.name}, from the outfit you are wearing. Only a look.` else "Wear an outfit to leave a trail.", TextSize = 13, TextColor3 = Theme.Muted, TextXAlignment = Left, Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -150, 0, 20), ZIndex = 13, Parent = r })
	local toggle: TextButton
	local function paint(on: boolean)
		toggle.Text = if on then "ON" else "OFF"
		toggle.BackgroundColor3 = if on then C(70, 130, 90) else C(100, 56, 68)
	end
	local on = profile.trail ~= false
	local asked = 0
	toggle = button({ Name = "TrailToggle", Text = "", Size = UDim2.fromOffset(100, 42), Position = UDim2.new(1, -112, 0.5, -21), ZIndex = 13, Parent = r }, function()
		-- the server takes one change each half second; a faster tap would only mislead
		if os.clock() - asked < 0.6 then
			return
		end
		asked = os.clock()
		on = not on
		paint(on)
		send("Settings", "trail", on)
	end)
	paint(on)
	hud.trailPaint = function()
		on = profile.trail ~= false
		if toggle.Parent then
			paint(on)
		end
	end
	return toggle
end

local function openSettings()
	local list = window("Settings", "Looks and effects. Your choice is remembered.", 200)
	selectFirst(trailRow(list, 1))
end

-- Shown once, when you rescue your lost spirit.
local function openPicker()
	local list = window("Your spirit", "All five share the same gift. Choose who walks with you.", 520)
	for i, species in SpiritConfig.Order do
		local info = (SpiritConfig :: any)[species]
		local r = row(list, 84, i)
		make("Frame", { BackgroundColor3 = info.Color, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 10), Size = UDim2.new(0, 6, 1, -20), ZIndex = 13, Parent = r }, { Theme.corner() })
		text({ Text = info.Name, Font = Theme.Title, TextSize = 26, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(24, 8), Size = UDim2.fromOffset(110, 30), ZIndex = 13, Parent = r })
		text({ Text = info.Blurb, TextSize = 13, TextColor3 = Theme.Muted, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(24, 42), Size = UDim2.new(1, -300, 0, 36), ZIndex = 13, Parent = r })
		local pick = 1
		local name
		name = button({ Text = info.Names[1] .. "  ⟳", Size = UDim2.fromOffset(130, 40), Position = UDim2.new(1, -260, 0.5, -20), ZIndex = 13, Parent = r }, function()
			pick = pick % #info.Names + 1
			name.Text = info.Names[pick] .. "  ⟳"
		end)
		local choose = button({ Text = "Choose", BackgroundColor3 = C(176, 118, 52), Size = UDim2.fromOffset(110, 40), Position = UDim2.new(1, -120, 0.5, -20), ZIndex = 13, Parent = r }, function()
			send("Spirit", "choose", species, pick)
			close()
		end)
		if i == 1 then
			selectFirst(choose)
		end
	end
end

local function openTravel()
	local list = window("Travel", "Relight a region's great lantern to travel to it. Use your spirit beside it.", 470)
	local lit = profile and profile.lanterns or {}
	local function destination(order: number, title: string, note: string, id: string, open: boolean)
		local r = row(list, 54, order)
		text({ Text = title, Font = Theme.Bold, TextSize = 17, TextColor3 = if open then Theme.Gold else Theme.Muted, TextXAlignment = Left, Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -160, 0, 22), ZIndex = 13, Parent = r })
		text({ Text = note, TextSize = 12, TextColor3 = Theme.Muted, TextXAlignment = Left, Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -160, 0, 16), ZIndex = 13, Parent = r })
		local b = button({ Text = if open then "Go" else "Dark", BackgroundColor3 = if open then C(176, 118, 52) else C(66, 62, 82), Size = UDim2.fromOffset(110, 36), Position = UDim2.new(1, -120, 0.5, -18), ZIndex = 13, Parent = r }, function()
			if open then
				send("Travel", id)
				close()
			end
		end)
		if order == 1 then
			selectFirst(b)
		end
	end
	destination(1, "Your cottage", "Home, with your trophies", "home", true)
	destination(2, "Town square", "The guild board and contracts", "town", true)
	for i, id in Layout.LanternOrder do
		local info = Layout.Lanterns[id]
		destination(i + 2, info.region, if lit[id] then "Lantern burning" else `Find the {info.name} and light it`, id, lit[id] == true)
	end
end

---------------------------------------------------------------- toasts, dialogue, popups
function UIController.toast(message: string)
	local frame = shade({ Size = UDim2.fromOffset(460, 36), ZIndex = 30, Parent = hud.toasts }, true)
	local label = text({ Text = message, TextStrokeTransparency = 0.3, Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0), ZIndex = 31, Parent = frame })
	task.delay(3, function()
		tween(frame, 0.3, { BackgroundTransparency = 1 })
		tween(label, 0.3, { TextTransparency = 1, TextStrokeTransparency = 1 })
		task.wait(0.35)
		frame:Destroy()
	end)
end

function UIController.banner(title: string)
	local label = text({ Text = title, Font = Theme.Title, TextSize = 40, TextColor3 = Theme.Gold, TextStrokeTransparency = 0.3, TextTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.26), Size = UDim2.fromOffset(600, 50), ZIndex = 6, Parent = screen })
	tween(label, 0.5, { TextTransparency = 0 })
	task.delay(2.2, function()
		tween(label, 0.7, { TextTransparency = 1, TextStrokeTransparency = 1 })
		task.wait(0.8)
		label:Destroy()
	end)
end

local queue: { { string } } = {}
local advance = 0

local function nextLine()
	local line = table.remove(queue, 1)
	if not line then
		hud.dialogue.Visible = false
		return
	end
	advance += 1
	local mine = advance
	hud.dialogue.Visible = true
	hud.speaker.Text = line[1]
	hud.line.Text = line[2]
	hud.line.MaxVisibleGraphemes = 0
	local length = utf8.len(line[2]) or #line[2]
	tween(hud.line, length * 0.018, { MaxVisibleGraphemes = length }, Enum.EasingStyle.Linear)
	task.delay(2.2 + length * 0.035, function()
		if advance == mine then
			nextLine()
		end
	end)
end

-- A new scene replaces whatever is still queued, so talk never lags behind the action.
-- Nothing is spoken behind the loading screen.
local scene = 0
local function say(lines)
	table.clear(queue)
	for _, line in lines do
		table.insert(queue, line)
	end
	scene += 1
	local mine = scene
	task.spawn(function()
		while player:GetAttribute("Loading") do
			task.wait(0.2)
		end
		if mine == scene then
			nextLine()
		end
	end)
end

local function popup(position: UDim2, anchor: Vector2, size: UDim2, lifetime: number): Frame
	local frame = panel({ AnchorPoint = anchor, Position = position, Size = size, ZIndex = 25, Radius = 16, Parent = screen })
	local scale = scaled(frame)
	UIController.refreshScale()
	local goal = scale.Scale
	scale.Scale = goal * 0.6
	tween(scale, 0.3, { Scale = goal }, Enum.EasingStyle.Back)
	task.delay(lifetime, function()
		frame:Destroy()
	end)
	return frame
end

-- A boss's name sweeping across the screen as the fight begins.
local function bossCard(name: string, level: number?)
	local card = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.6, 0.3), Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = C(12, 8, 20), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 8, Parent = screen }, {
		make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	for _, y in { 0, 93 } do
		make("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, ZIndex = 9, Parent = card }, {
			make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }),
		})
	end
	text({ Text = string.upper(name), Font = Theme.Title, TextSize = 46, TextColor3 = C(255, 236, 200), TextStrokeTransparency = 0.2, TextWrapped = false, Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 52), ZIndex = 9, Parent = card })
	text({ Text = if level then `LEVEL {level}  •  BOSS` else "BOSS", Font = Theme.Heavy, TextSize = 16, TextColor3 = Theme.Red, TextStrokeTransparency = 0.4, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 22), ZIndex = 9, Parent = card })
	tween(card, 0.35, { Position = UDim2.fromScale(0.5, 0.3) }, Enum.EasingStyle.Quart)
	task.delay(2.3, function()
		tween(card, 0.3, { Position = UDim2.fromScale(1.6, 0.3) }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
		task.delay(0.35, card.Destroy, card)
	end)
end

local function reward(data)
	EffectsController.sound("Chime", 0.8)
	-- a map or the Portal Keystone gets a line of its own under the loot, so the panel is taller
	local extra = if data.keystone then 44 elseif data.map then 24 else 0
	local frame = popup(UDim2.fromScale(0.5, 0.4), Vector2.new(0.5, 0.5), UDim2.fromOffset(440, 230 + extra), 9)
	text({ Text = if data.keystone then "WORLD 1 COMPLETE" elseif data.promoted then `PROMOTED TO RANK {data.promoted}` elseif data.dungeon then "DUNGEON CLEARED" else "CONTRACT COMPLETE", Font = Theme.Title, TextSize = 32, TextColor3 = Theme.Gold, Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 46), ZIndex = 26, Parent = frame })
	text({ Text = data.title, TextSize = 15, TextColor3 = Theme.Muted, Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, 20), ZIndex = 26, Parent = frame })
	local amounts = text({ Text = "", Font = Theme.Heavy, TextSize = 24, Position = UDim2.fromOffset(0, 86), Size = UDim2.new(1, 0, 0, 34), ZIndex = 26, Parent = frame })
	task.spawn(function()
		for i = 1, 20 do
			amounts.Text = `+{math.floor(data.coin * i / 20)} coin     +{math.floor(data.reputation * i / 20)} ★`
			task.wait(0.04)
		end
	end)
	if data.loot then
		local got = {}
		for _, id in Swords.MaterialOrder do
			if data.loot[id] then
				table.insert(got, `{data.loot[id]} {Swords.Materials[id].Name}`)
			end
		end
		text({ Text = table.concat(got, "  •  "), TextSize = 13, TextColor3 = C(176, 222, 255), Position = UDim2.fromOffset(0, 150), Size = UDim2.new(1, 0, 0, 18), ZIndex = 26, Parent = frame })
	end
	if data.trophy then
		text({ Text = "New trophy: " .. DenConfig.Trophies[data.trophy].Name, TextSize = 15, Position = UDim2.fromOffset(0, 130), Size = UDim2.new(1, 0, 0, 20), ZIndex = 26, Parent = frame })
	end
	if data.map then
		local dungeon = (Contracts :: any)[data.map]
		text({ Text = `Map to {if dungeon then dungeon.Title else data.map} found`, Font = Theme.Bold, TextSize = 15, TextColor3 = C(236, 200, 120), Position = UDim2.fromOffset(0, 172), Size = UDim2.new(1, 0, 0, 20), ZIndex = 26, Parent = frame })
	end
	if data.keystone then
		text({ Text = "Portal Keystone claimed. Use it at the ruined Far Shore gate (World 2 is coming).", Font = Theme.Bold, TextSize = 14, TextColor3 = C(150, 220, 255), Position = UDim2.fromOffset(20, 172), Size = UDim2.new(1, -40, 0, 38), ZIndex = 26, Parent = frame })
	end
	selectFirst(button({ Text = "Continue", BackgroundColor3 = C(176, 118, 52), Size = UDim2.fromOffset(170, 40), Position = UDim2.new(0.5, -85, 1, -54), ZIndex = 26, Parent = frame }, function()
		GuiService.SelectedObject = nil
		frame:Destroy()
	end))
end

local function invite(data)
	EffectsController.sound("Chime", 0.5, 1.2)
	local frame = popup(UDim2.new(1, -16, 0.4, 0), Vector2.new(1, 0.5), UDim2.fromOffset(280, 118), 30)
	text({ Text = data.name .. " invited you to a party.", Size = UDim2.new(1, -20, 0, 54), Position = UDim2.fromOffset(10, 6), ZIndex = 26, Parent = frame })
	button({ Text = "Join", BackgroundColor3 = C(70, 130, 90), Size = UDim2.fromOffset(120, 38), Position = UDim2.fromOffset(14, 68), ZIndex = 26, Parent = frame }, function()
		send("Party", "accept", data.from)
		frame:Destroy()
	end)
	button({ Text = "Decline", BackgroundColor3 = C(100, 56, 68), Size = UDim2.fromOffset(120, 38), Position = UDim2.fromOffset(146, 68), ZIndex = 26, Parent = frame }, function()
		frame:Destroy()
	end)
end

-- Travel: fade to black, stay there until the server says you have arrived and the ground is
-- in, then fade back with the camera behind you. A few seconds at most, whatever happens.
local journey = 0
local function arrive()
	journey += 1
	local mine = journey
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { player.Character :: Instance }
		params.FilterType = Enum.RaycastFilterType.Exclude
		local until_ = os.clock() + 1.5
		while os.clock() < until_ and not Workspace:Raycast(root.Position, Vector3.new(0, -30, 0), params) do
			task.wait(0.1)
		end
		local head = root.Position + Vector3.new(0, 2, 0)
		camera.CFrame = CFrame.lookAt(head - root.CFrame.LookVector * 14 + Vector3.new(0, 5, 0), head)
		task.wait(0.15)
	end
	if mine == journey then
		tween(hud.fade, 0.5, { BackgroundTransparency = 1 })
		tween(hud.place, 0.3, { TextTransparency = 1 })
	end
end

local function fade(place: string?)
	journey += 1
	local mine = journey
	hud.place.Text = place or ""
	tween(hud.fade, 0.22, { BackgroundTransparency = 0 })
	tween(hud.place, 0.22, { TextTransparency = 0 })
	task.delay(6, function()
		if mine == journey then
			arrive()
		end
	end)
end

---------------------------------------------------------------- persistent HUD
-- The chapter maps: the real map screen lives in UI/MapView (zoom, pan, route, live arrow).
local function openMap(id: string)
	if profile and MapRoutes[id] then
		close()
		MapView.open(id, profile)
	end
end

-- The next checkpoint on a map's main route, or nil once the entrance is reached.
local function nextCheckpoint(id: string): any
	local info = MapRoutes[id]
	if not info or not profile then
		return nil
	end
	return info.route.checkpoints[MapRoutes.progress(id, info.route, profile) + 1]
end

-- Every map the profile holds, in chapter order.
local function ownedMaps(): { string }
	local list = {}
	if profile then
		for _, id in MapRoutes.Order do
			if MapRoutes.owned(id, profile) then
				table.insert(list, id)
			end
		end
	end
	return list
end

-- The map button: one map opens at once, several ask which.
local function openMaps()
	local owned = ownedMaps()
	if #owned == 1 then
		openMap(owned[1])
	elseif #owned > 1 then
		local list = window("Your maps", "Earned from the fourth contract of each chapter. Each one is yours to reopen.", 330)
		for i, id in owned do
			local info = MapRoutes[id]
			local r = row(list, 84, i)
			local done = if (Contracts :: any)[id] and profile.completed[id] then "  •  cleared" else ""
			text({ Text = info.title, Font = Theme.Bold, TextSize = 19, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -170, 0, 24), ZIndex = 13, Parent = r })
			local nextStop = nextCheckpoint(id)
			text({ Text = (if nextStop then `Next: {nextStop.label}` else "You have reached the entrance") .. done, TextSize = 13, TextColor3 = Theme.Muted, TextXAlignment = Left, Position = UDim2.fromOffset(16, 40), Size = UDim2.new(1, -170, 0, 20), ZIndex = 13, Parent = r })
			local b = button({ Text = "Open", BackgroundColor3 = C(176, 118, 52), Size = UDim2.fromOffset(110, 42), Position = UDim2.new(1, -124, 0.5, -21), ZIndex = 13, Parent = r }, function()
				openMap(id)
			end)
			if i == 1 then
				selectFirst(b)
			end
		end
	end
end

local function openShop(id: string)
	local shop = ShopConfig.Shops[id]
	if not profile or not shop then
		return
	end
	if id == "boutique" then
		-- keep your place in the list when it is redrawn after buying or mending
		local before = modal and modal:FindFirstChildWhichIsA("ScrollingFrame", true)
		local at = if hud.shopOpen == id and before then before.CanvasPosition else Vector2.zero
		WardrobeUI.open(window, row, profile, selectFirst)
		local stock = modal and modal:FindFirstChildWhichIsA("ScrollingFrame", true)
		if stock then
			trailRow(stock, 0) -- above the outfits
		end
		hud.shopOpen = id
		task.defer(function()
			local after = modal and modal:FindFirstChildWhichIsA("ScrollingFrame", true)
			if after then
				after.CanvasPosition = at
			end
		end)
		return
	end
	if id == "smith" then
		ForgeUI.open(window, row, profile, selectFirst)
		hud.shopOpen = id
		return
	end
	local list = window(shop.Name, `{shop.Keeper} at your service.  You have {profile.coin} coin.`, 500)
	for i, itemId in shop.Items do
		local item = ShopConfig.Items[itemId]
		local price = if item.Kind == "furniture" then DenConfig.Items[itemId].Price else item.Price
		local label, action = "Buy", "buy"
		local extra = ""
		local about = item.About
		if item.Kind == "map" and Maps.owned(item.Map, profile) then
			label, action = "Read", "read"
		elseif item.Kind == "map" and Maps.missing(item.Map, profile) then
			label, action = "Locked", ""
			about = `First finish {Maps.missing(item.Map, profile)}.`
		elseif (item.Kind == "armor" and profile.vest) or (item.Kind == "furniture" and profile.owned[itemId]) then
			label, action = "Owned", ""
		elseif item.Kind == "stack" then
			extra = `   (you have {profile[item.Field] or 0})`
		end
		local r = row(list, 62, i)
		text({ Text = item.Name .. extra, Font = Theme.Bold, TextSize = 17, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -250, 0, 22), ZIndex = 13, Parent = r })
		text({ Text = about, TextSize = 13, TextColor3 = Theme.Muted, TextXAlignment = Left, Position = UDim2.fromOffset(14, 33), Size = UDim2.new(1, -250, 0, 18), ZIndex = 13, Parent = r })
		text({ Text = if action == "buy" then `{price} coin` else "", Font = Theme.Bold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -224, 0, 20), Size = UDim2.fromOffset(90, 20), ZIndex = 13, Parent = r })
		local affordable = action ~= "buy" or profile.coin >= price
		local b = button({ Text = label, BackgroundColor3 = if action == "" then C(66, 62, 82) elseif action == "equip" then Theme.Raised elseif affordable then C(176, 118, 52) else C(110, 80, 70), Size = UDim2.fromOffset(112, 40), Position = UDim2.new(1, -122, 0.5, -20), ZIndex = 13, Parent = r }, function()
			if action == "" then
				return
			elseif action == "read" then
				openMap(item.Map)
				return
			end
			send("Shop", action, itemId)
		end)
		if i == 1 then
			selectFirst(b)
		end
	end
	hud.shopOpen = id
end

-- The menu: small round glass buttons with an icon and nothing else.
local function menuButton(parent: Instance, icon: string, name: string, order: number, onClick: () -> ()): TextButton
	-- full size on a phone, a little smaller where there is a mouse or a big screen
	local size = if camera.ViewportSize.Y < 500 then 58 else 50
	local b = make("TextButton", { Name = name, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(size, size), LayoutOrder = order, Parent = parent })
	Theme.glass(b)
	Icons.draw(icon, b, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.5, 0.5))
	b.Activated:Connect(function()
		Theme.click()
		onClick()
	end)
	return b
end

local function buildColumn()
	-- A phone hides Roblox's player list, so there the menu takes the top right corner. Bigger
	-- screens show the list there, so the menu starts the left column instead.
	local phone = UserInputService.TouchEnabled and camera.ViewportSize.Y < 500
	local column = make("Frame", { Name = "Column", Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(250, 420), BackgroundTransparency = 1, Parent = screen }, {
		make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	scaled(column)

	local menu = make("Frame", { Name = "Menu", Size = UDim2.fromOffset(420, 58), BackgroundTransparency = 1, LayoutOrder = 1, Parent = if phone then hud.top else column }, {
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = if phone then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left }),
	})
	if phone then
		menu.AnchorPoint = Vector2.new(1, 0.5)
		local function raise()
			menu.Position = UDim2.new(1, -8, 0, math.max(24, GuiService.TopbarInset.Min.Y + GuiService.TopbarInset.Height / 2))
		end
		raise()
		GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(raise)
		scaled(menu)
	end
	menuButton(menu, "party", "Party", 1, openParty)
	menuButton(menu, "travel", "Travel", 2, openTravel)
	menuButton(menu, "help", "Help", 3, openHelp)
	menuButton(menu, "gear", "Settings", 6, openSettings)
	-- on a pad, D-pad down opens Settings and B closes it (Select is Roblox's own)
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.DPadDown and not processed and not modal then
			openSettings()
		end
	end)
	hud.mapButton = menuButton(menu, "map", "Map", 4, openMaps)
	hud.mapButton.Visible = false
	hud.abandon = menuButton(menu, "flag", "Abandon", 5, function()
		send("Board", "abandon")
	end)
	hud.abandon.Visible = false

	hud.objective = shade({ Size = UDim2.fromOffset(250, 88), LayoutOrder = 3, Parent = column })
	make("Frame", { BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(10, 16), Size = UDim2.fromOffset(8, 8), Rotation = 45, Parent = hud.objective })
	hud.title = text({ Text = "Wickrest", Font = Theme.Title, TextSize = 19, TextColor3 = Theme.Gold, TextStrokeTransparency = 0.5, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Position = UDim2.fromOffset(22, 5), Size = UDim2.new(1, -28, 0, 22), Parent = hud.objective })
	hud.goal = text({ Name = "Goal", Text = "Visit the guild board and choose a contract.", TextSize = math.max(SMALL, 14), TextStrokeTransparency = 0.5, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(22, 29), Size = UDim2.new(1, -28, 0, 36), Parent = hud.objective })
	hud.distance = text({ Text = "", TextSize = SMALL, Font = Theme.Bold, TextColor3 = Theme.Blue, TextStrokeTransparency = 0.4, TextXAlignment = Left, Position = UDim2.fromOffset(22, 67), Size = UDim2.new(1, -28, 0, 14), Parent = hud.objective })
	local back, progress = bar(hud.objective, UDim2.new(0, 22, 1, -5), UDim2.new(1, -60, 0, 3), Theme.Blue)
	back.Visible = false
	hud.progressBack, hud.progress = back, progress

	ForgeUI.tracker(column, 4)

	hud.party = make("Frame", { Size = UDim2.fromOffset(210, 180), BackgroundTransparency = 1, LayoutOrder = 5, Parent = column }, {
		make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	hud.frames = {}
end

local function rebuildParty()
	for _, entry in hud.frames do
		entry.frame:Destroy()
	end
	table.clear(hud.frames)
	local order = 0
	for _, member in party.members do
		if member.userId ~= player.UserId then
			order += 1
			local frame = shade({ Size = UDim2.fromOffset(210, 38), LayoutOrder = order, Parent = hud.party })
			text({ Text = member.name .. (if member.userId == party.leader then " ★" else ""), Font = Theme.Bold, TextSize = 12, TextXAlignment = Left, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 15), Parent = frame })
			local _, health = bar(frame, UDim2.fromOffset(10, 24), UDim2.new(1, -20, 0, 8), Theme.Green)
			table.insert(hud.frames, { frame = frame, userId = member.userId, health = health })
		end
	end
end

local function buildTop()
	-- Compass strip: north is the marker road.
	-- It rides in Roblox's own top row, level with the menu buttons, so it takes none of the view.
	local compass = make("Frame", { Name = "Compass", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(300, 30), BackgroundTransparency = 1, Parent = hud.top })
	local function raise()
		compass.Position = UDim2.new(0.5, 0, 0, math.max(20, GuiService.TopbarInset.Min.Y + GuiService.TopbarInset.Height / 2))
	end
	raise()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(raise)
	compass.ClipsDescendants = true
	scaled(compass)
	make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(2, 7), BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, ZIndex = 3, Parent = compass })
	hud.compass = {}
	local function mark(label: string, color: Color3, size: number)
		return text({ Text = label, Font = Theme.Heavy, TextSize = size, TextColor3 = color, TextStrokeTransparency = 0.35, TextWrapped = false, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(40, 24), ZIndex = 2, Visible = false, Parent = compass })
	end
	for _, v in { { "N", 0 }, { "E", 90 }, { "S", 180 }, { "W", 270 }, { "·", 45 }, { "·", 135 }, { "·", 225 }, { "·", 315 } } do
		local label = mark(v[1], Theme.Cream, 16)
		if v[1] == "·" then
			label.TextStrokeTransparency = 1 -- outlined, a dot reads as a ring
		end
		table.insert(hud.compass, { label = label, bearing = v[2] })
	end
	table.insert(hud.compass, { label = mark("▲", Theme.Cream, 13), target = function()
		return Layout.Board
	end })
	table.insert(hud.compass, { label = mark("◆", Theme.Gold, 20), target = function()
		return if mission.active then mission.marker else player:GetAttribute("LostSpirit")
	end })
	-- A map points at the next checkpoint on its route (the server saves each one as you reach it).
	table.insert(hud.compass, { label = mark("?", C(236, 110, 96), 20), target = function()
		local id = if mission.active then nil else quarry()
		local stop = if id then nextCheckpoint(id) else nil
		return if stop then stop.position else nil
	end })

	hud.boss = shade({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(440, 54), Visible = false, Parent = screen }, true)
	scaled(hud.boss)
	hud.bossName = text({ Text = "", Font = Theme.Title, TextSize = 21, TextColor3 = Theme.Gold, TextStrokeTransparency = 0.4, Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, 24), Parent = hud.boss })
	local _, health = bar(hud.boss, UDim2.fromOffset(20, 30), UDim2.new(1, -40, 0, 9), Theme.Red)
	local _, guard = bar(hud.boss, UDim2.fromOffset(60, 44), UDim2.new(1, -120, 0, 3), Theme.Gold)
	hud.bossHealth, hud.bossGuard = health, guard

	hud.toasts = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.2, 0), Size = UDim2.fromOffset(460, 160), BackgroundTransparency = 1, ZIndex = 30, Parent = screen }, {
		make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
	})
	scaled(hud.toasts)
end

local function buildBottom()
	local touch = UserInputService.TouchEnabled
	-- On a phone the right third belongs to the buttons, so health sits left of centre and talk
	-- goes to the top of the screen.
	local holder = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(if touch then 0.37 else 0.5, 0, 1, -6), Size = UDim2.fromOffset(if touch then 230 else 320, 40), BackgroundTransparency = 1, Parent = screen })
	scaled(holder)
	hud.pips = {}
	for i = 1, 3 do
		hud.pips[i] = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (i - 2) * 16, 0, 8), Size = UDim2.fromOffset(if i == 3 then 9 else 7, if i == 3 then 9 else 7), Rotation = 45, BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = holder }, { Theme.stroke(Theme.Gold, 1.2, 0.3) })
	end
	local back, health = bar(holder, UDim2.fromOffset(0, 18), UDim2.new(1, 0, 0, 12), Theme.Green)
	hud.health = health
	hud.healthText = text({ Text = "100", Font = Theme.Bold, TextSize = SMALL, TextStrokeTransparency = 0.2, TextWrapped = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 14), ZIndex = 5, Parent = holder })
	hud.healthText.Position = UDim2.new(0.5, 0, 0, 24)
	-- your rank sits beside your health, with progress to the next one under the bar
	local medal = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, -8, 0, 24), Size = UDim2.fromOffset(30, 30), Parent = holder })
	Theme.glass(medal)
	hud.rankBadge = text({ Text = "E", Font = Theme.Title, TextSize = 22, TextColor3 = Theme.Gold, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = medal })
	local track, rep = bar(holder, UDim2.fromOffset(40, 34), UDim2.new(1, -80, 0, 2), Theme.Gold)
	track.BackgroundTransparency = 0.7
	local edge = track:FindFirstChildOfClass("UIStroke")
	if edge then
		edge:Destroy()
	end
	hud.rep = rep
	rep(0)
	-- the oath meter: blows fill it, and a full one turns your third blow into a burst
	local oathTrack, oath = bar(holder, UDim2.fromOffset(20, 40), UDim2.new(1, -40, 0, 4), Theme.Gold)
	oathTrack.BackgroundTransparency = 0.4
	hud.oath = oath
	hud.oathReady = text({ Text = "OATH BURST READY", Font = Theme.Heavy, TextSize = 13, TextColor3 = C(255, 220, 120), TextStrokeTransparency = 0.2, TextWrapped = false, Position = UDim2.fromOffset(0, -16), Size = UDim2.new(1, 0, 0, 16), Visible = false, Parent = holder })
	oath(0)
	local count = text({ Text = "", Font = Theme.Heavy, TextSize = 34, TextColor3 = C(255, 232, 150), TextStrokeTransparency = 0.1, TextWrapped = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.34, 0), Size = UDim2.fromOffset(220, 40), TextXAlignment = Enum.TextXAlignment.Right, Visible = false, Parent = screen })
	local pop = make("UIScale", { Parent = count })
	local hits, last = 0, 0
	EffectsController.onHit = function()
		hits = if os.clock() - last < 2.4 then hits + 1 else 1
		last = os.clock()
		if hits < 2 then
			count.Visible = false
			return
		end
		count.Text = `{hits} HITS!`
		count.TextColor3 = if hits >= 20 then C(255, 130, 90) elseif hits >= 10 then C(255, 186, 90) else C(255, 232, 150)
		count.Visible = true
		pop.Scale = 1.5
		tween(pop, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(2.4, function()
			if os.clock() - last >= 2.35 then
				count.Visible = false
			end
		end)
	end

	local frame = AbilityBar.create(screen, {
		attack = InputController.attack, dodge = InputController.dodge, reed = InputController.reed,
		ash = InputController.ash, spirit = InputController.spirit, sprint = InputController.sprint, tonic = InputController.tonic,
	}, InputController.cooldown)
	scaled(frame)
	InputController.onPress = AbilityBar.press

	-- Talk is words on a soft shadow: a name, a line, and a tap to move on.
	hud.dialogue = shade({ AnchorPoint = Vector2.new(0.5, if touch then 0 else 1), Position = if touch then UDim2.new(0.5, 0, 0, 2) else UDim2.new(0.5, 0, 1, -70), Size = UDim2.fromOffset(if touch then 370 else 600, if touch then 94 else 76), Visible = false, ZIndex = 8, Parent = screen }, true)
	scaled(hud.dialogue)
	hud.speaker = text({ Text = "", Font = Theme.Title, TextSize = 19, TextColor3 = Theme.Gold, TextStrokeTransparency = 0.3, Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 20), ZIndex = 9, Parent = hud.dialogue })
	hud.line = text({ Text = "", TextSize = 16, TextStrokeTransparency = 0.3, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(if touch then 14 else 30, 26), Size = UDim2.new(1, if touch then -28 else -60, 1, -32), ZIndex = 9, Parent = hud.dialogue })
	make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(6, 6), Rotation = 45, BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, ZIndex = 9, Parent = hud.dialogue })
	make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 11, Parent = hud.dialogue }).Activated:Connect(nextLine)
end

-- A waypoint that floats over its target, or clings to the screen edge when it is out of view.
local function waypoint(symbol: string, color: Color3)
	local holder = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(90, 48), BackgroundTransparency = 1, Visible = false, ZIndex = 1, Parent = hud.world })
	text({ Text = symbol, Font = Theme.Heavy, TextSize = 26, TextColor3 = color, TextStrokeTransparency = 0.2, Size = UDim2.new(1, 0, 0, 28), Parent = holder })
	local distance = text({ Text = "", Font = Theme.Bold, TextSize = SMALL, TextStrokeTransparency = 0.3, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 16), Parent = holder })
	return { holder = holder, distance = distance }
end

local function placeWaypoint(mark, root: BasePart?, target: Vector3?): number?
	if not target or not root then
		mark.holder.Visible = false
		return nil
	end
	local distance = (root.Position - target).Magnitude
	mark.holder.Visible = distance > 10
	mark.distance.Text = `{math.floor(distance)} m`
	local view = camera.ViewportSize
	local point, onScreen = camera:WorldToViewportPoint(target + Vector3.new(0, 6, 0))
	local x, y = point.X, point.Y
	if not onScreen or x < 40 or x > view.X - 40 or y < 80 or y > view.Y - 80 then
		-- Point toward it from the middle of the screen.
		local relative = camera.CFrame:PointToObjectSpace(target)
		local direction = Vector2.new(relative.X, -relative.Y)
		if direction.Magnitude < 0.01 then
			direction = Vector2.new(0, 1)
		end
		direction = direction.Unit
		local reach = math.min((view.X / 2 - 70) / math.max(math.abs(direction.X), 0.001), (view.Y / 2 - 120) / math.max(math.abs(direction.Y), 0.001))
		x, y = view.X / 2 + direction.X * reach, view.Y / 2 + direction.Y * reach
	end
	mark.holder.Position = UDim2.fromOffset(x, y)
	return distance
end

local function build()
	local gui = player:WaitForChild("PlayerGui")
	screen = make("ScreenGui", { Name = "LanternHUD", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Parent = gui })
	hud.overlay = make("ScreenGui", { Name = "LanternOverlay", ResetOnSpawn = false, DisplayOrder = 30, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, Parent = gui })
	-- The top row beside Roblox's buttons, inside the notch.
	hud.top = make("ScreenGui", { Name = "LanternTop", ResetOnSpawn = false, DisplayOrder = 4, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, Parent = gui })
	-- Waypoints use raw viewport coordinates, so this layer ignores every inset.
	hud.world = make("ScreenGui", { Name = "LanternWaypoints", ResetOnSpawn = false, DisplayOrder = 4, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, Parent = gui })
	hud.fade = make("Frame", { BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Active = false, Parent = hud.overlay })
	hud.place = text({ Text = "", Font = Theme.Title, TextSize = 34, TextColor3 = Theme.Gold, TextTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = hud.fade })

	buildColumn()
	buildTop()
	buildBottom()
	hud.goalMark = waypoint("◆", Theme.Gold)
	hud.socketMark = waypoint("◎", C(255, 170, 80))
	hud.forgeMark = waypoint("⚒", C(176, 222, 255))
end

local function update()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if humanoid then
		hud.health(humanoid.Health / humanoid.MaxHealth)
		hud.healthText.Text = `{math.ceil(humanoid.Health)} / {math.floor(humanoid.MaxHealth)}`
	end

	local oath = (player:GetAttribute("Oath") or 0) / 100
	hud.oath(oath)
	hud.oathReady.Visible = oath >= 1 and math.sin(os.clock() * 7) > -0.6

	local combo = InputController.combo()
	for i, pip in hud.pips do
		pip.BackgroundColor3 = if i <= combo then Theme.Gold else Theme.Ink
	end

	for _, entry in hud.frames do
		local other = Players:GetPlayerByUserId(entry.userId)
		if other then
			entry.health((other:GetAttribute("Health") or 100) / (other:GetAttribute("MaxHealth") or 100))
		end
	end

	local boss = ActorController.boss()
	local showBoss = boss ~= nil and mission.active and boss:GetAttribute("State") ~= "kneel" and boss:GetAttribute("State") ~= "dead"
	hud.boss.Visible = showBoss
	if UserInputService.TouchEnabled then
		hud.dialogue.Position = UDim2.new(0.5, 0, 0, if showBoss then 48 else 2) -- talk goes under the boss bar
	end
	if showBoss and boss then
		local staggered = boss:GetAttribute("State") == "staggered"
		local name = boss:GetAttribute("DisplayName")
		local level = boss:GetAttribute("Level")
		local title = if level then `{name} • Lv. {level}` else name
		if boss:GetAttribute("Enraged") then
			title ..= "  •  LAST STAND"
		end
		hud.bossName.Text = if staggered then `{title}  •  STAGGERED` else title
		if hud.announced ~= boss then
			hud.announced = boss
			bossCard(name, level)
		end
		hud.bossHealth(boss:GetAttribute("Health") / boss:GetAttribute("MaxHealth"))
		hud.bossGuard(if staggered then 0 else 1 - boss:GetAttribute("Stagger") / boss:GetAttribute("MaxStagger"))
	end

	-- Compass
	local look = camera.CFrame.LookVector
	local heading = math.deg(math.atan2(look.X, -look.Z))
	for _, mark in hud.compass do
		local bearing = mark.bearing
		if mark.target then
			local target = mark.target()
			if target and root then
				local delta = target - root.Position
				bearing = math.deg(math.atan2(delta.X, -delta.Z))
			end
		end
		local difference = if bearing then (bearing - heading + 180) % 360 - 180 else 999
		mark.label.Visible = math.abs(difference) <= 95
		if mark.label.Visible then
			mark.label.Position = UDim2.new(0.5, difference / 95 * 168, 0.5, 0)
		end
	end

	local socket = if mission.active then mission.socket else nil
	placeWaypoint(hud.socketMark, root, socket)
	local lost = player:GetAttribute("LostSpirit") :: Vector3?
	if not mission.active then
		hud.title.Text = if lost then "Your lost spirit" else "Wickrest"
		hud.goal.Text = if lost then "Something is calling to you from Rainwood, west of town. Follow it." else "Visit the guild board and choose a contract."
		if not lost and profile and profile.routes and profile.routes.keystone then
			hud.title.Text = "World 1 complete"
			hud.goal.Text = "The Portal Keystone is yours. Carry it to the ruined gate on the Far Shore."
		end
		local id = quarry()
		if id and not lost and root then
			local stop = nextCheckpoint(id)
			hud.title.Text = (MapRoutes :: any)[id].title
			hud.goal.Text = if stop then `Next: {stop.label}. {stop.hint or ""}` else "You have reached the entrance. The door is yours."
		end
	end
	hud.mapButton.Visible = #ownedMaps() > 0
	local night = Workspace:GetAttribute("LanternNight")
	if night and not mission.active and player:GetAttribute("Area") == "town" then
		hud.title.Text = "Lantern Night"
		hud.goal.Text = night
	end
	AbilityBar.sprinting(InputController.sprinting())

	-- Name each region as you walk into it.
	local region = if root and player:GetAttribute("Area") == "town" then Layout.regionAt(root.Position) else ""
	if region ~= "" and region ~= hud.regionName then
		if hud.regionName then
			UIController.banner(region)
		end
		hud.regionName = region
	end

	local marker = if not mission.active then lost elseif mission.marker ~= socket then mission.marker else nil
	local distance = placeWaypoint(hud.goalMark, root, marker)
	hud.distance.Text = if distance and distance > 10 then `◆ {math.floor(distance)} m away` else ""

	local forging = if profile and root and not mission.active and player:GetAttribute("Area") == "town" then ForgeUI.target(profile, root) else nil
	placeWaypoint(hud.forgeMark, root, forging)

	-- Point at the button the step is asking for.
	AbilityBar.hint(if socket and root and (root.Position - socket).Magnitude < 22 then "spirit" else nil)
end

function UIController.start()
	build()
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Health, false)
	UIController.refreshScale()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(UIController.refreshScale)

	local function count()
	end
	Players.PlayerAdded:Connect(count)
	Players.PlayerRemoving:Connect(function()
		task.defer(count)
	end)
	count()

	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB and modal then
			close()
		end
	end)

	Remotes.get("Profile").OnClientEvent:Connect(function(data)
		profile = data
		MapView.update(data)
		if hud.trailPaint then
			hud.trailPaint()
		end
		player:SetAttribute("ProfileReady", true) -- the loading screen waits for this
		hud.rankBadge.Text = data.rank
		local done, total, nextRank = rankProgress(data)
		hud.rep(done / total)
		InputController.tonics = data.tonics or 0
		InputController.outfitSpeed(Outfits.stats(data).speed)
		AbilityBar.count("tonic", InputController.tonics)
		ForgeUI.update(data)
		if hud.denOpen and modal then
			openDen()
		elseif hud.shopOpen and modal then
			openShop(hud.shopOpen)
		end
	end)
	Remotes.get("PartyState").OnClientEvent:Connect(function(data)
		party = data
		rebuildParty()
		UIController.toast(if #data.members > 0 then `Party: {#data.members} adventurers` else "You are no longer in a party.")
	end)
	Remotes.get("MissionState").OnClientEvent:Connect(function(data)
		local changed = data.active and data.text ~= mission.text
		mission = data
		hud.abandon.Visible = data.active
		if data.active then
			hud.title.Text = data.title
			hud.goal.Text = data.text
		end
		hud.progressBack.Visible = data.active and data.progress ~= nil
		hud.progress(data.progress or 0)
		if changed then
			EffectsController.sound("Chime", 0.25, 1.6)
			hud.goal.TextColor3 = Theme.Gold
			tween(hud.goal, 1.4, { TextColor3 = Theme.Cream }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		end
	end)
	Remotes.get("Fx").OnClientEvent:Connect(function(data)
		if data.kind == "toast" then
			UIController.toast(data.text)
		elseif data.kind == "dialogue" then
			say(data.lines)
		elseif data.kind == "reward" then
			reward(data)
		elseif data.kind == "board" then
			openBoard(data.contracts, data.bounties)
		elseif data.kind == "bounties" then
			-- redraw the open board where you left it
			if hud.board and hud.board.list:IsDescendantOf(screen) then
				local at = hud.board.list.CanvasPosition
				openBoard(hud.board.contracts, data.bounties)
				local list = hud.board.list
				task.defer(function()
					list.CanvasPosition = at
				end)
			end
		elseif data.kind == "bounty" then
			UIController.toast(`Bounty complete: {data.title}.  +{data.coin} coin, +{data.reputation} reputation`)
			EffectsController.sound("Victory", 0.7)
		elseif data.kind == "den" then
			openDen()
		elseif data.kind == "shop" then
			openShop(data.shop)
		elseif data.kind == "map" then
			openMap(data.map)
		elseif data.kind == "party" then
			openParty()
		elseif data.kind == "spiritPicker" then
			openPicker()
		elseif data.kind == "invite" then
			invite(data)
		elseif data.kind == "fade" then
			close()
			fade(data.place)
		elseif data.kind == "arrived" then
			task.spawn(arrive)
		end
	end)

	EffectsController.onGathered = ForgeUI.emptied
	EffectsController.onForged = function(id: string)
		local info = Swords.get(id)
		UIController.banner(info.name)
		UIController.toast(`{info.name} is yours. {info.powerText}`)
	end

	RunService.RenderStepped:Connect(update)
end

return UIController
