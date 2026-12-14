-- Which trail each character shows. Purely for looks: nothing here touches stats or combat.
-- The character carries the trail's id and whether its owner wants it; every client draws it.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.Trails)
local Remotes = require(Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local Trails = {}

local WAIT = 0.5 -- seconds between changes of the setting
local lastAsk: { [Player]: number } = {}

-- Writes the owner's choice onto their character. Called whenever they are dressed, so it
-- covers changing clothes and coming back to life.
function Trails.tag(player: Player)
	local character, entry = player.Character, PlayerData.get(player)
	if not character or not entry then
		return
	end
	local data = entry.data
	local id = data.outfit
	-- A torn outfit has lost its glow, and its trail with it.
	if not Config.List[id] or (data.outfits[id] or 0) <= 0 then
		id = ""
	end
	character:SetAttribute("Trail", id)
	character:SetAttribute("TrailOn", data.trail ~= false)
	CollectionService:AddTag(character, "Trailed")
end

function Trails.start()
	Remotes.get("Settings").OnServerEvent:Connect(function(player, setting: unknown, value: unknown)
		if setting ~= "trail" or type(value) ~= "boolean" then
			return
		end
		if os.clock() - (lastAsk[player] or 0) < WAIT or not PlayerData.get(player) then
			return
		end
		lastAsk[player] = os.clock()
		PlayerData.update(player, function(data)
			data.trail = value
		end)
		Trails.tag(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAsk[player] = nil
	end)
end

return Trails
