-- Short, repeatable jobs on the guild board, a set for every rank (docs/ANIME_UPDATE.md).
-- `event` is what is counted: kill (an enemy kind), gather (a material), strike (a training
-- dummy), fish, or clear (a contract or dungeon id). `what` lists which ones count.
local Bounties = {}

Bounties.Limit = 2 -- held at once
Bounties.Cooldown = 300 -- seconds before a finished one can be taken again

Bounties.Order = {
	"husk_sweep", "moonleaf_run", "straw_practice", "quiet_pond", "ford_crossing",
	"ink_clearance", "iron_for_brann", "ember_survey", "crypt_echoes", "ferry_run",
	"camp_breaker", "frost_harvest", "tide_gatherer", "archive_dive", "stags_wake", "root_and_branch",
	"legends_hunt",
}

local HOSTILE = { husk = true, blot = true }

local function bounty(rank, title, goal, event, what, count, coin, reputation)
	return { rank = rank, title = title, goal = goal, event = event, what = what, count = count, coin = coin, reputation = reputation }
end

Bounties.List = {
	husk_sweep = bounty("E", "Husk Sweep", "Defeat husks or ink blots", "kill", HOSTILE, 4, 30, 6),
	moonleaf_run = bounty("E", "Moonleaf Run", "Gather moonleaf from the glowing herbs", "gather", { leaf = true }, 4, 25, 4),
	straw_practice = bounty("E", "Straw Practice", "Land blows on the training dummies", "strike", { dummy = true }, 20, 15, 3),
	quiet_pond = bounty("E", "A Quiet Pond", "Catch fish in Lantern Gardens", "fish", { fish = true }, 2, 20, 3),
	ford_crossing = bounty("E", "Fox's Ford", "Finish A Light in the Rain again", "clear", { ford = true }, 1, 35, 6),

	ink_clearance = bounty("D", "Ink Clearance", "Defeat ink blots", "kill", { blot = true }, 6, 60, 12),
	iron_for_brann = bounty("D", "Iron for Brann", "Mine iron ore", "gather", { iron = true }, 6, 55, 10),
	ember_survey = bounty("D", "Ember Survey", "Mine ember stone in the gorge", "gather", { ember = true }, 4, 70, 12),
	crypt_echoes = bounty("D", "Crypt Echoes", "Clear Bellkeeper's Crypt", "clear", { crypt = true }, 1, 90, 18),
	ferry_run = bounty("D", "Ferry Run", "Bring the drifting ferry to the archive dock", "clear", { ferry = true }, 1, 80, 14),

	camp_breaker = bounty("C", "Camp Breaker", "Defeat husks or ink blots", "kill", HOSTILE, 14, 140, 25),
	frost_harvest = bounty("C", "Frost Harvest", "Mine frost crystal in the highlands", "gather", { crystal = true }, 10, 130, 22),
	tide_gatherer = bounty("C", "Tide Gatherer", "Gather tide shells in the marsh", "gather", { shell = true }, 10, 120, 20),
	archive_dive = bounty("C", "Archive Dive", "Clear the Drowned Lantern Archive", "clear", { archive = true }, 1, 200, 35),

	-- World 1 ends at rank C, so the Rootvault bounty is a C one; rank B is for World 2.
	stags_wake = bounty("C", "Stag's Wake", "Finish The Stag's Wake again", "clear", { stag = true }, 1, 180, 30),
	root_and_branch = bounty("C", "Root and Branch", "Clear the Rainwood Rootvault", "clear", { rootvault = true }, 1, 300, 50),
	legends_hunt = bounty("B", "Legend's Hunt", "Defeat husks or ink blots", "kill", HOSTILE, 30, 350, 50),
}

return Bounties
