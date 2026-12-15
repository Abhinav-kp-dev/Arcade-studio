-- The Forgotten Dock on the Drowned Reach's west shore, and the Night Ferry that sails from it to
-- the Far Shore once the Drowned Archivist has fallen (profile.routes.nightFerry, set by
-- Missions.reward; completed.archive counts too).
--
-- Everybody sees the old pier, its lanterns, wrecks and the pale ferry at its end. Only players
-- who silenced the Archivist can ride: the ferryman is only drawn while one of them is near, and
-- the server checks the profile, the distance and a cooldown on every ride. Built from plain
-- parts. The ferry is welded to one root part, so a single tween bobs the whole boat.
--
-- Layout.NightFerry.position is the shore end of the pier; it runs away from `facing` (the side
-- the land lies on) into the lake, and a mooring lantern landing stands on the Far Shore.
-- Built from WorldService.buildTown, after the valley. Nothing here runs per frame.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)
local Kit = require(script.Parent.Kit)
local Scenery = require(script.Parent.Scenery)
local Ground = require(script.Parent.Ground)
local PlayerData = require(script.Parent.Parent.Services.PlayerData)

local NightFerry = {}

local H, at = Layout.H, Layout.at
local C = Color3.fromRGB
local MAT = Enum.Material

local TEAL, TEAL_DEEP = C(110, 236, 220), C(52, 150, 150)
local WARM = C(255, 176, 90)
local WOODS = { C(104, 84, 64), C(92, 74, 58), C(118, 98, 76), C(82, 66, 52), C(126, 112, 96) }
local DARK, ROPE, IRON = C(58, 44, 36), C(158, 134, 96), C(60, 62, 70)

local LENGTH = 48 -- studs of pier
local WIDTH = 7
local ROWS = 24 -- two studs of deck each
local DECK = 1.1 -- deck top above the shore
local RANGE = 14 -- how close a rider must stand to the prompt
local COOLDOWN = 3

-- Where the Far Shore landing stands, and where the ferry sets riders down on each side.
local LANDING = at(599, 0, -76)
local FAR_ARRIVE = at(597, 0, -68)
local FAR_LOOK = at(634, 0, -64)

local last: { [Player]: number } = {}
local met: { [Player]: boolean } = {}
local riding: { [Player]: boolean } = {}

local function fx(player: Player, payload: { [string]: any })
	Remotes.get("Fx"):FireClient(player, payload)
end

local function say(player: Player, lines: { { string } })
	fx(player, { kind = "dialogue", lines = lines })
end

-- Has this player silenced the Drowned Archivist?
local function holds(data: any): boolean
	if not data then
		return false
	end
	if data.routes and data.routes.nightFerry == true then
		return true
	end
	return data.completed ~= nil and (data.completed.archive or 0) > 0
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- The profile of a player who really stands at `mark` and is not on cooldown. Nothing the client
-- sends is trusted: the prompt only reports who pressed it.
local function check(player: Player, mark: BasePart): any?
	if riding[player] or os.clock() - (last[player] or 0) < COOLDOWN then
		return nil
	end
	local hrp = rootOf(player)
	if not hrp or (hrp.Position - mark.Position).Magnitude > RANGE then
		return nil
	end
	local entry = PlayerData.get(player)
	if not entry then
		return nil
	end
	last[player] = os.clock()
	return entry.data
end

---------------------------------------------------------------- small builders
-- Everything is placed in the pier's own frame: `f` along the pier (away from land), `r` to its
-- right, `y` above the shore.
local function aabb(frame: CFrame, f0: number, f1: number, r0: number, r1: number): (number, number, number, number)
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, f in { f0, f1 } do
		for _, r in { r0, r1 } do
			local p = (frame * CFrame.new(r, 0, -f)).Position
			x0, x1, z0, z1 = math.min(x0, p.X), math.max(x1, p.X), math.min(z0, p.Z), math.max(z1, p.Z)
		end
	end
	return math.floor(x0 / 4) * 4, math.ceil(x1 / 4) * 4, math.floor(z0 / 4) * 4, math.ceil(z1 / 4) * 4
