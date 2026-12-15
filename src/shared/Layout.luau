-- World coordinates. Ground level is H studs up so the place's Baseplate never fills a gap.
-- North is -Z.
--
-- One connected valley: Wickrest sits at the centre, with Rainwood to the west, the Marker
-- Highlands to the north, the Old Bridge Gorge and Far Shore to the east and Lantern Marsh to
-- the south. Story set pieces run in private copies ("arenas") far away, so parties never
-- change each other's ground. Arena tables are LOCAL: add Layout.arenaOrigin(kind, slot).
local H = 40

local function at(x: number, y: number, z: number): Vector3
	return Vector3.new(x, H + y, z)
end

local Layout = {
	H = H,
	at = at,

	-- Town. The guild hall is a walk-in building at the head of the plaza, its door facing it.
	Spawn = at(0, 0, 14),
	Plaza = at(0, 0, 0),
	Guild = at(0, 0, 76),
	GuildHall = { width = 56, depth = 40, height = 16 },
	Board = at(-22, 0, 76),
	Mira = at(0, 0, 90),
	Rook = at(13, 0, 70),
	Nera = at(19, 0, 88),
	-- The two training grounds, both with their gates facing the village.
	TrainingGrounds = { { x = -56, z = -116, style = "leaf" }, { x = 124, z = -116, style = "lantern" } },
	TrainingSize = { width = 50, depth = 46 },
	-- The smithy and Wickrest Goods face each other across the north road, with the boutique
	-- beyond Goods. `facing` is where the front looks.
	Shops = {
		smith = { position = at(-29, 0, -50), facing = Vector3.new(1, 0, 0) },
		goods = { position = at(29, 0, -46), facing = Vector3.new(-1, 0, 0) },
		-- the outfit boutique, next along from Wickrest Goods, facing the same road
		boutique = { position = at(30, 0, -74), facing = Vector3.new(-1, 0, 0) },
	},
	TownMin = at(-200, 0, -160),
	TownMax = at(200, 0, 160),

	ValleyMin = at(-880, 0, -1100),
	ValleyMax = at(880, 0, 1100),
	-- Lantern Gardens: the park and pond south of the village, as safe as the village itself.
	GardensMin = at(4, 0, 164),
	GardensMax = at(196, 0, 298),
	-- How high the pond's water stands.
	PondSurface = H,
	-- The ravine cutting the Far Shore off from the rest of the valley.
	Ravine = { 520, 580 },
	-- The raised northern terrace and the ramp up to it.
	Terrace = { height = 12, maxX = 260, south = -420, rampSouth = -372 },
	-- A second step above it: Bellkeeper's Heights, where the crypt is.
	Heights = { height = 26, maxX = 220, south = -820, rampSouth = -756 },

	-- Where each story contract begins: walk into the gate out in its region.
	Gates = {
		-- World 1, stage 1 (Bellkeeper): Rainwood and the northern road, open from the start.
		ford = { position = at(-620, 0, 0), facing = Vector3.new(1, 0, 0), label = "Rain Ford" },
		watch = { position = at(0, 12, -450), facing = Vector3.new(0, 0, 1), label = "Watch Post" },
		signs = { position = at(0, 12, -600), facing = Vector3.new(0, 0, 1), label = "Crossroads" },
		belfry = { position = at(0, 12, -710), facing = Vector3.new(0, 0, 1), label = "Bell Tower" },
		-- stage 2 (Drowned Archive): Lantern Marsh, once the Bellkeeper has fallen
		ferry = { position = at(-50, 0, 380), facing = Vector3.new(0, 0, -1), label = "Ferry Landing" },
		decoy = { position = at(-50, 0, 500), facing = Vector3.new(0, 0, -1), label = "Courier Dock" },
		floodgates = { position = at(-50, 0, 610), facing = Vector3.new(0, 0, -1), label = "Floodgates" },
		vault = { position = at(-50, 0, 700), facing = Vector3.new(0, 0, -1), label = "Archive Vault" },
		-- stage 3 (Rainwood Rootvault): deep Rainwood, once the Archivist has fallen
		grove = { position = at(-440, 0, -150), facing = Vector3.new(1, 0, 0), label = "Moving Grove" },
		wards = { position = at(-520, 0, 120), facing = Vector3.new(1, 0, 0), label = "Broken Wards" },
		stag = { position = at(-640, 0, -110), facing = Vector3.new(1, 0, 0), label = "Stag's Wake" },
		rootmap = { position = at(-700, 0, 90), facing = Vector3.new(1, 0, 0), label = "Root Chamber" },
		-- Dungeon doors, out in their own lands.
		crypt = { position = at(0, 32, -962), facing = Vector3.new(0, 0, 1), label = "Bellkeeper's Crypt" },
		archive = { position = at(0, 1.2, 962), facing = Vector3.new(0, 0, -1), label = "Drowned Lantern Archive" },
		rootvault = { position = at(-700, 0, -192), facing = Vector3.new(1, 0, 0), label = "Rainwood Rootvault" },
	},
	-- The Forgotten Dock, on the Drowned Reach's coast: the Night Ferry sails from here to the Far Shore
	-- once the Drowned Archivist has fallen. (Starter position; server/World/NightFerry places it.)
	NightFerry = { position = at(-212, 0, 896), facing = Vector3.new(-1, 0, 0), label = "Forgotten Dock" },
	-- The restored bridge to the far shore, visible and walkable once a player has unlocked it.
	-- Overlaps both banks, so there is no seam to catch a foot on.
	FarBridge = { from = at(514, 0, -64), to = at(586, 0, -64), width = 10 },
	FarShoreMin = at(580, 0, -150),
	FarShoreMax = at(720, 0, 20),

	Rain = {
		Arrive = at(-36, 0, 0),
		Checkpoint = at(-46, 0, 0),
		FarCheckpoint = at(-114, 0, 0),
		Husk = at(-128, 0, 6),
		Lantern = at(-138, 0, -2),
		Socket = at(-107, 0, 0),
		Bounds = { -148, -108, -32, 32 },
	},
	Marker = {
		Arrive = at(0, 0, -26),
		Checkpoint = at(0, 0, -46),
		FarCheckpoint = at(0, 0, -141),
		Ledge = at(-16, 0, -76),
		Beacon = at(14, 0, -68),
		Sign = at(0, 0, -172),
		NearBounds = { -34, 34, -78, -24 },
		FarBounds = { -34, 34, -182, -134 },
	},
	Warden = {
		Arrive = at(28, 0, 0),
		Checkpoint = at(47, 0, 0),
		Orin = at(80, 0, 0),
		Socket = at(95, 0, -12),
		Far = at(162, 0, 0),
		Bounds = { 57, 96, -30, 30 },
		FarBounds = { 150, 192, -20, 20 },
	},
}

