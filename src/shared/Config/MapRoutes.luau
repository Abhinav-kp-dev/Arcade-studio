-- The three chapter maps: what each one draws, and the walkable route from its starting landmark
-- to its hidden dungeon entrance. THE CONTRACT between the map screen (client/UI/MapView), the
-- route tracker (server/Services/MapRoutes) and the world. Design notes: docs/DUNGEONS.md.
--
-- Space: world studs. North is up on every map and north is -Z (the north road runs towards -Z).
-- `bounds = { minX, maxX, minZ, maxZ }` is the area the artwork covers; MapView turns a world
-- point into a fraction of that box with MapRoutes.fraction(), so artwork, route, labels and the
-- player's arrow all use the same numbers. Heights are world Y (Layout.at adds the ground level).
--
-- Ownership: data.maps[id] (set by the stage's map contract, see Contracts GrantsMap).
-- Progress:  data.mapRoutes[key] = how many checkpoints of that route are done, saved with the
--            profile and sent to the client with it. key = MapRoutes.key(id) for the main route,
--            MapRoutes.key(id, extraId) for an extra one.
local Layout = require(script.Parent.Parent.Layout)

local at = Layout.at
local Vec = Vector2.new
local C = Color3.fromRGB

export type Checkpoint = {
	id: string,
	label: string,
	position: Vector3, -- the spot to reach (world, with its real height)
	radius: number, -- how close counts as reaching it (studs, measured flat)
	kind: string, -- "landmark" | "road" | "bridge" | "stairs" | "passage" | "entrance"
	hint: string?, -- shown while it is the next checkpoint ("Follow the north road past the Watch Post")
}

export type Layer = {
	kind: string, -- "area" | "road" | "water" | "icon" | "label"
	-- area / water: rect = { x0, x1, z0, z1 } or points (a polygon, 3+ points)
	rect: { number }?,
	-- road / water (as a ribbon): points = list of Vector2 (x, z), width = studs
	points: { Vector2 }?,
	width: number?,
	color: Color3?,
	-- icon: icon = "tree" | "pine" | "tower" | "ruin" | "stone" | "house" | "dock" | "gate" | "bridge" | "lantern" | "boat" | "wheel" | "bell" | "root"
	icon: string?,
	x: number?,
	z: number?,
	scale: number?,
	-- label: text drawn at x, z (a place name); `minZoom` hides it when zoomed out
	text: string?,
	minZoom: number?,
}

export type Route = {
	id: string,
	label: string,
	-- nil: always shown with the map. Otherwise the contract id that must be completed first
	-- ("archive": the Night Ferry route appears only once the Drowned Archivist has fallen).
	revealAfter: string?,
	checkpoints: { Checkpoint },
}

export type MapInfo = {
	id: string, -- the dungeon id: "crypt" | "archive" | "rootvault"
	title: string,
	style: string, -- "parchment" | "nautical" | "forest": MapView's look
	story: string, -- two or three lines shown on the map's first opening
	bounds: { number },
	layers: { Layer }, -- drawn in order, under the route
	landmarks: { { id: string, label: string, x: number, z: number, icon: string } }, -- named places
	route: Route, -- start landmark -> hidden entrance
	extra: { Route }, -- more routes (revealAfter), e.g. the Night Ferry
	entrance: { label: string, position: Vector3 }, -- labelled when reached; hidden on the map until the route's last checkpoint
}

local MapRoutes: { [string]: any } = {}

MapRoutes.Order = { "crypt", "archive", "rootvault" }

-- ---------------------------------------------------------------- shared drawing helpers
-- (Everything below is measured from the built world: terrain rays, water voxels, the folders
-- Valley/Landmarks/Town put things in. If a builder moves something, update the number here.)

-- A flat disc (a hill, a pond) as a polygon.
local function disc(x: number, z: number, radius: number, sides: number?): { Vector2 }
	local points = {}
	local n = sides or 10
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2 + 0.3
		table.insert(points, Vec(x + math.cos(a) * radius, z + math.sin(a) * radius))
	end
	return points
end

-- The shallow stream that runs north-south through Rainwood (Valley: x = -248 + a slow weave).
local function stream(z0: number, z1: number): { Vector2 }
	local points = {}
	for z = z0, z1, 20 do
		table.insert(points, Vec(-248 + math.floor(math.sin(z / 55) * 4) * 4, z))
	end
	return points
end

-- The little hills that hide each dungeon door from whoever walks up: {x, z, radius} (Valley SCREENS).
local CRYPT_HILLS = { { 4, -880, 16 }, { -54, -916, 14 }, { 56, -902, 14 }, { -82, -858, 11 }, { 86, -852, 12 } }
local ARCHIVE_HILLS = { { 2, 878, 15 }, { -58, 908, 13 }, { 58, 904, 13 } }
local ROOT_HILLS = { { -644, -188, 15 }, { -664, -138, 12 }, { -662, -246, 12 }, { -618, -222, 10 } }

-- Trees as the world has them, thinned to one icon per ~70 studs: {x, z}.
local CRYPT_TREES = {{286, -1080}, {-201, -1077}, {127, -1075}, {-37, -1073}, {-306, -1044}, {233, -1004}, {-195, -965}, {138, -964}, {-279, -958}, {75, -913}, {155, -888}, {-191, -877}, {278, -863}, {-123, -840}, {-313, -823}, {-232, -806}, {316, -764}, {178, -681}, {308, -676}, {-139, -666}, {109, -647}, {-235, -612}, {-74, -607}, {24, -566}, {-162, -556}, {174, -522}, {-280, -476}, {212, -448}, {-153, -438}, {61, -434}, {306, -433}, {-67, -353}, {241, -346}, {-311, -343}, {150, -342}, {-220, -340}, {-157, -272}, {-320, -256}, {103, -202}, {293, -201}, {-150, -180}, {-42, -180}, {-225, -172}, {-295, -142}, {236, -133}, {-241, -84}}
local ARCHIVE_TREES = {{233, 176}, {-150, 192}, {-70, 192}, {-337, 222}, {16, 235}, {192, 239}, {-251, 242}, {260, 258}, {63, 290}, {-108, 298}, {-207, 319}, {-380, 331}, {-262, 363}, {30, 372}, {-136, 375}, {171, 393}, {-4, 453}, {249, 458}, {-131, 475}, {125, 480}, {-355, 488}, {-302, 529}, {47, 539}, {-129, 546}, {-38, 557}, {-216, 588}, {79, 599}, {177, 638}, {-32, 655}, {-117, 660}, {76, 706}, {-260, 735}, {-15, 745}, {-333, 751}, {180, 752}, {-127, 760}, {33, 827}, {-51, 842}, {223, 866}, {-301, 901}, {165, 950}, {-274, 965}, {209, 1044}, {-325, 1053}}
local ROOT_TREES = {{-421, -319}, {-227, -312}, {-712, -306}, {-636, -301}, {-571, -292}, {-341, -292}, {-838, -279}, {-287, -251}, {-455, -219}, {-585, -217}, {-793, -198}, {-317, -191}, {-225, -172}, {-649, -163}, {-856, -156}, {-547, -151}, {-290, -102}, {-486, -80}, {-733, -79}, {-583, -78}, {-851, -73}, {-407, -72}, {-247, -31}, {-650, -23}, {-845, 9}, {-431, 24}, {-538, 27}, {-342, 48}, {-706, 63}, {-621, 68}, {-851, 76}, {-273, 79}, {-691, 133}, {-381, 134}, {-608, 142}, {-223, 153}, {-315, 173}, {-494, 189}, {-778, 194}, {-846, 204}, {-644, 205}}

-- Marsh pools and drowned-land shallows: {minX, maxX, minZ, maxZ}, read off the terrain's water.
local ARCHIVE_POOLS = { {105,125,195,205}, {95,155,205,215}, {85,165,215,225}, {75,165,225,235}, {75,155,235,245}, {75,145,245,255}, {85,135,255,265}, {275,305,245,275}, {-125,-95,265,285}, {-395,-345,285,315}, {185,215,315,345}, {-195,-165,345,355}, {-215,-165,355,375}, {-215,-185,375,385}, {-315,-285,365,395}, {-265,-255,385,395}, {-355,-325,385,415}, {-265,-225,395,415}, {-15,15,405,435}, {-305,-285,455,465}, {-305,-255,465,475}, {-115,-85,455,475}, {-275,-255,475,485}, {-115,-105,475,495}, {245,275,475,495}, {285,305,485,495}, {245,305,495,505}, {-235,-205,485,515}, {265,305,505,515}, {135,155,495,525}, {285,305,515,525}, {-85,-55,515,545}, {-5,25,535,545}, {-15,25,545,575}, {-115,-85,565,585}, {245,275,565,585}, {175,205,565,595}, {-255,-235,605,615}, {-135,-105,605,625}, {-255,-215,615,635}, {-165,-145,605,635}, {-245,-215,635,645}, {25,55,625,645}, {-255,-225,645,665}, {-165,-135,645,675}, {-325,-295,725,765}, {145,155,795,805}, {225,305,775,815}, {-305,-265,815,825}, {145,175,805,825}, {-465,-445,805,835}, {-305,-255,825,835}, {-305,-295,835,845}, {-265,-225,835,845}, {295,305,815,845}, {-305,-285,845,855}, {-275,-215,845,855}, {-405,-385,825,865}, {-375,-345,835,865}, {-305,-215,855,865}, {155,175,845,865}, {-305,-265,865,875}, {-255,-215,865,875}, {-405,-375,865,885}, {165,185,865,885}, {-255,-215,885,905}, {-405,-365,885,935}, {-255,-195,905,935}, {185,235,905,935}, {-305,-275,915,945}, {-215,-195,935,945}, {245,285,925,945}, {225,285,945,965}, {-375,-355,965,975}, {205,285,965,975}, {-335,-305,945,985}, {205,245,975,985}, {-405,-355,975,995}, {-255,-235,965,995}, {-205,-195,975,1005}, {185,245,985,1005}, {185,225,1005,1015}, {-215,-195,1005,1035}, {235,275,1005,1035}, {-255,-195,1035,1045}, {235,295,1035,1045}, {-455,-425,1025,1055}, {265,295,1045,1055}, {165,195,1045,1065}, {-255,-215,1045,1075}}

local function add(layers: { Layer }, layer: Layer)
	table.insert(layers, layer)
end

local function hills(layers: { Layer }, list: { { number } }, color: Color3)
	for _, h in list do
		add(layers, { kind = "area", points = disc(h[1], h[2], h[3] * 1.15), color = color })
	end
end

local function trees(layers: { Layer }, list: { { number } }, icon: string, scale: number, pineBelow: number?)
	for _, t in list do
		add(layers, { kind = "icon", icon = if pineBelow and t[2] < pineBelow then "pine" else icon, x = t[1], z = t[2], scale = scale })
	end
end

local ROAD = C(126, 96, 62)
local ROAD_EDGE = C(96, 70, 44)

-- ---------------------------------------------------------------- Bellkeeper
-- The north road from Wickrest's north gate through the three Watch Road gates, up the terrace and
-- the Heights ramp to the road's end; then round the little hills to the foot of the crypt stair.
-- World: terrace z < -420 (+12), Heights z < -820 (+26), ramps -372..-420 and -756..-820.
local crypt: { Layer } = {}
add(crypt, { kind = "area", rect = { -330, 330, -1090, -60 }, color = C(190, 172, 136) })
add(crypt, { kind = "area", rect = { -330, 330, -1090, -1030 }, color = C(150, 140, 126) }) -- the ridge at the valley's edge
add(crypt, { kind = "area", rect = { -200, 200, -160, -60 }, color = C(208, 192, 160) }) -- Wickrest
add(crypt, { kind = "area", rect = { -260, 260, -1090, -420 }, color = C(198, 180, 140) }) -- the terrace
add(crypt, { kind = "area", rect = { -260, 260, -420, -372 }, color = C(194, 176, 138) }) -- and its ramp
add(crypt, { kind = "area", rect = { -220, 220, -1030, -820 }, color = C(178, 160, 128) }) -- Bellkeeper's Heights
add(crypt, { kind = "area", rect = { -220, 220, -820, -756 }, color = C(184, 166, 132) }) -- and its ramp
add(crypt, { kind = "water", points = stream(-260, -60), width = 16, color = C(128, 156, 160) })
hills(crypt, CRYPT_HILLS, C(150, 136, 118))
add(crypt, { kind = "road", points = { Vec(8, -64), Vec(330, -64) }, width = 8, color = ROAD })
add(crypt, { kind = "road", points = { Vec(0, -160), Vec(0, -836) }, width = 14, color = ROAD })
trees(crypt, CRYPT_TREES, "tree", 0.8, -420)
-- old survey posts and the posts that once carried bells
for _, p in { { -150, -240 }, { 180, -350 }, { -200, -560 }, { 160, -620 }, { -60, -330 } } do
	add(crypt, { kind = "icon", icon = "stone", x = p[1], z = p[2], scale = 0.6 })
end
for _, p in { { -70, -826 }, { 76, -876 }, { -120, -940 }, { 130, -960 }, { -60, -720 }, { 64, -690 } } do
	add(crypt, { kind = "icon", icon = "bell", x = p[1], z = p[2], scale = 0.6 })
end
for _, z in { -200, -300, -460, -540, -790 } do
	add(crypt, { kind = "icon", icon = "lantern", x = 12, z = z, scale = 0.5 })
end
add(crypt, { kind = "label", text = "Marker Highlands", x = -190, z = -300, minZoom = 0 })
add(crypt, { kind = "label", text = "The Terrace", x = 170, z = -520, minZoom = 1 })
add(crypt, { kind = "label", text = "Bellkeeper's Heights", x = 120, z = -800, minZoom = 0 })
add(crypt, { kind = "label", text = "Training Fields", x = 270, z = -110, minZoom = 1.5 })

MapRoutes.crypt = {
	id = "crypt",
	title = "Bellkeeper Map",
	style = "parchment",
	story = "A watch-warden's survey, folded in oilcloth. The bell posts it marks stood along the Watch Road when the Bellkeeper still rang the hours.",
	bounds = { -330, 330, -1090, -60 },
	layers = crypt,
	landmarks = {
		{ id = "wickrest", label = "Wickrest", x = 0, z = -110, icon = "house" },
		{ id = "watch", label = "Watch Post", x = 0, z = -450, icon = "tower" },
		{ id = "highland", label = "Highland Lantern", x = -34, z = -500, icon = "lantern" },
		{ id = "crossroads", label = "Crossroads", x = 0, z = -600, icon = "stone" },
		{ id = "belfry", label = "Bell Tower", x = 0, z = -710, icon = "bell" },
		{ id = "belfrylantern", label = "Belfry Lantern", x = -42, z = -868, icon = "lantern" },
	},
	route = {
		id = "main", label = "Watch Road",
		checkpoints = {
			{ id = "wickrest", label = "Wickrest", position = at(0, 0, -176), radius = 20, kind = "landmark", hint = "Leave Wickrest by the north gate." },
			{ id = "survey", label = "Survey Road", position = at(0, 0, -300), radius = 16, kind = "road", hint = "Follow the north road past the old survey lamps." },
			{ id = "watch", label = "Watch Post", position = Layout.Gates.watch.position, radius = 18, kind = "landmark", hint = "The road climbs onto the terrace. Keep on to the Watch Post." },
			{ id = "crossroads", label = "Crossroads", position = Layout.Gates.signs.position, radius = 18, kind = "landmark", hint = "Keep on to the crossroads and its signposts." },
			{ id = "belfry", label = "Bell Tower", position = Layout.Gates.belfry.position, radius = 18, kind = "landmark", hint = "Past the crossroads stands the bell tower." },
			{ id = "roadend", label = "Road's End", position = at(0, 26, -836), radius = 16, kind = "road", hint = "Climb the Heights ramp and follow the road until it gives out." },
			{ id = "passage", label = "Hidden Passage", position = at(-34, 26, -886), radius = 14, kind = "passage", hint = "Round the little hills, and listen for falling water." },
			{ id = "stairs", label = "Crypt Stair", position = at(0, 26, -926), radius = 10, kind = "stairs", hint = "Wide steps climb to the sealed door." },
			{ id = "entrance", label = "Bellkeeper's Crypt", position = Layout.Gates.crypt.position, radius = 12, kind = "entrance", hint = "Climb to the sealed door." },
		},
	},
	extra = {},
	entrance = { label = "Bellkeeper's Crypt", position = Layout.Gates.crypt.position },
}

-- ---------------------------------------------------------------- Drowned Archive
-- The south road, then the marsh gates down its line, then a wade through the Drowned Reach to the
-- stone steps. Ground is H (40) all the way to the shallows; the Reach's water stands at 37.6.
local archive: { Layer } = {}
add(archive, { kind = "area", rect = { -390, 270, 100, 1090 }, color = C(176, 180, 140) })
add(archive, { kind = "area", rect = { -200, 200, 100, 160 }, color = C(204, 196, 160) }) -- Wickrest
add(archive, { kind = "area", rect = { 4, 196, 164, 298 }, color = C(150, 178, 112) }) -- Lantern Gardens
add(archive, { kind = "area", rect = { -390, 270, 300, 720 }, color = C(160, 170, 118) }) -- Lantern Marsh
add(archive, { kind = "area", rect = { -390, 270, 724, 1090 }, color = C(170, 158, 116) }) -- the drowned lands' mud
add(archive, { kind = "water", points = stream(100, 240), width = 16, color = C(110, 160, 176) })
for _, r in ARCHIVE_POOLS do
	add(archive, { kind = "water", rect = r, color = C(112, 160, 170) })
end
add(archive, { kind = "water", rect = { -196, 148, 740, 1064 }, color = C(84, 140, 160) }) -- the Drowned Reach
hills(archive, ARCHIVE_HILLS, C(150, 144, 118))
add(archive, { kind = "road", points = { Vec(-44, 160), Vec(-44, 420) }, width = 10, color = ROAD })
add(archive, { kind = "road", points = { Vec(-38, 330), Vec(72, 330) }, width = 6, color = C(150, 116, 76) }) -- the boardwalk
add(archive, { kind = "icon", icon = "bridge", x = 18, z = 330, scale = 0.7 })
trees(archive, ARCHIVE_TREES, "tree", 0.8)
for _, z in { 210, 280, 380 } do
	add(archive, { kind = "icon", icon = "lantern", x = -57, z = z, scale = 0.5 })
end
add(archive, { kind = "label", text = "Lantern Gardens", x = 100, z = 232, minZoom = 1 })
add(archive, { kind = "label", text = "Lantern Marsh", x = -200, z = 480, minZoom = 0 })
add(archive, { kind = "label", text = "Drowned Reach", x = 20, z = 800, minZoom = 0 })
add(archive, { kind = "label", text = "Rain Stream", x = -300, z = 190, minZoom = 1.5 })

-- The Night Ferry's way: from the floodgates south-west along the dry bank (west of the Reach's
-- shallows, x < -196) to the Forgotten Dock. The two middle spots are measured from wherever Layout
-- puts the dock (now on the Reach's west shore), so a move of the dock keeps them honest.
local FLOODGATES = at(-50, 0, 610)
local DOCK = Layout.NightFerry.position

MapRoutes.archive = {
	id = "archive",
	title = "Drowned Archive Map",
	style = "nautical",
	story = "A water-stained chart from the ferry clerk's desk. The canals were cut to carry records to the Archive, and the floodgates kept them dry.",
	bounds = { -390, 270, 100, 1090 },
	layers = archive,
	landmarks = {
		{ id = "wickrest", label = "Wickrest", x = -40, z = 130, icon = "house" },
		{ id = "ferry", label = "Ferry Landing", x = -50, z = 380, icon = "dock" },
		{ id = "marsh", label = "Marsh Lantern", x = -56, z = 400, icon = "lantern" },
		{ id = "decoy", label = "Courier Dock", x = -50, z = 500, icon = "dock" },
		{ id = "floodgates", label = "Floodgates", x = -50, z = 610, icon = "wheel" },
		{ id = "vault", label = "Archive Vault", x = -50, z = 700, icon = "gate" },
		{ id = "tidewater", label = "Tidewater Lantern", x = 46, z = 776, icon = "lantern" },
	},
	route = {
		id = "main", label = "Marsh Road",
		checkpoints = {
			{ id = "wickrest", label = "Wickrest", position = at(-44, 0, 176), radius = 16, kind = "landmark", hint = "Leave Wickrest by the south gate." },
			{ id = "marshroad", label = "Marsh Road", position = at(-44, 0, 280), radius = 16, kind = "road", hint = "Follow the south road between the marsh lamps." },
			{ id = "ferry", label = "Ferry Landing", position = Layout.Gates.ferry.position, radius = 18, kind = "landmark", hint = "Keep to the road as far as the ferry landing." },
			{ id = "decoy", label = "Courier Dock", position = Layout.Gates.decoy.position, radius = 18, kind = "landmark", hint = "Where the road gives out, go on through the willows to the courier dock." },
			{ id = "floodgates", label = "Floodgates", position = Layout.Gates.floodgates.position, radius = 18, kind = "bridge", hint = "Cross the marsh to the floodgates." },
			{ id = "tidewater", label = "Tidewater Lantern", position = at(30, -2.4, 776), radius = 16, kind = "landmark", hint = "Past the last dry ground, wade out to the lantern standing in the water." },
			{ id = "isles", label = "Willow Isles", position = at(-30, -2, 860), radius = 16, kind = "landmark", hint = "Keep wading south, between the grassy isles and the willows." },
			{ id = "stairs", label = "Archive Steps", position = at(0, -1.6, 922), radius = 14, kind = "stairs", hint = "Past the stone isles, lamps the flood could not put out still burn." },
			{ id = "entrance", label = "Drowned Archive", position = Layout.Gates.archive.position, radius = 12, kind = "entrance", hint = "Climb the steps to the landing." },
		},
	},
	extra = {
		{
			id = "ferry", label = "Night Ferry", revealAfter = "archive",
			checkpoints = {
				{ id = "floodgates", label = "Floodgates", position = FLOODGATES, radius = 18, kind = "bridge", hint = "Back at the floodgates, take the dry west bank." },
				{ id = "reeds", label = "Reed Path", position = FLOODGATES:Lerp(DOCK, 0.35), radius = 16, kind = "road", hint = "Follow the reeds west, away from the open water." },
				{ id = "bank", label = "West Bank", position = DOCK + Vector3.new(0, 0, -130), radius = 16, kind = "landmark", hint = "Keep the Drowned Reach on your left." },
				{ id = "dock", label = "Forgotten Dock", position = DOCK, radius = 16, kind = "landmark", hint = "Follow the shore to the Forgotten Dock. The Night Ferry sails from there." },
			},
		},
	},
	entrance = { label = "Drowned Archive", position = Layout.Gates.archive.position },
}

-- ---------------------------------------------------------------- Rainwood Rootvault
-- The west road over the plank bridge, into the grove, past the ward stones and out to the road's
-- end at the ford; then north-west round the little hills to the many-trunked tree.
local root: { Layer } = {}
add(root, { kind = "area", rect = { -880, -180, -330, 230 }, color = C(146, 164, 106) })
add(root, { kind = "area", rect = { -864, -212, -268, 230 }, color = C(118, 148, 88) }) -- Rainwood's leaf-littered floor
add(root, { kind = "area", rect = { -200, -180, -160, 160 }, color = C(190, 184, 150) }) -- Wickrest's fence
add(root, { kind = "water", points = stream(-260, 230), width = 16, color = C(96, 156, 176) })
hills(root, ROOT_HILLS, C(132, 128, 108))
add(root, { kind = "road", points = { Vec(-200, 0), Vec(-636, 0) }, width = 14, color = C(140, 108, 72) })
add(root, { kind = "icon", icon = "bridge", x = -248, z = 0, scale = 0.8 })
trees(root, ROOT_TREES, "tree", 0.9)
for _, x in { -222, -340, -540 } do
	add(root, { kind = "icon", icon = "lantern", x = x, z = 11, scale = 0.5 })
end
add(root, { kind = "label", text = "Rainwood", x = -420, z = -250, minZoom = 0 })
add(root, { kind = "label", text = "Rain Stream", x = -250, z = -300, minZoom = 1.5 })
add(root, { kind = "label", text = "Deep Rainwood", x = -760, z = 170, minZoom = 0 })

MapRoutes.rootvault = {
	id = "rootvault",
	title = "Rainwood Rootvault Map",
	style = "forest",
	story = "A ranger's chart of the ward stones. Where the stones still stand, the roots keep the old door shut.",
	bounds = { -880, -180, -330, 230 },
	layers = root,
	landmarks = {
		{ id = "wickrest", label = "Wickrest", x = -190, z = 0, icon = "house" },
		{ id = "grove", label = "Grove Edge", x = -440, z = -150, icon = "tree" },
		{ id = "rain", label = "Rain Lantern", x = -470, z = -36, icon = "lantern" },
		{ id = "wards", label = "Ward Stones", x = -520, z = 120, icon = "stone" },
		{ id = "ford", label = "Rain Ford", x = -620, z = 0, icon = "gate" },
		{ id = "stag", label = "Stag's Wake", x = -640, z = -110, icon = "tree" },
		{ id = "roots", label = "Root Chamber", x = -700, z = 90, icon = "root" },
	},
	route = {
		id = "main", label = "Rainwood Trail",
		checkpoints = {
			{ id = "wickrest", label = "Wickrest", position = at(-212, 0, 0), radius = 16, kind = "landmark", hint = "Leave Wickrest by the west gate." },
			{ id = "bridge", label = "Plank Bridge", position = at(-248, 0.4, 0), radius = 12, kind = "bridge", hint = "Cross the stream by the plank bridge." },
			{ id = "lamps", label = "Lamplit Road", position = at(-345, 0, 0), radius = 16, kind = "road", hint = "Follow the west road under its lamps." },
			{ id = "grove", label = "Grove Edge", position = Layout.Gates.grove.position, radius = 18, kind = "landmark", hint = "Turn north into Rainwood to the grove's edge." },
			{ id = "lantern", label = "Rain Lantern", position = Layout.Lanterns.rain.position, radius = 16, kind = "landmark", hint = "Go south-west to the great lantern in the wood." },
			{ id = "wards", label = "Ward Stones", position = Layout.Gates.wards.position, radius = 18, kind = "landmark", hint = "On to the ward stones, south of the road." },
			{ id = "ford", label = "Rain Ford", position = Layout.Gates.ford.position, radius = 18, kind = "road", hint = "Back to the road, and along it to where it gives out." },
			{ id = "roots", label = "Root Passage", position = at(-668, 0, -168), radius = 14, kind = "passage", hint = "Look for the tree that is many trunks grown into one." },
			{ id = "entrance", label = "Rainwood Rootvault", position = Layout.Gates.rootvault.position, radius = 12, kind = "entrance", hint = "The door is under its roots." },
		},
	},
	extra = {},
	entrance = { label = "Rainwood Rootvault", position = Layout.Gates.rootvault.position },
}

-- ---------------------------------------------------------------- helpers (shared by client and server)

-- Where a world point sits on a map: (0,0) is the north-west corner, (1,1) the south-east.
function MapRoutes.fraction(id: string, x: number, z: number): Vector2
	local b = MapRoutes[id].bounds
	return Vector2.new((x - b[1]) / (b[2] - b[1]), (z - b[3]) / (b[4] - b[3]))
end

function MapRoutes.inside(id: string, x: number, z: number): boolean
	local b = MapRoutes[id].bounds
	return x >= b[1] and x <= b[2] and z >= b[3] and z <= b[4]
end

-- The save key for a route: the main one is the map's id, an extra one is "id:routeId".
function MapRoutes.key(id: string, routeId: string?): string
	return if routeId and routeId ~= "main" then `{id}:{routeId}` else id
end

-- Does this profile hold the map? (A cleared dungeon counts, as it always has.)
function MapRoutes.owned(id: string, data: any): boolean
	return (data.maps ~= nil and data.maps[id] == true) or (data.completed ~= nil and data.completed[id] ~= nil)
end

-- The routes of a map a profile may see right now: the main one, plus every extra whose
-- `revealAfter` contract it has completed.
function MapRoutes.routesFor(id: string, data: any): { any }
	local info = MapRoutes[id]
	local list = { info.route }
	for _, extra in info.extra do
		if not extra.revealAfter or (data.completed ~= nil and data.completed[extra.revealAfter] ~= nil) then
			table.insert(list, extra)
		end
	end
	return list
end

-- Checkpoints reached on a route (0 .. #checkpoints).
function MapRoutes.progress(id: string, route: any, data: any): number
	local saved = data.mapRoutes and data.mapRoutes[MapRoutes.key(id, route.id)]
	return math.clamp(if type(saved) == "number" then saved else 0, 0, #route.checkpoints)
end

return MapRoutes
