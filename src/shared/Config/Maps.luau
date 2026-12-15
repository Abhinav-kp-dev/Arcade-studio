-- Dungeon maps: the only way through a dungeon's seal. It marks a stretch of land to
-- search and gives a clue, never the door itself. Design notes: docs/DUNGEONS.md.
-- World 1: a map is no longer sold. Each stage's map contract (belfry, vault, rootmap) hands it
-- over (Contracts GrantsMap); Price is left from the shop days and nothing reads it now.
local Contracts = require(script.Parent.Contracts)
local Ranks = require(script.Parent.Ranks)

local Maps = {}

Maps.Order = { "crypt", "archive", "rootvault" }

-- `area` is the middle of the circle on the chart (x, z); the door is somewhere inside it.
Maps.Info = {
	crypt = {
		Price = 40, Area = Vector2.new(34, -918), Radius = 110,
		Clue = "The seal draws the north road from Wickrest, past the old bell posts. At the road's end, go round the hill and listen for falling water.",
	},
	archive = {
		Price = 90, Area = Vector2.new(-44, 916), Radius = 110,
		Clue = "The seal draws the south road through the marsh. Where it gives up, keep on through the willows. A second road waits in the margin, to appear in the water-ink once the Archivist falls.",
	},
	rootvault = {
		Price = 150, Area = Vector2.new(-662, -150), Radius = 110,
		Clue = "A ranger's chart of ward stones in west Rainwood. The wards you restored already woke its road. Look for the tree of many trunks; the door is under its roots.",
	},
}

-- What still stands between a profile and buying this map, or nil if it is on sale.
function Maps.missing(id: string, data: any): string?
	local info = (Contracts :: any)[id]
	for _, need in info.Requires do
		if not data.completed[need] then
			return (Contracts :: any)[need].Title
		end
	end
	if info.Rank and not Ranks.atLeast(data.rank, info.Rank) then
		return "your rank " .. info.Rank .. " work"
	end
	return nil
end

-- A dungeon you have already cleared counts as found.
function Maps.owned(id: string, data: any): boolean
	return (data.maps ~= nil and data.maps[id] == true) or data.completed[id] ~= nil
end

return Maps
