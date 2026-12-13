-- The HUD: adventurer card, quest tracker, party frames, compass, boss and health bars, combat
-- buttons, dialogue, guild windows, rewards and waypoints.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared.Config.Contracts)
local DenConfig = require(Shared.Config.Den)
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
local ActorController = require(script.Parent.ActorController)
local InputController = require(script.Parent.InputController)
local EffectsController = require(script.Parent.EffectsController)

local make, panel, text, tween, button = Theme.make, Theme.panel, Theme.text, Theme.tween, Theme.button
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
	local factor = math.clamp(math.min(view.X / 1180, view.Y / 660), 0.56, 1.15)
	for i = #scales, 1, -1 do
		if scales[i].Parent then
			scales[i].Scale = factor
		else
			table.remove(scales, i)
		end
	end
end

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

local KIND_COLOR = { rain = C(70, 130, 190), marker = C(80, 150, 100), warden = C(180, 70, 70) }

local function openBoard(contracts)
	local rank = profile and profile.rank or "E"
	local list = window("Guild contracts", `Your rank: {rank}. Each squad gets its own path, so nobody has to wait.`, 500)
	-- What stands between you and the next rank.
	local step = Ranks.Ladder[rank]
	if step then
		local path = row(list, 34 + #step.needs * 20, 0)
		text({ Text = `Your path to rank {step.next}`, Font = Theme.Bold, TextSize = 15, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -20, 0, 20), ZIndex = 13, Parent = path })
		for i, id in step.needs do
			local info = (Contracts :: any)[id]
			local done = profile ~= nil and profile.completed[id] ~= nil
			local note = if info.Dungeon then `dungeon, {info.Where}` else "guild contract"
			text({ Text = `{if done then "✓" else "○"}  {info.Title}   ({note})`, TextSize = 13, TextColor3 = if done then C(150, 220, 140) else Theme.Cream, TextXAlignment = Left, Position = UDim2.fromOffset(18, 8 + i * 20), Size = UDim2.new(1, -24, 0, 18), ZIndex = 13, Parent = path })
		end
	end
	for i, info in contracts do
		local r = row(list, 116, i)
		make("Frame", { BackgroundColor3 = KIND_COLOR[info.id] or Theme.Raised, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 10), Size = UDim2.new(0, 6, 1, -20), ZIndex = 13, Parent = r }, { Theme.corner() })
		text({ Text = info.title, Font = Theme.Bold, TextSize = 19, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(24, 8), Size = UDim2.new(1, -160, 0, 22), ZIndex = 13, Parent = r })
		text({ Text = `{info.kind}{if info.done then "  •  completed" else ""}`, TextSize = 12, TextColor3 = Theme.Muted, TextXAlignment = Left, Position = UDim2.fromOffset(24, 32), Size = UDim2.new(1, -160, 0, 16), ZIndex = 13, Parent = r })
		text({ Text = if info.locked then info.why else info.summary, TextSize = 14, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(24, 52), Size = UDim2.new(1, -170, 0, 36), ZIndex = 13, Parent = r })
		local coin = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 90), Size = UDim2.fromOffset(16, 16), ZIndex = 13, Parent = r })
		Icons.draw("coin", coin, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
		text({ Text = `{info.coin} coin    ★ {info.reputation} reputation`, TextSize = 13, TextXAlignment = Left, Position = UDim2.fromOffset(46, 89), Size = UDim2.new(1, -180, 0, 18), ZIndex = 13, Parent = r })
		local available = not info.locked
		local b = button({ Text = if info.locked then "Locked" elseif info.done then "Replay" else "Accept", BackgroundColor3 = if available then C(176, 118, 52) else C(66, 62, 82), Size = UDim2.fromOffset(120, 46), Position = UDim2.new(1, -134, 0.5, -23), ZIndex = 13, Parent = r }, function()
			if available then
				send("Board", "accept", info.id)
				close()
			end
		end)
		if i == 1 then
			selectFirst(b)
		end
	end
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
	local lines = {
		{ "Attack", "Click or F  •  three-hit combo, the third hits hardest" },
		{ "Dodge", "Shift  •  brief invulnerability, use it on the red marks" },
		{ "Reed Step", "R  •  a dash that cuts through enemies" },
		{ "Ash Arc", "T  •  wide burning sweep, double damage on staggered foes" },
		{ "Spirit", "Q  •  light a glowing ring with your spirit" },
		{ "Pings", "Z follow  •  X danger  •  C light here" },
		{ "Interact", "Hold E at boards, lanterns and people" },
		{ "Sprint", "V  •  run; the valley is big" },
		{ "Contracts", "Take one at the board, then walk to its gate out in the region" },
		{ "Ranks", "Finish your guild work, then your rank's dungeon. The board lists both" },
		{ "Wards", "Blue walls open as you progress. Each says what it needs" },
		{ "Travel", "Relight great lanterns, then travel from the Travel button" },
		{ "Shops", "The smithy forges swords; Wickrest Goods sells tonics and treats" },
		{ "Tonic", "H  •  drink to restore half your health" },
		{ "Your den", "Rest, feed and play with your spirit beside your cottage" },
		{ "Safety", "Nothing can attack you inside the village" },
		{ "Practice", "Take any sword off the racks in the training grounds and try it on the dummies" },
		{ "Forging", "Ask Brann for a sword, gather what he names, then forge it at the smithy" },
		{ "Phones", "Use the round buttons at the bottom right" },
	}
	for i, line in lines do
		local r = row(list, 36, i)
		text({ Text = line[1], Font = Theme.Bold, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0, 100, 1, 0), ZIndex = 13, Parent = r })
		text({ Text = line[2], TextSize = 14, TextXAlignment = Left, Position = UDim2.fromOffset(120, 0), Size = UDim2.new(1, -128, 1, 0), ZIndex = 13, Parent = r })
	end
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
	local frame = panel({ Size = UDim2.fromOffset(460, 42), ZIndex = 30, Parent = hud.toasts })
	local label = text({ Text = message, Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0), ZIndex = 31, Parent = frame })
	task.delay(3, function()
		tween(frame, 0.3, { BackgroundTransparency = 1 })
		tween(label, 0.3, { TextTransparency = 1 })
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
	hud.initial.Text = string.sub(line[1], 1, 1)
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
local function say(lines)
	table.clear(queue)
	for _, line in lines do
		table.insert(queue, line)
	end
	nextLine()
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

local function reward(data)
	EffectsController.sound("Chime", 0.8)
	local frame = popup(UDim2.fromScale(0.5, 0.4), Vector2.new(0.5, 0.5), UDim2.fromOffset(440, 230), 9)
	text({ Text = if data.promoted then `PROMOTED TO RANK {data.promoted}` elseif data.dungeon then "DUNGEON CLEARED" else "CONTRACT COMPLETE", Font = Theme.Title, TextSize = 32, TextColor3 = Theme.Gold, Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 46), ZIndex = 26, Parent = frame })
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