-- The three dungeons share one floor plan, running +X: a first hall, a broken way the spirit
-- raises, a second hall, then the boss and its chest. LOCAL coordinates, like the arenas above.
for _, name in { "Crypt", "Archive", "Rootvault" } do
	(Layout :: any)[name] = {
		Arrive = at(0, 0, 0),
		Hall = at(38, 0, 0),
		Socket = at(62, 0, 0),
		Second = at(130, 0, 0),
		BossDoor = at(160, 0, 0),
		Boss = at(204, 0, 0),
		Chest = at(234, 0, 0),
		HallBounds = { 14, 68, -24, 24 },
		SecondBounds = { 108, 154, -24, 24 },
		BossBounds = { 166, 240, -34, 34 },
	}
end

-- The twelve player cottages: {x, z, facing}. `facing` says which side of its road a plot is on.
Layout.Plots = {
	{ -146, 46, "north" }, { -104, 46, "north" }, { -62, 46, "north" },
	{ 62, 46, "north" }, { 104, 46, "north" }, { 146, 46, "north" },
	{ -146, -46, "south" }, { -104, -46, "south" }, { -62, -46, "south" },
	{ 62, -46, "south" }, { 104, -46, "south" }, { 146, -46, "south" },
}
-- Cottage size, and how far its yard reaches in front of and behind the plot centre.
Layout.Cottage = { width = 22, depth = 18, yardFront = 23, yardSide = 13 }

