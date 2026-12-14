-- What the village shops sell. Everything is bought with coin earned in the game.
local Maps = require(script.Parent.Maps)

return {
	Order = { "smith", "goods" },
	Shops = {
		-- The smithy's swords are forged, not bought: see Config/Swords.
		smith = { Name = "The Anvil", Keeper = "Brann", Items = { "vest" } },
		-- outfits have their own list (Config/Outfits), so nothing is sold by id here
		boutique = { Name = "Silk & Spark", Keeper = "Lumi", Items = {} },
		goods = { Name = "Wickrest Goods", Keeper = "Odile", Items = { "map_crypt", "map_archive", "map_rootvault", "tonic", "treat", "bookshelf", "banner", "moonwell" } },
	},
	Items = {
		map_crypt = { Name = "Map to Bellkeeper's Crypt", Kind = "map", Map = "crypt", Price = Maps.Info.crypt.Price, About = "A surveyor's chart and a clue." },
		map_archive = { Name = "Map to the Lantern Archive", Kind = "map", Map = "archive", Price = Maps.Info.archive.Price, About = "A water-stained chart and a clue." },
		map_rootvault = { Name = "Map to the Rootvault", Kind = "map", Map = "rootvault", Price = Maps.Info.rootvault.Price, About = "A chart scratched on bark, and a clue." },
		vest = { Name = "Guard vest", Kind = "armor", Price = 250, Health = 40, About = "+40 maximum health." },
		tonic = { Name = "Healing tonic", Kind = "stack", Field = "tonics", Price = 20, Max = 9, About = "Drink it to restore half your health." },
		treat = { Name = "Spirit treat", Kind = "stack", Field = "treats", Price = 10, Max = 20, About = "Feed your spirit at its den." },
		bookshelf = { Name = "Map shelf", Kind = "furniture", About = "Furniture for your cottage." },
		banner = { Name = "Guild banner", Kind = "furniture", About = "Furniture for your cottage." },
		moonwell = { Name = "Moonwell bowl", Kind = "furniture", About = "Furniture for your cottage." },
	},
	TonicCooldown = 8,
}
