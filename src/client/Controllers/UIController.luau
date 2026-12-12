-- The whole HUD: objective, health, abilities (mouse, keys and touch), dialogue, contract
-- board, party, den, rewards and waypoints.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DenConfig = require(Shared.Config.Den)
local Remotes = require(Shared.Remotes)
local ActorController = require(script.Parent.ActorController)
local InputController = require(script.Parent.InputController)
local EffectsController = require(script.Parent.EffectsController)

local UIController = {}

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local C = Color3.fromRGB
local INK, PANEL, GOLD, CREAM, MUTED = C(20, 18, 32), C(34, 31, 52), C(240, 196, 104), C(244, 236, 218), C(160, 154, 180)

local profile: any = nil
local party: any = { members = {} }
local mission: any = { active = false }
local scales: { UIScale } = {}

local function make(class: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	inst.Parent = props.Parent
	return inst
end

local function corner(radius: number)
	return make("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function stroke(color: Color3, thickness: number?)
	return make("UIStroke", { Color = color, Thickness = thickness or 1.5, Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function panel(props)
	props.BackgroundColor3 = props.BackgroundColor3 or PANEL
	props.BackgroundTransparency = props.BackgroundTransparency or 0.12
	props.BorderSizePixel = 0
	local frame = make("Frame", props, { corner(10), stroke(GOLD) })
	local scale = make("UIScale", { Parent = frame })
	table.insert(scales, scale)
	return frame
end

local function text(props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.Gotham
	props.TextColor3 = props.TextColor3 or CREAM
	props.TextSize = props.TextSize or 16
	props.TextWrapped = true
	return make("TextLabel", props)
end

local function button(props, onClick: () -> ())
	props.BackgroundColor3 = props.BackgroundColor3 or C(74, 62, 112)
	props.TextColor3 = props.TextColor3 or CREAM
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextSize = props.TextSize or 16
	props.BorderSizePixel = 0
	props.AutoButtonColor = true
	local b = make("TextButton", props, { corner(8) })
	b.Activated:Connect(onClick)
	return b
end

local screen: ScreenGui
local hud: any = {}

local function send(name: string, ...)
	Remotes.get(name):FireServer(...)
end

---------------------------------------------------------------- modal windows
local modal: Frame? = nil

local function close()
	if modal then
		modal:Destroy()
		modal = nil
	end
end

local function window(title: string, height: number): ScrollingFrame
	close()
	local frame = panel({ Name = "Modal", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, height), ZIndex = 5, Parent = screen })
	modal = frame
	text({ Text = title, Font = Enum.Font.Antique, TextSize = 28, TextColor3 = GOLD, Size = UDim2.new(1, -60, 0, 44), Position = UDim2.fromOffset(20, 4), TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
	button({ Text = "X", Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -44, 0, 10), Parent = frame }, close)
	local list = make("ScrollingFrame", { Position = UDim2.fromOffset(14, 54), Size = UDim2.new(1, -28, 1, -66), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = frame }, {
		make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	UIController.refreshScale()
	return list
end

local function row(list: Instance, height: number, order: number): Frame
	return make("Frame", { Size = UDim2.new(1, -8, 0, height), BackgroundColor3 = INK, BackgroundTransparency = 0.25, BorderSizePixel = 0, LayoutOrder = order, Parent = list }, { corner(8) })
end

local function openBoard(contracts)
	local list = window("Guild contracts", 470)
	local head = row(list, 34, 0)
	local rank = profile and profile.rank or "E"
	text({ Text = `Your rank: {rank}    E  >  D  >  C (coming soon)`, TextColor3 = MUTED, Size = UDim2.fromScale(1, 1), Parent = head })
	for i, info in contracts do
		local r = row(list, 108, i)
		text({ Text = info.title .. (if info.done then "  (completed)" else ""), Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -140, 0, 22), Parent = r })
		text({ Text = `{info.kind}  |  {info.coin} coin, {info.reputation} reputation`, TextSize = 13, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -140, 0, 18), Parent = r })
		text({ Text = if info.locked then info.why else info.summary, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(12, 52), Size = UDim2.new(1, -140, 0, 52), Parent = r })
		local available = not info.locked and not info.busy
		button({ Text = if info.locked then "Locked" elseif info.busy then "Busy" elseif info.done then "Replay" else "Accept", BackgroundColor3 = if available then C(150, 100, 50) else C(64, 60, 78), Size = UDim2.fromOffset(108, 44), Position = UDim2.new(1, -120, 0.5, -22), Parent = r }, function()
			if available then
				send("Board", "accept", info.id)
				close()
			end
		end)
	end
end

local function openParty()
	local list = window("Party (up to 4)", 420)
	local order = 0
	local inParty = {}
	for _, member in party.members do
		inParty[member.userId] = true
		order += 1
		local r = row(list, 36, order)
		text({ Text = member.name .. (if member.userId == party.leader then "  (leader)" else ""), Size = UDim2.fromScale(1, 1), Parent = r })
	end
	if #party.members > 0 then
		order += 1
		button({ Text = "Leave party", Size = UDim2.new(1, -8, 0, 36), LayoutOrder = order, Parent = list }, function()
			send("Party", "leave")
			close()
		end)
	end
	local others = 0
	for _, other in Players:GetPlayers() do
		if other ~= player and not inParty[other.UserId] then
			others += 1
			order += 1
			local r = row(list, 44, order)
			text({ Text = other.DisplayName, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -130, 1, 0), Parent = r })
			local invite
			invite = button({ Text = "Invite", Size = UDim2.fromOffset(100, 32), Position = UDim2.new(1, -110, 0.5, -16), Parent = r }, function()
				send("Party", "invite", other.UserId)
				invite.Text = "Sent"
			end)
		end
	end
	if others == 0 then
		order += 1
		text({ Text = "No one else is in this server yet. Parties are for players in the same server.", TextColor3 = MUTED, Size = UDim2.new(1, -8, 0, 50), LayoutOrder = order, Parent = list })
	end
end

local function openDen()
	if not profile then
		return
	end
	local list = window("Your den", 470)
	local used = {}
	for slot, id in profile.den do
		used[id] = slot
	end
	for i, id in DenConfig.Order do
		local item = DenConfig.Items[id]
		local r = row(list, 44, i)
		text({ Text = item.Name .. (if item.Price > 0 and not profile.owned[id] then `  ({item.Price} coin)` else ""), TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -140, 1, 0), Parent = r })
		local label = if not profile.owned[id] then "Buy" elseif used[id] then "Put away" else "Place"
		button({ Text = label, Size = UDim2.fromOffset(110, 32), Position = UDim2.new(1, -120, 0.5, -16), Parent = r }, function()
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
	local list = window("How to play", 380)
	local lines = {
		"Attack: click or F (three-hit combo)",
		"Dodge: Shift. Red marks show where a strike will land.",
		"Reed Step: R, a dash that cuts through",
		"Ash Arc: T, wide burning sweep, double damage on staggered foes",
		"Flicker: Q near a glowing ring",
		"Pings: Z follow, X danger, C light here",
		"Interact: E (hold) at boards, lanterns and people",
		"On phones, use the round buttons.",
	}
	for i, line in lines do
		local r = row(list, 34, i)
		text({ Text = line, TextSize = 15, Size = UDim2.fromScale(1, 1), Parent = r })
	end
end

---------------------------------------------------------------- toasts, dialogue, rewards
function UIController.toast(message: string)
	local frame = panel({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.22, 0), Size = UDim2.fromOffset(460, 42), ZIndex = 8, Parent = screen })
	text({ Text = message, Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = frame })
	UIController.refreshScale()
	task.delay(3, function()
		frame:Destroy()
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
	TweenService:Create(hud.line, TweenInfo.new(length * 0.018, Enum.EasingStyle.Linear), { MaxVisibleGraphemes = length }):Play()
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

local function reward(data)
	EffectsController.sound("Chime", 0.8)
	local frame = panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromOffset(420, 210), ZIndex = 7, Parent = screen })
	text({ Text = if data.promoted then "RANK D" else "CONTRACT COMPLETE", Font = Enum.Font.Antique, TextSize = 34, TextColor3 = GOLD, Size = UDim2.new(1, 0, 0, 56), ZIndex = 8, Parent = frame })
	local lines = { data.title, `+{data.coin} coin    +{data.reputation} reputation` }
	if data.trophy then
		table.insert(lines, "Trophy: " .. DenConfig.Trophies[data.trophy].Name)
	end
	if data.promoted then
		table.insert(lines, "You passed the field trial.")
	end
	text({ Text = table.concat(lines, "\n"), TextSize = 17, Position = UDim2.fromOffset(12, 60), Size = UDim2.new(1, -24, 0, 100), ZIndex = 8, Parent = frame })
	button({ Text = "Continue", Size = UDim2.fromOffset(150, 36), Position = UDim2.new(0.5, -75, 1, -46), ZIndex = 8, Parent = frame }, function()
		frame:Destroy()
	end)
	UIController.refreshScale()
	task.delay(9, function()
		frame:Destroy()
	end)
end

local function invite(data)
	local frame = panel({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.4, 0), Size = UDim2.fromOffset(260, 110), ZIndex = 7, Parent = screen })
	text({ Text = data.name .. " invited you to a party.", Size = UDim2.new(1, -16, 0, 54), Position = UDim2.fromOffset(8, 4), ZIndex = 8, Parent = frame })
	button({ Text = "Join", Size = UDim2.fromOffset(110, 34), Position = UDim2.fromOffset(14, 64), ZIndex = 8, Parent = frame }, function()
		send("Party", "accept", data.from)
		frame:Destroy()
	end)
	button({ Text = "Decline", BackgroundColor3 = C(80, 50, 60), Size = UDim2.fromOffset(110, 34), Position = UDim2.fromOffset(136, 64), ZIndex = 8, Parent = frame }, function()
		frame:Destroy()
	end)
	UIController.refreshScale()
	task.delay(30, function()
		frame:Destroy()
	end)
end

---------------------------------------------------------------- persistent HUD
local function abilityButton(name: string, label: string, key: string, size: number, position: UDim2, color: Color3, onPress: () -> ())
	local b = make("TextButton", { Name = name, Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(size, size), BackgroundColor3 = color, BackgroundTransparency = 0.12, BorderSizePixel = 0, Parent = hud.actions }, { corner(size), stroke(GOLD, 2) })
	text({ Text = label, Font = Enum.Font.GothamBold, TextSize = if size > 80 then 20 else 14, Size = UDim2.new(1, 0, 0.5, 0), Position = UDim2.fromScale(0, 0.2), ZIndex = 2, Parent = b })
	text({ Text = key, TextSize = 11, TextColor3 = GOLD, Size = UDim2.new(1, 0, 0.2, 0), Position = UDim2.fromScale(0, 0.68), ZIndex = 2, Parent = b })
	local shade = make("Frame", { BackgroundColor3 = C(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = b }, { corner(size) })
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			onPress()
		end
	end)
	hud.shades[name] = shade
end

local function build()
	screen = make("ScreenGui", { Name = "LanternHUD", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5, Parent = player:WaitForChild("PlayerGui") })
	local touch = UserInputService.TouchEnabled

	-- Rank and coin
	local status = panel({ Position = UDim2.fromOffset(12, 62), Size = UDim2.fromOffset(200, 62), Parent = screen })
	hud.rankBadge = text({ Text = "E", Font = Enum.Font.Antique, TextSize = 36, TextColor3 = GOLD, Size = UDim2.fromOffset(54, 62), Parent = status })
	hud.rank = text({ Text = "Rank E adventurer", Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(56, 10), Size = UDim2.fromOffset(140, 20), Parent = status })
	hud.coin = text({ Text = "0 coin", TextSize = 13, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(56, 32), Size = UDim2.fromOffset(140, 20), Parent = status })

	-- Menu buttons
	local menu = make("Frame", { Position = UDim2.fromOffset(12, 134), Size = UDim2.fromOffset(200, 34), BackgroundTransparency = 1, Parent = screen }, {
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }),
	})
	button({ Text = "Party", TextSize = 13, Size = UDim2.fromOffset(62, 30), Parent = menu }, openParty)
	button({ Text = "Help", TextSize = 13, Size = UDim2.fromOffset(54, 30), Parent = menu }, openHelp)
	hud.abandon = button({ Text = "Abandon", TextSize = 13, BackgroundColor3 = C(110, 52, 62), Size = UDim2.fromOffset(72, 30), Visible = false, Parent = menu }, function()
		send("Board", "abandon")
	end)

	-- Objective
	hud.objective = panel({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(440, 78), Parent = screen })
	hud.title = text({ Text = "Wickrest", Font = Enum.Font.Antique, TextSize = 22, TextColor3 = GOLD, Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 24), Parent = hud.objective })
	hud.goal = text({ Name = "Goal", Text = "Visit the guild board and choose a contract.", TextSize = 14, Position = UDim2.fromOffset(10, 28), Size = UDim2.new(1, -20, 0, 42), Parent = hud.objective })
	hud.progress = make("Frame", { BackgroundColor3 = C(130, 200, 255), BorderSizePixel = 0, Position = UDim2.new(0, 10, 1, -8), Size = UDim2.new(0, 0, 0, 4), Parent = hud.objective })

	-- Boss bar
	hud.boss = panel({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.fromOffset(440, 52), Visible = false, Parent = screen })
	hud.bossName = text({ Text = "Warden Orin", Font = Enum.Font.Antique, TextSize = 18, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 2), Parent = hud.boss })
	local function bar(y: number, height: number, color: Color3)
		local back = make("Frame", { BackgroundColor3 = INK, BorderSizePixel = 0, Position = UDim2.fromOffset(14, y), Size = UDim2.new(1, -28, 0, height), Parent = hud.boss })
		return make("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = back })
	end
	hud.bossHealth = bar(26, 10, C(214, 64, 72))
	hud.bossGuard = bar(40, 6, C(240, 196, 104))

	-- Player health
	local health = panel({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(300, 24), Parent = screen })
	hud.health = make("Frame", { BackgroundColor3 = C(92, 190, 112), BorderSizePixel = 0, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), Parent = health }, { corner(6) })
	hud.healthText = text({ Text = "100", Font = Enum.Font.GothamBold, TextSize = 13, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = health })

	-- Ability cluster (kept clear of the jump button on touch screens)
	hud.shades = {}
	hud.actions = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, if touch then -130 else -16, 1, -16), Size = UDim2.fromOffset(250, 210), BackgroundTransparency = 1, Parent = screen })
	table.insert(scales, make("UIScale", { Parent = hud.actions }))
	abilityButton("attack", "Attack", if touch then "" else "F / click", 96, UDim2.fromOffset(196, 156), C(140, 70, 60), InputController.attack)
	abilityButton("dodge", "Dodge", if touch then "" else "Shift", 68, UDim2.fromOffset(108, 176), C(60, 86, 130), InputController.dodge)
	abilityButton("reed", "Reed", if touch then "" else "R", 64, UDim2.fromOffset(112, 100), C(60, 112, 84), InputController.reed)
	abilityButton("ash", "Ash", if touch then "" else "T", 64, UDim2.fromOffset(186, 70), C(150, 88, 44), InputController.ash)
	abilityButton("spirit", "Flicker", if touch then "" else "Q", 68, UDim2.fromOffset(40, 168), C(150, 100, 50), InputController.spirit)

	-- Dialogue
	hud.dialogue = panel({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -48), Size = UDim2.fromOffset(520, 104), Visible = false, ZIndex = 4, Parent = screen })
	hud.speaker = text({ Text = "", Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 20), ZIndex = 5, Parent = hud.dialogue })
	hud.line = text({ Text = "", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(16, 32), Size = UDim2.new(1, -32, 0, 62), ZIndex = 5, Parent = hud.dialogue })
	make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = hud.dialogue }).Activated:Connect(nextLine)

	-- Waypoints
	local function marker(label: string, color: Color3)
		local part = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, Transparency = 1, Size = Vector3.one })
		local gui = make("BillboardGui", { Size = UDim2.fromOffset(90, 46), AlwaysOnTop = true, Adornee = part, Enabled = false, ResetOnSpawn = false, Parent = screen.Parent })
		local t = text({ Text = label, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = color, TextStrokeTransparency = 0.2, Size = UDim2.fromScale(1, 1), Parent = gui })
		part.Parent = camera
		return { part = part, gui = gui, label = t }
	end
	hud.goalMarker = marker("◆", GOLD)
	hud.socketMarker = marker("◎\nFlicker: Q", C(255, 170, 80))

	-- Title card
	local card = make("Frame", { BackgroundColor3 = INK, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 20, Parent = screen })
	local name = text({ Text = "LANTERN OATH", Font = Enum.Font.Antique, TextSize = 56, TextColor3 = GOLD, Size = UDim2.fromScale(1, 1), ZIndex = 21, Parent = card })
	local sub = text({ Text = "Chapter 1  -  The Last Lantern", TextSize = 18, TextColor3 = MUTED, Position = UDim2.fromScale(0, 0.09), Size = UDim2.fromScale(1, 1), ZIndex = 21, Parent = card })
	task.delay(1.8, function()
		local fade = TweenInfo.new(1.2)
		TweenService:Create(card, fade, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(name, fade, { TextTransparency = 1 }):Play()
		TweenService:Create(sub, fade, { TextTransparency = 1 }):Play()
		task.wait(1.3)
		card:Destroy()
	end)
end

function UIController.refreshScale()
	local view = camera.ViewportSize
	local factor = math.clamp(math.min(view.X / 1100, view.Y / 640), 0.55, 1.15)
	for i = #scales, 1, -1 do
		if scales[i].Parent then
			scales[i].Scale = factor
		else
			table.remove(scales, i)
		end
	end
end

local function update()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local fraction = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
		hud.health.Size = UDim2.new(fraction, -8 * fraction, 1, -8)
		hud.health.BackgroundColor3 = C(214, 64, 72):Lerp(C(92, 190, 112), fraction)
		hud.healthText.Text = tostring(math.ceil(humanoid.Health))
	end
	for name, shade in hud.shades do
		shade.BackgroundTransparency = 1 - 0.6 * InputController.cooldown(name)
	end

	local boss = ActorController.boss()
	local showBoss = boss ~= nil and mission.active and mission.contract == "warden" and boss:GetAttribute("State") ~= "kneel"
	hud.boss.Visible = showBoss
	if showBoss and boss then
		hud.bossName.Text = if boss:GetAttribute("State") == "staggered" then "Warden Orin  -  STAGGERED" else "Warden Orin"
		hud.bossHealth.Size = UDim2.fromScale(boss:GetAttribute("Health") / boss:GetAttribute("MaxHealth"), 1)
		local guard = if boss:GetAttribute("State") == "staggered" then 0 else 1 - boss:GetAttribute("Stagger") / boss:GetAttribute("MaxStagger")
		hud.bossGuard.Size = UDim2.fromScale(math.clamp(guard, 0, 1), 1)
	end

	local root = character and character:FindFirstChild("HumanoidRootPart")
	local function place(marker, position: Vector3?, height: number, label: string)
		local show = position ~= nil and root ~= nil
		if show and position then
			local distance = ((root :: BasePart).Position - position).Magnitude
			show = distance > 9
			marker.part.Position = position + Vector3.new(0, height, 0)
			marker.label.Text = `{label}\n{math.floor(distance)} studs`
		end
		marker.gui.Enabled = show
	end
	local socket = if mission.active then mission.socket else nil
	place(hud.socketMarker, socket, 4, "◎ Flicker (Q)")
	place(hud.goalMarker, if mission.active and mission.marker ~= socket then mission.marker else nil, 7, "◆")
end

function UIController.start()
	build()
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Health, false)
	UIController.refreshScale()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(UIController.refreshScale)

	Remotes.get("Profile").OnClientEvent:Connect(function(data)
		profile = data
		hud.rankBadge.Text = data.rank
		hud.rank.Text = `Rank {data.rank}  |  {data.reputation} rep`
		hud.coin.Text = `{data.coin} coin`
		if hud.denOpen and modal then
			openDen()
		end
	end)
	Remotes.get("PartyState").OnClientEvent:Connect(function(data)
		party = data
		UIController.toast(if #data.members > 0 then `Party: {#data.members} adventurers` else "You are no longer in a party.")
	end)
	Remotes.get("MissionState").OnClientEvent:Connect(function(data)
		mission = data
		hud.abandon.Visible = data.active
		if data.active then
			hud.title.Text = data.title
			hud.goal.Text = data.text
			hud.progress.Size = UDim2.new(data.progress or 0, -20 * (data.progress or 0), 0, 4)
		else
			hud.title.Text = "Wickrest"
			hud.goal.Text = "Visit the guild board and choose a contract."
			hud.progress.Size = UDim2.new(0, 0, 0, 4)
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
			hud.denOpen = false
			openBoard(data.contracts)
		elseif data.kind == "den" then
			openDen()
		elseif data.kind == "invite" then
			invite(data)
		end
	end)

	RunService.RenderStepped:Connect(update)
end

return UIController
