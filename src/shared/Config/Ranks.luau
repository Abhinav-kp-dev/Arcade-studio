-- The rank ladder and the lands it opens. Server and client both read this, so the ward walls,
-- the guild board and the checks cannot disagree. Design notes: docs/DUNGEONS.md.
local Ranks = {}

Ranks.Order = { "E", "D", "C", "B" }

-- What a rank has to finish to move up: guild contracts first, the dungeon last.
-- World 1 ends at rank C: the Bellkeeper makes a D, the Archivist a C, and the Stagguard gives the
-- Portal Keystone but no new rank. B is for World 2.
Ranks.Ladder = {
	E = { next = "D", needs = { "crypt" } },
	D = { next = "C", needs = { "archive" } },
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
	-- stage 1 is fought on the northern road, so the Highlands are open to everyone; the Heights
	-- (the crypt's land) open with the Bellkeeper's map
	{ id = "highlands", name = "Marker Highlands", box = { -880, 880, -740, -300 }, rank = "E", why = "Reach rank E" },
	{ id = "heights", name = "Bellkeeper's Heights", box = { -880, 880, -1100, -740 }, done = "belfry", why = "Find the Bellkeeper's Map" },
	{ id = "gorge", name = "Old Bridge Gorge", box = { 300, 880, -300, 300 }, rank = "D", why = "Reach rank D" },
	{ id = "marsh", name = "Lantern Marsh", box = { -880, 880, 300, 720 }, done = "crypt", why = "Defeat the Bellkeeper" },
	{ id = "waters", name = "Drowned Reach", box = { -880, 880, 720, 1100 }, done = "vault", why = "Find the Archivist's Map" },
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
