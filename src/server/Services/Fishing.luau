-- Fishing in Lantern Gardens, and the wish dock beside it (docs/GARDENS.md). The server holds
-- everything that matters: who has which spot, when a fish bites, the window to reel it in and
-- what comes up. Clients only press the prompts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.Fishing)
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local Bounties = require(script.Parent.Bounties)
local World = require(script.Parent.WorldService)

local Fishing = {}

local C = Color3.fromRGB
local V = Vector3.new

local lines: { [Player]: any } = {}
local holders: { [any]: Player } = {} -- spot -> who is fishing it
local earned: { [number]: { { number } } } = {} -- userId -> { { time, coin } }
local wished: { [Player]: number } = {}
local records: { any } = {} -- the biggest catches on this server, heaviest first
local wishes = 0
local rng = Random.new()

local function toast(player: Player, text: string)
	Remotes.get("Fx"):FireClient(player, { kind = "toast", text = text })
end

local function sound(player: Player, name: string)
	Remotes.get("Fx"):FireClient(player, { kind = "sound", name = name })
end

local function rootOf(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return nil, nil
	end
	return root, humanoid
end

local function still(spot)
	spot.prompt.ActionText = "Cast"
	spot.prompt.ObjectText = "Fishing spot"
end

local function stop(player: Player)
	local line = lines[player]
	if not line then
		return
	end
	lines[player] = nil
	holders[line.spot] = nil
	still(line.spot)
	for _, thing in line.things do
		thing:Destroy()
	end
end

local function make(class: string, props: { [string]: any }, parent: Instance): any
	local thing = Instance.new(class)
	for key, value in props do
		(thing :: any)[key] = value
	end
	thing.Parent = parent
	return thing
end

-- A rod in the right hand, a float on the water and the line between them.
local function tackle(player: Player, spot): any?
	local character = player.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	if not character or not hand or not hand:IsA("BasePart") then
		return nil
	end
	local rod = make("Part", {
		Name = "FishingRod", Size = V(0.18, 0.18, 6), Color = C(126, 86, 54), Material = Enum.Material.Wood,
		CanCollide = false, CanQuery = false, CanTouch = false, Massless = true,
	}, character)
	local grip = CFrame.new(0, -0.1, 0) * CFrame.Angles(math.rad(-48), 0, 0) * CFrame.new(0, 0, -2.6)
	rod.CFrame = hand.CFrame * grip
	make("Weld", { Part0 = hand, Part1 = rod, C0 = grip }, rod)
	local tip = make("Attachment", { Position = V(0, 0, -3) }, rod)

	local float = make("Part", {
		Name = "Float", Shape = Enum.PartType.Ball, Size = V(0.7, 0.7, 0.7), Color = C(224, 62, 54), Material = Enum.Material.SmoothPlastic,
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CFrame = CFrame.new(spot.cast + V(0, 0.15, 0)),
	}, World.Folder)
	local knot = make("Attachment", { Position = V(0, 0.35, 0) }, float)
	make("Beam", {
		Attachment0 = tip, Attachment1 = knot, Width0 = 0.05, Width1 = 0.05, FaceCamera = true,
		Color = ColorSequence.new(C(236, 236, 232)), Transparency = NumberSequence.new(0.25), CurveSize0 = -1.5, CurveSize1 = 1.5,
	}, float)
	local splash = make("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(C(230, 246, 255)),
		Size = NumberSequence.new(0.35, 1.1), Transparency = NumberSequence.new(0.2, 1), Lifetime = NumberRange.new(0.4, 0.7),
		Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(55, 55), Acceleration = V(0, -18, 0), Rate = 0,
	}, float)
	return { rod = rod, float = float, splash = splash }
end

local function roll(): any
	local total = 0
	for _, catch in Config.Catches do
		total += catch.weight
	end
	local pick = rng:NextNumber(0, total)
	for _, catch in Config.Catches do
		pick -= catch.weight
		if pick <= 0 then
			return catch
		end
	end
	return Config.Catches[1]
end

-- Coin for a catch, within what one player may earn from the pond in the last while.
local function allow(player: Player, coin: number): number
	local now = os.clock()
	local list = earned[player.UserId] or {}
	earned[player.UserId] = list
	local sum = 0
	for i = #list, 1, -1 do
		if now - list[i][1] > Config.Window then
			table.remove(list, i)
		else
			sum += list[i][2]
		end
	end
	local paid = math.clamp(coin, 0, math.max(0, Config.CoinCap - sum))
	if paid > 0 then
		table.insert(list, { now, paid })
	end
	return paid
end

local function writeBoard()
	local label = World.Garden.board
	local out = { "TODAY'S BIGGEST CATCH" }
	for i, record in records do
		table.insert(out, `{i}. {record.name}: {record.fish}, {string.format("%.1f", record.kg)} kg`)
	end
	label.Text = table.concat(out, "\n")
end

