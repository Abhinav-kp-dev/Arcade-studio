-- The chapter-map screen (config: shared/Config/MapRoutes, art: UI/MapArt).
--
-- UIController opens it with MapView.open(id, profile) and refreshes it with MapView.update(profile).
-- The map is ONE content frame inside a clipped view; zooming and panning only move that frame's
-- Position and Size. Map art is sized in scale (so it zooms with the frame), while icons, labels,
-- markers and arrows are placed by scale but sized in pixels (so they stay readable at any zoom).
--
-- Space: world studs, north up (north = -Z). Zoom 1 fits the whole map in the view; a layer label's
-- `minZoom` is on that same scale. `ppu` = logical pixels per stud = fit * zoom.
--
-- Controls: drag / one-finger drag / right stick / d-pad pan (and turn Follow off); wheel, pinch,
-- +/- buttons and R1/L1 zoom (under the cursor or pinch); Follow button or Y; Route button or X
-- toggles the route; X button, Esc or B closes; A or a tap dismisses the story card.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapRoutes = require(Shared.Config.MapRoutes)
local Theme = require(script.Parent.Theme)
local MapArt = require(script.Parent.MapArt)
local Device = require(script.Parent.Parent:WaitForChild("Visuals"):WaitForChild("Device"))

local make, text, button = Theme.make, Theme.text, Theme.button
local C = Color3.fromRGB
local V2 = Vector2.new
local U = UDim2

local MapView = {}

local player = Players.LocalPlayer

local ZOOM_MAX = 8
local START_ZOOM = 2.2
local FAR_FROM_ROUTE = 60 -- studs, flat
local AWAY_Z = 2400 -- the instanced arenas lie beyond this
local PAN_SPEED = 420 -- logical px per second at full stick
local PLAYER_COLOR = C(46, 128, 240)
local EDGE_COLOR = C(240, 120, 30)
local ACTION = "LanternMapInput"

local S: any = nil -- the open screen's state; nil when closed
local seenStory: { [string]: boolean } = {}

-- ---------------------------------------------------------------- helpers

local function uiScaleFor(w: number, h: number): number
	if Device.handheld then
		return math.clamp(math.min(w / 900, h / 460), 0.92, 1.2)
	end
	return math.clamp(math.min(w / 1180, h / 660), 0.75, 1.15)
end

local function flat(a: Vector3, bx: number, bz: number): number
	local dx, dz = a.X - bx, a.Z - bz
	return math.sqrt(dx * dx + dz * dz)
end

local function connect(s: any, signal: RBXScriptSignal, fn: (...any) -> ())
	table.insert(s.conns, signal:Connect(fn))
end

local function frac(s: any, x: number, z: number): (number, number)
	return (x - s.b[1]) / s.bw, (z - s.b[3]) / s.bh
end

-- ---------------------------------------------------------------- transform (pan / zoom)

local function clampCenter(s: any)
	local ppu = s.ppu
	local mg = 70 / ppu
	s.cx = MapArt.clampAxis(s.cx, s.b[1], s.b[2], s.vw / 2 / ppu, mg)
	s.cz = MapArt.clampAxis(s.cz, s.b[3], s.b[4], s.vh / 2 / ppu, mg)
end

local function setPpu(s: any)
	s.ppu = s.fit * s.zoom
end

local function applyTransform(s: any)
	local ppu = s.ppu
	s.content.Size = U.fromOffset(s.bw * ppu, s.bh * ppu)
	s.content.Position = U.fromOffset(s.vw / 2 - (s.cx - s.b[1]) * ppu, s.vh / 2 - (s.cz - s.b[3]) * ppu)
	s.dirty = false
end

local function setFollow(s: any, on: boolean)
	if s.follow == on then
		return
	end
	s.follow = on
	s.followBtn.BackgroundColor3 = if on then Theme.GoldDeep else Theme.Raised
end

-- Pans by a screen delta in real pixels.
local function panBy(s: any, dx: number, dy: number)
	local k = 1 / (s.ui * s.ppu)
	s.cx -= dx * k
	s.cz -= dy * k
	clampCenter(s)
	s.dirty = true
	s.dragAccum += math.abs(dx) + math.abs(dy)
	if s.dragAccum > 4 then
		setFollow(s, false)
	end
end

-- Zoom target about a view-local point (logical px); eased in step().
local function zoomTo(s: any, zoom: number, sx: number, sy: number)
	s.zoomTarget = math.clamp(zoom, s.zoomMin, ZOOM_MAX)
	if s.follow then
		sx, sy = s.vw / 2, s.vh / 2
	end
	s.anchorX, s.anchorY = sx, sy
	s.anchorWX = MapArt.toWorld(sx, s.cx, s.ppu, s.vw)
	s.anchorWZ = MapArt.toWorld(sy, s.cz, s.ppu, s.vh)
	s.zooming = true
end

-- Zoom at once (pinch).
local function zoomNow(s: any, zoom: number, sx: number, sy: number)
	zoom = math.clamp(zoom, s.zoomMin, ZOOM_MAX)
	if s.follow then
		sx, sy = s.vw / 2, s.vh / 2
	end
	local old = s.ppu
	s.zoom, s.zoomTarget, s.zooming = zoom, zoom, false
	setPpu(s)
	s.cx = MapArt.zoomAnchor(s.cx, old, s.ppu, sx, s.vw)
	s.cz = MapArt.zoomAnchor(s.cz, old, s.ppu, sy, s.vh)
	clampCenter(s)
	s.dirty = true
end

local function pointerToView(s: any, x: number, y: number): (number, number)
	local p = s.view.AbsolutePosition
	return (x + s.bias.X - p.X) / s.ui, (y + s.bias.Y - p.Y) / s.ui
end

-- ---------------------------------------------------------------- dashed lines (pooled frames)

local function newDasher(parent: Instance, cap: number): any
	return { parent = parent, frames = {}, cap = cap, used = 0, shown = 0 }
end

