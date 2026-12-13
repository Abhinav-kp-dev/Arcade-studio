-- The rank ladder and the lands it opens. Server and client both read this, so the ward walls,
-- the guild board and the checks cannot disagree. Design notes: docs/DUNGEONS.md.
local Ranks = {}

Ranks.Order = { "E", "D", "C", "B" }

-- What a rank has to finish to move up: guild contracts first, the dungeon last.
Ranks.Ladder = {
	E = { next = "D", needs = { "rain", "marker", "crypt" } },
	D = { next = "C", needs = { "warden", "archive" } },
	C = { next = "B", needs = { "rootvault" } },
}

function Ranks.index(rank: string?): number
	return table.find(Ranks.Order, rank) or 1
end

function Ranks.atLeast(rank: string?, need: string): boolean
	return Ranks.index(rank) >= Ranks.index(need)
end

-- Moves a profile up as far as it has earned. Returns the new rank, or nil if unchanged.
function Ranks.promote(data: any): string?
	local promoted = nil
	while true do
		local step = Ranks.Ladder[data.rank]
		if not step then
			break
		end
		for _, id in step.needs do
			if not data.completed[id] then
				return promoted
			end
		end
		data.rank = step.next
		promoted = step.next
	end
	return promoted
end

-- Lands behind a ward wall. box = { minX, maxX, minZ, maxZ }. A land opens once the contract
-- `done` is finished, or at rank `rank`. Anywhere not listed is always open.
Ranks.Lands = {
	{ id = "highlands", name = "Marker Highlands", box = { -880, 880, -740, -300 }, done = "rain", why = "Finish A Light in the Rain" },
	{ id = "heights", name = "Bellkeeper's Heights", box = { -880, 880, -1100, -740 }, done = "marker", why = "Finish The Missing Marker" },
	{ id = "gorge", name = "Old Bridge Gorge", box = { 300, 880, -300, 300 }, rank = "D", why = "Reach rank D" },
	{ id = "marsh", name = "Lantern Marsh", box = { -880, 880, 300, 720 }, done = "warden", why = "Finish Warden of the Old Bridge" },
	{ id = "waters", name = "Drowned Archive", box = { -880, 880, 720, 1100 }, done = "warden", why = "Finish Warden of the Old Bridge" },
	{ id = "grove", name = "Rootvault Grove", box = { -880, -628, -256, -128 }, rank = "C", why = "Reach rank C" },
}

-- `profile` needs .rank and .completed; an unknown profile has nothing open.
function Ranks.open(land: any, profile: any): boolean
	if not profile then
		return false
	end
	if land.rank then
		return Ranks.atLeast(profile.rank, land.rank)
	end
	return profile.completed ~= nil and profile.completed[land.done] ~= nil
end

function Ranks.landAt(x: number, z: number): any?
	for _, land in Ranks.Lands do
		local box = land.box
		if x > box[1] and x < box[2] and z > box[3] and z < box[4] then
			return land
		end
	end
	return nil
end

return Ranks
