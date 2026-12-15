-- The ruined gate on the Far Shore, beside the shrine. World 1 ends with the Portal Keystone;
-- this gate is where it will be used once World 2 opens. Until then it only answers.
-- Built from Town.buildFarShore; reads the profile only when someone triggers the prompt.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Remotes = require(Shared.Remotes)
local Kit = require(script.Parent.Kit)
local PlayerData = require(script.Parent.Parent.Services.PlayerData)

local FarGate = {}

local COOLDOWN = 3
local lastAsk: { [Player]: number } = {}

local function toast(player: Player, text: string)
	Remotes.get("Fx"):FireClient(player, { kind = "toast", text = text })
end

function FarGate.message(data: any): string
	if data and data.routes and data.routes.keystone then
		return "The Portal Keystone hums, but World 2 has not opened yet. Come back soon."
	end
	return "The gate is cold and silent. It needs the Portal Keystone, held by whoever clears the Rainwood Rootvault."
end

-- `parent` is the FarShore folder. The prompt sits in the middle of the shrine.
function FarGate.build(parent: Instance)
	local mark = Kit.part(parent, {
		name = "FarGate", size = Vector3.new(2, 2, 2), pos = Layout.at(634, 3, -64), alpha = 1, collide = false, shadow = false,
	})
	mark.CanQuery = false
	local prompt = Kit.prompt(mark, "Touch the gate", "Ruined gate", 0.4)
	prompt.MaxActivationDistance = 14
	prompt.Triggered:Connect(function(player: Player)
		local now = os.clock()
		if now - (lastAsk[player] or 0) < COOLDOWN then
			return
		end
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hrp or (hrp.Position - mark.Position).Magnitude > 30 then
			return
		end
		local entry = PlayerData.get(player)
		if not entry then
			return
		end
		lastAsk[player] = now
		toast(player, FarGate.message(entry.data))
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAsk[player] = nil
	end)
end

return FarGate
