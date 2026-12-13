-- The fifteen swords, weakest first, and the materials they are forged from. Combat, the
-- smithy, the training racks, the swing animations and the menus all read this one table.
--
-- damage/stagger multiply the three blows of the combo, cooldown is seconds between blows,
-- moves names the three swings (timed below), power works on the third blow.
-- pass is the Roblox Game Pass id that sells the sword outright: create the pass in Creator
-- Hub and paste its id here. While it is 0 the sword has no Robux button.
local C = Color3.fromRGB

local Swords = {}

Swords.Tiers = { "Recruit", "Ironwork", "Guild steel", "Elemental", "Legendary" }

Swords.Order = {
	"oath",
	"notched", "forged",
	"steel", "guild",
	"thorn", "tide", "frost", "ember", "storm",
	"moon", "dusk", "sun", "wing", "monolith",
}

-- Where each material comes from. `node` materials are dug out of the world, `enemy` ones are
-- dropped by that creature.
Swords.Materials = {
	wood = { Name = "Ashwood", Color = C(176, 128, 78), Where = "fallen ash logs west of the village, out in Rainwood", node = "Chop" },
	iron = { Name = "Iron ore", Color = C(176, 176, 190), Where = "rusty outcrops along the north road and in Rainwood", node = "Mine" },
	leaf = { Name = "Moonleaf", Color = C(150, 226, 255), Where = "glowing herbs all over the valley", node = "Pick" },
	crystal = { Name = "Frost crystal", Color = C(170, 214, 255), Where = "the Marker Highlands, up the north ramp", node = "Mine" },
	ember = { Name = "Ember stone", Color = C(255, 140, 70), Where = "the Old Bridge Gorge, far to the east", node = "Mine" },
	shell = { Name = "Tide shell", Color = C(120, 224, 200), Where = "Lantern Marsh, south of the village", node = "Gather" },
	husk = { Name = "Husk core", Color = C(214, 150, 110), Where = "dropped by husks in the camps outside town", enemy = "husk" },
	ink = { Name = "Ink shard", Color = C(170, 120, 230), Where = "dropped by ink blots in the camps outside town", enemy = "blot" },
}
Swords.MaterialOrder = { "wood", "iron", "leaf", "crystal", "ember", "shell", "husk", "ink" }

local function sword(t)
	t.coin = t.coin or 0
	t.materials = t.materials or {}
	t.pass = t.pass or 0
	t.stagger = t.stagger or 1
	return t
end