end

-- An upright (or turned) cylinder of height `h` centred on `cf`.
local function column(parent: Instance, cf: CFrame, h: number, d: number, color: Color3, mat: Enum.Material, alpha: number?, collide: boolean?): Part
	return Kit.part(parent, {
		shape = Enum.PartType.Cylinder, size = Vector3.new(h, d, d), cf = cf * CFrame.Angles(0, 0, math.pi / 2),
		color = color, mat = mat, alpha = alpha, collide = collide,
	})
end

local function rope(parent: Instance, a: Vector3, b: Vector3)
	local part = Kit.part(parent, {
		name = "Rope", size = Vector3.new(0.14, 0.14, (b - a).Magnitude), cf = CFrame.lookAt((a + b) / 2, b),
		color = ROPE, mat = MAT.Fabric, collide = false, shadow = false,
	})
	part.CanQuery = false
	return part
end

-- A squashed ball: ripples and glows.
local function blob(parent: Instance, cf: CFrame, size: Vector3, color: Color3, alpha: number, mat: Enum.Material?): Part
	local part = Kit.part(parent, { name = "Glow", size = size, cf = cf, color = color, mat = mat or MAT.Neon, alpha = alpha, collide = false, shadow = false })
	part.CanQuery = false
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- A lantern with a teal flame, hung with its middle at `cf`. Returns its glass and light.
local function ghostLamp(parent: Instance, cf: CFrame, scale: number, range: number, brightness: number): (Part, PointLight)
	local function bit(offset: Vector3, size: Vector3, color: Color3, mat: Enum.Material, alpha: number?): Part
		local part = Kit.part(parent, { size = size * scale, cf = cf * CFrame.new(offset * scale), color = color, mat = mat, alpha = alpha, collide = false, shadow = false })
		part.CanQuery = false
		return part
	end
	local glass = bit(Vector3.zero, Vector3.new(0.9, 1.3, 0.9), TEAL, MAT.Neon, 0.12)
	glass.Name = "Glass"
	bit(Vector3.new(0, 0.78, 0), Vector3.new(1.15, 0.22, 1.15), IRON, MAT.Metal)
	bit(Vector3.new(0, 1.0, 0), Vector3.new(0.5, 0.26, 0.5), IRON, MAT.Metal)
	bit(Vector3.new(0, -0.78, 0), Vector3.new(1.05, 0.2, 1.05), IRON, MAT.Metal)
	for _, x in { -0.5, 0.5 } do
		for _, z in { -0.5, 0.5 } do
			bit(Vector3.new(x, 0, z), Vector3.new(0.1, 1.4, 0.1), IRON, MAT.Metal)
		end
	end
	return glass, Kit.light(glass, TEAL, range, brightness)
end

-- A warm paper lantern on a cord, as the rest of the valley hangs them.
local function warmLamp(parent: Instance, top: Vector3, drop: number)
	local cord = Kit.part(parent, { size = Vector3.new(0.14, drop, 0.14), pos = top - Vector3.new(0, drop / 2, 0), color = C(150, 118, 70), mat = MAT.Fabric, collide = false, shadow = false })
	cord.CanQuery = false
	local glass = Scenery.paperLantern(parent, CFrame.new(top - Vector3.new(0, drop + 1.1, 0)), 1.05)
	Kit.light(glass, WARM, 24, 0.9)
end

