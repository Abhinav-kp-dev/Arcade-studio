-- Drawing helpers for the chapter-map screen (UI/MapView). Everything is built from Frames,
-- UICorners and UIStrokes, so the maps need no uploaded images.
--
-- Two kinds of things live here:
--   * pure maths (no Roblox types) that MapView relies on: heading, angle lerp, nearest point on
--     a segment, pan clamping, zoom about a point. MapArt.selfCheck() asserts them.
--   * procedural art: the three styles (parchment / nautical / forest), the map layers
--     (area / road / water / icon / label), the icons, the player arrow and the frame decoration.
--
-- Map-space art (areas, roads, water) is sized in SCALE of the content frame, so zooming the one
-- content frame zooms all of it. Icons, labels, markers and arrows are placed by scale but sized in
-- pixels, so they stay the same size on screen at every zoom.
local Theme = require(script.Parent.Theme)

local make = Theme.make
local C = Color3.fromRGB
local V2 = Vector2.new
local U = UDim2

local MapArt = {}

-- ---------------------------------------------------------------- pure maths

-- Clockwise degrees from "up" (north, -Z) for a world direction (dx, dz).
function MapArt.heading(dx: number, dz: number): number
	return math.deg(math.atan2(dx, -dz))
end

function MapArt.angleDiff(a: number, b: number): number
	return (b - a + 180) % 360 - 180
end

function MapArt.angleLerp(a: number, b: number, t: number): number
	return a + MapArt.angleDiff(a, b) * t
end

-- Nearest point of segment A-B to P (flat, all plain numbers) and the distance to it.
function MapArt.nearestOnSegment(px: number, pz: number, ax: number, az: number, bx: number, bz: number): (number, number, number)
	local dx, dz = bx - ax, bz - az
	local len2 = dx * dx + dz * dz
	local t = 0
	if len2 > 1e-6 then
		t = math.clamp(((px - ax) * dx + (pz - az) * dz) / len2, 0, 1)
	end
	local nx, nz = ax + dx * t, az + dz * t
	local ex, ez = px - nx, pz - nz
	return nx, nz, math.sqrt(ex * ex + ez * ez)
end

-- Keeps the view centre on one axis so the map cannot fly away: the map edge may reach `margin`
-- studs inside the view edge; a map smaller than the view stays centred.
function MapArt.clampAxis(c: number, lo: number, hi: number, half: number, margin: number): number
	local a, b = lo + half - margin, hi - half + margin
	if a > b then
		return (lo + hi) / 2
	end
	return math.clamp(c, a, b)
end

-- The view centre (one axis) after zooming from ppuOld to ppuNew so the world point under screen
-- coordinate `s` stays under it. `viewSize` is the view's size on that axis, in the same pixels as s.
function MapArt.zoomAnchor(c: number, ppuOld: number, ppuNew: number, s: number, viewSize: number): number
	local off = s - viewSize / 2
	local w = c + off / ppuOld
	return w - off / ppuNew
end

-- World -> view pixels on one axis, and back.
function MapArt.toView(w: number, c: number, ppu: number, viewSize: number): number
	return (w - c) * ppu + viewSize / 2
end
function MapArt.toWorld(s: number, c: number, ppu: number, viewSize: number): number
	return c + (s - viewSize / 2) / ppu
end

function MapArt.selfCheck()
	local function near(a: number, b: number)
		assert(math.abs(a - b) < 1e-6, `{a} ~= {b}`)
	end
	near(MapArt.heading(0, -1), 0) -- north
	near(MapArt.heading(1, 0), 90) -- east
	near(math.abs(MapArt.heading(0, 1)), 180) -- south
	near(MapArt.heading(-1, 0), -90) -- west
	near(MapArt.angleDiff(350, 10), 20)
	near(MapArt.angleDiff(10, 350), -20)
	local nx, nz, d = MapArt.nearestOnSegment(5, 5, 0, 0, 10, 0)
	near(nx, 5)
	near(nz, 0)
	near(d, 5)
	local _, _, d2 = MapArt.nearestOnSegment(-3, 4, 0, 0, 10, 0)
	near(d2, 5) -- clamps to the end point
	near(MapArt.clampAxis(-999, 0, 100, 10, 5), 5) -- lo + half - margin
	near(MapArt.clampAxis(50, 0, 10, 100, 5), 5) -- map smaller than the view: centred
	-- zoom keeps the point under the cursor fixed
	local c2 = MapArt.zoomAnchor(40, 2, 5, 130, 400)
	near(MapArt.toWorld(130, c2, 5, 400), MapArt.toWorld(130, 40, 2, 400))
	near(MapArt.toView(MapArt.toWorld(77, 12, 3, 500), 12, 3, 500), 77)
	return true
