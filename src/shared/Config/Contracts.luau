-- Contract data. The step-by-step flow of each contract lives in src/server/Contracts/.
return {
	Order = { "rain", "marker", "warden" },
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
		Requires = { "rain", "marker" }, Rank = "E",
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
		Requires = { "warden" }, Rank = "D",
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
		Requires = { "archive" }, Rank = "C",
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