local function dashAdd(d: any, fx: number, fz: number, len: number, thick: number, rot: number, color: Color3)
	d.used += 1
	local f = d.frames[d.used]
	if not f then
		f = make("Frame", { AnchorPoint = V2(0.5, 0.5), BorderSizePixel = 0, Parent = d.parent }, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
		d.frames[d.used] = f
	end
	f.Position = U.fromScale(fx, fz)
	f.Size = U.fromOffset(len, thick)
	f.Rotation = rot
	f.BackgroundColor3 = color
	f.Visible = true
end

local function dashEnd(d: any)
	for i = d.used + 1, d.shown do
		d.frames[i].Visible = false
	end
	d.shown = d.used
	d.used = 0
end

local function dashSegment(s: any, d: any, x1: number, z1: number, x2: number, z2: number, color: Color3, thick: number, period: number)
	local dx, dz = x2 - x1, z2 - z1
	local px = math.sqrt(dx * dx + dz * dz) * s.ppu
	if px < 1 then
		return
	end
	local n = math.max(1, math.floor(px / period + 0.5))
	local per = px / n
	local dl = math.clamp(per * 0.58, 4, 14)
	local rot = math.deg(math.atan2(dz, dx))
	for k = 1, n do
		if d.used >= d.cap then
			return
		end
		local t = (k - 0.5) / n
		dashAdd(d, (x1 + dx * t - s.b[1]) / s.bw, (z1 + dz * t - s.b[3]) / s.bh, dl, thick, rot, color)
	end
end

local function rebuildDashes(s: any)
	s.dashDirty = false
	if not s.routeShown then
		return
	end
	for _, r in s.routes do
		local cps = r.route.checkpoints
		local d = r.dasher
		local total = 0
		for i = 1, #cps - 1 do
			total += math.sqrt((cps[i + 1].position.X - cps[i].position.X) ^ 2 + (cps[i + 1].position.Z - cps[i].position.Z) ^ 2) * s.ppu
		end
		local period = math.max(16, total / d.cap)
		for i = 1, #cps - 1 do
			local a, b = cps[i].position, cps[i + 1].position
			local done = i + 1 <= r.progress
			dashSegment(s, d, a.X, a.Z, b.X, b.Z, if done then r.dim else r.color, if done then 3 else 4.5, period)
		end
		dashEnd(d)
	end
end

-- ---------------------------------------------------------------- labels fading with zoom

local function fadeLabels(s: any)
	local z = s.zoom
	for _, e in s.labelList do
		local a = if e.always then 1 else math.clamp((z - (e.minZoom - 0.3)) / 0.3, 0, 1)
		if math.abs(a - e.alpha) > 0.01 then
			e.alpha = a
			e.label.Visible = a > 0.02
			e.label.TextTransparency = 1 - a
			e.label.TextStrokeTransparency = 1 - a * 0.65
		end
	end
end

-- ---------------------------------------------------------------- route objects

local function destroyRoutes(s: any)
	for _, t in s.routeTweens do
		t:Cancel()
	end
	s.routeTweens = {}
	s.routeLayer:ClearAllChildren()
	for i = #s.labelList, 1, -1 do
		if s.labelList[i].marker then
			table.remove(s.labelList, i)
		end
	end
	s.routes = {}
	s.markers = {}
end

local function hiddenAt(r: any, i: number): boolean
	return r.route.checkpoints[i].kind == "entrance" and i > r.progress
end

local function noteFor(cp: any, py: number?): string?
	local dy = if py then cp.position.Y - py else 0
	if cp.kind == "stairs" or dy > 8 then
		return "climb"
	elseif cp.kind == "passage" or dy < -8 then
		return "underground"
	end
	return nil
end

local function markerText(r: any, i: number, note: string?): string
	local cp = r.route.checkpoints[i]
	if hiddenAt(r, i) then
		return if i == r.progress + 1 then "Hidden entrance" else ""
	end
	return if note and i == r.progress + 1 then `{cp.label} ({note})` else cp.label
end

local function styleMarker(s: any, r: any, i: number)
	local m = r.markers[i]
	if not m then
		return
	end
	local state = if i <= r.progress then "done" elseif i == r.progress + 1 then "next" else "todo"
	if m.owner ~= r then
		-- a marker shared with the main route is styled by it; this route only wants its ring there
		if state == "next" then
			r.ring.Parent = m.holder
		elseif r.ring.Parent == m.holder then
			r.ring.Parent = nil
		end
		return
	end
	local hidden = hiddenAt(r, i)
	local key = `{state}{if hidden then "h" else ""}`
	if m.key == key then
		return
	end
	m.key = key
	local size = if state == "next" then 36 else 28
	m.holder.Size = U.fromOffset(size, size)
	m.badge.BackgroundColor3 = if state == "done" then C(52, 140, 84) else C(34, 30, 52)
	m.stroke.Color = if state == "next" then r.accent elseif state == "done" then Theme.Cream else C(200, 192, 220)
	m.stroke.Thickness = if state == "next" then 3 else 2
	m.glyph.Visible = state ~= "done" and not hidden
	m.tick.Visible = state == "done"
	m.q.Visible = hidden
	m.q.TextColor3 = if state == "next" then r.accent else Theme.Muted
	m.label.Text = markerText(r, i, nil)
	m.entry.always = state == "next" or (state == "done" and r.route.checkpoints[i].kind == "entrance")
	m.entry.minZoom = 2.2
	m.entry.alpha = -1
	s.fadeDirty = true
	if state == "next" then
		r.ring.Parent = m.holder
	elseif r.ring.Parent == m.holder then
		r.ring.Parent = nil
	end
end

local function makeMarker(s: any, r: any, i: number): any
	local cp = r.route.checkpoints[i]
	local x, z = cp.position.X, cp.position.Z
	-- an extra route may start on a checkpoint the main route already drew
	for _, m in s.markers do
		if math.abs(m.x - x) < 4 and math.abs(m.z - z) < 4 then
			return m
		end
	end
	local fx, fz = frac(s, x, z)
	local holder = make("Frame", {
		AnchorPoint = V2(0.5, 0.5), Position = U.fromScale(fx, fz), Size = U.fromOffset(28, 28), BackgroundTransparency = 1,
		ZIndex = 10 + i, Parent = s.routeLayer,
	})
	local stroke = make("UIStroke", { Color = Theme.Cream, Thickness = 2 })
	local badge = make("Frame", { Size = U.fromScale(1, 1), BackgroundColor3 = C(34, 30, 52), BorderSizePixel = 0, Parent = holder }, { make("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke })
	local glyph = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U.fromScale(0.5, 0.5), Size = U.fromScale(0.6, 0.6), BackgroundTransparency = 1, Parent = badge })
	MapArt.kindGlyph(glyph, cp.kind, Theme.Cream, C(34, 30, 52))
	local tick = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U.fromScale(0.5, 0.5), Size = U.fromScale(0.7, 0.7), BackgroundTransparency = 1, Visible = false, Parent = badge })
	MapArt.tick(tick, Theme.Cream)
	local q = text({ Text = "?", Font = Theme.Heavy, TextSize = 20, TextWrapped = false, Size = U.fromScale(1, 1), Visible = false, ZIndex = 3, Parent = badge })
	local label = make("TextLabel", {
		AnchorPoint = V2(0.5, 0), Position = U.new(0.5, 0, 1, 3), Size = U.fromOffset(200, 20), BackgroundTransparency = 1, Text = cp.label,
		Font = s.style.labelFont, TextSize = s.style.labelSize + 1, TextColor3 = s.style.labelInk, TextStrokeColor3 = s.style.labelHalo,
		TextStrokeTransparency = 0.35, TextWrapped = false, Parent = holder,
	})
	local entry = { label = label, minZoom = 2.2, alpha = -1, always = false, marker = true }
	table.insert(s.labelList, entry)
	local m = { holder = holder, badge = badge, stroke = stroke, glyph = glyph, tick = tick, q = q, label = label, entry = entry, x = x, z = z, owner = r, key = "" }
	table.insert(s.markers, m)
	return m