end

-- ---------------------------------------------------------------- styles

MapArt.Styles = {
	-- Bellkeeper: a watch-warden's survey on aged paper.
	parchment = {
		deco = "parchment", compass = "plain",
		void = C(58, 40, 27), paper = C(204, 186, 152), frame = C(92, 62, 36), frameLine = C(214, 172, 96), frameWidth = 10,
		plate = C(226, 208, 172), plateInk = C(62, 38, 22), plateAccent = C(140, 34, 26),
		road = C(132, 100, 64), water = C(106, 150, 160), ink = C(70, 46, 28), leaf = C(88, 122, 64), wood = C(124, 86, 52),
		stone = C(132, 124, 110), roof = C(152, 66, 44), glow = C(255, 214, 120),
		route = C(146, 30, 24), extra = C(20, 100, 150), vignette = C(96, 58, 22),
		titleFont = Enum.Font.Fondamento, labelFont = Enum.Font.Fondamento, labelSize = 15,
		labelInk = C(58, 34, 18), labelHalo = C(228, 212, 178), tagline = "Warden's survey",
	},
	-- Drowned Archive: a ferry clerk's chart in navy and brass.
	nautical = {
		deco = "nautical", compass = "rose",
		void = C(14, 32, 52), paper = C(186, 188, 140), frame = C(26, 52, 82), frameLine = C(212, 170, 80), frameWidth = 12,
		plate = C(22, 46, 72), plateInk = C(232, 238, 242), plateAccent = C(255, 198, 96),
		road = C(132, 104, 70), water = C(86, 140, 176), ink = C(28, 52, 78), leaf = C(86, 122, 84), wood = C(120, 90, 58),
		stone = C(128, 132, 130), roof = C(156, 84, 64), glow = C(255, 220, 130),
		route = C(206, 40, 78), extra = C(246, 150, 20), vignette = C(20, 54, 90),
		titleFont = Enum.Font.Bodoni, labelFont = Enum.Font.Merriweather, labelSize = 13,
		labelInk = C(24, 46, 74), labelHalo = C(214, 218, 176), tagline = "Ferry chart",
	},
	-- Rainwood Rootvault: a ranger's chart in moss and bark.
	forest = {
		deco = "forest", compass = "leaf",
		void = C(22, 38, 26), paper = C(152, 168, 110), frame = C(54, 40, 26), frameLine = C(132, 176, 96), frameWidth = 10,
		plate = C(36, 60, 40), plateInk = C(234, 242, 216), plateAccent = C(246, 214, 112),
		road = C(138, 108, 70), water = C(92, 150, 150), ink = C(34, 52, 32), leaf = C(60, 112, 62), wood = C(110, 78, 48),
		stone = C(128, 130, 118), roof = C(120, 80, 50), glow = C(255, 226, 130),
		route = C(188, 66, 14), extra = C(26, 100, 160), vignette = C(24, 58, 30),
		titleFont = Enum.Font.Fantasy, labelFont = Enum.Font.PatrickHand, labelSize = 16,
		labelInk = C(28, 46, 28), labelHalo = C(200, 214, 160), tagline = "Ranger's chart",
	},
}

-- ---------------------------------------------------------------- small shapes

local function shape(parent: Instance, x: number, y: number, w: number, h: number, rot: number?, radius: number?, color: Color3?, transparency: number?): Frame
	local frame = make("Frame", {
		AnchorPoint = V2(0.5, 0.5), Position = U.fromScale(x / 100, y / 100), Size = U.fromScale(w / 100, h / 100),
		Rotation = rot or 0, BackgroundColor3 = color or Color3.new(1, 1, 1), BackgroundTransparency = transparency or 0,
		BorderSizePixel = 0, ZIndex = 1, Parent = parent,
	})
	if radius ~= 0 then
		make("UICorner", { CornerRadius = UDim.new(radius or 0.5, 0), Parent = frame })
	end
	return frame
