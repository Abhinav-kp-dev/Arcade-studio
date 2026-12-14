-- Every RemoteEvent in one place. Server creates them, client waits. Document in docs/REMOTES.md.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	-- client -> server
	"Attack", "Dodge", "Technique", "SpiritCommand", "Ping", "Board", "Party", "Den", "Spirit", "Travel", "Ready", "Shop", "Forge", "Settings",
	-- server -> client
	"MissionState", "Fx", "Profile", "PartyState",
}

local folder: Instance
if not RunService:IsRunning() then
	-- Edit mode (the scenery preview): no remotes, and nothing to wait for.
	folder = nil :: any
elseif RunService:IsServer() then
	-- A leftover folder in the saved place would have no listeners, so always start fresh.
	local stale = ReplicatedStorage:FindFirstChild("Remotes")
	if stale then
		stale:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in NAMES do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

local Remotes = {}

function Remotes.get(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

-- Server only: send an Fx only to players close enough to see it.
function Remotes.fxNear(position: Vector3, data: any, radius: number?)
	local remote = Remotes.get("Fx")
	for _, player in game:GetService("Players"):GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and ((root :: BasePart).Position - position).Magnitude <= (radius or 160) then
			remote:FireClient(player, data)
		end
	end
end

return Remotes
