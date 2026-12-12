-- What the village shops sell. Everything is bought with coin earned in the game.
return {
	Order = { "smith", "goods" },
	Shops = {
		smith = { Name = "The Anvil", Keeper = "Brann", Items = { "oath", "iron", "moonsteel", "lantern", "vest" } },
		goods = { Name = "Wickrest Goods", Keeper = "Odile", Items = { "tonic", "treat", "bookshelf", "banner", "moonwell" } },
	},
	Items = {
		-- Swords multiply the damage of every strike and technique.
		oath = { Name = "Oath blade", Kind = "sword", Price = 0, Damage = 1, About = "The blade every recruit starts with." },
		iron = { Name = "Iron longsword", Kind = "sword", Price = 150, Damage = 1.3, About = "30% more damage." },
		moonsteel = { Name = "Moonsteel blade", Kind = "sword", Price = 400, Damage = 1.6, About = "60% more damage." },
		lantern = { Name = "Lantern greatblade", Kind = "sword", Price = 900, Damage = 2, About = "Double damage. It glows." },
		vest = { Name = "Guard vest", Kind = "armor", Price = 250, Health = 40, About = "+40 maximum health." },
		tonic = { Name = "Healing tonic", Kind = "stack", Field = "tonics", Price = 20, Max = 9, About = "Press H to drink: restores half your health." },
		treat = { Name = "Spirit treat", Kind = "stack", Field = "treats", Price = 10, Max = 20, About = "Feed your spirit at its den." },
		bookshelf = { Name = "Map shelf", Kind = "furniture", About = "Furniture for your cottage." },
		banner = { Name = "Guild banner", Kind = "furniture", About = "Furniture for your cottage." },
		moonwell = { Name = "Moonwell bowl", Kind = "furniture", About = "Furniture for your cottage." },
	},
	TonicCooldown = 8,
}