-- A small boat, bow toward local -Z, resting on its keel at `cf`. `o`: color, mat, alpha, collide,
-- broken (a side and the prow stove in). Returns the keel board.
local function hull(parent: Instance, cf: CFrame, len: number, wid: number, o: { [string]: any }): Part
	local function piece(name: string, offset: CFrame, size: Vector3, color: Color3?): Part
		local part = Kit.part(parent, { name = name, size = size, cf = cf * offset, color = color or o.color, mat = o.mat, alpha = o.alpha, collide = o.collide, shadow = o.alpha == nil })
		part.CanQuery = false
		return part
	end
	local keel = piece("Keel", CFrame.new(0, 0.2, 0), Vector3.new(wid * 0.78, 0.3, len * 0.86))
	for _, side in { -1, 1 } do
		local stoven = o.broken and side == -1
		local span = if stoven then len * 0.4 else len * 0.8
		piece("Side", CFrame.new(side * wid * 0.44, 0.85, if stoven then len * 0.2 else 0) * CFrame.Angles(0, 0, -side * 0.28), Vector3.new(0.3, 1.3, span))
		if not (o.broken and side == 1) then
			piece("Bow", CFrame.new(side * wid * 0.26, 0.85, -len * 0.46) * CFrame.Angles(0, side * 0.5, -side * 0.2), Vector3.new(0.3, 1.3, len * 0.24))
		end
	end
	if not o.broken then
		piece("Stem", CFrame.new(0, 1.1, -len * 0.54) * CFrame.Angles(-0.3, 0, 0), Vector3.new(0.34, 1.9, 0.5))
	end
	piece("Transom", CFrame.new(0, 0.85, len * 0.42), Vector3.new(wid * 0.72, 1.2, 0.3))
	for _, z in { -0.14, 0.12 } do
		piece("Thwart", CFrame.new(0, 0.95, len * z), Vector3.new(wid * 0.8, 0.2, 0.7), if o.broken then DARK else nil)
	end
	return keel
end

---------------------------------------------------------------- terrain and clutter
-- Gives the pier real shoreline to stand on: a sand beach where it starts and clean, shallow water
-- along it, whatever pools or islands the valley's dice left there.
local function shape(frame: CFrame)
	local x0, x1, z0, z1 = aabb(frame, -20, 16, -16, 16)
	Ground.clear(x0, x1, H - 2, H + 40, z0, z1)
	Ground.surface(x0, x1, H, z0, z1, MAT.Sand)
	local a0, a1, b0, b1 = aabb(frame, 16, 58, -14, 22)
	Ground.clear(a0, a1, H - 4, H + 4, b0, b1)
	Ground.fill(a0, a1, H - 4, H - 2.4, b0, b1, MAT.Water)
end

-- Takes out any willows, reeds and rocks the valley planted where the pier now stands.
local function prune(parent: Instance, frame: CFrame)
	local x0, x1, z0, z1 = aabb(frame, -32, 66, -34, 38)
	for _, name in { "Drowned", "Overgrown", "Crags" } do
		local folder = parent:FindFirstChild(name)
		if folder then
			for _, item in folder:GetChildren() do
				local p = if item:IsA("BasePart") then item.Position elseif item:IsA("Model") then item:GetPivot().Position else nil
				if p and p.X > x0 and p.X < x1 and p.Z > z0 and p.Z < z1 then
					item:Destroy()
				end
			end
		end
	end
end

