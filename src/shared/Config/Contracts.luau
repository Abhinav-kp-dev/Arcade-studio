-- Contract data. The step-by-step flow of each contract lives in src/server/Contracts/.
--
-- World 1 is three stages. Each one puts three missions on the board together, in any order;
-- finishing all three unlocks the stage's map mission, the map reveals the boss entrance, and the
-- boss (a dungeon) opens the next stage. A stage is known from the bosses already beaten, so no
-- extra save field is needed. The older Rain / Marker / Warden story contracts are no longer on
-- the board; their scripts stay in src/server/Contracts for reference.
local Stages = {
	{ id = "bellkeeper", Name = "Bellkeeper", Difficulty = "Easy", Missions = { "ford", "signs", "watch" }, Map = "belfry", Boss = "crypt" },
	{ id = "archive", Name = "Drowned Archive", Difficulty = "Medium", Missions = { "ferry", "floodgates", "decoy" }, Map = "vault", Boss = "archive" },
	{ id = "rootvault", Name = "Rainwood Rootvault", Difficulty = "Hard", Missions = { "grove", "wards", "stag" }, Map = "rootmap", Boss = "rootvault" },
}

return {
	Stages = Stages,
	Order = {
		"ford", "signs", "watch", "belfry",
		"ferry", "floodgates", "decoy", "vault",
		"grove", "wards", "stag", "rootmap",
	},

	-- ---------------------------------------------------------------- stage 1: Bellkeeper (Easy)
	ford = {
		Title = "A Light in the Rain", Type = "Rescue", Stage = 1, Requires = {},
		Summary = "\"The rain took the bridge. Follow the fox. It knows where the stones are.\"",
		Coin = 30, Reputation = 8, Trophy = "lantern",
	},
	signs = {
		Title = "The Road That Lies", Type = "Scout", Stage = 1, Requires = {},
		Summary = "\"Someone turned the signposts around. You can see the windmill and the wagon from the crossroads. Set the arrows right.\"",
		Coin = 30, Reputation = 8, Trophy = "sign",
	},
	watch = {
		Title = "A Bell for the Watch", Type = "Puzzle", Stage = 1, Requires = {},
		Summary = "\"Light the two watch lanterns. Listen closely when the old bell answers.\"",
		Coin = 30, Reputation = 8,
	},
	belfry = {
		Title = "Find the Bellkeeper's Map", Type = "Map contract", Stage = 1, MapContract = true,
		Requires = { "ford", "signs", "watch" }, GrantsMap = "crypt",
		Summary = "\"The watch signal opened the bell tower. The Bellkeeper left a map in the keeper's cache. Its seal draws the road from Wickrest to a door nobody has found.\"",
		Coin = 50, Reputation = 14,
	},

	-- ---------------------------------------------------------------- stage 2: Drowned Archive (Medium)
	ferry = {
		Title = "The Ferry That Never Docked", Type = "Voyage", Stage = 2, Requires = { "crypt" },
		Summary = "\"The ferry is drifting again. Follow the lit channel markers and bring it to the archive dock.\"",
		Coin = 60, Reputation = 16,
	},
	floodgates = {
		Title = "Open the Floodgates", Type = "Puzzle", Stage = 2, Requires = { "crypt" },
		Summary = "\"Lower the water in the west passage. Send it east and the floating walkway will rise.\"",
		Coin = 60, Reputation = 16,
	},
	decoy = {
		Title = "The Archivist's Decoy", Type = "Puzzle", Stage = 2, Requires = { "crypt" },
		Summary = "\"Three couriers are waiting. Check the ledger for the delivery seal before you board.\"",
		Coin = 60, Reputation = 16,
	},
	vault = {
		Title = "Find the Archivist's Map", Type = "Map contract", Stage = 2, MapContract = true,
		Requires = { "ferry", "floodgates", "decoy" }, GrantsMap = "archive",
		Summary = "\"The pass opens the vault. The water rises when the map leaves its stand. Remember the way out. The map's margin hints at a second road, in ink not yet dry.\"",
		Coin = 90, Reputation = 25,
	},

	-- ---------------------------------------------------------------- stage 3: Rainwood Rootvault (Hard)
	grove = {
		Title = "The Walking Grove", Type = "Spirit path", Stage = 3, Requires = { "archive" }, NeedsSpirit = true,
		Summary = "\"Paths close when nobody holds them. Send your fox to the glowing hollows and move while the roots are apart.\"",
		Coin = 100, Reputation = 28,
	},
	wards = {
		Title = "The Three Broken Wards", Type = "Puzzle", Stage = 3, Requires = { "archive" },
		Summary = "\"Each restored ward moves the roots. Read the stone markers and work out which path you need first.\"",
		Coin = 100, Reputation = 28,
	},
	stag = {
		Title = "The Stag's Wake", Type = "Dodge", Stage = 3, Requires = { "archive" },
		Summary = "\"The stag can break those roots. Let it see you by a barrier, then move when it lowers its horns.\"",
		Coin = 100, Reputation = 28,
	},
	rootmap = {
		Title = "Find the Rootvault Map", Type = "Map contract", Stage = 3, MapContract = true,
		Requires = { "grove", "wards", "stag" }, GrantsMap = "rootvault", NeedsSpirit = true,
		Summary = "\"Match the vault seal to the wards you restored. When you lift the right map, the exit starts closing. It is a ranger's chart of ward stones, and your wards already woke its road.\"",
		Coin = 150, Reputation = 40,
	},

	-- ---------------------------------------------------------------- the older story contracts
	rain = {
		Title = "A Light in the Rain",
		Type = "Rescue",
		Summary = "A delivery past Rainwood, far to the west. Something is glowing in the storm.",
		Requires = {}, NeedsSpirit = true,
		Coin = 40, Reputation = 10, Trophy = "lantern",
	},
	marker = {
		Title = "The Missing Marker",
		Type = "Scout",
		Summary = "A road in the northern Highlands has stopped appearing on the maps. Find out why.",
		Requires = { "rain" },
		Coin = 60, Reputation = 20, Trophy = "sign",
	},
	warden = {
		Title = "Warden of the Old Bridge", Power = 240,
		Type = "D-rank contract",
		Summary = "Warden Orin holds a crossing in the eastern gorge. Break his guard and light the way.",
		Requires = { "rain", "marker" }, Rank = "D",
		Coin = 120, Reputation = 50, Trophy = "seal",
	},

	-- Dungeons are not on the board: you enter at the door. Each is the last step of its rank.
	Dungeons = { "crypt", "archive", "rootvault" },
	crypt = {
		Title = "Bellkeeper's Crypt", Power = 220,
		Type = "E-rank dungeon", Dungeon = true, Where = "far north",
		Summary = "The crypt's bells have started ringing on their own. Silence the Bellkeeper.",
		Requires = { "belfry" }, Rank = "E",
		Coin = 90, Reputation = 40, Trophy = "bellcharm",
		-- each hall sends its waves one after another; the next comes when the last has fallen
		Halls = {
			{ { "sprite" }, { "pebble", "sprite" } },
			{ { "stalker", "sentry" }, { "stalker", "sentry" } },
		},
		-- what the Bellkeeper's Toll calls, in order. Never more than these, whatever the party.
		Toll = { "ringer", "warden" },
		Boss = "bellkeeper",
		Loot = { crystal = 4, iron = 4 },
		Lines = {
			Enter = { { "Surveyor Nera", "These bells were hung to count the lost. Something down there is still counting." } },
			Boss = { { "The Bellkeeper", "One more name for the bell. Yours." } },
			Fall = { { "The Bellkeeper", "(The last toll fades.) ...They came back?" } },
		},
	},
	archive = {
		Title = "Drowned Lantern Archive", Power = 340,
		Type = "D-rank dungeon", Dungeon = true, Where = "far south",
		Summary = "Every lantern's record sank with the archive. Its keeper will not give them up.",
		Requires = { "crypt", "vault" }, Rank = "D",
		Coin = 180, Reputation = 80, Trophy = "tidelantern",
		Waves = { { "wisp", "wisp", "jarcrab" }, { "jarcrab", "jarcrab", "wisp", "wisp" } },
		Boss = "archivist", Adds = { "wisp", "wisp" },
		Loot = { shell = 6, ink = 5 },
		Lines = {
			Enter = { { "Surveyor Nera", "The Council's order to put out the lamps is filed down there. Bring it up." } },
			Boss = { { "The Archivist", "Records in. Never out. You will be filed." } },
			Fall = { { "The Archivist", "Nine lamps... the Council signed for nine." } },
		},
	},
	rootvault = {
		Title = "Rainwood Rootvault", Power = 460,
		Type = "C-rank dungeon", Dungeon = true, Where = "north-west Rainwood",
		Summary = "Under the oldest tree in Rainwood, its guardian has turned on the forest.",
		Requires = { "archive", "rootmap" }, Rank = "C", Keystone = true,
		Coin = 320, Reputation = 150, Trophy = "heartleaf",
		Waves = { { "sporeling", "sporeling", "rootling" }, { "sporeling", "sporeling", "rootling", "rootling" } },
		Boss = "stag", Adds = { "sporeling", "sporeling" },
		Loot = { wood = 10, leaf = 8, husk = 6 },
		Lines = {
			Enter = { { "Captain Mira", "Orin would not come down here. Stay close to your spirit." } },
			Boss = { { "Ruin Stagguard", "(Stone grinds. It levels its antlered staff.)" } },
			Fall = { { "Ruin Stagguard", "(The violet light in its chest burns steady again.)" } },
		},
	},
}
