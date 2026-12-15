-- Route tracking for the chapter maps (config: shared/Config/MapRoutes). Twice a second the server
-- looks at every player out in the valley who holds a map, and when one stands within the radius
-- of the NEXT checkpoint of a route (flat distance, and on the same level) it saves the progress
-- to data.mapRoutes and tells them. Strictly in order, never backwards. Positions are read from
-- the character on the server; the client never reports anything. Progress lives only in the
-- profile (data.mapRoutes), so there is no per-player state here to clean up when someone leaves.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Config = require(Shared.Config.MapRoutes)
local PlayerData = require(script.Parent.PlayerData)

local MapRoutes = {}

local TICK = 0.5
local LEVEL = 25 -- studs of height that still count, so a tunnel or cliff does not count from the wrong level
local BURST = Color3.fromRGB(255, 214, 120)

local function fx(player: Player, data: { [string]: any })
	Remotes.get("Fx"):FireClient(player, data)
end

-- Saves one more checkpoint and tells the player. `expected` is the progress we read a moment
-- ago: if the profile moved meanwhile, nothing is written, so progress can never go backwards or skip.
local function reach(player: Player, id: string, route: any, expected: number, root: BasePart)
	local key = Config.key(id, route.id)
	local total = #route.checkpoints
	local saved = false
	PlayerData.update(player, function(data)
		if data.mapRoutes == nil then
			data.mapRoutes = {}
		end
		if Config.progress(id, route, data) == expected then
			data.mapRoutes[key] = expected + 1
			saved = true
		end
	end)
	if not saved then
		return
	end
	local checkpoint = route.checkpoints[expected + 1]
	if expected + 1 == total then
		local label = if route.id == "main" then Config[id].entrance.label else checkpoint.label
		fx(player, { kind = "toast", text = if route.id == "main" then `You found it: {label}` else `You reached the {label}` })
		fx(player, { kind = "burst", position = root.Position + Vector3.new(0, 2, 0), color = BURST })
		fx(player, { kind = "sound", name = "Chime" })
	else
		fx(player, { kind = "toast", text = `Map checkpoint: {checkpoint.label} ({expected + 1} of {total})` })
	end
end

local function check(player: Player)
	if player:GetAttribute("Area") ~= "town" then
		return
	end
	local entry = PlayerData.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not entry or not root then
		return
	end
	local data = entry.data
	local here = root.Position
	for _, id in Config.Order do
		if not Config.owned(id, data) then
			continue
		end
		for _, route in Config.routesFor(id, data) do
			local progress = Config.progress(id, route, data)
			local checkpoint = route.checkpoints[progress + 1]
			if not checkpoint then
				continue
			end
			local there = checkpoint.position
			local dx, dz = here.X - there.X, here.Z - there.Z
			if dx * dx + dz * dz <= checkpoint.radius * checkpoint.radius and math.abs(here.Y - there.Y) < LEVEL then
				reach(player, id, route, progress, root)
			end
		end
	end
end

function MapRoutes.start()
	task.spawn(function()
		while true do
			task.wait(TICK)
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(check, player)
				if not ok then
					warn("[MapRoutes] " .. tostring(err))
				end
			end
		end
	end)
end

return MapRoutes
