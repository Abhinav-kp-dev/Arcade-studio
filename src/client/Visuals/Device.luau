-- What to ease off on a phone or tablet. Everything here is local to the device in your hand;
-- the game itself (damage, timing, who is where) is the same for everyone.
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Device = {}

Device.handheld = UserInputService.TouchEnabled

Device.particles = if Device.handheld then 0.5 else 1
-- outlines cost a pass each, so keep them for the creatures you are actually fighting
Device.outlines = if Device.handheld then 6 else 20
Device.animateRange = if Device.handheld then 150 else 230
-- past this, a creature that is not about to strike is animated every third frame
Device.slowBeyond = if Device.handheld then 60 else math.huge

local function ease(item: Instance)
	-- Emitters that set their own rate (rain, costume trails) scale it themselves.
	if item:IsA("ParticleEmitter") and item.Name ~= "CostumeParticles" and item.Rate > 0 and not item:GetAttribute("Eased") then
		item:SetAttribute("Eased", true)
		item.Rate *= Device.particles
	end
end

function Device.start()
	if not Device.handheld then
		return
	end
	Workspace.DescendantAdded:Connect(ease)
	for _, item in Workspace:GetDescendants() do
		ease(item)
	end
end

return Device
