-- Server entry point: build the world, start the systems, place the townsfolk, then let players in.
local Players = game:GetService("Players")
-- Nobody gets a body until there is a valley to stand in (see WorldService.open).
Players.CharacterAutoLoads = false

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
require(Shared.Remotes) -- create the RemoteEvents first

local Services = script.Parent.Services
local Contracts = script.Parent.Contracts

local World = require(Services.WorldService)
task.delay(30, World.open) -- whatever else goes wrong below, nobody is left waiting for ever

-- Order matters: world and data first, Missions after the systems it wires together.
for _, name in { "WorldService", "PlayerData", "Presence", "Actors", "Combat", "Spirits", "Parties", "Homes", "Journeys", "Wilds", "Trails", "Wardrobe", "Bounties", "Shops", "Forge", "Fishing", "MapRoutes" } do
	require(Services[name]).start()
end
local missions: { [string]: any } = {
	rain = require(Contracts.Rain),
	marker = require(Contracts.Marker),
	warden = require(Contracts.Warden),
	crypt = require(Contracts.Crypt),
	archive = require(Contracts.Dungeon),
	rootvault = require(Contracts.Dungeon),
}
-- World 1's twelve missions, one script each in src/server/Contracts. A mission whose script is not
-- there yet is simply not offered on the board.
for id, name in {
	ford = "Ford", signs = "Signs", watch = "Watch", belfry = "Belfry",
	ferry = "Ferry", floodgates = "Floodgates", decoy = "Decoy", vault = "Vault",
	grove = "Grove", wards = "Wards", stag = "Stag", rootmap = "Rootmap",
} do
	local module = Contracts:FindFirstChild(name)
	if module then
		missions[id] = require(module)
	end
end
require(Services.Missions).start(missions)

local Actors = require(Services.Actors)
Actors.npc("Captain Mira", Layout.Mira, Vector3.new(0, 0, -1), "mira")
Actors.npc("Rook", Layout.Rook, Vector3.new(-1, 0, 0), "rook")
-- Shopkeepers stand behind their counters.
for id, style in { smith = "rook", goods = "nera" } do
	local shop = Layout.Shops[id]
	Actors.npc(require(Shared.Config.Shop).Shops[id].Keeper, shop.position - shop.facing * 1.5, shop.facing, style)
end
do
	local boutique = Layout.Shops.boutique -- Lumi stands on its raised deck
	Actors.npc(require(Shared.Config.Shop).Shops.boutique.Keeper, boutique.position - boutique.facing * 1.5 + Vector3.new(0, 1.1, 3.3), boutique.facing, "lumi")
end
for _, dummy in World.Dummies do
	Actors.dummy(dummy.at, dummy.look, dummy.face)
end
Actors.npc("Surveyor Nera", Layout.Nera, Vector3.new(0, 0, -1), "nera")

World.open()
print("[Lantern Oath] server started")
