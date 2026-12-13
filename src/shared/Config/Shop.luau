-- What the village shops sell. Everything is bought with coin earned in the game.
return {
	Order = { "smith", "goods" },
	Shops = {
		-- The smithy's swords are forged, not bought: see Config/Swords.
		smith = { Name = "The Anvil", Keeper = "Brann", Items = { "vest" } },
		goods = { Name = "Wickrest Goods", Keeper = "Odile", Items = { "tonic", "treat", "bookshelf", "banner", "moonwell" } },
	},
	Items = {
		vest = { Name = "Guard vest", Kind = "armor", Price = 250, Health = 40, About = "+40 maximum health." },
		tonic = { Name = "Healing tonic", Kind = "stack", Field = "tonics", Price = 20, Max = 9, About = "Press H to drink: restores half your health." },
		treat = { Name = "Spirit treat", Kind = "stack", Field = "treats", Price = 10, Max = 20, About = "Feed your spirit at its den." },
		bookshelf = { Name = "Map shelf", Kind = "furniture", About = "Furniture for your cottage." },
		banner = { Name = "Guild banner", Kind = "furniture", About = "Furniture for your cottage." },
		moonwell = { Name = "Moonwell bowl", Kind = "furniture", About = "Furniture for your cottage." },
	},
	TonicCooldown = 8,
}