end
MapArt.shape = shape

local function mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, t)
end

-- ---------------------------------------------------------------- icons (100 x 100 grid)

local ICONS: { [string]: (Instance, any) -> () } = {}

function ICONS.tree(p, st)
	shape(p, 50, 80, 12, 34, 0, 0, st.wood)
	shape(p, 50, 40, 64, 64, 0, 1, st.leaf)
	shape(p, 40, 32, 22, 22, 0, 1, mix(st.leaf, Color3.new(1, 1, 1), 0.28))
end
function ICONS.pine(p, st)
	local dark = mix(st.leaf, Color3.new(0, 0, 0), 0.25)
	shape(p, 50, 90, 10, 20, 0, 0, st.wood)
	shape(p, 50, 68, 58, 30, 0, 0.5, dark)
	shape(p, 50, 48, 44, 28, 0, 0.5, st.leaf)
	shape(p, 50, 28, 30, 26, 0, 0.5, mix(st.leaf, Color3.new(1, 1, 1), 0.15))
end
function ICONS.tower(p, st)
	shape(p, 50, 62, 36, 70, 0, 0.06, st.stone)
	for _, x in { 36, 50, 64 } do
		shape(p, x, 22, 11, 14, 0, 0, st.stone)
	end
	shape(p, 50, 84, 13, 20, 0, 0.5, st.ink)
	shape(p, 50, 50, 7, 14, 0, 0, st.ink)
end
function ICONS.ruin(p, st)
	shape(p, 28, 62, 22, 58, 0, 0.05, st.stone)
	shape(p, 66, 74, 28, 36, 0, 0.05, mix(st.stone, Color3.new(0, 0, 0), 0.12))
	shape(p, 48, 90, 76, 10, 0, 0.4, st.ink, 0.35)
	shape(p, 50, 76, 8, 8, 0, 1, st.stone)
end
function ICONS.stone(p, st)
	shape(p, 50, 56, 36, 78, 0, 0.45, st.stone)
	shape(p, 50, 44, 6, 24, 0, 0.5, st.ink, 0.4)
	shape(p, 50, 62, 18, 5, 0, 0.5, st.ink, 0.4)
end
function ICONS.house(p, st)
	shape(p, 50, 40, 54, 54, 45, 0.06, st.roof)
	shape(p, 50, 70, 58, 38, 0, 0.04, mix(st.wood, Color3.new(1, 1, 1), 0.3))
	shape(p, 50, 78, 12, 22, 0, 0, st.ink)
end
function ICONS.dock(p, st)
	shape(p, 50, 52, 26, 92, 0, 0, st.wood)
	for _, y in { 20, 38, 56, 74 } do
		shape(p, 50, y, 30, 4, 0, 0, st.ink, 0.45)
	end
	shape(p, 30, 90, 8, 16, 0, 0, st.ink)
	shape(p, 70, 90, 8, 16, 0, 0, st.ink)
end
function ICONS.gate(p, st)
	shape(p, 24, 58, 16, 78, 0, 0.05, st.stone)
	shape(p, 76, 58, 16, 78, 0, 0.05, st.stone)
	shape(p, 50, 24, 66, 16, 0, 0.2, st.stone)
	shape(p, 50, 56, 5, 50, 0, 0, st.ink, 0.35)
end
function ICONS.bridge(p, st)
	shape(p, 50, 42, 94, 14, 0, 0.1, st.wood)
	shape(p, 22, 66, 12, 36, 0, 0, st.stone)
	shape(p, 78, 66, 12, 36, 0, 0, st.stone)
	shape(p, 50, 62, 40, 8, 0, 0.5, st.wood)
end
function ICONS.lantern(p, st)
	shape(p, 50, 54, 84, 84, 0, 1, st.glow, 0.72)
	shape(p, 50, 16, 6, 16, 0, 0.5, st.ink)
	shape(p, 50, 30, 44, 10, 0, 0.4, st.ink)
	shape(p, 50, 54, 32, 38, 0, 0.15, st.glow)
	shape(p, 50, 54, 5, 38, 0, 0, st.ink, 0.4)
	shape(p, 50, 76, 40, 8, 0, 0.3, st.ink)
