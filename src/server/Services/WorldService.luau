-- Builds Wickrest and the three field areas at server start, and owns the changing geometry
-- (collapsing log, hidden stones, ledges, rope bridge, Old Bridge, lanterns).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Layout = require(ReplicatedStorage:WaitForChild("Shared").Layout)
local Kit = require(script.Parent.Parent.World.Kit)
local Scenery = require(script.Parent.Parent.World.Scenery)

local at, H = Layout.at, Layout.H
local C = Color3.fromRGB
local GRASS, PATH, ROCK, WOOD, DARK = C(82, 122, 82), C(146, 128, 100), C(98, 94, 108), C(128, 92, 60), C(70, 48, 36)

local World = {}

-- A group of parts that rises into place, falls away, or snaps hidden.
local function segments(parts: { BasePart })
	local homes = {}
	for i, part in parts do
		homes[i] = { cf = part.CFrame, alpha = part.Transparency, collide = part.CanCollide }
	end
	local token = 0
	local group = { visible = true }

	function group.hide()
		token += 1
		group.visible = false
		for i, part in parts do
			part.CFrame = homes[i].cf - Vector3.new(0, 14, 0)
			part.Transparency = 1
			part.CanCollide = false
		end
	end

	function group.reveal(stagger: number?)
		token += 1
		local mine = token
		group.visible = true
		for i, part in parts do
			task.delay((i - 1) * (stagger or 0.12), function()
				if token ~= mine then
					return
				end
				part.CanCollide = homes[i].collide
				TweenService:Create(part, TweenInfo.new(0.55, Enum.EasingStyle.Back), { CFrame = homes[i].cf, Transparency = homes[i].alpha }):Play()
			end)
		end
	end

	function group.restore()
		token += 1
		group.visible = true
		for i, part in parts do
			part.CFrame = homes[i].cf
			part.Transparency = homes[i].alpha
			part.CanCollide = homes[i].collide
		end
	end

	function group.collapse()
		token += 1
		local mine = token
		group.visible = false
		for i, part in parts do
			task.delay((i - 1) * 0.08, function()
				if token ~= mine then
					return
				end
				part.CanCollide = false
				TweenService:Create(part, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					CFrame = homes[i].cf * CFrame.new(0, -24, 0) * CFrame.Angles(math.rad(25), 0, math.rad(40)),
					Transparency = 1,
				}):Play()
			end)
		end
	end

	return group
end

local function ground(parent, name: string, x0: number, x1: number, z0: number, z1: number)
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local sx, sz = x1 - x0, z1 - z0
	Kit.part(parent, { name = name, size = Vector3.new(sx, 2, sz), pos = at(cx, -1, cz), color = GRASS, mat = Enum.Material.Grass })
	-- Cliff body, slightly inset so edges read clearly.
	Kit.part(parent, { size = Vector3.new(sx - 0.6, 24, sz - 0.6), pos = at(cx, -14, cz), color = ROCK, mat = Enum.Material.Slate })
end

local function path(parent, x0: number, x1: number, z0: number, z1: number)
	Kit.part(parent, { size = Vector3.new(x1 - x0, 0.2, z1 - z0), pos = at((x0 + x1) / 2, 0.06, (z0 + z1) / 2), color = PATH, mat = Enum.Material.Ground, collide = false })
end

local function scatter(parent, rng: Random, x0: number, x1: number, z0: number, z1: number, trees: number, tufts: number, kind: string)
	for _ = 1, trees do
		local pos = at(rng:NextNumber(x0, x1), 0, rng:NextNumber(z0, z1))
		if kind == "pine" then
			Scenery.pine(parent, pos, rng:NextNumber(0.8, 1.4), rng)
		else
			Scenery.roundTree(parent, pos, rng:NextNumber(0.8, 1.2), rng)
		end
	end
	for _ = 1, tufts do
		Scenery.tuft(parent, at(rng:NextNumber(x0, x1), 0, rng:NextNumber(z0, z1)), rng)
	end