-- The pet house stands beside each cottage, in the cottage's local space.
Layout.PetHouse = { x = -20, z = -12 }

-- "north" plots sit north of their road with the door on -Z; "south" plots face +Z.
function Layout.plotCFrame(plot: { any }): CFrame
	return CFrame.new(plot[1], H, plot[2]) * CFrame.Angles(0, if plot[3] == "south" then math.pi else 0, 0)
end

-- Each region's great lantern. Relight one and you can travel to it from anywhere.
Layout.LanternOrder = { "rain", "marker", "heights", "warden", "marsh", "waters" }
Layout.Lanterns = {
	rain = { position = at(-470, 0, -36), name = "Rainwood lantern", region = "Rainwood" },
	marker = { position = at(-34, 12, -500), name = "Highland lantern", region = "Marker Highlands" },
	warden = { position = at(390, 0, 38), name = "Gorge lantern", region = "Old Bridge Gorge" },
	marsh = { position = at(-56, 0, 400), name = "Marsh lantern", region = "Lantern Marsh" },
	heights = { position = at(-42, 26, -868), name = "Belfry lantern", region = "Bellkeeper's Heights" },
	waters = { position = at(46, 0, 776), name = "Tidewater lantern", region = "Drowned Reach" },
}

-- Where a new recruit's lost spirit may be hiding, out in Rainwood.
Layout.LostSpirits = {
	at(-300, 0, -70), at(-350, 0, 70), at(-390, 0, -24), at(-310, 0, 34),
	at(-420, 0, 96), at(-410, 0, -106), at(-366, 0, 128), at(-290, 0, -120),
}

-- The village and its gardens, as { lowest corner, highest corner }.
Layout.SafeBoxes = {
	{ Layout.TownMin, Layout.TownMax },
	{ Layout.GardensMin, Layout.GardensMax },
}

local function within(box, x: number, z: number, m: number): boolean
	return x > box[1].X - m and x < box[2].X + m and z > box[1].Z - m and z < box[2].Z + m
end

-- Wickrest is a safe place: no enemy may step inside it or strike anyone in it. `margin`
-- widens its boxes.
function Layout.inTown(position: Vector3, margin: number?): boolean
	for _, box in Layout.SafeBoxes do
		if within(box, position.X, position.Z, margin or 0) then
			return true
		end
	end
	return false
end

-- The nearest point outside the village to a position inside it. The boxes touch, so an edge of
-- one that only leads into the other is no way out.
function Layout.keepOut(position: Vector3, margin: number): Vector3
	local best, bestDistance = position, math.huge
	for _, box in Layout.SafeBoxes do
		local lo, hi = box[1], box[2]
		for _, edge in {
			Vector3.new(lo.X - margin, position.Y, position.Z),
			Vector3.new(hi.X + margin, position.Y, position.Z),
			Vector3.new(position.X, position.Y, lo.Z - margin),
			Vector3.new(position.X, position.Y, hi.Z + margin),
		} do
			local distance = (edge - position).Magnitude
			if distance < bestDistance and not Layout.inTown(edge, margin - 0.05) then
				best, bestDistance = edge, distance
			end
		end
	end
	return best
end

-- Lantern Night is fought at the end of one of the four roads, outside the fence.
Layout.NightFronts = {
	{ position = at(0, 0, -232), name = "north road" },
	{ position = at(252, 0, 0), name = "east road" },
	{ position = at(-254, 0, 0), name = "west road" },
	{ position = at(-44, 0, 232), name = "south road" },
}

