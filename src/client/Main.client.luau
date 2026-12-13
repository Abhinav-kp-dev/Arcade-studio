-- Client entry point. Every event listener is connected before the first frame of play.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
require(Shared.Remotes)

local Controllers = script.Parent:WaitForChild("Controllers")

for _, name in { "UIController", "EffectsController" } do
	require(Controllers:WaitForChild(name)).start()
end
for _, name in { "InputController", "ActorController", "WorldController", "SpiritController", "GardenController" } do
	task.spawn(require(Controllers:WaitForChild(name)).start)
end

-- The first profile may have arrived before every listener existed, so ask for it once more.
require(Shared.Remotes).get("Ready"):FireServer()

print("[Lantern Oath] client started")