local function fade()
	hud.fade.BackgroundTransparency = 0
	task.delay(0.55, function()
		tween(hud.fade, 0.45, { BackgroundTransparency = 1 })
	end)
end

---------------------------------------------------------------- persistent HUD
local function openShop(id: string)
	local shop = ShopConfig.Shops[id]
	if not profile or not shop then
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
		if (item.Kind == "armor" and profile.vest) or (item.Kind == "furniture" and profile.owned[itemId]) then
			label, action = "Owned", ""
		elseif item.Kind == "stack" then
			extra = `   (you have {profile[item.Field] or 0})`
		end
		local r = row(list, 62, i)
		text({ Text = item.Name .. extra, Font = Theme.Bold, TextSize = 17, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -250, 0, 22), ZIndex = 13, Parent = r })
		text({ Text = item.About, TextSize = 13, TextColor3 = Theme.Muted, TextXAlignment = Left, Position = UDim2.fromOffset(14, 33), Size = UDim2.new(1, -250, 0, 18), ZIndex = 13, Parent = r })
		text({ Text = if action == "buy" then `{price} coin` else "", Font = Theme.Bold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -224, 0, 20), Size = UDim2.fromOffset(90, 20), ZIndex = 13, Parent = r })
		local affordable = action ~= "buy" or profile.coin >= price
		local b = button({ Text = label, BackgroundColor3 = if action == "" then C(66, 62, 82) elseif action == "equip" then Theme.Raised elseif affordable then C(176, 118, 52) else C(110, 80, 70), Size = UDim2.fromOffset(112, 40), Position = UDim2.new(1, -122, 0.5, -20), ZIndex = 13, Parent = r }, function()
			if action == "" then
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

local function buildCard(column: Instance)
	local card = panel({ Size = UDim2.fromOffset(250, 74), LayoutOrder = 1, Parent = column })
	local medal = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(38, 37), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = card }, {
		Theme.corner(), Theme.gradient(Theme.Gold, Theme.GoldDeep), Theme.stroke(Theme.Ink, 3, 0),
	})
	hud.rankBadge = text({ Text = "E", Font = Theme.Title, TextSize = 34, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = medal })
	text({ Text = player.DisplayName, Font = Theme.Bold, TextSize = 15, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Position = UDim2.fromOffset(74, 8), Size = UDim2.fromOffset(166, 18), Parent = card })
	hud.rank = text({ Text = "Rank E adventurer", TextSize = 12, TextColor3 = Theme.Muted, TextXAlignment = Left, Position = UDim2.fromOffset(74, 27), Size = UDim2.fromOffset(166, 14), Parent = card })
	local _, rep = bar(card, UDim2.fromOffset(74, 45), UDim2.fromOffset(100, 8), Theme.Gold)
	hud.rep = rep
	rep(0)
	local coin = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(74, 56), Size = UDim2.fromOffset(13, 13), Parent = card })
	Icons.draw("coin", coin, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
	hud.coin = text({ Text = "0", Font = Theme.Bold, TextSize = 13, TextXAlignment = Left, Position = UDim2.fromOffset(92, 55), Size = UDim2.fromOffset(90, 15), Parent = card })
	hud.people = text({ Text = "1/12", TextSize = 11, TextColor3 = Theme.Muted, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(180, 56), Size = UDim2.fromOffset(60, 14), Parent = card })
end

local function menuButton(parent: Instance, icon: string, label: string, color: Color3, order: number, onClick: () -> ()): TextButton
	local b = button({ Name = label, Text = "", BackgroundColor3 = color, Size = UDim2.fromOffset(56, 50), LayoutOrder = order, Parent = parent }, onClick)
	Icons.draw(icon, b, UDim2.fromOffset(24, 24), UDim2.fromScale(0.5, 0.4))
	text({ Text = label, TextSize = 10, Font = Theme.Bold, Position = UDim2.new(0, 0, 1, -15), Size = UDim2.new(1, 0, 0, 12), ZIndex = 3, Parent = b })
	return b
end

local function buildColumn()
	local column = make("Frame", { Name = "Column", Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(250, 460), BackgroundTransparency = 1, Parent = screen }, {
		make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	scaled(column)
	buildCard(column)

	local menu = make("Frame", { Size = UDim2.fromOffset(250, 50), BackgroundTransparency = 1, LayoutOrder = 2, Parent = column }, {
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	menuButton(menu, "party", "Party", Theme.Raised, 1, openParty)
	menuButton(menu, "travel", "Travel", Theme.Raised, 2, openTravel)
	menuButton(menu, "help", "Help", Theme.Raised, 3, openHelp)
	hud.abandon = menuButton(menu, "flag", "Abandon", C(120, 54, 66), 4, function()
		send("Board", "abandon")
	end)
	hud.abandon.Visible = false

	hud.objective = panel({ Size = UDim2.fromOffset(250, 104), LayoutOrder = 3, Parent = column })
	make("Frame", { BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 10), Size = UDim2.new(0, 4, 1, -20), Parent = hud.objective }, { Theme.corner() })
	hud.title = text({ Text = "Wickrest", Font = Theme.Title, TextSize = 20, TextColor3 = Theme.Gold, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Position = UDim2.fromOffset(20, 7), Size = UDim2.new(1, -28, 0, 22), Parent = hud.objective })
	hud.goal = text({ Name = "Goal", Text = "Visit the guild board and choose a contract.", TextSize = 14, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(20, 32), Size = UDim2.new(1, -28, 0, 52), Parent = hud.objective })
	hud.distance = text({ Text = "", TextSize = 12, Font = Theme.Bold, TextColor3 = Theme.Blue, TextXAlignment = Left, Position = UDim2.fromOffset(20, 85), Size = UDim2.new(1, -28, 0, 14), Parent = hud.objective })
	local back, progress = bar(hud.objective, UDim2.new(0, 20, 1, -9), UDim2.new(1, -30, 0, 5), Theme.Blue)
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
			local frame = panel({ Size = UDim2.fromOffset(210, 38), LayoutOrder = order, Radius = 8, Parent = hud.party })
			text({ Text = member.name .. (if member.userId == party.leader then " ★" else ""), Font = Theme.Bold, TextSize = 12, TextXAlignment = Left, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 15), Parent = frame })
			local _, health = bar(frame, UDim2.fromOffset(10, 24), UDim2.new(1, -20, 0, 8), Theme.Green)
			table.insert(hud.frames, { frame = frame, userId = member.userId, health = health })
		end
	end
end

local function buildTop()
	-- Compass strip: north is the marker road.
	local compass = panel({ Name = "Compass", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(360, 30), Radius = 15, Parent = screen })
	compass.ClipsDescendants = true
	scaled(compass)
	make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(2, 7), BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, ZIndex = 3, Parent = compass })
	hud.compass = {}
	local function mark(label: string, color: Color3, size: number)
		return text({ Text = label, Font = Theme.Heavy, TextSize = size, TextColor3 = color, TextWrapped = false, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(40, 24), ZIndex = 2, Visible = false, Parent = compass })
	end
	for _, v in { { "N", 0 }, { "E", 90 }, { "S", 180 }, { "W", 270 }, { "·", 45 }, { "·", 135 }, { "·", 225 }, { "·", 315 } } do
		table.insert(hud.compass, { label = mark(v[1], Theme.Muted, 14), bearing = v[2] })
	end
	table.insert(hud.compass, { label = mark("▲", Theme.Cream, 13), target = function()
		return Layout.Board
	end })
	table.insert(hud.compass, { label = mark("◆", Theme.Gold, 20), target = function()
		return if mission.active then mission.marker else player:GetAttribute("LostSpirit")
	end })

	hud.boss = panel({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 46), Size = UDim2.fromOffset(460, 62), Visible = false, Parent = screen })
	scaled(hud.boss)
	hud.bossName = text({ Text = "Warden Orin", Font = Theme.Title, TextSize = 21, TextColor3 = Theme.Gold, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 24), Parent = hud.boss })
	local _, health = bar(hud.boss, UDim2.fromOffset(16, 32), UDim2.new(1, -32, 0, 13), Theme.Red)
	local _, guard = bar(hud.boss, UDim2.fromOffset(16, 50), UDim2.new(1, -32, 0, 5), Theme.Gold)
	hud.bossHealth, hud.bossGuard = health, guard

	hud.toasts = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.2, 0), Size = UDim2.fromOffset(460, 160), BackgroundTransparency = 1, ZIndex = 30, Parent = screen }, {
		make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
	})
	scaled(hud.toasts)
