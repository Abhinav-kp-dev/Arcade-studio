-- Guild bounties: taking them, counting what you do toward them and paying out. The other
-- services only call Bounties.record; everything about the rules stays here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.Bounties)
local Layout = require(Shared.Layout)
local Ranks = require(Shared.Config.Ranks)
local Remotes = require(Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local Bounties = {}

local lastAsk: { [Player]: number } = {}

local function toast(player: Player, text: string)
	Remotes.get("Fx"):FireClient(player, { kind = "toast", text = text })
end

local function state(data: any): any
	data.bounties = data.bounties or {}
	data.bounties.active = data.bounties.active or {}
	data.bounties.ready = data.bounties.ready or {}
	-- a bounty that has been renamed or removed since it was taken must not hold a slot for ever
	for id in data.bounties.active do
		if not Config.List[id] then
			data.bounties.active[id] = nil
		end
	end
	return data.bounties
end

local function held(active: any): number
	local n = 0
	for _ in active do
		n += 1
	end
	return n
end

-- The board's list: every bounty your rank may take, and where each one stands.
function Bounties.board(player: Player): { any }
	local entry = PlayerData.get(player)
	if not entry then
		return {}
	end
	local data = entry.data
	local mine = state(data)
	local list = {}
	for _, id in Config.Order do
		local info = Config.List[id]
		if Ranks.atLeast(data.rank, info.rank) then
			table.insert(list, {
				id = id, rank = info.rank, title = info.title, goal = info.goal, count = info.count,
				coin = info.coin, reputation = info.reputation,
				progress = mine.active[id], wait = math.max(0, (mine.ready[id] or 0) - os.time()),
			})
		end
	end
	return list
end

local function take(player: Player, id: string)
	local entry = PlayerData.get(player)
	local info = Config.List[id]
	if not entry or not info then
		return
	end
	local data = entry.data
	local mine = state(data)
	if mine.active[id] or not Ranks.atLeast(data.rank, info.rank) then
		return
	end
	if (mine.ready[id] or 0) > os.time() then
		toast(player, "The guild has no more of that work just yet.")
		return
	end
	if held(mine.active) >= Config.Limit then
		toast(player, `You already hold {Config.Limit} bounties. Finish or drop one first.`)
		return
	end
	PlayerData.update(player, function(d)
		state(d).active[id] = 0
	end)
	Remotes.get("Fx"):FireClient(player, { kind = "sound", name = "Chime" })
	toast(player, `Bounty taken: {info.title}. {info.goal} ({info.count}).`)
end

local function drop(player: Player, id: string)
	local entry = PlayerData.get(player)
	if entry and state(entry.data).active[id] then
		PlayerData.update(player, function(d)
			state(d).active[id] = nil
		end)
	end
end

local function finish(player: Player, id: string)
	local info = Config.List[id]
	PlayerData.update(player, function(d)
		local mine = state(d)
		mine.active[id] = nil
		mine.ready[id] = os.time() + Config.Cooldown
		d.coin += info.coin
		d.reputation += info.reputation
	end)
	Remotes.get("Fx"):FireClient(player, { kind = "bounty", title = info.title, coin = info.coin, reputation = info.reputation })
end

-- Something happened that a bounty might count.
function Bounties.record(player: Player, event: string, what: string, amount: number?)
	local entry = PlayerData.get(player)
	if not entry then
		return
	end
	local mine = state(entry.data)
	for id, progress in mine.active do
		local info = Config.List[id]
		if info and info.event == event and info.what[what] then
			local now = math.min(info.count, progress + (amount or 1))
			if now >= info.count then
				finish(player, id)
			elseif info.count <= 6 or math.floor(now / info.count * 4) > math.floor(progress / info.count * 4) then
				-- long jobs only speak up at each quarter
				PlayerData.update(player, function(d)
					state(d).active[id] = now
				end)
				toast(player, `{info.title}: {now}/{info.count}`)
			else
				mine.active[id] = now
				entry.dirty = true
			end
		end
	end
end

function Bounties.start()
	Remotes.get("Board").OnServerEvent:Connect(function(player, action: unknown, id: unknown)
		if (action ~= "bounty" and action ~= "dropBounty") or type(id) ~= "string" then
			return
		end
		if os.clock() - (lastAsk[player] or 0) < 0.25 then
			return
		end
		lastAsk[player] = os.clock()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or (root.Position - Layout.Board).Magnitude > 18 then
			return
		end
		if action == "bounty" then
			take(player, id)
		else
			drop(player, id)
		end
		Remotes.get("Fx"):FireClient(player, { kind = "bounties", bounties = Bounties.board(player) })
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		lastAsk[player] = nil
	end)
	print("[Bounties] started")
end

return Bounties
