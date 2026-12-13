-- One-off gifts to particular accounts, applied when their profile loads and saved with it.
-- Keyed by Roblox user id, so a rename cannot hand it to someone else. Server only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared.Config.Contracts)
local Maps = require(Shared.Config.Maps)
local Ranks = require(Shared.Config.Ranks)
local Swords = require(Shared.Config.Swords)
local Layout = require(Shared.Layout)

local Grants = {}

Grants.List = {
	[7119495437] = { -- LUCIFER_DEVIL699
		id = "rank-c-2", -- change this to give it all again
		rank = "C",
		-- everything up to the Rootvault, which is rank C's own trial
		completed = { "rain", "marker", "crypt", "warden", "archive" },
		coin = 20000,
		reputation = 1000,
		materials = 999, -- of every kind
		tonics = 9,
		treats = 20,
		spirit = { kind = "deer", name = "Amber" }, -- the one they had chosen
	},
}

-- Raises a profile to at least what its gift says and never lowers anything. Each gift is given
-- once: a saved profile remembers it, so spent coin does not come back. True if it was applied.
function Grants.apply(userId: number, data: any): boolean
	local gift = Grants.List[userId]
	if not gift or data.grant == gift.id then
		return false
	end
	data.grant = gift.id
	for _, id in gift.completed do
		data.completed[id] = data.completed[id] or 1
		data.trophies[(Contracts :: any)[id].Trophy] = true
	end
	Ranks.promote(data)
	if not Ranks.atLeast(data.rank, gift.rank) then
		data.rank = gift.rank
	end
	for _, key in { "coin", "reputation", "tonics", "treats" } do
		data[key] = math.max(data[key] or 0, (gift :: any)[key])
	end
	for _, material in Swords.MaterialOrder do
		data.materials[material] = math.max(data.materials[material] or 0, gift.materials)
	end
	-- every way in: the dungeon maps, the great lanterns, the far-shore bridge and a guard vest
	for _, id in Maps.Order do
		data.maps[id] = true
	end
	for id in Layout.Lanterns do
		data.lanterns[id] = true
	end
	if gift.spirit and not data.spiritKind then -- never swaps a spirit they already have
		data.spirit, data.spiritKind, data.spiritName = true, gift.spirit.kind, gift.spirit.name
	end
	data.routes.oldBridge = true
	data.vest = true
	return true
end

return Grants
