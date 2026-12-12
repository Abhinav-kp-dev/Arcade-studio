-- Client entry point. Every event listener is connected before the first frame of play.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
require(Shared.Remotes)

local Controllers = script.Parent:WaitForChild("Controllers")

for _, name in { "UIController", "EffectsController", "DenController" } do
	require(Controllers:WaitForChild(name)).start()
end
for _, name in { "InputController", "ActorController" } do
	task.spawn(require(Controllers:WaitForChild(name)).start)
end

print("[Lantern Oath] client started")