end
function ICONS.boat(p, st)
	shape(p, 50, 76, 86, 22, 0, 0.5, st.wood)
	shape(p, 50, 44, 5, 58, 0, 0, st.ink)
	shape(p, 66, 46, 28, 38, 0, 0.1, Color3.fromRGB(240, 232, 210))
	shape(p, 32, 56, 18, 24, 0, 0.1, Color3.fromRGB(228, 218, 192))
end
function ICONS.wheel(p, st)
	local ring = shape(p, 50, 50, 80, 80, 0, 1, st.ink, 1)
	make("UIStroke", { Color = st.ink, Thickness = 3, Parent = ring })
	shape(p, 50, 50, 5, 76, 0, 0, st.ink)
	shape(p, 50, 50, 76, 5, 0, 0, st.ink)
	shape(p, 50, 50, 5, 76, 45, 0, st.ink)
	shape(p, 50, 50, 5, 76, -45, 0, st.ink)
	shape(p, 50, 50, 22, 22, 0, 1, st.wood)
end
function ICONS.bell(p, st)
	local brass = C(214, 168, 64)
	shape(p, 50, 14, 12, 12, 0, 1, st.ink)
	shape(p, 50, 46, 50, 52, 0, 0.5, brass)
	shape(p, 50, 70, 70, 14, 0, 0.3, mix(brass, Color3.new(0, 0, 0), 0.15))
	shape(p, 50, 84, 14, 14, 0, 1, st.ink)
end
function ICONS.root(p, st)
	shape(p, 50, 20, 56, 32, 0, 0.5, st.leaf)
	shape(p, 50, 44, 22, 62, 0, 0.3, st.wood)
	shape(p, 32, 80, 42, 9, 35, 0.5, st.wood)
	shape(p, 68, 80, 42, 9, -35, 0.5, st.wood)
	shape(p, 50, 90, 9, 22, 0, 0.5, st.wood)
end

-- Draws the named icon into a holder (any size); unknown names get a plain dot.
function MapArt.icon(parent: Instance, name: string, style: any)
	local draw = ICONS[name]
	if draw then
		draw(parent, style)
	else
		shape(parent, 50, 50, 40, 40, 0, 1, style.ink)
	end
end

-- The small glyph inside a checkpoint badge, by kind. `col` is the glyph, `bg` the badge behind it.
function MapArt.kindGlyph(parent: Instance, kind: string, col: Color3, bg: Color3)
	if kind == "road" then
		shape(parent, 50, 50, 22, 84, 0, 0.2, col)
		shape(parent, 50, 50, 5, 22, 0, 0, bg)
	elseif kind == "bridge" then
		shape(parent, 50, 38, 84, 14, 0, 0.1, col)
		shape(parent, 24, 64, 12, 28, 0, 0, col)
		shape(parent, 76, 64, 12, 28, 0, 0, col)
	elseif kind == "stairs" then
		shape(parent, 26, 74, 26, 15, 0, 0.1, col)
		shape(parent, 50, 56, 26, 15, 0, 0.1, col)
		shape(parent, 74, 38, 26, 15, 0, 0.1, col)
	elseif kind == "passage" then
		shape(parent, 50, 54, 58, 74, 0, 0.5, col)
		shape(parent, 50, 62, 28, 46, 0, 0.5, bg)
	elseif kind == "entrance" then
		shape(parent, 50, 54, 52, 76, 0, 0.1, col)
		shape(parent, 50, 50, 11, 11, 0, 1, bg)
		shape(parent, 50, 62, 5, 16, 0, 0, bg)
	else -- landmark
		shape(parent, 50, 50, 46, 46, 45, 0.12, col)
	end
end

-- A check mark for reached checkpoints.
function MapArt.tick(parent: Instance, color: Color3)
	shape(parent, 37, 58, 13, 34, -45, 0.4, color)
	shape(parent, 58, 50, 13, 56, 45, 0.4, color)
end

-- ---------------------------------------------------------------- the arrows

