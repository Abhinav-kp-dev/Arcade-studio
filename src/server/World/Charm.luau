-- The small wonders that make a place feel like a drawn one: things that float and turn, and
-- drifting motes (soul fire, bubbles, fireflies, falling petals). The client moves the floating
-- things (Visuals/Ambient).
local CollectionService = game:GetService("CollectionService")

local Kit = require(script.Parent.Kit)

local Charm = {}

-- Every part in `parts` moves as one: bobbing by `amp` studs and turning about `pivot`.
function Charm.float(parts: { Instance }, pivot: Vector3, amp: number, speed: number, phase: number, spin: number?)
	for _, part in parts do
		if part:IsA("BasePart") then
			part:SetAttribute("Pivot", pivot)
			part:SetAttribute("Amp", amp)
			part:SetAttribute("Speed", speed)
			part:SetAttribute("Phase", phase)
			part:SetAttribute("Spin", spin or 0)
			CollectionService:AddTag(part, "Afloat")
		end
	end
end

-- A box of air that gives off motes. `rise` is how fast they go up (negative: they fall).
function Charm.motes(parent: Instance, position: Vector3, size: Vector3, color: Color3, rate: number, rise: number, life: number, scale: number, texture: string?): Part
	local box = Kit.part(parent, { size = size, pos = position, alpha = 1, collide = false, shadow = false })
	box.CanQuery = false
	box.CanTouch = false
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, scale), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.1, 0.8)
	e.Lifetime = NumberRange.new(life * 0.6, life)
	e.Rate = rate
	e.Speed = NumberRange.new(math.abs(rise) * 0.5, math.abs(rise))
	e.EmissionDirection = if rise >= 0 then Enum.NormalId.Top else Enum.NormalId.Bottom
	e.SpreadAngle = Vector2.new(25, 25)
	e.RotSpeed = NumberRange.new(-90, 90)
	e.Rotation = NumberRange.new(0, 360)
	e.LightEmission = 0.8
	e.Parent = box
	return box
end

return Charm