end

local function buildLegend(s: any)
	local legend = s.legend
	for _, child in legend:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local style = s.style
	local function row(order: number, label: string, swatch: (Frame) -> ())
		local r = make("Frame", { Size = U.new(1, 0, 0, 18), BackgroundTransparency = 1, LayoutOrder = order, Parent = legend })
		local sw = make("Frame", { Size = U.fromOffset(28, 18), BackgroundTransparency = 1, Parent = r })
		swatch(sw)
		text({
			Text = label, Font = Theme.Body, TextSize = 13, TextColor3 = style.plateInk, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false,
			Position = U.fromOffset(32, 0), Size = U.new(1, -32, 1, 0), Parent = r,
		})
	end
	local function dashes(color: Color3): (Frame) -> ()
		return function(sw)
			for k = 0, 2 do
				make("Frame", { Position = U.fromOffset(k * 9 + 1, 7), Size = U.fromOffset(6, 4), BackgroundColor3 = color, BorderSizePixel = 0, Parent = sw }, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
			end
		end
	end
	row(1, "You", function(sw)
		make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U.fromOffset(14, 9), Size = U.fromOffset(13, 13), BackgroundColor3 = PLAYER_COLOR, BorderSizePixel = 0, Parent = sw }, {
			make("UICorner", { CornerRadius = UDim.new(1, 0) }), make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }),
		})
	end)
	for i, r in s.routes do
		row(2 + i, if i == 1 then "Route" else r.route.label, dashes(r.color))
	end
	row(20, "Dungeon", function(sw)
		local b = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U.fromOffset(14, 9), Size = U.fromOffset(16, 16), BackgroundColor3 = C(34, 30, 52), BorderSizePixel = 0, Parent = sw }, {
			make("UICorner", { CornerRadius = UDim.new(1, 0) }), make("UIStroke", { Color = Theme.Cream, Thickness = 1.5 }),
		})
		text({ Text = "?", Font = Theme.Heavy, TextSize = 12, TextColor3 = Theme.Gold, TextWrapped = false, Size = U.fromScale(1, 1), Parent = b })
	end)
end

local function restyleRoute(s: any, r: any)
	for i = 1, #r.route.checkpoints do
		styleMarker(s, r, i)
	end
	s.dashDirty = true
end

local function buildRoutes(s: any, list: { any })
	destroyRoutes(s)
	for ri, route in list do
		local main = ri == 1
		local color = if main then s.style.route else s.style.extra
		local r = {
			route = route, main = main, color = color, dim = color:Lerp(s.style.paper, 0.55), accent = if main then Theme.Gold else s.style.extra,
			progress = -1, markers = {}, dasher = newDasher(s.routeLayer, 300),
		}
		-- the pulse that marks the next checkpoint: a ring that grows and fades, forever
		local scale = make("UIScale", {})
		local stroke = make("UIStroke", { Color = r.accent, Thickness = 3, Transparency = 0.2 })
		r.ring = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U.fromScale(0.5, 0.5), Size = U.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, {
			make("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke, scale,
		})
		local info = TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1)
		local t1 = TweenService:Create(scale, info, { Scale = 1.9 })
		local t2 = TweenService:Create(stroke, info, { Transparency = 1 })
		t1:Play()
		t2:Play()
		table.insert(s.routeTweens, t1)
		table.insert(s.routeTweens, t2)
		for i = 1, #route.checkpoints do
			r.markers[i] = makeMarker(s, r, i)
		end
		table.insert(s.routes, r)
	end
	local ids = {}
	for _, r in s.routes do
		table.insert(ids, r.route.id)
	end
	s.routeSig = table.concat(ids, ",")
	buildLegend(s)
end

-- ---------------------------------------------------------------- status bar and progress

local function setBar(s: any, status: string, detail: string, tone: Color3)
	if s.barStatus ~= status or s.barDetail ~= detail then
		s.barStatus, s.barDetail = status, detail
		s.statusLabel.Text = status
		s.detailLabel.Text = detail
	end
	s.statusLabel.TextColor3 = tone
end

local function activeRoute(s: any): any
	for _, r in s.routes do
		if r.progress < #r.route.checkpoints then
			return r
		end
	end
	return s.routes[1]
end

local function refreshProgress(s: any)
	local r = activeRoute(s)
	if not r then
		return
	end
	local line = `Checkpoint {math.max(r.progress, 0)} of {#r.route.checkpoints}`
	if #s.routes > 1 or not r.main then
		line = `{r.route.label}: {line}`
	end
	if s.progressLabel.Text ~= line then
		s.progressLabel.Text = line
	end
end

