-- Den purchases (earned coin only) and placement, plus Nera's trophy lore.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DenConfig = require(Shared.Config.Den)
local Remotes = require(Shared.Remotes)
local World = require(script.Parent.WorldService)
local PlayerData = require(script.Parent.PlayerData)

local Den = {}

local function handle(player: Player, action: unknown, itemId: unknown, slot: unknown)
	local entry = PlayerData.get(player)
	if not entry or type(itemId) ~= "string" then
		return
	end
	if action == "buy" then
		local item = DenConfig.Items[itemId]
		if item and not entry.data.owned[itemId] and entry.data.coin >= item.Price then
			PlayerData.update(player, function(data)
				data.coin -= item.Price
				data.owned[itemId] = true
			end)
		end
	elseif action == "place" then
		if type(slot) ~= "number" or slot % 1 ~= 0 or slot < 1 or slot > DenConfig.Slots then
			return
		end
		if itemId ~= "" and not entry.data.owned[itemId] then
			return
		end
		PlayerData.update(player, function(data)
			for key, value in data.den do
				if value == itemId then
					data.den[key] = nil
				end
			end
			data.den[tostring(slot)] = if itemId == "" then nil else itemId
		end)
	end
end

function Den.start()
	Remotes.get("Den").OnServerEvent:Connect(handle)
	World.DenPrompt.Triggered:Connect(function(player)
		local entry = PlayerData.get(player)
		if entry and entry.data.completed.rain then
			Remotes.get("Fx"):FireClient(player, { kind = "den" })
		else
			Remotes.get("Fx"):FireClient(player, { kind = "toast", text = "Finish your first contract to claim the den." })
		end
	end)
	World.NeraPrompt.Triggered:Connect(function(player)
		local entry = PlayerData.get(player)
		if not entry then
			return
		end
		local lines = {}
		for _, id in { "lantern", "sign", "seal" } do
			if entry.data.trophies[id] then
				local lore = DenConfig.Trophies[id].Lore:gsub("^Nera: ", "")
				table.insert(lines, { "Surveyor Nera", lore })
			end
		end
		if #lines == 0 then
			lines = { { "Surveyor Nera", "Bring me something from the roads and I will tell you what the maps will not." } }
		end
		Remotes.get("Fx"):FireClient(player, { kind = "dialogue", lines = lines })
	end)
	print("[Den] started")
end

return Den