end

local function buildBottom()
	local touch = UserInputService.TouchEnabled
	local holder = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(340, 44), BackgroundTransparency = 1, Parent = screen })
	scaled(holder)
	hud.pips = {}
	for i = 1, 3 do
		hud.pips[i] = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (i - 2) * 22, 0, 6), Size = UDim2.fromOffset(if i == 3 then 12 else 9, if i == 3 then 12 else 9), Rotation = 45, BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = holder }, { Theme.stroke(Theme.Gold, 1.5, 0.3) })
	end
	local back, health = bar(holder, UDim2.fromOffset(0, 18), UDim2.new(1, 0, 0, 22), Theme.Green)
	hud.health = health
	hud.healthText = text({ Text = "100", Font = Theme.Heavy, TextSize = 13, TextStrokeTransparency = 0.4, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = back })

	local frame = AbilityBar.create(screen, {
		attack = InputController.attack, dodge = InputController.dodge, reed = InputController.reed,
		ash = InputController.ash, spirit = InputController.spirit, sprint = InputController.sprint, tonic = InputController.tonic,
	}, InputController.cooldown)
	scaled(frame)
	InputController.onPress = AbilityBar.press

	hud.dialogue = panel({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, if touch then -40 else 0, 1, -66), Size = UDim2.fromOffset(540, 104), Visible = false, ZIndex = 8, Radius = 14, Parent = screen })
	scaled(hud.dialogue)
	local portrait = make("Frame", { Position = UDim2.fromOffset(14, 16), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 9, Parent = hud.dialogue }, {
		Theme.corner(), Theme.gradient(Theme.Raised, Theme.Ink), Theme.stroke(Theme.Gold, 2, 0.2),
	})
	hud.initial = text({ Text = "", Font = Theme.Title, TextSize = 32, TextColor3 = Theme.Gold, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = portrait })
	hud.speaker = text({ Text = "", Font = Theme.Bold, TextSize = 15, TextColor3 = Theme.Gold, TextXAlignment = Left, Position = UDim2.fromOffset(84, 10), Size = UDim2.new(1, -100, 0, 20), ZIndex = 9, Parent = hud.dialogue })
	hud.line = text({ Text = "", TextSize = 16, TextXAlignment = Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(84, 34), Size = UDim2.new(1, -100, 0, 60), ZIndex = 9, Parent = hud.dialogue })
	text({ Text = "tap >", TextSize = 11, TextColor3 = Theme.Muted, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -4), Size = UDim2.fromOffset(40, 12), ZIndex = 9, Parent = hud.dialogue })
	make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 11, Parent = hud.dialogue }).Activated:Connect(nextLine)