end

local function buildTown(root, rng: Random)
	local town = Instance.new("Folder")
	town.Name = "Town"
	town.Parent = root
	ground(town, "GroundTown", -40, 40, -34, 34)
	path(town, -40, 40, -4, 4)
	path(town, -5, 5, -34, -4)
	path(town, -3, 3, 4, 20)

	-- Guild hall
	local function p(x, y, z, sx, sy, sz, color, mat)
		return Kit.part(town, { size = Vector3.new(sx, sy, sz), pos = at(x, y, z), color = color, mat = mat })
	end
	local plaster, roof = C(186, 168, 140), C(86, 60, 96)
	p(0, 0.3, 27, 26, 0.6, 13, C(140, 140, 150), Enum.Material.Cobblestone)
	p(0, 6, 33, 26, 11, 1, plaster, Enum.Material.WoodPlanks)
	p(-12.5, 6, 27, 1, 11, 12, plaster, Enum.Material.WoodPlanks)
	p(12.5, 6, 27, 1, 11, 12, plaster, Enum.Material.WoodPlanks)
	for _, x in { -12.5, -6, 6, 12.5 } do
		Kit.pillar(town, at(x, 6, 21), 12, 1.4, DARK, Enum.Material.Wood)
	end
	p(0, 12, 21, 28, 1.2, 1.4, DARK, Enum.Material.Wood)
	for _, s in { -1, 1 } do
		Kit.wedge(town, {
			size = Vector3.new(30, 6, 8),
			cf = CFrame.new(at(0, 15.5, 27 + s * 4)) * CFrame.Angles(0, if s == 1 then math.pi else 0, 0),
			color = roof, mat = Enum.Material.Slate,
		})
	end
	-- Guild badge: a lantern inside a diamond.
	Kit.part(town, { size = Vector3.new(4, 4, 0.4), cf = CFrame.new(at(0, 15, 19)) * CFrame.Angles(0, 0, math.rad(45)), color = C(46, 40, 72), mat = Enum.Material.Metal, collide = false })
	Kit.part(town, { size = Vector3.new(1.2, 1.8, 0.3), pos = at(0, 15, 18.7), color = C(255, 196, 100), mat = Enum.Material.Neon, collide = false })
	local nameplate = p(0, 10.4, 20.2, 12, 1.8, 0.3, DARK, Enum.Material.Wood)
	Kit.sign(nameplate, "WICKREST GUILD", Enum.NormalId.Front)
	for _, x in { -9, 9 } do
		p(x, 7, 20.4, 2.6, 6, 0.2, C(120, 40, 60), Enum.Material.Fabric).CanCollide = false
		p(x, 7.6, 20.2, 1, 1, 0.1, C(255, 196, 100), Enum.Material.Neon).CanCollide = false
	end
	p(0, 1.8, 30, 8, 2.4, 2, WOOD, Enum.Material.WoodPlanks)

	-- Mission board
	local board = Kit.part(town, { name = "GuildBoard", size = Vector3.new(7, 4.5, 0.6), pos = Layout.Board + Vector3.new(0, 3.8, 0), color = WOOD, mat = Enum.Material.WoodPlanks })
	for _, x in { -3.6, 3.6 } do
		Kit.pillar(town, Layout.Board + Vector3.new(x, 3.2, 0), 6.4, 0.6, DARK, Enum.Material.Wood)
	end
	local header = Kit.part(town, { size = Vector3.new(8.4, 1.3, 0.9), pos = Layout.Board + Vector3.new(0, 6.8, 0), color = DARK, mat = Enum.Material.Wood })
	Kit.sign(header, "CONTRACTS", Enum.NormalId.Back)
	for i = 1, 6 do
		Kit.part(town, {
			size = Vector3.new(1.6, 1.8, 0.1),
			cf = CFrame.new(Layout.Board + Vector3.new(((i - 1) % 3 - 1) * 2.1, if i > 3 then 2.7 else 4.8, 0.36)) * CFrame.Angles(0, 0, rng:NextNumber(-0.12, 0.12)),
			color = C(236, 222, 186), collide = false,
		})
	end
	World.BoardPrompt = Kit.prompt(board, "Contracts", "Guild board")

	-- Homes
	Scenery.house(town, CFrame.new(at(27, 0, 22)), 12, 10, C(176, 140, 112), C(120, 58, 54))
	Scenery.house(town, CFrame.new(at(28, 0, -22)) * CFrame.Angles(0, math.pi, 0), 11, 10, C(150, 160, 150), C(60, 80, 104))
	Scenery.house(town, CFrame.new(at(-27, 0, -22)) * CFrame.Angles(0, math.pi, 0), 12, 9, C(172, 150, 122), C(100, 72, 52))

	-- Den: open-fronted hut where trophies and decorations appear.
	local den = Layout.Den
	local function d(off: Vector3, size: Vector3, color: Color3, mat)
		return Kit.part(town, { size = size, pos = den + off, color = color, mat = mat })
	end
	d(Vector3.new(0, 0.3, 0), Vector3.new(14, 0.6, 12), C(148, 112, 76), Enum.Material.WoodPlanks)
	d(Vector3.new(0, 4.5, 5.8), Vector3.new(14, 8, 0.6), C(160, 126, 96), Enum.Material.WoodPlanks)
	d(Vector3.new(-6.8, 4.5, 0), Vector3.new(0.6, 8, 12), C(160, 126, 96), Enum.Material.WoodPlanks)
	d(Vector3.new(6.8, 4.5, 0), Vector3.new(0.6, 8, 12), C(160, 126, 96), Enum.Material.WoodPlanks)
	d(Vector3.new(0, 9.1, 0), Vector3.new(16, 0.9, 14), C(70, 96, 90), Enum.Material.Slate)
	d(Vector3.new(0, 5, 5.3), Vector3.new(11, 0.3, 1), DARK, Enum.Material.Wood)
	local denSign = d(Vector3.new(0, 8, -6.2), Vector3.new(5, 1.4, 0.3), DARK, Enum.Material.Wood)
	Kit.sign(denSign, "THE DEN", Enum.NormalId.Front)
	local denPost = d(Vector3.new(4.8, 1.8, -4.6), Vector3.new(1, 2.4, 1), DARK, Enum.Material.Wood)
	World.DenPrompt = Kit.prompt(denPost, "Arrange", "Your den")
	Kit.light(denPost, C(255, 190, 110), 10, 0.5)

	-- Nera's survey desk
	local desk = Kit.part(town, { size = Vector3.new(4, 2.4, 2), pos = Layout.Nera + Vector3.new(0, 1.2, 2.6), color = WOOD, mat = Enum.Material.WoodPlanks })
	Kit.part(town, { size = Vector3.new(3, 0.1, 1.6), pos = Layout.Nera + Vector3.new(0, 2.46, 2.6), color = C(228, 214, 176), collide = false })
	World.NeraPrompt = Kit.prompt(desk, "Show trophies", "Surveyor Nera")

	-- Well, crates, lamps, fences
	Kit.pillar(town, at(-14, 1.2, 9), 2.4, 5, C(128, 128, 140), Enum.Material.Cobblestone)
	Kit.pillar(town, at(-14, 2.45, 9), 0.1, 3.8, C(60, 110, 150), Enum.Material.Glass)
	for _ = 1, 6 do
		Scenery.crate(town, at(rng:NextNumber(14, 22), 0, rng:NextNumber(26, 31)), rng)
	end
	for _, v in { { -18, -6 }, { 18, -6 }, { -18, 6 }, { 18, 6 }, { -36, 5 }, { 36, 5 }, { 6.5, -31 } } do
		Scenery.lantern(town, at(v[1], 0, v[2]), true)
	end
	for _, seg in { { -40, -34, -7, -34 }, { 7, -34, 40, -34 }, { -40, 34, -34, 34 }, { 15, 34, 40, 34 }, { -40, -34, -40, -7 }, { -40, 9, -40, 34 }, { 40, -34, 40, -7 }, { 40, 9, 40, 34 } } do
		Scenery.fence(town, at(seg[1], 0, seg[2]), at(seg[3], 0, seg[4]))
	end
	scatter(town, rng, -38, -34, -30, -12, 3, 8, "round")
	scatter(town, rng, 34, 38, -12, -8, 2, 6, "round")
	scatter(town, rng, -38, -34, 12, 30, 2, 8, "round")
	scatter(town, rng, -26, -10, -16, -7, 0, 12, "round")
	scatter(town, rng, 10, 32, -12, -6, 0, 14, "round")