-- Roaming enemies: {x, z, height, kinds}. They appear only while someone is near.
Layout.Camps = {
	{ -330, -30, 0, { "husk" } }, { -390, 56, 0, { "husk", "husk" } }, { -500, 46, 0, { "husk" } },
	{ -550, -84, 0, { "husk", "husk" } }, { -470, 160, 0, { "blot", "husk" } }, { -640, 130, 0, { "blot", "blot" } },
	{ -84, -250, 0, { "husk" } }, { 96, -310, 0, { "husk", "husk" } }, { -130, -520, 12, { "blot" } },
	{ 130, -480, 12, { "husk", "blot" } }, { 70, -640, 12, { "blot", "blot" } },
	{ 250, 80, 0, { "husk" } }, { 310, -130, 0, { "husk", "husk" } }, { 430, 150, 0, { "blot", "husk" } }, { 390, -230, 0, { "blot" } },
	{ 250, 236, 0, { "blot" } }, { -130, 300, 0, { "husk" } }, { 150, 470, 0, { "blot", "husk" } }, { -170, 580, 0, { "blot", "blot" } },
	-- the new lands
	{ -130, -880, 26, { "stoneling", "bellbat" } }, { 130, -900, 26, { "bellbat", "bellbat" } }, { 90, -780, 16, { "stoneling" } },
	{ -180, 800, 0, { "wisp", "jarcrab" } }, { 150, 860, 0, { "jarcrab" } }, { -140, 990, 0, { "wisp", "wisp" } },
}

-- Things to gather: {x, z, height, kind}. "herb" is a moonleaf, "letter" a lost letter, and
-- the rest are forging materials (see Config/Swords).
Layout.Gather = {
	{ -270, 40, 0, "herb" }, { -360, -90, 0, "letter" }, { -440, 20, 0, "herb" }, { -520, 110, 0, "herb" },
	{ -600, -130, 0, "letter" }, { -690, 60, 0, "herb" }, { -240, -200, 0, "herb" },
	{ -60, -200, 0, "herb" }, { 150, -250, 0, "letter" }, { -180, -470, 12, "herb" }, { 190, -560, 12, "letter" }, { -90, -660, 12, "herb" },
	{ 236, -60, 0, "letter" }, { 300, 180, 0, "herb" }, { 440, -120, 0, "herb" }, { 490, 260, 0, "letter" },
	{ -100, 212, 0, "herb" }, { -200, 240, 0, "herb" }, { 180, 360, 0, "letter" }, { -120, 440, 0, "herb" }, { 60, 540, 0, "herb" },
	{ -220, 600, 0, "letter" }, { 660, -110, 0, "letter" }, { 700, -30, 0, "herb" },
	-- ashwood: just outside the west fence, then deeper into Rainwood
	{ -214, 64, 0, "wood" }, { -236, -96, 0, "wood" }, { -292, -46, 0, "wood" }, { -372, -72, 0, "wood" }, { -452, 36, 0, "wood" }, { -536, 94, 0, "wood" },
	-- iron: the north road and Rainwood
	{ -66, -214, 0, "iron" }, { 58, -232, 0, "iron" }, { -294, 24, 0, "iron" }, { -462, -52, 0, "iron" }, { -600, -104, 0, "iron" }, { -166, -472, 12, "iron" },
	-- frost crystal: the Marker Highlands
	{ -196, -484, 12, "crystal" }, { -104, -640, 12, "crystal" }, { 176, -574, 12, "crystal" }, { -84, -548, 12, "crystal" }, { 104, -468, 12, "crystal" },
	-- ember stone: the Old Bridge Gorge
	{ 246, -74, 0, "ember" }, { 310, 166, 0, "ember" }, { 424, -130, 0, "ember" }, { 466, 232, 0, "ember" }, { 302, -198, 0, "ember" },
	-- the new lands
	{ -170, -850, 26, "crystal" }, { 170, -960, 26, "crystal" }, { -60, -840, 26, "iron" }, { 200, -860, 26, "herb" },
	{ -240, 830, 0, "shell" }, { 230, 940, 0, "shell" }, { -90, 1030, 0, "shell" }, { 120, 790, 0, "herb" }, { -300, 960, 0, "letter" },
	-- tide shell: Lantern Marsh
	{ -84, 264, 0, "shell" }, { -186, 250, 0, "shell" }, { -104, 448, 0, "shell" }, { 76, 548, 0, "shell" }, { 168, 374, 0, "shell" },
}