end

-- A waypoint that floats over its target, or clings to the screen edge when it is out of view.
local function waypoint(symbol: string, color: Color3)
	local holder = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(90, 48), BackgroundTransparency = 1, Visible = false, ZIndex = 1, Parent = hud.world })
	text({ Text = symbol, Font = Theme.Heavy, TextSize = 26, TextColor3 = color, TextStrokeTransparency = 0.2, Size = UDim2.new(1, 0, 0, 28), Parent = holder })
	local distance = text({ Text = "", Font = Theme.Bold, TextSize = 12, TextStrokeTransparency = 0.3, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 16), Parent = holder })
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

local function titleCard()
	local card = make("Frame", { BackgroundColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 40, Parent = hud.overlay })
	local name = text({ Text = "LANTERN OATH", Font = Theme.Title, TextSize = 58, TextColor3 = Theme.Gold, Size = UDim2.fromScale(1, 1), ZIndex = 41, Parent = card })
	local sub = text({ Text = "Chapter 1  •  The Scattered Lights", TextSize = 18, TextColor3 = Theme.Muted, Position = UDim2.fromScale(0, 0.09), Size = UDim2.fromScale(1, 1), ZIndex = 41, Parent = card })
	task.delay(1.8, function()
		tween(card, 1.1, { BackgroundTransparency = 1 })
		tween(name, 1.1, { TextTransparency = 1 })
		tween(sub, 1.1, { TextTransparency = 1 })
		task.wait(1.2)
		card:Destroy()
	end)
