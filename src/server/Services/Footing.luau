-- Keeps server-moved creatures on the ground and out of walls and tree trunks.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local World = require(script.Parent.WorldService)

local Footing = {}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
local refreshed = -1

-- Players and creatures are never ground or walls.
local function filter(): RaycastParams
	if os.clock() - refreshed > 0.5 then
		refreshed = os.clock()
		local skip: { Instance } = { World.Actors }
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(skip, player.Character)
			end
		end
		params.FilterDescendantsInstances = skip
	end
	return params
end

-- Height of the ground under a point, searching from `up` above it to `down` below.
function Footing.ground(position: Vector3, up: number, down: number): number?
	local hit = Workspace:Raycast(position + Vector3.new(0, up, 0), Vector3.new(0, -(up + down), 0), filter())
	return hit and hit.Position.Y
end

-- The direction to really walk when heading along `direction` from the feet: the same one,
-- or a slide along whatever is in the way, or nil when boxed in.
function Footing.steer(feet: Vector3, direction: Vector3, reach: number): Vector3?
	local from = feet + Vector3.new(0, 2.2, 0)
	for _ = 1, 2 do
		local hit = Workspace:Raycast(from, direction * reach, filter())
		if not hit or hit.Normal.Y > 0.5 then
			return direction
		end
		local normal = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
		if normal.Magnitude < 0.1 then
			return direction
		end
		normal = normal.Unit
		local slide = direction - normal * direction:Dot(normal)
		-- Head on: pick a side and go round.
		direction = if slide.Magnitude > 0.2 then slide.Unit else normal:Cross(Vector3.yAxis)
	end
	return nil
end

-- Turns a flat heading toward another by at most `limit` radians.
function Footing.turn(from: Vector3, to: Vector3, limit: number): Vector3
	local now = math.atan2(-from.X, -from.Z)
	local goal = math.atan2(-to.X, -to.Z)
	local delta = (goal - now + math.pi) % (2 * math.pi) - math.pi
	local yaw = now + math.clamp(delta, -limit, limit)
	return Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
end

return Footing