-- Recomputed a few times a second: far-from-route state, notes, the status bar and the guide line.
local function refreshStatus(s: any)
	local r = activeRoute(s)
	if not r then
		return
	end
	local cps = r.route.checkpoints
	local p = r.progress
	local nxt = cps[p + 1]
	local style = s.style
	local tracked = s.mode == "town"
	local note = nil
	if nxt then
		note = noteFor(nxt, if s.mode == "town" or s.mode == "off" then s.py else nil)
		-- keep the next marker's caption in step with the note
		local m = r.markers[p + 1]
		if m and m.owner == r then
			local want = markerText(r, p + 1, note)
			if m.label.Text ~= want then
				m.label.Text = want
			end
		end
	end
	local nextName = if nxt then (if hiddenAt(r, p + 1) then "the hidden entrance" else nxt.label) else ""
	local hint = if nxt and nxt.hint then nxt.hint else ""
	if note and nxt then
		hint = if hint ~= "" then `{hint} ({note})` else note
	end

	local guide = false
	local status, detail, tone = "", hint, style.plateAccent
	if s.mode == "away" then
		status = "Away on a contract"
		detail = "Your arrow returns when you are back in town."
		if hint ~= "" then
			detail = `{detail} Next: {hint}`
		end
	elseif s.mode == "off" then
		status = "You are off the map"
		tone = EDGE_COLOR
	elseif not nxt then
		status = "Route complete"
		detail = if r.main and s.info.entrance then `{s.info.entrance.label} awaits.` else "The way is marked."
	else
		status = `Next: {nextName}`
		if tracked and s.hasPos then
			-- distance from the player to the segment just walked and the one ahead
			local nx2, nz2, dist = 0, 0, math.huge
			local b = nxt.position
			if p >= 1 then
				local a = cps[p].position
				nx2, nz2, dist = MapArt.nearestOnSegment(s.px, s.pz, a.X, a.Z, b.X, b.Z)
				if p >= 2 then
					local a0 = cps[p - 1].position
					local mx, mz, md = MapArt.nearestOnSegment(s.px, s.pz, a0.X, a0.Z, a.X, a.Z)
					if md < dist then
						nx2, nz2, dist = mx, mz, md
					end
				end
			else
				nx2, nz2 = b.X, b.Z
				dist = flat(b, s.px, s.pz)
			end
			if dist > FAR_FROM_ROUTE then
				status = `Return to {nextName}`
				tone = EDGE_COLOR
				guide = true
				s.guideX, s.guideZ = nx2, nz2
			end
		end
	end
	setBar(s, status, detail, tone)
	s.guideOn = guide and s.routeShown
	if not s.guideOn and s.guideShown then
		dashEnd(s.guideDasher)
		s.guideShown = false
	end
end

-- ---------------------------------------------------------------- profile -> routes

local function syncRoutes(s: any)
	local list = MapRoutes.routesFor(s.id, s.profile)
	local ids = {}
	for _, route in list do
		table.insert(ids, route.id)
	end
	if table.concat(ids, ",") ~= s.routeSig then
		buildRoutes(s, list)
	end
	for _, r in s.routes do
		local p = MapRoutes.progress(s.id, r.route, s.profile)
		if p ~= r.progress then
			r.progress = p
			-- every marker can change when progress moves; styleMarker skips the unchanged ones
			restyleRoute(s, r)
		end
	end
	refreshProgress(s)
end

-- ---------------------------------------------------------------- layout

local function layout(s: any)
	local abs = s.root.AbsoluteSize
	if abs.X < 20 or abs.Y < 20 then
		abs = workspace.CurrentCamera.ViewportSize
	end
	local ui = uiScaleFor(abs.X, abs.Y)
	s.ui = ui
	s.uiScale.Scale = ui
	local lw, lh = abs.X / ui, abs.Y / ui
	local topExtra = math.max(0, GuiService.TopbarInset.Max.Y - s.root.AbsolutePosition.Y)
	local top = topExtra / ui + 6
	s.body.Size = U.fromOffset(lw, lh)
	local fw, fh = lw - 24, math.max(120, lh - top - 10)
	local t = s.style.frameWidth
	s.frame.Position = U.fromOffset(12, top)
	s.frame.Size = U.fromOffset(fw, fh)
	local vw, vh = fw - 2 * t, fh - 2 * t
	s.vw, s.vh = vw, vh
	s.view.Position = U.fromOffset(t, t)
	s.view.Size = U.fromOffset(vw, vh)

	s.fit = 0.96 * math.min(vw / s.bw, vh / s.bh)
	s.zoomMin = 1
	s.zoom = math.clamp(s.zoom, 1, ZOOM_MAX)
	s.zoomTarget = math.clamp(s.zoomTarget, 1, ZOOM_MAX)
	setPpu(s)

	-- controls: a column down the right edge, every touch target at least 44 real pixels
	local minBtn = math.ceil(44 / ui)
	local btn = math.clamp(math.floor((vh - 16 - 24) / 5), minBtn, math.max(54, minBtn))
	local colX = vw - btn - 8
	for i, b in s.buttons do
		b.Size = U.fromOffset(btn, btn)
		b.Position = U.fromOffset(colX, 8 + (i - 1) * (btn + 6))
	end
	local cs = math.clamp(btn - 6, 40, 48)
	s.compass.Size = U.fromOffset(cs, cs)
	s.compass.Position = U.fromOffset(colX - cs - 8, 8)
	local plateW = math.clamp(colX - cs - 32, 150, 320)
	s.plate.Size = U.fromOffset(plateW, 56)
	s.legend.Position = U.fromOffset(8, 70)
	s.legend.Visible = vh > 250
	local barW = math.clamp(vw - 2 * (btn + 16), 220, 640)
	s.bar.Size = U.fromOffset(barW, 66)
	s.bar.Position = U.fromOffset(vw / 2, vh - 8)
	if s.story then
		s.storyCard.Size = U.fromOffset(math.min(460, vw - 32), math.min(250, vh - 24))
	end
	clampCenter(s)
	s.dirty = true
	s.dashDirty = true
	s.lastDashZoom = -1
end

-- ---------------------------------------------------------------- build

local function ctrl(s: any, props: { [string]: any }, onClick: () -> ()): TextButton
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.Raised
	props.ZIndex = 60
	props.Parent = s.view
	return button(props, onClick)
end

local function dismissStory(s: any)
	if s.story then
		s.story:Destroy()
		s.story = nil
	end
end