-- A navigation arrow that points up at rotation 0. Returns the holder and its pulsing ring parts.
function MapArt.arrow(parent: Instance, color: Color3, size: number)
	local holder = make("Frame", {
		Name = "Arrow", AnchorPoint = V2(0.5, 0.5), Size = U.fromOffset(size, size), BackgroundTransparency = 1, Parent = parent,
	})
	local ringScale = make("UIScale", {})
	local ringStroke = make("UIStroke", { Color = color, Thickness = 3, Transparency = 0.3 })
	make("Frame", {
		AnchorPoint = V2(0.5, 0.5), Position = U.fromScale(0.5, 0.55), Size = U.fromScale(0.7, 0.7), BackgroundTransparency = 1,
		BorderSizePixel = 0, Parent = holder,
	}, { make("UICorner", { CornerRadius = UDim.new(1, 0) }), ringStroke, ringScale })
	shape(holder, 50, 58, 70, 70, 0, 1, Color3.new(0, 0, 0), 0.6)
	-- the tip first, so the disc covers its lower half
	local tip = shape(holder, 50, 20, 34, 34, 45, 0.12, color)
	make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Parent = tip })
	local disc = shape(holder, 50, 56, 56, 56, 0, 1, color)
	make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2.5, Parent = disc })
	shape(holder, 39, 52, 10, 30, 31, 0.5, Color3.new(1, 1, 1))
	shape(holder, 61, 52, 10, 30, -31, 0.5, Color3.new(1, 1, 1))
	return holder, ringScale, ringStroke
end

-- ---------------------------------------------------------------- map layers

-- A canvas turns world studs into scale positions inside one of the content's layer frames.
local function canvas(info: any)
	local b = info.bounds
	return { x0 = b[1], z0 = b[3], bw = b[2] - b[1], bh = b[4] - b[3] }
end

local function rectFrame(cv: any, parent: Instance, x0: number, x1: number, z0: number, z1: number, color: Color3, z: number, transparency: number?)
	return make("Frame", {
		BackgroundColor3 = color, BackgroundTransparency = transparency or 0, BorderSizePixel = 0,
		Position = U.fromScale((x0 - cv.x0) / cv.bw, (z0 - cv.z0) / cv.bh), Size = U.fromScale((x1 - x0) / cv.bw, (z1 - z0) / cv.bh),
		ZIndex = z, Parent = parent,
	})
end

local function discFrame(cv: any, parent: Instance, x: number, zz: number, diameter: number, color: Color3, z: number, transparency: number?)
	local f = make("Frame", {
		AnchorPoint = V2(0.5, 0.5), BackgroundColor3 = color, BackgroundTransparency = transparency or 0, BorderSizePixel = 0,
		Position = U.fromScale((x - cv.x0) / cv.bw, (zz - cv.z0) / cv.bh), Size = U.fromScale(diameter / cv.bw, diameter / cv.bh),
		ZIndex = z, Parent = parent,
	})
	make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = f })
	return f
end

local function segFrame(cv: any, parent: Instance, x1: number, z1: number, x2: number, z2: number, width: number, color: Color3, z: number, transparency: number?)
	local dx, dz = x2 - x1, z2 - z1
	local len = math.sqrt(dx * dx + dz * dz)
	return make("Frame", {
		AnchorPoint = V2(0.5, 0.5), BackgroundColor3 = color, BackgroundTransparency = transparency or 0, BorderSizePixel = 0,
		Position = U.fromScale(((x1 + x2) / 2 - cv.x0) / cv.bw, ((z1 + z2) / 2 - cv.z0) / cv.bh),
		Size = U.fromScale(len / cv.bw, width / cv.bh), Rotation = math.deg(math.atan2(dz, dx)), ZIndex = z, Parent = parent,
	})
end

-- A ribbon along a polyline, with round joints.
local function ribbon(cv: any, parent: Instance, points: { Vector2 }, width: number, color: Color3, z: number, transparency: number?)
	for i = 1, #points - 1 do
		segFrame(cv, parent, points[i].X, points[i].Y, points[i + 1].X, points[i + 1].Y, width, color, z, transparency)
	end
	for _, pt in points do
		discFrame(cv, parent, pt.X, pt.Y, width, color, z, transparency)
	end
end