Swords.List = {
	oath = sword({
		name = "Recruit's wooden sword", tier = 1, damage = 1, cooldown = 0.38, range = 9.5,
		about = "Ash wood, sanded by a hundred recruits before you.",
		power = nil, powerName = "No power", powerText = "A plain, honest practice sword.",
		moves = { "slashR", "slashL", "chop" }, trail = C(230, 200, 150),
	}),
	notched = sword({
		name = "Notched iron sword", tier = 2, damage = 1.15, cooldown = 0.38, range = 10,
		coin = 40, materials = { iron = 3, wood = 2 },
		about = "Scarred, but it is real iron.",
		power = "grit", powerName = "Grit", powerText = "The third blow staggers half as hard again.",
		moves = { "diagDown", "diagUp", "thrust" }, trail = C(214, 214, 220),
	}),
	forged = sword({
		name = "Forged iron sword", tier = 2, damage = 1.3, cooldown = 0.42, range = 10.5, stagger = 1.2,
		coin = 150, materials = { iron = 8, wood = 3, husk = 2 },
		about = "Brann's everyday work: broad, fullered and heavy.",
		power = "heavy", powerName = "Heavy blow", powerText = "The third blow staggers twice as hard.",
		moves = { "slashR", "backhand", "slam" }, trail = C(230, 232, 240),
	}),
	steel = sword({
		name = "Wayfarer's steel", tier = 3, damage = 1.45, cooldown = 0.34, range = 10.5,
		coin = 250, materials = { iron = 10, leaf = 4, husk = 4 },
		about = "Light guild steel for long roads.",
		power = "riposte", powerName = "Riposte", powerText = "Half again as much damage to staggered foes.",
		moves = { "thrust", "slashL", "doubleThrust" }, trail = C(190, 214, 255),
	}),
	guild = sword({
		name = "Guild lantern sword", tier = 3, damage = 1.7, cooldown = 0.38, range = 11, stagger = 1.15,
		coin = 400, materials = { iron = 14, wood = 8, husk = 8, ink = 4 },
		about = "A little of the lantern's light is set into the steel.",
		power = "oathlight", powerName = "Oathlight", powerText = "The third blow heals you for 8.",
		moves = { "diagDown", "flourish", "uppercut" }, trail = C(255, 210, 130),
	}),
	thorn = sword({
		name = "Thornheart", tier = 4, damage = 1.8, cooldown = 0.38, range = 11,
		coin = 450, materials = { wood = 12, leaf = 8, husk = 8 }, pass = 0, robux = 49,
		about = "A living blade that grew around a green heart.",
		power = "root", powerName = "Rooting thorns", powerText = "The third blow roots foes for 2 seconds and heals you 4 for each.",
		moves = { "reap", "diagUp", "thrust" }, trail = C(140, 230, 90),
	}),
	tide = sword({
		name = "Tidecaller", tier = 4, damage = 1.8, cooldown = 0.36, range = 12,
		coin = 500, materials = { shell = 10, wood = 6, ink = 6 }, pass = 0, robux = 59,
		about = "Its edge rolls like a breaking wave.",
		power = "tide", powerName = "Undertow", powerText = "The third blow sends a wide wave that throws foes back.",
		moves = { "reap", "backhand", "spin" }, trail = C(120, 230, 220),
	}),
	frost = sword({
		name = "Frostbell", tier = 4, damage = 1.85, cooldown = 0.4, range = 11, stagger = 1.1,
		coin = 550, materials = { crystal = 10, iron = 8, ink = 6 }, pass = 0, robux = 59,
		about = "The little bell rings once when the ice bites.",
		power = "frost", powerName = "Chime of frost", powerText = "The third blow slows foes by half for 3 seconds.",
		moves = { "flourish", "slashL", "cross" }, trail = C(180, 230, 255),
	}),
	ember = sword({
		name = "Emberjaw", tier = 4, damage = 2.2, cooldown = 0.48, range = 11, stagger = 1.5,
		coin = 600, materials = { ember = 10, iron = 12, husk = 10 }, pass = 0, robux = 69,
		about = "A slab of the gorge that never cooled.",
		power = "burn", powerName = "Magma bite", powerText = "The third blow sets foes burning for 30 more damage.",
		moves = { "cleave", "cleaveBack", "slam" }, trail = C(255, 130, 60),
	}),
	storm = sword({
		name = "Stormbolt", tier = 4, damage = 1.8, cooldown = 0.34, range = 11,
		coin = 650, materials = { crystal = 8, iron = 16, ink = 10 }, pass = 0, robux = 79,
		about = "Forked like the strike that made it.",
		power = "chain", powerName = "Chain lightning", powerText = "The third blow leaps to three more foes nearby.",
		moves = { "cross", "doubleThrust", "uppercut" }, trail = C(120, 170, 255),
	}),
	moon = sword({
		name = "Moonveil", tier = 5, damage = 1.9, cooldown = 0.3, range = 11, stagger = 0.9,
		coin = 900, materials = { shell = 14, leaf = 12, crystal = 8, ink = 10 }, pass = 0, robux = 99,
		about = "A crescent that is never quite where you look.",
		power = "twin", powerName = "Twin moon", powerText = "The third blow strikes twice and readies your dodge.",
		moves = { "diagUp", "spin", "doubleSpin" }, trail = C(220, 210, 255),
	}),
	dusk = sword({
		name = "Duskfang", tier = 5, damage = 2.3, cooldown = 0.46, range = 12, stagger = 1.4,
		coin = 1000, materials = { ink = 20, crystal = 10, husk = 12 }, pass = 0, robux = 119,
		about = "It drinks what it cuts.",
		power = "drain", powerName = "Umbral drain", powerText = "The third blow drags foes in and heals you for a third of the damage.",
		moves = { "cleaveBack", "reap", "leap" }, trail = C(190, 110, 255),
	}),
	sun = sword({
		name = "Sunspire", tier = 5, damage = 2.2, cooldown = 0.4, range = 13, stagger = 1.1,
		coin = 1100, materials = { ember = 16, leaf = 12, crystal = 10 }, pass = 0, robux = 129,
		about = "Noon, held on a red grip.",
		power = "flare", powerName = "Solar flare", powerText = "The third blow bursts all around you.",
		moves = { "uppercut", "cross", "whirl" }, trail = C(255, 226, 140),
	}),
	wing = sword({
		name = "Lanternwing", tier = 5, damage = 2.2, cooldown = 0.38, range = 12, stagger = 1.2,
		coin = 1200, materials = { ember = 14, shell = 14, wood = 16, husk = 16 }, pass = 0, robux = 149,
		about = "The first Warden's blade, winged so the light could travel.",
		power = "guide", powerName = "Guiding light", powerText = "The third blow heals you and every ally near you for 15.",
		moves = { "slashR", "whirl", "leap" }, trail = C(255, 196, 110),
	}),
	monolith = sword({
		name = "Hollow Monolith", tier = 5, damage = 2.7, cooldown = 0.55, range = 13, stagger = 2,
		coin = 1500, materials = { iron = 24, ember = 16, crystal = 16, ink = 20, husk = 20 }, pass = 0, robux = 199,
		about = "A standing stone with something still burning inside it.",
		power = "shatter", powerName = "Shatter", powerText = "The third blow slams the ground around you, breaking guards.",
		moves = { "cleave", "slam", "leapSlam" }, trail = C(200, 130, 255),
	}),
}