local function showStory(s: any)
	if seenStory[s.id] then
		return
	end
	seenStory[s.id] = true
	local style = s.style
	local dim = make("TextButton", {
		Name = "Story", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
		BorderSizePixel = 0, Size = U.fromScale(1, 1), ZIndex = 100, Parent = s.view,
	})
	dim.Activated:Connect(function()
		dismissStory(s)
	end)
	s.story = dim
	local card = make("Frame", {
		AnchorPoint = V2(0.5, 0.5), Position = U.fromScale(0.5, 0.5), Size = U.fromOffset(460, 250), BackgroundColor3 = style.plate,
		BorderSizePixel = 0, ZIndex = 101, Parent = dim,
	}, { make("UICorner", { CornerRadius = UDim.new(0, 14) }), make("UIStroke", { Color = style.frameLine, Thickness = 2.5 }) })
	s.storyCard = card
	card.Size = U.fromOffset(math.min(460, s.vw - 32), math.min(250, s.vh - 24))
	text({
		Text = s.info.title, Font = style.titleFont, TextSize = 26, TextColor3 = style.plateAccent, Position = U.fromOffset(18, 12), Size = U.new(1, -36, 0, 34),
		TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, ZIndex = 102, Parent = card,
	})
	text({
		Text = s.info.story, Font = Theme.Body, TextSize = 16, TextColor3 = style.plateInk, Position = U.fromOffset(18, 52), Size = U.new(1, -36, 1, -112),
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 102, Parent = card,
	})
	text({
		Text = "Tap anywhere to continue", Font = Theme.Bold, TextSize = 13, TextColor3 = style.plateAccent, AnchorPoint = V2(0.5, 1),
		Position = U.new(0.5, 0, 1, -12), Size = U.new(1, -36, 0, 20), ZIndex = 102, Parent = card,
	})
end

local function build(s: any)
	local style, info = s.style, s.info
	local gui = make("ScreenGui", {
		Name = "LanternMap", ResetOnSpawn = false, DisplayOrder = 40, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	s.gui = gui
	s.root = make("Frame", { Name = "Root", BackgroundTransparency = 1, Size = U.fromScale(1, 1), Parent = gui })
	-- the backdrop ignores the insets: it reaches past the safe area to every screen edge
	local backdrop = make("TextButton", {
		Name = "Backdrop", Text = "", AutoButtonColor = false, Active = true, BackgroundColor3 = style.void, BorderSizePixel = 0,
		Position = U.fromOffset(-700, -700), Size = U.new(1, 1400, 1, 1400), ZIndex = 0, Parent = s.root,
	})
	make("UIGradient", { Color = ColorSequence.new(style.void:Lerp(Color3.new(1, 1, 1), 0.08), style.void:Lerp(Color3.new(0, 0, 0), 0.4)), Rotation = 90, Parent = backdrop })
	s.body = make("Frame", { Name = "Body", BackgroundTransparency = 1, Size = U.fromScale(1, 1), Parent = s.root })
	s.uiScale = make("UIScale", { Parent = s.body })

	s.frame = make("Frame", { Name = "Frame", BorderSizePixel = 0, BackgroundColor3 = style.frame, Parent = s.body }, { make("UICorner", { CornerRadius = UDim.new(0, 14) }) })
	MapArt.decorateFrame(s.frame, style)
	s.view = make("Frame", {
		Name = "View", BackgroundColor3 = style.void, BorderSizePixel = 0, ClipsDescendants = true, Active = true, Parent = s.frame,
	}, { make("UICorner", { CornerRadius = UDim.new(0, 8) }), make("UIStroke", { Color = style.frameLine, Thickness = 1.5, Transparency = 0.35 }) })

	-- the content: one frame that is moved and resized; every layer is a full-size child
	s.content = make("Frame", { Name = "Content", BackgroundColor3 = style.paper, BorderSizePixel = 0, Parent = s.view }, {
		make("UIStroke", { Color = style.ink, Thickness = 2, Transparency = 0.3 }),
	})
	local function layer(name: string, z: number): Frame
		return make("Frame", { Name = name, BackgroundTransparency = 1, Size = U.fromScale(1, 1), ZIndex = z, Parent = s.content })
	end
	local art, icons = layer("Art", 1), layer("Icons", 2)
	s.routeLayer = layer("Route", 3)
	local labels = layer("Labels", 4)
	s.guideLayer = layer("Guide", 5)
	s.playerLayer = layer("Player", 6)
	s.labelList = MapArt.drawLayers(info, style, art, icons, labels)
	MapArt.drawTexture(info, style, art)
	s.guideDasher = newDasher(s.guideLayer, 80)
	MapArt.vignette(s.view, style)

	-- the player's arrow, and the one pinned to the edge when they are off the map
	local arrow, ringScale, ringStroke = MapArt.arrow(s.playerLayer, PLAYER_COLOR, 48)
	arrow.Visible = false
	s.arrow = arrow
	local edge, edgeScale, edgeStroke = MapArt.arrow(s.playerLayer, EDGE_COLOR, 48)
	edge.Visible = false
	s.edge = edge
	local pulse = TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1)
	for _, pair in { { ringScale, ringStroke }, { edgeScale, edgeStroke } } do
		local a = TweenService:Create(pair[1], pulse, { Scale = 1.8 })
		local b = TweenService:Create(pair[2], pulse, { Transparency = 1 })
		a:Play()
		b:Play()
		table.insert(s.tweens, a)
		table.insert(s.tweens, b)
	end

	-- title plate with the progress line
	s.plate = make("Frame", { Name = "Plate", BackgroundColor3 = style.plate, BackgroundTransparency = 0.08, BorderSizePixel = 0, ZIndex = 30, Parent = s.view }, {
		make("UICorner", { CornerRadius = UDim.new(0, 10) }), make("UIStroke", { Color = style.frameLine, Thickness = 1.5, Transparency = 0.2 }),
	})
	local title = text({
		Text = info.title, Font = style.titleFont, TextSize = 22, TextColor3 = style.plateInk, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
		Position = U.fromOffset(12, 4), Size = U.new(1, -24, 0, 30), ZIndex = 31, Parent = s.plate,
	})
	make("UITextSizeConstraint", { MaxTextSize = 24, MinTextSize = 12, Parent = title })
	s.progressLabel = text({
		Text = "", Font = Theme.Bold, TextSize = 14, TextColor3 = style.plateAccent, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false,
		Position = U.fromOffset(12, 33), Size = U.new(1, -24, 0, 18), ZIndex = 31, Parent = s.plate,
	})

	-- legend
	s.legend = make("Frame", {
		Name = "Legend", BackgroundColor3 = style.plate, BackgroundTransparency = 0.2, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.Y,
		Size = U.fromOffset(142, 0), ZIndex = 30, Parent = s.view,
	}, {
		make("UICorner", { CornerRadius = UDim.new(0, 8) }), make("UIStroke", { Color = style.frameLine, Thickness = 1, Transparency = 0.5 }),
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }),
		make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
	})

	s.compass = MapArt.compass(s.view, style, 44)

	-- hint bar
	s.bar = make("Frame", {
		Name = "Hint", AnchorPoint = V2(0.5, 1), BackgroundColor3 = style.plate, BackgroundTransparency = 0.06, BorderSizePixel = 0, ZIndex = 30, Parent = s.view,
	}, { make("UICorner", { CornerRadius = UDim.new(0, 10) }), make("UIStroke", { Color = style.frameLine, Thickness = 1.5, Transparency = 0.2 }) })
	s.statusLabel = text({
		Text = "", Font = Theme.Bold, TextSize = 16, TextColor3 = style.plateAccent, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false,
		Position = U.fromOffset(12, 6), Size = U.new(1, -24, 0, 20), ZIndex = 31, Parent = s.bar,
	})
	s.detailLabel = text({
		Text = "", Font = Theme.Body, TextSize = 14, TextColor3 = style.plateInk, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Position = U.fromOffset(12, 28), Size = U.new(1, -24, 1, -32), ZIndex = 31, Parent = s.bar,
	})

	-- controls (every style gets the same ones)
	local close = ctrl(s, { Text = "X", BackgroundColor3 = C(130, 60, 70), TextSize = 22 }, function()
		MapView.close()
	end)
	local zin = ctrl(s, { Text = "+", TextSize = 30 }, function()
		zoomTo(s, s.zoomTarget * 1.6, s.vw / 2, s.vh / 2)
	end)
	local zout = ctrl(s, { Text = "-", TextSize = 34 }, function()
		zoomTo(s, s.zoomTarget / 1.6, s.vw / 2, s.vh / 2)
	end)
	local follow = ctrl(s, { Text = "Follow", TextSize = 11, TextYAlignment = Enum.TextYAlignment.Bottom }, function()
		s.wantFollow = true
	end)
	local route = ctrl(s, { Text = "Route", TextSize = 11, TextYAlignment = Enum.TextYAlignment.Bottom, BackgroundColor3 = Theme.GoldDeep }, function()
		s.toggleRoute = true
	end)
	s.followBtn, s.routeBtn = follow, route
	s.buttons = { close, zin, zout, follow, route }
	-- little icons on the two captioned buttons
	local fi = make("Frame", { AnchorPoint = V2(0.5, 0), Position = U.fromScale(0.5, 0.1), Size = U.fromScale(0.5, 0.5), BackgroundTransparency = 1, Parent = follow })
	local ring = MapArt.shape(fi, 50, 50, 70, 70, 0, 1, Color3.new(1, 1, 1), 1)
	make("UIStroke", { Color = Theme.Cream, Thickness = 2, Parent = ring })
	MapArt.shape(fi, 50, 50, 24, 24, 0, 1, Theme.Cream)
	for _, p in { { 50, 4, 6, 18 }, { 50, 96, 6, 18 }, { 4, 50, 18, 6 }, { 96, 50, 18, 6 } } do
		MapArt.shape(fi, p[1], p[2], p[3], p[4], 0, 0, Theme.Cream)
	end
	local ri = make("Frame", { AnchorPoint = V2(0.5, 0), Position = U.fromScale(0.5, 0.1), Size = U.fromScale(0.55, 0.5), BackgroundTransparency = 1, Parent = route })
	for k = 0, 2 do
		MapArt.shape(ri, 14 + k * 36, 80 - k * 30, 22, 12, -30, 0.5, Theme.Cream)
	end
