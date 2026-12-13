-- Great lanterns and fast travel. A spirit command beside a dark lantern relights it for that
-- player, and a relit lantern can be travelled to. Home and the town square are always open.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Ranks = require(Shared.Config.Ranks)
local Remotes = require(Shared.Remotes)
local World = require(script.Parent.WorldService)
local PlayerData = require(script.Parent.PlayerData)
local Spirits = require(script.Parent.Spirits)
local Homes = require(script.Parent.Homes)

local Journeys = {}

local COOLDOWN = 4
local last: { [Player]: number } = {}

local function fx(player: Player, data)
	Remotes.get("Fx"):FireClient(player, data)
end

local function toast(player: Player, text: string)
	fx(player, { kind = "toast", text = text })
end

local function relight(player: Player): boolean
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local entry = PlayerData.get(player)
	if not hrp or not entry then
		return false
	end
	for id, info in Layout.Lanterns do
		if ((hrp :: BasePart).Position - info.position).Magnitude <= 20 then
			if entry.data.lanterns[id] then
				toast(player, `The {info.name} is already burning for you.`)
			else
				PlayerData.update(player, function(data)
					data.lanterns[id] = true
				end)
				Spirits.holdAt(player, info.position + Vector3.new(0, 14, 0))
				task.delay(2.5, Spirits.holdAt, player, nil)
				fx(player, { kind = "burst", position = info.position + Vector3.new(0, 15, 0), color = Color3.fromRGB(255, 190, 100) })
				fx(player, { kind = "sound", name = "Chime" })
				toast(player, `{info.name} relit. You can travel here from anywhere.`)
			end
			return true
		end
	end
	return false
end

local function travel(player: Player, destination: unknown)
	local entry = PlayerData.get(player)
	if not entry or type(destination) ~= "string" then
		return
	end
	if player:GetAttribute("Area") ~= "town" then
		toast(player, "You cannot travel in the middle of this.")
		return
	end
	if os.clock() - (last[player] or 0) < COOLDOWN then
		return
	end
	local position: Vector3, look: Vector3?
	if destination == "home" then
		local plot = Homes.plotOf(player.UserId)
		if not plot then
			toast(player, "You have no cottage on this server.")
			return
		end
		position, look = plot.front, plot.door
	elseif destination == "town" then
		position, look = Layout.Spawn, Layout.Board
	else
		local info = (Layout.Lanterns :: any)[destination]
		if not info or not entry.data.lanterns[destination] then
			return
		end
		local land = Ranks.landAt(info.position.X, info.position.Z)
		if land and not Ranks.open(land, entry.data) then
			toast(player, `The ward around {land.name} holds. {land.why} first.`)
			return
		end
		position, look = info.position + Vector3.new(0, 0, 11), info.position
	end
	last[player] = os.clock()
	World.travel(player, position, look)
end

function Journeys.start()
	Spirits.addCommandHandler(relight)
	Remotes.get("Travel").OnServerEvent:Connect(travel)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
	print("[Journeys] started")
end

return Journeys