for id, info in Swords.List do
	info.id = id
end

function Swords.get(id: any)
	return Swords.List[id] or Swords.List.oath
end

-- How long each swing is, relative to the sword's cooldown, and how far through it the blade
-- arrives. The animation and the server's damage both read these, so they agree.
Swords.Moves = {
	slashR = { length = 1, land = 0.5 }, slashL = { length = 1, land = 0.5 },
	chop = { length = 1.1, land = 0.57 }, diagDown = { length = 1, land = 0.52 }, diagUp = { length = 1, land = 0.52 },
	thrust = { length = 1, land = 0.52 }, doubleThrust = { length = 1.25, land = 0.7 },
	backhand = { length = 1.05, land = 0.52 }, uppercut = { length = 1.15, land = 0.52 },
	flourish = { length = 1.3, land = 0.63 }, cross = { length = 1.35, land = 0.68 },
	spin = { length = 1.3, land = 0.55 }, doubleSpin = { length = 1.6, land = 0.6 }, whirl = { length = 1.45, land = 0.65 },
	slam = { length = 1.3, land = 0.58 }, cleave = { length = 1.2, land = 0.6 }, cleaveBack = { length = 1.2, land = 0.6 },
	reap = { length = 1.15, land = 0.58 }, leap = { length = 1.45, land = 0.64 }, leapSlam = { length = 1.6, land = 0.63 },
}

-- Seconds the swing for blow 1, 2 or 3 lasts, and seconds until it strikes. The third blow is
-- not cut short: the next one has to wait for it to finish.
function Swords.timing(id: any, index: number): (number, number)
	local info = Swords.get(id)
	local move = Swords.Moves[info.moves[index]]
	local duration = math.clamp(info.cooldown * move.length * (if index == 3 then 1.15 else 0.95), 0.26, 0.85)
	return duration, duration * move.land
end

-- What still stands between `profile` and forging this sword: nil when it can be forged now.
function Swords.missing(id: string, owns: { [string]: boolean }, coin: number, materials: { [string]: number }): string?
	local info = Swords.List[id]
	if info.tier > 1 then
		local earned = false
		for other, has in owns do
			if has and Swords.List[other] and Swords.List[other].tier >= info.tier - 1 then
				earned = true
			end
		end
		if not earned then
			return `Locked: first own a tier {info.tier - 1} ({Swords.Tiers[info.tier - 1]}) sword.`
		end
	end
	if coin < info.coin then
		return `You need {info.coin - coin} more coin.`
	end
	for _, material in Swords.MaterialOrder do
		local need = (info.materials[material] or 0) - (materials[material] or 0)
		if need > 0 then
			return `You need {need} more {Swords.Materials[material].Name}.`
		end
	end
	return nil
end

return Swords
