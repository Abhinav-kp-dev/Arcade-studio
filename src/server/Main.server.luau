-- Server entry point: build the world, start the systems, then place the townsfolk.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
require(Shared.Remotes) -- create the RemoteEvents first

local Services = script.Parent.Services
local Contracts = script.Parent.Contracts

-- Order matters: world and data first, Missions after the systems it wires together.
for _, name in { "WorldService", "PlayerData", "Presence", "Actors", "Combat", "Spirits", "Parties", "Homes", "Journeys", "Wilds", "Shops", "Forge", "Fishing" } do
	require(Services[name]).start()
end
require(Services.Missions).start({
	rain = require(Contracts.Rain),
	marker = require(Contracts.Marker),
	warden = require(Contracts.Warden),
	crypt = require(Contracts.Dungeon),
	archive = require(Contracts.Dungeon),
	rootvault = require(Contracts.Dungeon),
})

local World = require(Services.WorldService)
local Actors = require(Services.Actors)
Actors.npc("Captain Mira", Layout.Mira, Vector3.new(0, 0, -1), "mira")
Actors.npc("Rook", Layout.Rook, Vector3.new(-1, 0, 0), "rook")
-- Shopkeepers stand behind their counters.
for id, style in { smith = "rook", goods = "nera" } do
	local shop = Layout.Shops[id]
	Actors.npc(require(Shared.Config.Shop).Shops[id].Keeper, shop.position - shop.facing * 1.5, shop.facing, style)
end
for _, dummy in World.Dummies do
	Actors.dummy(dummy.at, dummy.look, dummy.face)
end
Actors.npc("Surveyor Nera", Layout.Nera, Vector3.new(0, 0, -1), "nera")

print("[Lantern Oath] server started")
