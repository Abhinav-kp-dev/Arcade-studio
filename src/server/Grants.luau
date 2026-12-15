-- One-off gifts to particular accounts, applied when their profile loads and saved with it.
-- Keyed by Roblox user id, so a rename cannot hand it to someone else. Server only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared.Config.Contracts)
local Ranks = require(Shared.Config.Ranks)
local Swords = require(Shared.Config.Swords)
local Layout = require(Shared.Layout)

local Grants = {}

Grants.List = {
	[7119495437] = { -- LUCIFER_DEVIL699
		id = "world1-stage3", -- change this to give it all again
		rank = "C",
		-- stages 1 and 2 of World 1 and both of their bosses, so stage 3 is what is left on the board
		completed = {
			"ford", "signs", "watch", "belfry", "crypt",
			"ferry", "floodgates", "decoy", "vault", "archive",
		},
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
		local info = (Contracts :: any)[id]
		data.completed[id] = data.completed[id] or 1
		if info.Trophy then
			data.trophies[info.Trophy] = true
		end
		-- the map a map contract hands over (the maps for dungeons not yet reached stay unfound)
		if info.GrantsMap then
			data.maps[info.GrantsMap] = true
		end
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
	-- every way in: the great lanterns, the far-shore bridge and a guard vest
	for id in Layout.Lanterns do
		data.lanterns[id] = true
	end
	if gift.spirit and not data.spiritKind then -- never swaps a spirit they already have
		data.spirit, data.spiritKind, data.spiritName = true, gift.spirit.kind, gift.spirit.name
	end
	data.routes.oldBridge = true
	data.routes.nightFerry = true
	data.vest = true
	return true
end

return Grants
