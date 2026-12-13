-- Numbers for the pond in Lantern Gardens (docs/GARDENS.md). All are tuning guesses.
return {
	WaitMin = 3, -- seconds before a bite
	WaitMax = 8,
	BiteWindow = 2.2, -- seconds to reel in once it bites (includes a little for lag)
	Reach = 9, -- how far from the spot you may stand
	CoinCap = 60, -- most coin one player can earn from fish in any Window seconds
	Window = 600,
	WishCooldown = 15,
	WishDrift = 24,
	WishMax = 14,
	-- weight: how often compared with the others
	Catches = {
		{ id = "minnow", name = "Silver minnow", weight = 46, coin = 1, kg = { 0.1, 0.4 } },
		{ id = "carp", name = "Pond carp", weight = 28, coin = 3, kg = { 0.8, 3 } },
		{ id = "trout", name = "Moonscale trout", weight = 14, coin = 6, kg = { 1, 4 } },
		{ id = "boot", name = "Old boot", weight = 9, coin = 0, kg = { 0.6, 1.2 } },
		{ id = "koi", name = "Lantern koi", weight = 3, coin = 20, kg = { 2, 7 } },
	},
}