end

local function buildRainTrail(root, rng: Random)
	local area = Instance.new("Folder")
	area.Name = "RainTrail"
	area.Parent = root
	ground(area, "GroundTrail", -72, -40, -20, 20)
	ground(area, "GroundClearing", -150, -102, -28, 28)
	path(area, -72, -40, -3, 3)
	path(area, -138, -102, -3, 3)

	local logs = {}
	for i = 0, 5 do
		table.insert(logs, Kit.part(area, { name = "Log", size = Vector3.new(5.6, 1.2, 4.4), pos = at(-74.5 - i * 5, -0.6, 0), color = DARK, mat = Enum.Material.Wood }))
	end
	World.Log = segments(logs)

	local stones = {}
	-- Stones touch each other and both banks, centred on the path, so they can be walked.
	for i, x in { -75, -81, -87, -93, -99 } do
		table.insert(stones, Kit.part(area, { name = "Stone", size = Vector3.new(6.3, 1.4, 7), pos = at(x, -0.7, if i % 2 == 0 then 1 else -1), color = C(140, 220, 230), mat = Enum.Material.Ice, alpha = 0.15 }))
	end
	World.Stones = segments(stones)
	World.Stones.hide()

	-- The worn lantern Flicker protects
	local L = Layout.Rain.Lantern
	Kit.part(area, { size = Vector3.new(3, 0.8, 3), pos = L + Vector3.new(0, 0.4, 0), color = C(110, 110, 120), mat = Enum.Material.Cobblestone })
	local worn = Kit.part(area, { name = "WornLantern", size = Vector3.new(1.4, 1.8, 1.4), pos = L + Vector3.new(0, 1.7, 0), color = C(255, 170, 80), mat = Enum.Material.Neon })
	Kit.part(area, { size = Vector3.new(1.9, 0.4, 1.9), pos = L + Vector3.new(0, 2.8, 0), color = DARK, mat = Enum.Material.Metal })
	Kit.light(worn, C(255, 170, 80), 22, 2)
	World.WornLantern = worn

	-- Socket marker by the stream
	Kit.pillar(area, Layout.Rain.Socket + Vector3.new(0, 0.15, -6), 0.3, 3.4, C(110, 110, 130), Enum.Material.Slate)

	for _, v in { { -52, 4 }, { -66, -4 }, { -110, 6 }, { -124, -8 } } do
		Scenery.lantern(area, at(v[1], 0, v[2]), false)
	end
	scatter(area, rng, -70, -44, -19, -9, 9, 20, "pine")
	scatter(area, rng, -70, -44, 9, 19, 9, 20, "pine")
	scatter(area, rng, -148, -106, -27, -18, 12, 25, "pine")
	scatter(area, rng, -148, -106, 18, 27, 12, 25, "pine")
	scatter(area, rng, -149, -143, -14, 14, 5, 8, "pine")
	for _ = 1, 9 do
		Scenery.rock(area, at(rng:NextNumber(-140, -105), 0, if rng:NextNumber() < 0.5 then rng:NextNumber(-20, -12) else rng:NextNumber(12, 20)), rng:NextNumber(0.6, 1.4), rng)
	end