end

local function build()
	local gui = player:WaitForChild("PlayerGui")
	screen = make("ScreenGui", { Name = "LanternHUD", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Parent = gui })
	hud.overlay = make("ScreenGui", { Name = "LanternOverlay", ResetOnSpawn = false, DisplayOrder = 30, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, Parent = gui })
	-- Waypoints use raw viewport coordinates, so this layer ignores every inset.
	hud.world = make("ScreenGui", { Name = "LanternWaypoints", ResetOnSpawn = false, DisplayOrder = 4, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, Parent = gui })
	hud.fade = make("Frame", { BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Active = false, Parent = hud.overlay })

	buildColumn()
	buildTop()
	buildBottom()
	hud.goalMark = waypoint("◆", Theme.Gold)
	hud.socketMark = waypoint("◎", C(255, 170, 80))
	hud.forgeMark = waypoint("⚒", C(176, 222, 255))
	titleCard()
end

local function update()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if humanoid then
		hud.health(humanoid.Health / humanoid.MaxHealth)
		hud.healthText.Text = `{math.ceil(humanoid.Health)} / {math.floor(humanoid.MaxHealth)}`
	end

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
	if showBoss and boss then
		local staggered = boss:GetAttribute("State") == "staggered"
		local name = boss:GetAttribute("DisplayName")
		hud.bossName.Text = if staggered then `{name}  •  STAGGERED` else name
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
	end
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
		hud.people.Text = `{#Players:GetPlayers()}/12`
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
		hud.rankBadge.Text = data.rank
		local done, total, nextRank = rankProgress(data)
		hud.rank.Text = if nextRank then `Rank {data.rank}  •  {done}/{total} to {nextRank}` else `Rank {data.rank}  •  {data.reputation} reputation`
		hud.rep(done / total)
		hud.coin.Text = tostring(data.coin)
		InputController.tonics = data.tonics or 0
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
			openBoard(data.contracts)
		elseif data.kind == "den" then
			openDen()
		elseif data.kind == "shop" then
			openShop(data.shop)
		elseif data.kind == "party" then
			openParty()
		elseif data.kind == "spiritPicker" then
			openPicker()
		elseif data.kind == "invite" then
			invite(data)
		elseif data.kind == "fade" then
			close()
			fade()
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