-- Fills a polygon with horizontal strips (frames cannot be triangles).
local function polygon(cv: any, parent: Instance, points: { Vector2 }, color: Color3, z: number)
	local n = #points
	if n < 3 then
		return
	end
	local minZ, maxZ = math.huge, -math.huge
	for _, pt in points do
		minZ = math.min(minZ, pt.Y)
		maxZ = math.max(maxZ, pt.Y)
	end
	local h = maxZ - minZ
	if h <= 0 then
		return
	end
	local strips = math.clamp(math.ceil(h / cv.bh * 90), 3, 70)
	local sh = h / strips
	for s = 1, strips do
		local y = minZ + (s - 0.5) * sh
		local xs = {}
		for i = 1, n do
			local a, b = points[i], points[i % n + 1]
			if (a.Y <= y) ~= (b.Y <= y) then
				table.insert(xs, a.X + (y - a.Y) / (b.Y - a.Y) * (b.X - a.X))
			end
		end
		table.sort(xs)
		for i = 1, #xs - 1, 2 do
			rectFrame(cv, parent, xs[i], xs[i + 1], y - sh * 0.56, y + sh * 0.56, color, z)
		end
	end
end

local function outline(cv: any, parent: Instance, points: { Vector2 }, width: number, color: Color3, z: number)
	local n = #points
	for i = 1, n do
		local a, b = points[i], points[i % n + 1]
		segFrame(cv, parent, a.X, a.Y, b.X, b.Y, width, color, z)
	end
end

local function mapLabel(parent: Instance, style: any, text: string, fx: number, fz: number, z: number, anchorY: number, offY: number, size: number): TextLabel
	return make("TextLabel", {
		AnchorPoint = V2(0.5, anchorY), Position = U.new(fx, 0, fz, offY), Size = U.fromOffset(220, size + 6), BackgroundTransparency = 1,
		Text = text, Font = style.labelFont, TextSize = size, TextColor3 = style.labelInk, TextStrokeColor3 = style.labelHalo,
		TextStrokeTransparency = 0.35, TextWrapped = false, ZIndex = z, Parent = parent,
	})
end

local function placeIcon(cv: any, parent: Instance, style: any, name: string, x: number, zz: number, scale: number, z: number)
	local px = math.floor(24 * scale)
	local holder = make("Frame", {
		AnchorPoint = V2(0.5, 0.5), Position = U.fromScale((x - cv.x0) / cv.bw, (zz - cv.z0) / cv.bh), Size = U.fromOffset(px, px),
		BackgroundTransparency = 1, ZIndex = z, Parent = parent,
	})
	-- a pale halo so the icon reads on any colour
	shape(holder, 50, 52, 118, 118, 0, 1, style.labelHalo, 0.55).ZIndex = 0
	MapArt.icon(holder, name, style)
	return holder
end

-- Draws the data layers of a map. `art` holds areas/roads/water, `icons` the icons and `labels`
-- the text. Returns a list of { label, minZoom } so MapView can fade labels in with zoom.
function MapArt.drawLayers(info: any, style: any, art: Instance, icons: Instance, labels: Instance): { any }
	local cv = canvas(info)
	local entries = {}
	for i, layer in info.layers do
		local z = math.min(i * 4, 3000)
		local kind = layer.kind
		if kind == "area" then
			local color = layer.color or style.paper
			if layer.rect then
				rectFrame(cv, art, layer.rect[1], layer.rect[2], layer.rect[3], layer.rect[4], color, z)
			elseif layer.points then
				polygon(cv, art, layer.points, color, z)
			end
		elseif kind == "water" then
			local color = layer.color or style.water
			local edge = mix(color, style.ink, 0.35)
			if layer.rect then
				rectFrame(cv, art, layer.rect[1] - 1.5, layer.rect[2] + 1.5, layer.rect[3] - 1.5, layer.rect[4] + 1.5, edge, z)
				rectFrame(cv, art, layer.rect[1], layer.rect[2], layer.rect[3], layer.rect[4], color, z + 1)
			elseif layer.points and layer.width then
				ribbon(cv, art, layer.points, layer.width + 3, edge, z)
				ribbon(cv, art, layer.points, layer.width, color, z + 1)
			elseif layer.points then
				polygon(cv, art, layer.points, color, z)
				outline(cv, art, layer.points, 2, edge, z + 1)
			end
		elseif kind == "road" and layer.points then
			local color = layer.color or style.road
			local width = layer.width or 10
			ribbon(cv, art, layer.points, width + 4, mix(color, style.ink, 0.45), z)
			ribbon(cv, art, layer.points, width, color, z + 1)
		elseif kind == "icon" and layer.icon and layer.x and layer.z then
			placeIcon(cv, icons, style, layer.icon, layer.x, layer.z, layer.scale or 1, i)
		elseif kind == "label" and layer.text and layer.x and layer.z then
			local label = mapLabel(labels, style, layer.text, (layer.x - cv.x0) / cv.bw, (layer.z - cv.z0) / cv.bh, i, 0.5, 0, style.labelSize + 1)
			table.insert(entries, { label = label, minZoom = layer.minZoom or 1.5, alpha = -1 })
		end
	end
	-- the named places
	for i, place in info.landmarks do
		placeIcon(cv, icons, style, place.icon, place.x, place.z, 1.3, 1000 + i)
		local label = mapLabel(labels, style, place.label, (place.x - cv.x0) / cv.bw, (place.z - cv.z0) / cv.bh, 1000 + i, 0, 17, style.labelSize + 1)
		table.insert(entries, { label = label, minZoom = 1.0, alpha = -1 })
	end
	return entries