end

local function buildMarkerRoad(root, rng: Random)
	local area = Instance.new("Folder")
	area.Name = "MarkerRoad"
	area.Parent = root
	ground(area, "GroundRoadNear", -30, 30, -80, -34)
	ground(area, "GroundRoadFar", -30, 30, -180, -130)
	path(area, -5, 5, -80, -34)
	path(area, -5, 5, -176, -130)

	local ledge = {}
	for i = 0, 6 do
		table.insert(ledge, Kit.part(area, { name = "Ledge", size = Vector3.new(7, 1.4, 8), pos = at(-16 + (if i % 2 == 0 then 0 else 2), -0.7, -83.5 - i * 7.2), color = C(150, 200, 230), mat = Enum.Material.Ice, alpha = 0.12 }))
	end
	World.Ledge = segments(ledge)
	World.Ledge.hide()

	local planks = {}
	for i = 0, 17 do
		table.insert(planks, Kit.part(area, { name = "Plank", size = Vector3.new(7, 0.6, 2.7), pos = at(14, -0.3, -81.3 - i * 2.76), color = WOOD, mat = Enum.Material.WoodPlanks }))
	end
	World.RopeBridge = segments(planks)
	World.RopeBridge.hide()
	for _, z in { -79, -131 } do
		for _, x in { 9.8, 18.2 } do
			Kit.pillar(area, at(x, 2, z), 4, 0.8, DARK, Enum.Material.Wood)
		end
	end

	local beacon = Kit.part(area, { name = "Beacon", size = Vector3.new(2.4, 5, 2.4), pos = Layout.Marker.Beacon + Vector3.new(0, 2.5, 0), color = C(96, 96, 112), mat = Enum.Material.Cobblestone })
	local flame = Kit.part(area, { shape = Enum.PartType.Ball, size = Vector3.one * 2, pos = Layout.Marker.Beacon + Vector3.new(0, 6, 0), color = C(74, 78, 96), mat = Enum.Material.Glass, collide = false })
	local flameLight = Kit.light(flame, C(120, 190, 255), 34, 3)
	flameLight.Enabled = false
	World.BeaconPart = beacon
	function World.setBeacon(on: boolean)
		flame.Material = if on then Enum.Material.Neon else Enum.Material.Glass
		flame.Color = if on then C(120, 190, 255) else C(74, 78, 96)
		flameLight.Enabled = on
	end

	local post = Kit.pillar(area, Layout.Marker.Sign + Vector3.new(0, 2.5, 0), 5, 0.7, DARK, Enum.Material.Wood)
	local signBoard = Kit.part(area, { name = "ErasedSign", size = Vector3.new(6, 2.6, 0.4), cf = CFrame.new(Layout.Marker.Sign + Vector3.new(0, 4.6, 0.4)) * CFrame.Angles(0, 0, 0.08), color = WOOD, mat = Enum.Material.WoodPlanks })
	Kit.sign(signBoard, "// - - - -  ROAD", Enum.NormalId.Back)
	World.SignBoard, World.SignPost = signBoard, post

	for _, v in { { -7, -44 }, { 7, -62 }, { -7, -148 } } do
		Scenery.lantern(area, at(v[1], 0, v[2]), false)
	end
	scatter(area, rng, -29, -23, -78, -36, 10, 16, "pine")
	scatter(area, rng, 23, 29, -78, -36, 10, 16, "pine")
	scatter(area, rng, -29, -20, -178, -132, 12, 20, "pine")
	scatter(area, rng, 20, 29, -178, -132, 12, 20, "pine")
	for _ = 1, 8 do
		Scenery.rock(area, at(rng:NextNumber(-22, 22), 0, rng:NextNumber(-178, -172)), rng:NextNumber(0.7, 1.5), rng)
	end
