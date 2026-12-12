--!strict
-- Old Bridge contract flow, server-owned: accept -> fight -> light -> cross -> claim.
-- One active run per server (prototype). Each run has a server-assigned ID and a `claimed`
-- flag so the reward can only be granted once. Owner: backend.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Config = require(Shared.Config.OldBridge)

local Services = script.Parent
local World = require(Services.PrototypeWorld)
local Combat = require(Services.Combat)
local Spirits = require(Services.Spirits)
local PlayerData = require(Services.PlayerData)

type Run = {
	id: string,
	player: Player,
	step: string, -- "fight" | "light" | "cross" | "claim" | "done"
	claimed: boolean,
}

local Missions = {}

local activeRun: Run? = nil
local completed: { [number]: boolean } = {} -- UserIds that finished the contract this server
local bridgeUnlocked = false

local function send(player: Player, step: string, text: string, runId: string?)
	Remotes.get("MissionState"):FireClient(player, { step = step, text = text, runId = runId })
end

local function distanceTo(player: Player, position: Vector3): number?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not root then
		return nil
	end
	return (root.Position - position).Magnitude
end

local function setStep(run: Run, step: string)
	run.step = step
	send(run.player, step, (Config.Text :: { [string]: string })[step], run.id)
end

local function abort(run: Run)
	if activeRun ~= run then
		return
	end
	activeRun = nil
	Combat.removeEnemy(run.player)
	Spirits.despawn(run.player)
	if not bridgeUnlocked then
		World.reset()
	end
end

local function onEnemyDefeated(run: Run)
	if activeRun ~= run or run.step ~= "fight" then
		return
	end
	setStep(run, "light")
end

local function accept(player: Player)
	if activeRun then
		send(player, "busy", "Another adventurer is on this contract. Wait for them to finish.")
		return
	end
	if completed[player.UserId] then
		send(player, "done", "You already completed this contract.")
		return
	end

	local run: Run = {
		id = HttpService:GenerateGUID(false),
		player = player,
		step = "fight",
		claimed = false,
	}
	activeRun = run
	Spirits.spawn(player)
	Combat.spawnEnemy(player, function()
		onEnemyDefeated(run)
	end)
	setStep(run, "fight")
end

local function claim(run: Run)
	if run.claimed or run.step ~= "claim" then
		return
	end
	run.claimed = true -- set before granting so a second trigger cannot double-pay
	completed[run.player.UserId] = true
	bridgeUnlocked = true
	PlayerData.give(run.player, Config.Reward.Coin, Config.Reward.Reputation)
	run.step = "done"
	send(
		run.player,
		"done",
		`{Config.Text.done} +{Config.Reward.Coin} coin, +{Config.Reward.Reputation} reputation.`,
		run.id
	)
	activeRun = nil
	Spirits.despawn(run.player)
end

local function onBoardTriggered(player: Player)
	local run = activeRun
	if run and run.player == player then
		claim(run)
	elseif not run then
		accept(player)
	else
		send(player, "busy", "Another adventurer is on this contract. Wait for them to finish.")
	end
end

local function onFarAnchorTriggered(player: Player)
	local run = activeRun
	if not run or run.player ~= player or run.step ~= "cross" then
		return
	end
	local dist = distanceTo(player, World.FarAnchorPosition)
	if not dist or dist > 20 then
		return
	end
	setStep(run, "claim")
end

-- Spirit command: checks sender, run, step, socket id and distance. Only then does the
-- server light the lantern and reveal the bridge.
local function onSpiritCommand(player: Player, socketId: string)
	local run = activeRun
	if not run or run.player ~= player or run.step ~= "light" then
		return
	end
	if socketId ~= Config.SocketId then
		return
	end
	local dist = distanceTo(player, World.SocketPosition)
	if not dist or dist > Config.SpiritCommandRange then
		return
	end

	Spirits.holdAt(player, World.SocketPosition + Vector3.new(0, 4, 0))
	World.lightLantern()
	World.revealBridge()
	setStep(run, "cross")
end

function Missions.start()
	World.BoardPrompt.Triggered:Connect(onBoardTriggered)
	World.FarAnchorPrompt.Triggered:Connect(onFarAnchorTriggered)
	Spirits.setCommandHandler(onSpiritCommand)

	Players.PlayerRemoving:Connect(function(player: Player)
		local run = activeRun
		if run and run.player == player then
			abort(run)
		end
	end)

	print("[Missions] started")
end

return Missions
