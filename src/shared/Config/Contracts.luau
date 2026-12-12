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
		Title = "Warden of the Old Bridge",
		Type = "D-rank field trial",
		Summary = "Warden Orin holds a crossing in the eastern gorge. Break his guard and light the way.",
		Requires = { "rain", "marker" },
		Coin = 120, Reputation = 50, Trophy = "seal",
	},
}
