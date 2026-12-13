-- Dungeon maps: the only way through a dungeon's seal. A map goes on sale at Wickrest Goods
-- once you have finished the guild work its dungeon asks for. It marks a stretch of land to
-- search and gives a clue, never the door itself. Design notes: docs/DUNGEONS.md.
local Contracts = require(script.Parent.Contracts)
local Ranks = require(script.Parent.Ranks)

local Maps = {}

Maps.Order = { "crypt", "archive", "rootvault" }

-- `area` is the middle of the circle on the chart (x, z); the door is somewhere inside it.
Maps.Info = {
	crypt = {
		Price = 40, Area = Vector2.new(34, -918), Radius = 110,
		Clue = "North, past the end of the last road, where old bell posts still stand. Go round the hill that hides it and listen for falling water.",
	},
	archive = {
		Price = 90, Area = Vector2.new(-44, 916), Radius = 110,
		Clue = "Where the south road gives up, keep on through the willows. Past the stone isles, lamps the flood could not put out still burn.",
	},
	rootvault = {
		Price = 150, Area = Vector2.new(-662, -150), Radius = 110,
		Clue = "Deep in west Rainwood, north of the road, look for the tree that is many trunks grown into one. The door is under its roots.",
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