---------------------------------------------------------------- the pier
local function pier(folder: Instance, frame: CFrame, rng: Random, label: string)
	local function cf(f: number, r: number, y: number): CFrame
		return frame * CFrame.new(r, y, -f)
	end
	local function pos(f: number, r: number, y: number): Vector3
		return cf(f, r, y).Position
	end

	-- A low step off the sand, then the deck: two half-planks a row, a few of them rotted away.
	Kit.part(folder, { name = "Step", size = Vector3.new(WIDTH, 0.4, 1.6), cf = cf(-0.8, 0, 0.35), color = WOODS[2], mat = MAT.WoodPlanks })
	local rotten = { [5] = -1, [11] = 1, [12] = -1, [17] = 1, [20] = -1 }
	for i = 0, ROWS - 1 do
		local f = i * 2 + 1
		for _, side in { -1, 1 } do
			if rotten[i] == side then
				-- a splintered stump hanging from the beam
				Kit.part(folder, { name = "Splinter", size = Vector3.new(3, 0.4, 0.9), cf = cf(f + 0.5, side * 1.8, DECK - 0.9) * CFrame.Angles(0.4, 0, 0), color = DARK, mat = MAT.Wood, collide = false })
			else
				Kit.part(folder, {
					name = "Plank", size = Vector3.new(3.4, 0.5, 1.86), cf = cf(f, side * 1.75, DECK - 0.25) * CFrame.Angles(0, rng:NextNumber(-0.012, 0.012), 0),
					color = WOODS[rng:NextInteger(1, #WOODS)], mat = MAT.WoodPlanks,
				})
			end
		end
	end
	for _, side in { -1, 1 } do
		Kit.part(folder, { name = "Stringer", size = Vector3.new(0.8, 0.7, LENGTH), cf = cf(LENGTH / 2, side * 2.6, DECK - 0.85), color = DARK, mat = MAT.Wood })
	end

	-- Piles in pairs, some snapped short; the rails run only between the sound ones.
	local tall: { [number]: { [number]: boolean } } = { [-1] = {}, [1] = {} }
	local lamps = { [1] = { -1, "warm" }, [3] = { 1, "warm" }, [5] = { -1, "ghost" }, [6] = { 1, "ghost" } }
	for k = 0, 6 do
		local f = 2 + k * 7.5
		for _, side in { -1, 1 } do
			tall[side][k] = k <= 1 or k == 6 or rng:NextNumber() > 0.3 or (lamps[k] ~= nil and lamps[k][1] == side)
			local top = DECK + (if tall[side][k] then 2.3 else 0.3 + rng:NextNumber() * 0.4)
			local lamp = lamps[k]
			if lamp and lamp[1] == side then
				top = DECK + 8.2
			end
			column(folder, cf(f, side * 3.7, (top - 3.2) / 2), top + 3.2, 0.9, WOODS[rng:NextInteger(2, #WOODS)], MAT.Wood)
			if tall[side][k] then
				column(folder, cf(f, side * 3.7, top - 0.1), 0.25, 1.15, IRON, MAT.Metal, nil, false)
			end
		end
		Kit.part(folder, { name = "Crossbeam", size = Vector3.new(WIDTH + 1.4, 0.5, 0.6), cf = cf(f, 0, DECK - 0.7), color = DARK, mat = MAT.Wood })
	end
	for k = 0, 5 do
		for _, side in { -1, 1 } do
			if tall[side][k] and tall[side][k + 1] and rng:NextNumber() < 0.8 then
				local span = 7.5
				local mid = 2 + k * 7.5 + span / 2
				for _, y in { DECK + 1.1, DECK + 2.0 } do
					Kit.part(folder, { name = "Rail", size = Vector3.new(0.3, 0.32, span), cf = cf(mid, side * 3.7, y) * CFrame.Angles(rng:NextNumber(-0.01, 0.01), 0, 0), color = WOODS[3], mat = MAT.Wood, collide = y > DECK + 1.5 })
				end
			end
		end
	end

	-- Lanterns: warm ones along the shore half, the ferry's pale ones past them.
	for k, lamp in lamps do
		local side, kind = lamp[1] :: number, lamp[2] :: string
		local f = 2 + k * 7.5
		Kit.part(folder, { name = "Arm", size = Vector3.new(2.6, 0.3, 0.3), cf = cf(f, side * 2.4, DECK + 8.0), color = DARK, mat = MAT.Wood, collide = false })
		local hang = pos(f, side * 1.8, DECK + 8.0)
		if kind == "warm" then
			warmLamp(folder, hang, 0.8)
		else
			local cord = Kit.part(folder, { size = Vector3.new(0.14, 1.0, 0.14), pos = hang - Vector3.new(0, 0.5, 0), color = C(150, 118, 70), mat = MAT.Fabric, collide = false, shadow = false })
			cord.CanQuery = false
			ghostLamp(folder, CFrame.new(hang - Vector3.new(0, 1.7, 0)), 1.1, 28, 1.3)
		end
	end

	-- Cargo nobody collected
	local function cargo(f: number, r: number)
		Scenery.crate(folder, pos(f, r, DECK), rng)
		Scenery.crate(folder, pos(f, r, DECK + 2.4), rng)
	end
	cargo(13, 2.5)
	Scenery.crate(folder, pos(15.6, 2.4, DECK), rng)
	Scenery.barrel(folder, pos(20, -2.5, DECK), rng)
	Scenery.barrel(folder, pos(21.9, -2.3, DECK), rng)
	Scenery.barrel(folder, pos(31, 2.5, DECK), rng)

	-- A board at the shore end names the place, facing whoever walks out.
	for _, r in { -7.4, -2.6 } do
		column(folder, cf(-3, r, 2.3), 4.6, 0.55, DARK, MAT.Wood)
	end
	local board = Kit.part(folder, { name = "DockSign", size = Vector3.new(6.2, 1.5, 0.3), cf = cf(-3, -5, 4.2) * CFrame.Angles(0, math.pi, 0), color = WOODS[2], mat = MAT.WoodPlanks, collide = false })
	Kit.sign(board, string.upper(label), Enum.NormalId.Front)

	-- Wrecks: one half-sunk beside the pier, one hauled up on the sand.
	local sunk = hull(folder, cf(24, -10.5, -1.0) * CFrame.Angles(0.06, 0.3, 0.2), 8.5, 3.2, { color = C(88, 72, 58), mat = MAT.Wood, broken = true })
	sunk.Name = "WreckKeel"
	hull(folder, cf(7, 9.5, 0.1) * CFrame.Angles(0.1, 1.3, -0.18), 7.5, 3, { color = C(102, 82, 62), mat = MAT.Wood, broken = true })
	column(folder, cf(8.5, 11.5, 0.8) * CFrame.Angles(0.3, 0.9, 0.2), 6, 0.22, WOODS[1], MAT.Wood, nil, false) -- an oar
	column(folder, cf(22.5, -8, -0.4) * CFrame.Angles(0.5, 0.2, 0.9), 5, 0.22, WOODS[1], MAT.Wood, nil, false)

	-- The mooring bollards at the end of the pier
	local bollards = {}
	for _, f in { LENGTH - 15, LENGTH - 1.6 } do
		local at3 = pos(f, 3.2, DECK + 0.9)
		column(folder, CFrame.new(at3), 1.8, 1.3, DARK, MAT.Wood)
		column(folder, CFrame.new(at3 + Vector3.new(0, 0.5, 0)), 0.25, 1.55, ROPE, MAT.Fabric, nil, false)
		table.insert(bollards, pos(f, 3.2, DECK + 1.3))
	end
	return bollards
end

---------------------------------------------------------------- the ferry
local function ferry(folder: Instance, frame: CFrame, bollards: { Vector3 }): (Part, () -> ())
	local len, wid = 15, 5.4
	local model = Instance.new("Model")
	model.Name = "NightFerry"
	local base = frame * CFrame.new(7.6, -0.45, -(LENGTH - 8.2))
	local root = hull(model, base, len, wid, { color = TEAL_DEEP, mat = MAT.SmoothPlastic, alpha = 0.5, collide = false })
	root.Name = "Hull"
	-- lit gunwales, a high prow and a stern post with the pole lamp
	for _, side in { -1, 1 } do
		local strip = Kit.part(model, { name = "Rim", size = Vector3.new(0.16, 0.16, len * 0.8), cf = base * CFrame.new(side * (wid * 0.44 + 0.2), 1.5, 0) * CFrame.Angles(0, 0, -side * 0.28), color = TEAL, mat = MAT.Neon, alpha = 0.2, collide = false, shadow = false })
		strip.CanQuery = false
	end
	local prow = Kit.part(model, { name = "Prow", size = Vector3.new(0.4, 3.2, 0.6), cf = base * CFrame.new(0, 1.9, -len * 0.53) * CFrame.Angles(-0.45, 0, 0), color = TEAL_DEEP, mat = MAT.SmoothPlastic, alpha = 0.4, collide = false, shadow = false })
	prow.CanQuery = false
	ghostLamp(model, base * CFrame.new(0, 3.9, -len * 0.6), 0.9, 22, 1.0)
	local pole = column(model, base * CFrame.new(0, 3.4, len * 0.34), 6.2, 0.3, C(150, 170, 172), MAT.Metal, 0.35, false)
	pole.Name = "PoleLamp"
	local arm = Kit.part(model, { name = "Arm", size = Vector3.new(0.2, 0.2, 1.6), cf = base * CFrame.new(0, 6.3, len * 0.34 - 0.7), color = C(150, 170, 172), mat = MAT.Metal, alpha = 0.35, collide = false, shadow = false })
	arm.CanQuery = false
	local lampGlass, lampLight = ghostLamp(model, base * CFrame.new(0, 5.4, len * 0.34 - 1.4), 1.5, 44, 1.8)
	local ripple = blob(model, base * CFrame.new(0, 0.1, 0), Vector3.new(wid * 1.9, 0.2, len * 1.25), TEAL, 0.78)
	local motes = Instance.new("ParticleEmitter")
	motes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	motes.Color = ColorSequence.new(TEAL)
	motes.LightEmission = 1
	motes.Size = NumberSequence.new(0.4)
	motes.Lifetime = NumberRange.new(2, 4)
	motes.Rate = 5
	motes.Speed = NumberRange.new(0.4, 1.2)
	motes.SpreadAngle = Vector2.new(180, 180)
	motes.Parent = lampGlass
	-- moored fore and aft
	for _, f in { 0.22, -0.28 } do
		rope(model, bollards[if f > 0 then 1 else 2] :: Vector3, (base * CFrame.new(-wid * 0.46, 1.3, f * len)).Position)
	end
	model.Parent = folder

	-- One root, so one tween moves the whole boat
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item ~= root then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = root, item
			weld.Parent = root
			item.Anchored = false
		end
	end

	local home = root.CFrame
	local bob: Tween? = nil
	local function rock()
		bob = TweenService:Create(root, TweenInfo.new(2.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
			CFrame = home * CFrame.new(0, 0.3, 0) * CFrame.Angles(0.015, 0, 0.025),
		})
		;(bob :: Tween):Play()
	end
	rock()
	-- the lamp breathes
	TweenService:Create(lampLight, TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Brightness = 0.9 }):Play()
	TweenService:Create(ripple, TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.9 }):Play()

	-- Slips its ropes, glides out into the dark and comes back. Shared by everyone, so it only
	-- ever runs once at a time.
	local sailing = false
	local function depart()
		if sailing then
			return
		end
		sailing = true
		task.spawn(function()
			if bob then
				bob:Cancel()
			end
			root.CFrame = home
			local out = TweenService:Create(root, TweenInfo.new(3.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = home * CFrame.new(0, 0, -46) })
			out:Play()
			out.Completed:Wait()
			task.wait(2.5)
			local back = TweenService:Create(root, TweenInfo.new(3.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = home })
			back:Play()
			back.Completed:Wait()
			rock()
			sailing = false
		end)
	end
	return root, depart
end

---------------------------------------------------------------- the ferryman
-- Old Maren is drawn only while someone who may ride is near, so the pier stays a silent ruin for
-- everyone else. Actors depends on WorldService, so it is loaded here, after the world is up.
local function keepFerryman(folder: Instance, feet: Vector3, look: Vector3)
	task.spawn(function()
		local Actors: any = nil
		local maren: BasePart? = nil
		local alone = 0
		while true do
			task.wait(2)
			if not folder:IsDescendantOf(game) then
				if maren then
					maren:Destroy()
				end
				return
			end
			local near = false
			for _, player in Players:GetPlayers() do
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hrp and (hrp.Position - feet).Magnitude < 170 then
					local entry = PlayerData.get(player)
					if entry and holds(entry.data) then
						near = true
						break
					end
				end
			end
			if near then
				alone = 0
				if not maren then
					if not Actors then
						local ok, module = pcall(require, script.Parent.Parent.Services.Actors)
						if not ok then
							warn(`[NightFerry] the ferryman cannot be placed: {module}`)
							return
						end
						Actors = module
					end
					maren = Actors.npc("Old Maren, Night Ferryman", feet, look, "rook")
				end
			else
				alone += 2
				if maren and alone >= 8 then
					maren:Destroy()
					maren = nil
				end
			end
		end
	end)
end

---------------------------------------------------------------- the Far Shore landing
local function landing(parent: Instance): BasePart
	local folder = Instance.new("Folder")
	folder.Name = "NightFerryLanding"
	folder.Parent = parent
	local rng = Random.new(6162)
	for i = 0, 4 do
		for _, side in { -1, 1 } do
			Kit.part(folder, { name = "Plank", size = Vector3.new(1.86, 0.5, 2.9), pos = LANDING + Vector3.new(-4 + i * 2, 0.25, side * 1.5), color = WOODS[rng:NextInteger(1, #WOODS)], mat = MAT.WoodPlanks })
		end
	end
	for _, x in { -4.6, 4.6 } do
		for _, z in { -3.2, 3.2 } do
			column(folder, CFrame.new(LANDING + Vector3.new(x, 0.9, z)), 3.8, 0.7, DARK, MAT.Wood)
		end
	end
	-- the lantern the ferryman answers
	column(folder, CFrame.new(LANDING + Vector3.new(4.6, 3.8, -3.2)), 3.8, 0.55, DARK, MAT.Wood)
	Kit.part(folder, { name = "Arm", size = Vector3.new(0.3, 0.3, 2), pos = LANDING + Vector3.new(4.6, 5.6, -2.3), color = DARK, mat = MAT.Wood, collide = false })
	ghostLamp(folder, CFrame.new(LANDING + Vector3.new(4.6, 4.2, -1.4)), 1.2, 30, 1.4)
	-- a bollard, cargo, and a board
	column(folder, CFrame.new(LANDING + Vector3.new(-4.6, 1.4, 0)), 1.8, 1.3, DARK, MAT.Wood)
	column(folder, CFrame.new(LANDING + Vector3.new(-4.6, 1.9, 0)), 0.25, 1.55, ROPE, MAT.Fabric, nil, false)
	Scenery.barrel(folder, LANDING + Vector3.new(0.5, 0.5, -4.3), rng)
	Scenery.crate(folder, LANDING + Vector3.new(-2, 0.5, -4.6), rng)
	for _, x in { -2, 2 } do
		column(folder, CFrame.new(LANDING + Vector3.new(x, 1.6, -5.8)), 3.2, 0.45, DARK, MAT.Wood)
	end
	local board = Kit.part(folder, { name = "LandingSign", size = Vector3.new(5.6, 1.4, 0.3), cf = CFrame.new(LANDING + Vector3.new(0, 3.5, -5.8)) * CFrame.Angles(0, math.pi, 0), color = WOODS[2], mat = MAT.WoodPlanks, collide = false })
	Kit.sign(board, "NIGHT FERRY LANDING", Enum.NormalId.Front)
	blob(folder, CFrame.new(LANDING + Vector3.new(0, 0.55, 0)), Vector3.new(7, 0.1, 5), TEAL, 0.88)

	local mark = Kit.part(folder, { name = "FerryLanding", size = Vector3.new(2, 2, 2), pos = LANDING + Vector3.new(0, 2.2, 0), alpha = 1, collide = false, shadow = false })
	mark.CanQuery = false
	return mark
end

---------------------------------------------------------------- entry point
-- `parent` is the valley folder; everything built here goes under one folder in it.
function NightFerry.build(parent: Instance)
	local spot = Layout.NightFerry
	local folder = Instance.new("Folder")
	folder.Name = "NightFerry"
	folder.Parent = parent
	local rng = Random.new(6161) -- fixed seed: the same wood every time

	local out = Vector3.new(-spot.facing.X, 0, -spot.facing.Z).Unit
	local frame = CFrame.lookAt(spot.position, spot.position + out)
	shape(frame)
	prune(parent, frame)
	local bollards = pier(folder, frame, rng, spot.label)
	local _, depart = ferry(folder, frame, bollards)

	-- The prompt stands at the end of the pier, beside the ferryman.
	local function cf(f: number, r: number, y: number): CFrame
		return frame * CFrame.new(r, y, -f)
	end
	local mark = Kit.part(folder, { name = "FerryPrompt", size = Vector3.new(2, 2, 2), cf = cf(LENGTH - 3, 0, DECK + 2.2), alpha = 1, collide = false, shadow = false })
	mark.CanQuery = false
	local dock = Kit.prompt(mark, "Ride the Night Ferry", "Old Maren", 0.6)
	dock.MaxActivationDistance = 12
	keepFerryman(folder, cf(LENGTH - 2.2, -0.4, DECK).Position, -out)

	local arrival = cf(LENGTH - 15, -1.2, DECK).Position
	local back = landing(parent)
	local landPrompt = Kit.prompt(back, "Ride the Night Ferry back", "Night Ferry landing", 0.6)
	landPrompt.MaxActivationDistance = 12

	-- Crosses over: the line, a chime, then the fade and the move (WorldService.travel).
	local function ride(player: Player, mark: BasePart, destination: Vector3, look: Vector3, farewell: string?, boat: boolean)
		riding[player] = true
		task.spawn(function()
			fx(player, { kind = "sound", name = "Chime" })
			if farewell then
				say(player, { { "Old Maren", farewell } })
			end
			if boat then
				depart()
			end
			task.wait(1.8)
			local hrp = rootOf(player)
			if hrp and (hrp.Position - mark.Position).Magnitude <= RANGE + 8 then
				require(script.Parent.Parent.Services.WorldService).travel(player, destination, look)
			end
			riding[player] = nil
		end)
	end

	dock.Triggered:Connect(function(player: Player)
		local data = check(player, mark)
		if not data then
			return
		end
		if not holds(data) then
			say(player, { { spot.label, "The pier is silent. Nobody has rowed here since the Archivist drowned the ferry's ledger." } })
			return
		end
		if not met[player] then
			-- the first word is a story; the next sails
			met[player] = true
			say(player, {
				{ "Old Maren", "So you silenced the Archivist. The black water has run easier ever since." },
				{ "Old Maren", "I have not sailed since the lanterns broke. He drowned my ledger, and a ferryman will not cast off without names." },
				{ "Old Maren", "The Far Shore's gate answers only to the Portal Keystone, which the Rootvault guards. The shore itself I can reach." },
				{ "Old Maren", "Speak to me again whenever you like. I will row you over, and bring you back." },
			})
			return
		end
		ride(player, mark, FAR_ARRIVE, FAR_LOOK, "Mind the rail, lantern-bearer. Hold your light steady.", true)
	end)

	landPrompt.Triggered:Connect(function(player: Player)
		local data = check(player, back)
		if not data then
			return
		end
		if not holds(data) then
			fx(player, { kind = "toast", text = "The mooring lantern stays dark. Nobody answers the water." })
			return
		end
		ride(player, back, arrival, spot.position + out * 4, "Back to the Reach, then. Mind the boards, they are old.", false)
	end)

	Players.PlayerRemoving:Connect(function(player)
		last[player], met[player], riding[player] = nil, nil, nil
	end)
end

return NightFerry