-- How high the ground stands above H at a point of the valley.
function Layout.heightAt(x: number, z: number): number
	for _, step in { Layout.Heights, Layout.Terrace } do
		if math.abs(x) <= step.maxX and z <= step.south then
			return step.height
		end
	end
	return 0
end

-- The name of the part of the valley a position is in.
function Layout.regionAt(position: Vector3): string
	local x, z = position.X, position.Z
	if math.abs(x) > 1000 or z >= 2000 then
		return "" -- inside a set piece
	elseif z < -740 then
		return "Bellkeeper's Heights"
	elseif z > 720 then
		return "Drowned Reach"
	elseif x >= Layout.Ravine[2] and math.abs(z) < 300 then
		return "Far Shore"
	elseif math.abs(x) <= Layout.TownMax.X + 10 and math.abs(z) <= Layout.TownMax.Z + 10 then
		return "Wickrest"
	elseif x > Layout.GardensMin.X - 6 and x < Layout.GardensMax.X + 6 and z > Layout.TownMax.Z and z < Layout.GardensMax.Z + 4 then
		return "Lantern Gardens"
	elseif x < -200 and math.abs(z) < 270 then
		return "Rainwood"
	elseif x > 200 and math.abs(z) < 300 then
		return "Old Bridge Gorge"
	elseif z < -160 then
		return "Marker Highlands"
	elseif z > 160 then
		return "Lantern Marsh"
	end
	return "Wickrest"
end

-- The older three story arenas stay built-in but are no longer on the board; the twelve World 1
-- missions follow the dungeons, so every older arena keeps its place on the map.
Layout.ArenaKinds = {
	"rain", "marker", "warden", "crypt", "archive", "rootvault",
	"ford", "signs", "watch", "belfry", "ferry", "decoy", "floodgates", "vault", "grove", "wards", "stag", "rootmap",
}
-- Where each mission begins, in its own arena's coordinates. The rest is in its contract script.
local starts = {
	Ford = at(-36, 0, 0), Signs = at(0, 0, 50), Watch = at(0, 0, 34), Belfry = at(0, 0, 30),
	Ferry = at(-120, 0, -14), Decoy = at(0, 0, -34), Floodgates = at(-112, 0, 0), Vault = at(0, 0, 90),
	Grove = at(-115.5, 0, 0), Wards = at(-91, 0, 0), Stag = at(-122.5, 0, 0), Rootmap = at(-98, 0, 0),
}
for name, arrive in starts do
	(Layout :: any)[name] = { Arrive = arrive }
end
Layout.ArenaSlots = 12 -- one per player is enough even if everyone plays alone

function Layout.arenaOrigin(kind: string, slot: number): Vector3
	local row = table.find(Layout.ArenaKinds, kind) or 1
	return Vector3.new((slot - 6.5) * 640, 0, 2400 + (row - 1) * 640)
end

-- Copies a layout table, moved by an arena origin. Bounds are {minX, maxX, minZ, maxZ}.
function Layout.shift(source: { [string]: any }, origin: Vector3): any
	local copy = {}
	for key, value in source do
		if typeof(value) == "Vector3" then
			copy[key] = value + origin
		elseif type(value) == "table" then
			copy[key] = { value[1] + origin.X, value[2] + origin.X, value[3] + origin.Z, value[4] + origin.Z }
		else
			copy[key] = value
		end
	end
	return copy
end

return Layout