end

-- ---------------------------------------------------------------- input

local function inView(s: any, rx: number, ry: number): boolean
	return rx >= 0 and ry >= 0 and rx <= s.vw and ry <= s.vh
end

local function onAction(_: string, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	local s = S
	if not s then
		return Enum.ContextActionResult.Pass
	end
	local sink, pass = Enum.ContextActionResult.Sink, Enum.ContextActionResult.Pass
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		local m = UserInputService:GetMouseLocation()
		local rx, ry = pointerToView(s, m.X - s.bias.X, m.Y - s.bias.Y)
		if not inView(s, rx, ry) or s.story then
			return pass
		end
		zoomTo(s, s.zoomTarget * 1.22 ^ input.Position.Z, rx, ry)
		return sink
	end
	local k = input.KeyCode
	if k == Enum.KeyCode.Thumbstick2 then
		s.stickX, s.stickY = input.Position.X, input.Position.Y
		return sink
	elseif k == Enum.KeyCode.DPadLeft or k == Enum.KeyCode.DPadRight or k == Enum.KeyCode.DPadUp or k == Enum.KeyCode.DPadDown then
		local v = if state == Enum.UserInputState.Begin then 1 else 0
		if k == Enum.KeyCode.DPadLeft then
			s.padL = v
		elseif k == Enum.KeyCode.DPadRight then
			s.padR = v
		elseif k == Enum.KeyCode.DPadUp then
			s.padU = v
		else
			s.padD = v
		end
		return sink
	end
	if k == Enum.KeyCode.ButtonA and not s.story then
		return pass
	end
	if state ~= Enum.UserInputState.Begin then
		return sink
	end
	if k == Enum.KeyCode.ButtonB then
		MapView.close()
	elseif k == Enum.KeyCode.ButtonA then
		dismissStory(s)
	elseif k == Enum.KeyCode.ButtonX then
		s.toggleRoute = true
	elseif k == Enum.KeyCode.ButtonY then
		s.wantFollow = true
	elseif k == Enum.KeyCode.ButtonR1 then
		zoomTo(s, s.zoomTarget * 1.5, s.vw / 2, s.vh / 2)
	elseif k == Enum.KeyCode.ButtonL1 then
		zoomTo(s, s.zoomTarget / 1.5, s.vw / 2, s.vh / 2)
	end
	return sink
end

local function pinch(s: any)
	local a, b = s.touchA, s.touchB
	if not a or not b then
		return
	end
	local pa, pb = V2(a.Position.X, a.Position.Y), V2(b.Position.X, b.Position.Y)
	local dist = (pa - pb).Magnitude
	local mid = (pa + pb) / 2
	if s.pinchDist and dist > 1 and s.pinchDist > 1 then
		local rx, ry = pointerToView(s, mid.X, mid.Y)
		zoomNow(s, s.zoom * dist / s.pinchDist, rx, ry)
		panBy(s, mid.X - s.pinchMid.X, mid.Y - s.pinchMid.Y)
	end
	s.pinchDist, s.pinchMid = dist, mid
end

local function connectInput(s: any)
	connect(s, s.view.InputBegan, function(input: InputObject)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 then
			local m = UserInputService:GetMouseLocation()
			s.bias = V2(m.X - input.Position.X, m.Y - input.Position.Y)
			s.mouseDrag = true
			s.dragAccum = 0
		elseif t == Enum.UserInputType.Touch then
			if not s.touchA then
				s.touchA = input
			elseif not s.touchB then
				s.touchB = input
			end
			s.pinchDist = nil
			s.dragAccum = 0
		end
	end)
	connect(s, UserInputService.InputChanged, function(input: InputObject)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseMovement then
			if s.mouseDrag then
				panBy(s, input.Delta.X, input.Delta.Y)
			end
		elseif t == Enum.UserInputType.Touch then
			if s.touchA and s.touchB then
				if input == s.touchA or input == s.touchB then
					pinch(s)
				end
			elseif input == s.touchA then
				panBy(s, input.Delta.X, input.Delta.Y)
			end
		end
	end)
	connect(s, UserInputService.InputEnded, function(input: InputObject)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 then
			s.mouseDrag = false
		elseif t == Enum.UserInputType.Touch then
			if input == s.touchA then
				s.touchA, s.touchB = s.touchB, nil
			elseif input == s.touchB then
				s.touchB = nil
			end
			s.pinchDist = nil
		end
	end)
	connect(s, UserInputService.InputBegan, function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Escape then
			MapView.close()
		end
	end)
end

-- ---------------------------------------------------------------- per-frame step

local function getRoot(s: any): BasePart?
	local hrp = s.hrp
	if hrp and hrp.Parent then
		return hrp
	end
	local char = player.Character
	local found = char and char:FindFirstChild("HumanoidRootPart")
	if found ~= s.hrp then
		s.snap = true
	end
	s.hrp = found
	return found
end

local function track(s: any, dt: number)
	local hrp = getRoot(s)
	local area = player:GetAttribute("Area")
	local away = (area ~= nil and area ~= "town") or (hrp ~= nil and hrp.Position.Z > AWAY_Z)
	local mode
	if away then
		mode = "away"
	elseif not hrp then
		mode = "none"
	else
		mode = "town"
	end
	if hrp and not away then
		local pos, look = hrp.Position, hrp.CFrame.LookVector
		local tx, tz = pos.X, pos.Z
		local heading = s.heading
		if look.X * look.X + look.Z * look.Z > 0.01 then
			heading = MapArt.heading(look.X, look.Z)
		end
		local ddx, ddz = tx - s.px, tz - s.pz
		if not s.hasPos or s.snap or ddx * ddx + ddz * ddz > 120 * 120 then
			s.px, s.pz, s.heading, s.hasPos, s.snap = tx, tz, heading, true, false
			s.arrowFx = nil
		else
			local k = 1 - math.exp(-16 * dt)
			s.px += ddx * k
			s.pz += ddz * k
			s.heading = MapArt.angleLerp(s.heading, heading, 1 - math.exp(-14 * dt))
		end
		s.py = pos.Y
		local b = s.b
		local inside = s.px >= b[1] and s.px <= b[2] and s.pz >= b[3] and s.pz <= b[4]
		mode = if inside then "town" else "off"
		local ex, ez = s.px, s.pz
		if not inside then
			local inset = 26 / s.ppu
			ex = math.clamp(s.px, b[1] + inset, b[2] - inset)
			ez = math.clamp(s.pz, b[3] + inset, b[4] - inset)
		end
		s.fx, s.fz = ex, ez -- where the arrow (or its edge twin) is drawn
		local target = if inside then s.arrow else s.edge
		local other = if inside then s.edge else s.arrow
		other.Visible = false
		target.Visible = true
		local fx, fz = frac(s, ex, ez)
		if not s.arrowFx or math.abs(fx - s.arrowFx) > 1e-6 or math.abs(fz - s.arrowFz) > 1e-6 or s.arrowOn ~= target then
			s.arrowFx, s.arrowFz, s.arrowOn = fx, fz, target
			target.Position = U.fromScale(fx, fz)
		end
		local rot = if inside then s.heading else MapArt.heading(s.px - ex, s.pz - ez)
		if not s.arrowRot or math.abs(MapArt.angleDiff(s.arrowRot, rot)) > 0.25 or s.arrowRotOn ~= target then
			s.arrowRot, s.arrowRotOn = rot, target
			target.Rotation = rot
		end
	else
		s.arrow.Visible = false
		s.edge.Visible = false
		s.arrowOn = nil
		s.fx, s.fz = nil, nil
	end
	if mode ~= s.mode then
		s.mode = mode
		s.statusDirty = true
	end
end

local function step(dt: number)
	local s = S
	if not s then
		return
	end
	dt = math.min(dt, 0.1)
	track(s, dt)

	if s.toggleRoute then
		s.toggleRoute = false
		s.routeShown = not s.routeShown
		s.routeLayer.Visible = s.routeShown
		s.guideLayer.Visible = s.routeShown
		s.routeBtn.BackgroundColor3 = if s.routeShown then Theme.GoldDeep else Theme.Raised
		s.dashDirty = true
		s.statusDirty = true
	end
	if s.wantFollow then
		s.wantFollow = false
		setFollow(s, true)
		if not s.fx then
			-- nothing to follow (away): go back to the starting landmark
			local p = s.info.route.checkpoints[1].position
			s.cx, s.cz = p.X, p.Z
			clampCenter(s)
			s.dirty = true
		end
	end

	-- gamepad pan
	local sx = s.stickX + s.padR - s.padL
	local sy = s.stickY + s.padU - s.padD
	if math.abs(sx) > 0.15 or math.abs(sy) > 0.15 then
		local k = PAN_SPEED * dt / s.ppu
		s.cx += sx * k
		s.cz -= sy * k
		clampCenter(s)
		s.dirty = true
		setFollow(s, false)
	end

	-- eased zoom, keeping the anchor's world point under its screen point
	if s.zooming then
		local z = s.zoom + (s.zoomTarget - s.zoom) * (1 - math.exp(-14 * dt))
		if math.abs(z - s.zoomTarget) < 0.003 then
			z = s.zoomTarget
			s.zooming = false
		end
		s.zoom = z
		setPpu(s)
		s.cx = s.anchorWX - (s.anchorX - s.vw / 2) / s.ppu
		s.cz = s.anchorWZ - (s.anchorY - s.vh / 2) / s.ppu
		clampCenter(s)
		s.dirty = true
	end

	-- follow the player
	if s.follow and s.fx then
		local k = 1 - math.exp(-12 * dt)
		local dx, dz = s.fx - s.cx, s.fz - s.cz
		if dx * dx + dz * dz > 0.0004 then
			s.cx += dx * k
			s.cz += dz * k
			clampCenter(s)
			s.dirty = true
		end
	end

	if s.dirty then
		applyTransform(s)
	end
	if math.abs(s.zoom - s.lastDashZoom) > 0.004 * s.zoom then
		s.lastDashZoom = s.zoom
		s.dashDirty = true
		s.fadeDirty = true
	end
	if s.fadeDirty then
		s.fadeDirty = false
		fadeLabels(s)
	end

	s.timer += dt
	s.dashTimer += dt
	if s.dashDirty and s.dashTimer > 0.05 then
		s.dashTimer = 0
		rebuildDashes(s)
	end
	if s.timer > 0.2 or s.statusDirty then
		s.timer = 0
		s.statusDirty = false
		refreshStatus(s)
	end
	-- the guide back to the route, redrawn ten times a second while it is wanted
	if s.guideOn and s.fx then
		s.guideTimer += dt
		if s.guideTimer > 0.1 then
			s.guideTimer = 0
			local d = s.guideDasher
			dashSegment(s, d, s.px, s.pz, s.guideX, s.guideZ, PLAYER_COLOR, 3.5, 14)
			dashEnd(d)
			s.guideShown = true
		end
	end
end

-- ---------------------------------------------------------------- public API

function MapView.isOpen(): boolean
	return S ~= nil
end

function MapView.close()
	local s = S
	if not s then
		return
	end
	S = nil
	for _, c in s.conns do
		c:Disconnect()
	end
	for _, t in s.tweens do
		t:Cancel()
	end
	for _, t in s.routeTweens do
		t:Cancel()
	end
	ContextActionService:UnbindAction(ACTION)
	if s.gui then
		s.gui:Destroy()
	end
end

function MapView.update(profile: any)
	local s = S
	if not s or not profile then
		return
	end
	s.profile = profile
	syncRoutes(s)
	s.statusDirty = true
end

function MapView.open(id: string, profile: any)
	local info = MapRoutes[id]
	if type(info) ~= "table" or not info.bounds or not profile then
		return
	end
	MapView.close()
	local style = MapArt.Styles[info.style] or MapArt.Styles.parchment
	local b = info.bounds
	local s: any = {
		id = id, info = info, style = style, profile = profile, b = b, bw = b[2] - b[1], bh = b[4] - b[3],
		conns = {}, tweens = {}, routeTweens = {}, routes = {}, markers = {}, labelList = {}, routeSig = "",
		ui = 1, vw = 600, vh = 400, fit = 1, ppu = 1, zoom = START_ZOOM, zoomTarget = START_ZOOM, zoomMin = 1, zooming = false,
		cx = (b[1] + b[2]) / 2, cz = (b[3] + b[4]) / 2, anchorX = 0, anchorY = 0, anchorWX = 0, anchorWZ = 0,
		follow = false, dirty = true, dashDirty = true, dashTimer = 0, lastDashZoom = -1, timer = 0, guideTimer = 0, guideOn = false, guideShown = false,
		guideX = 0, guideZ = 0, statusDirty = true, routeShown = true, toggleRoute = false, wantFollow = false, dragAccum = 0,
		px = 0, pz = 0, py = 0, heading = 0, hasPos = false, snap = true, mode = "none", mouseDrag = false,
		stickX = 0, stickY = 0, padL = 0, padR = 0, padU = 0, padD = 0, bias = GuiService:GetGuiInset(),
		barStatus = "", barDetail = "", fadeDirty = true,
	}
	S = s
	build(s)
	s.gui.Parent = player:WaitForChild("PlayerGui")
	s.followBtn.BackgroundColor3 = Theme.Raised
	layout(s)
	buildRoutes(s, MapRoutes.routesFor(id, profile))
	syncRoutes(s)

	-- centre on the player, or on the starting landmark when they are away on a contract
	track(s, 1)
	if s.fx then
		s.cx, s.cz = s.fx, s.fz
		setFollow(s, true)
	else
		local p = info.route.checkpoints[1].position
		s.cx, s.cz = p.X, p.Z
	end
	s.zoom, s.zoomTarget = math.clamp(START_ZOOM, s.zoomMin, ZOOM_MAX), math.clamp(START_ZOOM, s.zoomMin, ZOOM_MAX)
	setPpu(s)
	clampCenter(s)
	applyTransform(s)
	fadeLabels(s)
	rebuildDashes(s)
	refreshStatus(s)
	showStory(s)

	connect(s, s.root:GetPropertyChangedSignal("AbsoluteSize"), function()
		layout(s)
	end)
	connect(s, GuiService:GetPropertyChangedSignal("TopbarInset"), function()
		layout(s)
	end)
	connect(s, player.CharacterAdded, function()
		s.hrp = nil
		s.snap = true
	end)
	connect(s, player:GetAttributeChangedSignal("Area"), function()
		s.snap = true
		s.statusDirty = true
	end)
	connectInput(s)
	connect(s, RunService.RenderStepped, step)
	ContextActionService:BindActionAtPriority(
		ACTION, onAction, false, Enum.ContextActionPriority.High.Value,
		Enum.UserInputType.MouseWheel, Enum.KeyCode.Thumbstick2, Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.DPadLeft,
		Enum.KeyCode.DPadRight, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY,
		Enum.KeyCode.ButtonR1, Enum.KeyCode.ButtonL1
	)
end

return MapView
