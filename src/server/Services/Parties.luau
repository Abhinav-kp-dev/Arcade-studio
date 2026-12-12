-- Same-server temporary parties of up to four, plus location pings.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Remotes = require(Shared.Remotes)

local Parties = {}

local partyOf: { [Player]: { leader: Player, members: { Player } } } = {}
local invites: { [Player]: { [Player]: number } } = {} -- target -> from -> expiry
local lastPing: { [Player]: number } = {}

local function toast(player: Player, text: string)
	Remotes.get("Fx"):FireClient(player, { kind = "toast", text = text })
end

local function broadcast(party)
	local members = {}
	for _, p in party.members do
		table.insert(members, { userId = p.UserId, name = p.DisplayName })
	end
	for _, p in party.members do
		Remotes.get("PartyState"):FireClient(p, { leader = party.leader.UserId, members = members })
	end
end

function Parties.members(player: Player): { Player }
	local party = partyOf[player]
	return if party then table.clone(party.members) else { player }
end

function Parties.isLeader(player: Player): boolean
	local party = partyOf[player]
	return not party or party.leader == player
end

local function leave(player: Player)
	local party = partyOf[player]
	if not party then
		return
	end
	partyOf[player] = nil
	table.remove(party.members, table.find(party.members, player))
	if player.Parent then
		Remotes.get("PartyState"):FireClient(player, { members = {} })
	end
	if #party.members <= 1 then
		for _, p in party.members do
			partyOf[p] = nil
			Remotes.get("PartyState"):FireClient(p, { members = {} })
		end
		return
	end
	if party.leader == player then
		party.leader = party.members[1]
	end
	broadcast(party)
end

local function handle(player: Player, action: unknown, userId: unknown)
	if action == "leave" then
		leave(player)
		return
	end
	if type(userId) ~= "number" then
		return
	end
	local other = Players:GetPlayerByUserId(userId)
	if not other or other == player then
		return
	end
	if action == "invite" then
		if not Parties.isLeader(player) then
			toast(player, "Only the party leader can invite.")
			return
		end
		if partyOf[other] then
			toast(player, other.DisplayName .. " is already in a party.")
			return
		end
		invites[other] = invites[other] or {}
		if (invites[other][player] or 0) > os.clock() then
			return
		end
		invites[other][player] = os.clock() + 30
		Remotes.get("Fx"):FireClient(other, { kind = "invite", from = player.UserId, name = player.DisplayName })
		toast(player, "Invite sent.")
	elseif action == "accept" then
		local pending = invites[player]
		if not pending or (pending[other] or 0) < os.clock() or partyOf[player] then
			return
		end
		pending[other] = nil
		local party = partyOf[other]
		if not party then
			party = { leader = other, members = { other } }
			partyOf[other] = party
		end
		if #party.members >= GameConfig.MaxPartySize then
			toast(player, "That party is full.")
			return
		end
		table.insert(party.members, player)
		partyOf[player] = party
		broadcast(party)
	end
end

function Parties.start()
	Remotes.get("Party").OnServerEvent:Connect(handle)
	Remotes.get("Ping").OnServerEvent:Connect(function(player, kind: unknown)
		if kind ~= "Follow" and kind ~= "Danger" and kind ~= "Light Here" then
			return
		end
		local t = os.clock()
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not hrp or t - (lastPing[player] or 0) < 1.5 then
			return
		end
		lastPing[player] = t
		for _, member in Parties.members(player) do
			Remotes.get("Fx"):FireClient(member, { kind = "ping", label = kind, position = (hrp :: BasePart).Position, name = player.DisplayName })
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		leave(player)
		invites[player] = nil
		for _, pending in invites do
			pending[player] = nil
		end
		lastPing[player] = nil
	end)
	print("[Parties] started")
end

return Parties