end

local function buildOldBridge(root, rng: Random)
	local area = Instance.new("Folder")
	area.Name = "OldBridge"
	area.Parent = root
	ground(area, "GroundEast", 40, 100, -30, 30)
	ground(area, "GroundFar", 150, 195, -24, 24)
	path(area, 40, 100, -4, 4)
	path(area, 150, 180, -4, 4)

	-- Arena flagstones and broken columns
	Kit.pillar(area, at(78, 0.05, 0), 0.1, 40, C(132, 128, 142), Enum.Material.Cobblestone).CanCollide = false
	for _, v in { { 58, -24, 9 }, { 58, 24, 6 }, { 76, -26, 5 }, { 76, 26, 10 }, { 96, 24, 8 } } do
		Kit.pillar(area, at(v[1], v[3] / 2, v[2]), v[3], 3.2, C(150, 146, 160), Enum.Material.Cobblestone)
		Kit.part(area, { size = Vector3.new(4.2, 1, 4.2), pos = at(v[1], 0.5, v[2]), color = C(110, 108, 122), mat = Enum.Material.Slate })
	end

	local deck = {}
	for i = 0, 11 do
		local x = 102.1 + i * 4.16
		table.insert(deck, Kit.part(area, { name = "Bridge", size = Vector3.new(4.2, 1.2, 10), pos = at(x, -0.6, 0), color = WOOD, mat = Enum.Material.WoodPlanks }))
		for _, z in { -5.2, 5.2 } do
			table.insert(deck, Kit.part(area, { name = "Rail", size = Vector3.new(0.5, 3, 0.5), pos = at(x, 1.5, z), color = DARK, mat = Enum.Material.Wood }))
			table.insert(deck, Kit.part(area, { name = "Rope", size = Vector3.new(4.2, 0.25, 0.25), pos = at(x, 2.9, z), color = C(255, 208, 130), mat = Enum.Material.Neon, collide = false }))
		end
	end
	World.OldBridge = segments(deck)
	World.OldBridge.hide()

	World.NearLantern = Scenery.lantern(area, Layout.Warden.Socket + Vector3.new(0, 0, -1), false)
	World.FarLantern = Scenery.lantern(area, Layout.Warden.Far + Vector3.new(0, 0, -6), false)
	local anchor = Kit.part(area, { name = "FarAnchor", size = Vector3.new(3, 3, 3), pos = Layout.Warden.Far + Vector3.new(0, 1.5, 0), color = C(96, 96, 112), mat = Enum.Material.Cobblestone })
	World.FarAnchor = anchor
	for _, z in { -7, 7 } do
		Kit.pillar(area, at(99, 3, z), 6, 2, C(110, 108, 122), Enum.Material.Cobblestone)
		Kit.pillar(area, at(151, 3, z), 6, 2, C(110, 108, 122), Enum.Material.Cobblestone)
	end
	scatter(area, rng, 42, 54, -29, -12, 6, 14, "pine")
	scatter(area, rng, 42, 54, 12, 29, 6, 14, "pine")
	scatter(area, rng, 170, 192, -22, -10, 8, 16, "pine")
	scatter(area, rng, 170, 192, 10, 22, 8, 16, "pine")
	Scenery.house(area, CFrame.new(at(186, 0, 0)) * CFrame.Angles(0, math.rad(90), 0), 10, 8, C(120, 116, 130), C(60, 62, 82))
