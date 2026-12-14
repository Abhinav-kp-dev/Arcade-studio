-- Fetches the meshes and textures of the crypt's sculpted models in the background, once the
-- player holds the map to it. A model first seen inside the dungeon would otherwise stand white
-- until its maps arrive; a player who never goes there downloads none of this.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CryptMeshes = require(Shared.Config.CryptMeshes)
local Remotes = require(Shared.Remotes)

local Preload = {}

local function fetch()
	local kit = ReplicatedStorage:WaitForChild("ArtKit", 60)
	if not kit then
		return
	end
	-- one at a time, so it never crowds out what the player is looking at
	local fetched = 0
	for name in CryptMeshes do
		local model = kit:WaitForChild("crypt_" .. name, 10)
		if model then
			pcall(ContentProvider.PreloadAsync, ContentProvider, { model })
			fetched += 1
		end
	end
	print(`[Preload] {fetched} crypt models fetched`)
end

function Preload.start()
	local begun = false
	Remotes.get("Profile").OnClientEvent:Connect(function(profile)
		local bound = (profile.maps and profile.maps.crypt) or (profile.completed and profile.completed.crypt)
		if bound and not begun then
			begun = true
			task.spawn(fetch)
		end
	end)
end

return Preload