end

-- Style-specific texture on top of the artwork: folds and stains, a chart grid, or moss.
function MapArt.drawTexture(info: any, style: any, parent: Instance)
	local cv = canvas(info)
	local z = 4000
	if style.deco == "parchment" then
		rectFrame(cv, parent, cv.x0 + cv.bw / 2 - 1.5, cv.x0 + cv.bw / 2 + 1.5, cv.z0, cv.z0 + cv.bh, style.ink, z, 0.9)
		rectFrame(cv, parent, cv.x0, cv.x0 + cv.bw, cv.z0 + cv.bh / 2 - 1.5, cv.z0 + cv.bh / 2 + 1.5, style.ink, z, 0.9)
		local rng = Random.new(#info.id * 977)
		for _ = 1, 5 do
			discFrame(cv, parent, cv.x0 + rng:NextNumber() * cv.bw, cv.z0 + rng:NextNumber() * cv.bh, 60 + rng:NextNumber() * 120, style.road, z + 1, 0.93)
		end
	elseif style.deco == "nautical" then
		local step = 100
		local x = math.ceil(cv.x0 / step) * step
		while x < cv.x0 + cv.bw do
			rectFrame(cv, parent, x - 0.6, x + 0.6, cv.z0, cv.z0 + cv.bh, style.ink, z, 0.78)
			x += step
		end
		local zz = math.ceil(cv.z0 / step) * step
		while zz < cv.z0 + cv.bh do
			rectFrame(cv, parent, cv.x0, cv.x0 + cv.bw, zz - 0.6, zz + 0.6, style.ink, z, 0.78)
			zz += step
		end
	else
		local rng = Random.new(#info.id * 613)
		for _ = 1, 26 do
			discFrame(cv, parent, cv.x0 + rng:NextNumber() * cv.bw, cv.z0 + rng:NextNumber() * cv.bh, 24 + rng:NextNumber() * 56, style.leaf, z, 0.86)
		end
	end
end

-- ---------------------------------------------------------------- frame and compass

-- Dresses the border frame (the dark edge round the map view) in the style's ornament.
function MapArt.decorateFrame(frame: Frame, style: any)
	frame.BackgroundColor3 = style.frame
	make("UIStroke", { Color = style.frameLine, Thickness = 2, Transparency = 0.1, Parent = frame })
	make("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(176, 176, 176)), Rotation = 90, Parent = frame })
	local function at(ax: number, ay: number, ox: number, oy: number): Frame
		return make("Frame", {
			AnchorPoint = V2(0.5, 0.5), Position = U.new(ax, ox, ay, oy), BackgroundTransparency = 1, Size = U.fromOffset(0, 0), ZIndex = 20, Parent = frame,
		})
	end
	for _, c in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		local corner = at(c[1], c[2], 0, 0)
		if style.deco == "parchment" then
			local d = shape(corner, 0, 0, 0, 0, 45, 0.1, style.frameLine)
			d.Size = U.fromOffset(18, 18)
			make("UIStroke", { Color = style.ink, Thickness = 1.5, Parent = d })
		elseif style.deco == "nautical" then
			local rivet = shape(corner, 0, 0, 0, 0, 0, 1, C(214, 170, 80))
			rivet.Size = U.fromOffset(20, 20)
			make("UIStroke", { Color = C(120, 90, 40), Thickness = 2, Parent = rivet })
			local dot = shape(corner, 0, 0, 0, 0, 0, 1, C(120, 90, 40))
			dot.Size = U.fromOffset(7, 7)
		else
			for k = -1, 1, 2 do
				local leaf = shape(corner, 0, 0, 0, 0, k * 40 + (if c[1] == 1 then 90 else 0), 0.5, style.leaf)
				leaf.Size = U.fromOffset(30, 12)
				make("UIStroke", { Color = style.frameLine, Thickness = 1.5, Transparency = 0.3, Parent = leaf })
			end
		end
	end
	if style.deco == "nautical" then
		for _, e in { { 0.5, 0 }, { 0.5, 1 }, { 0, 0.5 }, { 1, 0.5 } } do
			local rivet = shape(at(e[1], e[2], 0, 0), 0, 0, 0, 0, 0, 1, C(214, 170, 80))
			rivet.Size = U.fromOffset(11, 11)
		end
	elseif style.deco == "forest" then
		for _, e in { { 0.5, 0 }, { 0.5, 1 } } do
			local bud = shape(at(e[1], e[2], 0, 0), 0, 0, 0, 0, 45, 0.2, style.frameLine)
			bud.Size = U.fromOffset(12, 12)
		end
	end
end

-- Soft tinted edges over the map view (a vignette), as four gradient bars.
function MapArt.vignette(view: Instance, style: any)
	local function bar(pos: UDim2, size: UDim2, anchor: Vector2, rotation: number)
		make("Frame", {
			AnchorPoint = anchor, Position = pos, Size = size, BackgroundColor3 = style.vignette, BorderSizePixel = 0, ZIndex = 20,
			Active = false, Parent = view,
		}, { make("UIGradient", { Rotation = rotation, Transparency = NumberSequence.new(0.35, 1) }) })
	end
	bar(U.fromScale(0, 0), U.new(1, 0, 0, 56), V2(0, 0), 90)
	bar(U.fromScale(0, 1), U.new(1, 0, 0, 56), V2(0, 1), -90)
	bar(U.fromScale(0, 0), U.new(0, 56, 1, 0), V2(0, 0), 0)
	bar(U.fromScale(1, 0), U.new(0, 56, 1, 0), V2(1, 0), 180)
end

-- The compass: a round plate with N at the top, dressed per style.
function MapArt.compass(parent: Instance, style: any, size: number): Frame
	local holder = make("Frame", {
		BackgroundColor3 = style.plate, BackgroundTransparency = 0.1, BorderSizePixel = 0, Size = U.fromOffset(size, size), ZIndex = 30, Parent = parent,
	}, {
		make("UICorner", { CornerRadius = UDim.new(1, 0) }),
		make("UIStroke", { Color = style.frameLine, Thickness = 2, Transparency = 0.1 }),
	})
	if style.compass == "rose" then
		shape(holder, 50, 56, 4, 62, 0, 0, style.plateInk, 0.45)
		shape(holder, 50, 56, 62, 4, 0, 0, style.plateInk, 0.45)
		shape(holder, 50, 56, 30, 30, 45, 0.1, style.plateAccent, 0.5)
	elseif style.compass == "leaf" then
		shape(holder, 50, 66, 18, 44, 0, 0.5, style.leaf, 0.1)
		shape(holder, 50, 66, 4, 40, 0, 0, style.plateInk, 0.5)
	else
		shape(holder, 50, 62, 5, 46, 0, 0.5, style.plateAccent)
		shape(holder, 50, 62, 30, 5, 0, 0.5, style.plateInk, 0.6)
	end
	make("TextLabel", {
		AnchorPoint = V2(0.5, 0), Position = U.fromScale(0.5, 0.04), Size = U.fromScale(0.6, 0.38), BackgroundTransparency = 1, Text = "N",
		Font = Theme.Bold, TextScaled = true, TextColor3 = style.plateAccent, TextStrokeTransparency = 0.7, ZIndex = 32, Parent = holder,
	})
	return holder
end

return MapArt