local function land(player: Player, line)
	local data = PlayerData.get(player)
	if not data then
		stop(player)
		return
	end
	local catch = roll()
	local kg = math.floor(rng:NextNumber(catch.kg[1], catch.kg[2]) * 10 + 0.5) / 10
	local paid = allow(player, catch.coin)
	local best = false
	PlayerData.update(player, function(profile)
		profile.coin += paid
		if catch.coin > 0 then
			profile.fish = profile.fish or {}
			if kg > (profile.fish[catch.id] or 0) then
				profile.fish[catch.id] = kg
				best = true
			end
		end
	end)
	if catch.coin > 0 then
		Bounties.record(player, "fish", "fish")
	end
	local text = `You caught: {catch.name} ({string.format("%.1f", kg)} kg)`
	if paid > 0 then
		text ..= `  +{paid} coin`
	elseif catch.coin > 0 then
		text ..= `  (the pond has paid all it will for now)`
	end
	if best then
		text ..= "  Your heaviest yet!"
	end
	toast(player, text)
	sound(player, if catch.id == "koi" then "Shimmer" else "Chime")
	Remotes.fxNear(line.spot.cast, { kind = "burst", position = line.spot.cast + V(0, 1, 0), color = C(190, 232, 255) }, 90)
	if catch.coin > 0 then
		table.insert(records, { name = player.DisplayName, fish = catch.name, kg = kg })
		table.sort(records, function(a, b)
			return a.kg > b.kg
		end)
		while #records > 5 do
			table.remove(records)
		end
		writeBoard()
	end
	stop(player)
end

-- One wait for a bite, then the short window to take it.
local function await(player: Player, line)
	task.delay(rng:NextNumber(Config.WaitMin, Config.WaitMax), function()
		if lines[player] ~= line then
			return
		end
		line.biting = true
		line.spot.prompt.ActionText = "Reel in!"
		line.float.CFrame = CFrame.new(line.spot.cast + V(0, -0.35, 0))
		line.splash:Emit(24)
		toast(player, "A bite! Reel in!")
		sound(player, "Chime")
		task.delay(Config.BiteWindow, function()
			if lines[player] == line then
				toast(player, "It got away. Cast again.")
				stop(player)
			end
		end)
	end)
end

local function use(player: Player, spot)
	local root, humanoid = rootOf(player)
	if not root or not humanoid or player:GetAttribute("Area") ~= "town" then
		return
	end
	if (root.Position - spot.stand).Magnitude > Config.Reach or humanoid.Sit then
		return
	end
	local line = lines[player]
	if line and line.spot == spot then
		if line.biting then
			land(player, line)
		else
			toast(player, "Too soon! You scared it off.")
			stop(player)
		end
		return
	end
	if holders[spot] then
		toast(player, "Someone is already fishing here.")
		return
	end
	stop(player)
	local gear = tackle(player, spot)
	if not gear then
		return
	end
	line = { spot = spot, biting = false, float = gear.float, splash = gear.splash, things = { gear.rod, gear.float } }
	lines[player] = line
	holders[spot] = player
	spot.prompt.ActionText = "Reel in"
	spot.prompt.ObjectText = `{player.DisplayName} is fishing`
	root.CFrame = CFrame.lookAt(root.Position, V(spot.cast.X, root.Position.Y, spot.cast.Z))
	line.splash:Emit(10)
	await(player, line)
end

local function wishLantern(player: Player)
	local root = rootOf(player)
	local dock = World.Garden.wish
	if not root or (root.Position - dock.prompt.Parent.Position).Magnitude > 12 then
		return
	end
	if os.clock() - (wished[player] or -math.huge) < Config.WishCooldown or wishes >= Config.WishMax then
		toast(player, "Let the last lantern drift a while.")
		return
	end
	wished[player] = os.clock()
	wishes += 1
	local from = dock.from + V(rng:NextNumber(-1.5, 1.5), 0.55, 0)
	local lantern = make("Part", {
		Name = "WishLantern", Size = V(1.2, 1.1, 1.2), Color = C(255, 190, 110), Material = Enum.Material.Neon, Transparency = 0.15,
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CFrame = CFrame.new(from),
	}, World.Folder)
	make("PointLight", { Color = C(255, 180, 90), Range = 12, Brightness = 1.2 }, lantern)
	-- drifts out to open water west or east of the bridge
	local goal = V(rng:NextNumber(128, 152), Layout.PondSurface + 0.55, rng:NextNumber(222, 248))
	TweenService:Create(lantern, TweenInfo.new(Config.WishDrift, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = CFrame.new(goal) * CFrame.Angles(0, rng:NextNumber(-2, 2), 0) }):Play()
	task.delay(Config.WishDrift, function()
		TweenService:Create(lantern, TweenInfo.new(3), { Transparency = 1, CFrame = lantern.CFrame + V(0, 3, 0) }):Play()
		task.wait(3)
		lantern:Destroy()
		wishes -= 1
	end)
	toast(player, "Your wish floats out across the pond.")
	sound(player, "Shimmer")
end

function Fishing.start()
	local garden = World.Garden
	for _, spot in garden.spots do
		spot.prompt.Triggered:Connect(function(player)
			use(player, spot)
		end)
	end
	garden.wish.prompt.Triggered:Connect(wishLantern)

	-- walking off, falling or leaving puts the rod away
	task.spawn(function()
		while true do
			task.wait(0.4)
			for player, line in lines do
				local root, humanoid = rootOf(player)
				if not root or not humanoid or humanoid.Sit or (root.Position - line.spot.stand).Magnitude > Config.Reach or player:GetAttribute("Area") ~= "town" then
					stop(player)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		stop(player)
		wished[player] = nil
	end)
end

return Fishing