end

local function buildBackdrop(root, rng: Random)
	-- River and mist far below, mountains around the edges.
	Kit.part(root, { name = "River", size = Vector3.new(900, 1, 800), pos = at(20, -27, -60), color = C(42, 82, 112), mat = Enum.Material.Glass, alpha = 0.1, collide = false })
	for _ = 1, 46 do
		local a = rng:NextNumber(0, math.pi * 2)
		local pos = Vector3.new(20 + math.cos(a) * rng:NextNumber(270, 360), H - 30, -60 + math.sin(a) * rng:NextNumber(240, 330))
		local w, h = rng:NextNumber(50, 110), rng:NextNumber(60, 130)
		local turn = CFrame.Angles(0, rng:NextNumber(0, 6), 0)
		for _, s in { 0, math.pi } do
			Kit.wedge(root, { size = Vector3.new(w, h, w / 2), cf = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * turn * CFrame.Angles(0, s, 0) * CFrame.new(0, 0, -w / 4), color = C(64, 72, 104), mat = Enum.Material.Slate, collide = false, shadow = false })
		end
	end
end

local function setupLighting()
	Lighting.ClockTime = 17.3
	Lighting.GeographicLatitude = 30
	Lighting.Brightness = 2.2
	Lighting.Ambient = C(108, 108, 138)
	Lighting.OutdoorAmbient = C(136, 136, 166)
	Lighting.ColorShift_Top = C(255, 200, 150)
	Lighting.EnvironmentDiffuseScale = 0.4
	for _, child in Lighting:GetChildren() do
		if child:IsA("PostEffect") or child:IsA("Atmosphere") then
			child:Destroy()
		end
	end
	local function make(class: string, props: { [string]: any })
		local inst = Instance.new(class)
		for k, v in props do
			(inst :: any)[k] = v
		end
		inst.Parent = Lighting
	end
	make("Atmosphere", { Density = 0.3, Offset = 0.2, Color = C(184, 176, 206), Decay = C(108, 96, 140), Glare = 0.3, Haze = 1.6 })
	make("BloomEffect", { Intensity = 0.35, Size = 22, Threshold = 1.5 })
	make("ColorCorrectionEffect", { Saturation = 0.1, Contrast = 0.1, TintColor = C(255, 242, 232) })
	make("SunRaysEffect", { Intensity = 0.08, Spread = 0.8 })
