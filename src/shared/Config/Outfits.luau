-- The six outfits of Silk & Spark, poorest first, and the sums the server and client both need:
-- what an outfit gives, what mending it costs and how ready a player is (their "power").
-- Design notes: docs/ANIME_UPDATE.md.
local C = Color3.fromRGB

local Outfits = {}

Outfits.Order = { "rags", "willow", "tidewater", "emberguard", "starfall", "dawnfire" }

-- defense: share of damage turned aside. attack: share added to sword damage. speed: studs a
-- second added to walking and running. durability: hits it can take before it is torn.
Outfits.List = {
	rags = {
		name = "Patched Traveller", tier = "E", price = 0, rank = "E", materials = {},
		defense = 0, health = 0, attack = 0, speed = 0, durability = 30, color = C(150, 126, 98),
		about = "Mended more often than washed. Everyone starts somewhere.",
	},
	willow = {
		name = "Willow Tunic", tier = "D", price = 80, rank = "E", materials = {},
		defense = 0.06, health = 10, attack = 0.03, speed = 0, durability = 60, color = C(104, 164, 96),
		about = "Green as new leaves, and light as them.",
	},
	tidewater = {
		name = "Tidewater Haori", tier = "C", price = 250, rank = "E", materials = { shell = 4 },
		defense = 0.12, health = 25, attack = 0.06, speed = 1, durability = 90, color = C(62, 160, 178),
		about = "Wide sleeves that move like the marsh water they were dyed in.",
	},
	emberguard = {
		name = "Emberguard Coat", tier = "B", price = 600, rank = "D", materials = { ember = 6, iron = 4 },
		defense = 0.18, health = 45, attack = 0.1, speed = 1, durability = 130, color = C(166, 46, 56),
		about = "A long red coat with a coal still warm in every button.",
	},
	starfall = {
		name = "Starfall Regalia", tier = "A", price = 1400, rank = "C", materials = { crystal = 8, ink = 6 },
		defense = 0.24, health = 70, attack = 0.15, speed = 2, durability = 180, color = C(72, 78, 168),
		about = "Night sky, cut and sewn. The cape never quite lands.",
	},
	dawnfire = {
		name = "Dawnfire Sovereign", tier = "S", price = 3500, rank = "B", materials = { crystal = 10, ember = 10, leaf = 8 },
		defense = 0.3, health = 110, attack = 0.22, speed = 3, durability = 260, color = C(255, 214, 120),
		about = "Worn by whoever relights the valley. Morning stands behind it in a ring.",
	},
}

Outfits.TierColors = {
	E = C(168, 162, 150), D = C(120, 200, 120), C = C(100, 190, 240), B = C(236, 110, 100), A = C(180, 140, 255), S = C(255, 204, 90),
}

local NONE = { defense = 0, health = 0, attack = 0, speed = 0 }

-- What the outfit a profile is wearing gives right now. A torn one gives nothing.
function Outfits.stats(data: any): any
	local id = data and data.outfit
	local info = id and Outfits.List[id]
	if not info or ((data.outfits or {})[id] or 0) <= 0 then
		return NONE
	end
	return info
end

-- Mending costs a fifth of the price, scaled by how worn it is.
function Outfits.repairCost(id: string, durability: number): number
	local info = Outfits.List[id]
	local worn = info.durability - durability
	if worn <= 0 then
		return 0
	end
	return math.max(5, math.ceil(info.price * 0.2 * worn / info.durability))
end

-- One number for how ready you are; a new adventurer has 200.
function Outfits.power(data: any, swordDamage: number): number
	local stats = Outfits.stats(data)
	local health = 100 + (if data and data.vest then 40 else 0) + stats.health
	return math.floor(100 * swordDamage * (1 + stats.attack) + health + 200 * stats.defense)
end

return Outfits
