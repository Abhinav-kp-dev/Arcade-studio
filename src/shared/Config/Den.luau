-- Den decorations and trophies. Starter items are free; the rest cost earned coin.
return {
	Slots = 6,
	Items = {
		rug = { Name = "Woven rug", Price = 0 },
		table = { Name = "Low table", Price = 0 },
		lamp = { Name = "Paper lamp", Price = 0 },
		plant = { Name = "Fern pot", Price = 0 },
		bedroll = { Name = "Spirit bedroll", Price = 0 },
		bookshelf = { Name = "Map shelf", Price = 40 },
		banner = { Name = "Guild banner", Price = 60 },
		moonwell = { Name = "Moonwell bowl", Price = 90 },
	},
	Order = { "rug", "table", "lamp", "plant", "bedroll", "bookshelf", "banner", "moonwell" },
	Trophies = {
		lantern = { Name = "The worn lantern", Lore = "Nera: A child's lantern, and it still remembers the way home. Someone made it to walk a road that our maps say never existed." },
		sign = { Name = "The erased sign", Lore = "Nera: That is our own guild seal under the scratches. Roads do not erase themselves. Someone in the Council ordered this." },
		seal = { Name = "Warden's oath seal", Lore = "Nera: Orin held that crossing because he was told to, until the lanterns worked again. Three settlements are past it. One of them is asking for us." },
	},
}