end

local function setupSpawn(root)
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		-- Play session only: the Studio place itself is not changed.
		baseplate.Transparency = 1
		baseplate.CanCollide = false
		for _, child in baseplate:GetChildren() do
			if child:IsA("Texture") then
				child.Transparency = 1
			end
		end
	end
	for _, d in Workspace:GetDescendants() do
		if d:IsA("SpawnLocation") then
			d.Enabled = false
			d.Transparency = 1
			d.CanCollide = false
			for _, c in d:GetChildren() do
				if c:IsA("Decal") then
					c.Transparency = 1
				end
			end
		end
	end
	local pad = Instance.new("SpawnLocation")
	pad.Name = "GuildSpawn"
	pad.Size = Vector3.new(8, 0.4, 8)
	pad.Position = Layout.Spawn + Vector3.new(0, 0.2, 0)
	pad.Anchored = true
	pad.Transparency = 1
	pad.CanCollide = false
	pad.Duration = 0
	pad.Parent = root

	-- Falling off anywhere resets the character; any run continues from its checkpoint.
	local catch = Kit.part(root, { name = "FallCatch", size = Vector3.new(400, 2, 280), pos = at(20, -16, -70), alpha = 1, collide = false })
	catch.Touched:Connect(function(hit)
		local model = hit:FindFirstAncestorOfClass("Model")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Health = 0
		end
	end)
end

local function build(name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	local actors = Instance.new("Folder")
	actors.Name = "Actors"
	actors.Parent = folder
	World.Folder, World.Actors = folder, actors

	local rng = Random.new(1212) -- fixed seed: the same village every time
	buildTown(folder, rng)
	buildRainTrail(folder, rng)
	buildMarkerRoad(folder, rng)
	buildOldBridge(folder, rng)
	buildBackdrop(folder, rng)
	return folder
end

-- Edit-mode preview only: the same geometry, without touching lighting, spawns or the Baseplate.
function World.preview(): Folder
	local folder = build("LanternOathPreview")
	World.Stones.restore()
	World.Ledge.restore()
	World.OldBridge.restore()
	folder.Parent = Workspace
	return folder
end

function World.start()
	for _, name in { "LanternOath", "LanternOathPreview" } do
		local old = Workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local folder = build("LanternOath")
	setupLighting()
	setupSpawn(folder)
	folder.Parent = Workspace

	for _, player in Players:GetPlayers() do
		if player.Character then
			task.spawn(player.LoadCharacter, player)
		end
	end
	print("[World] built")
end

return World
