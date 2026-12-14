-- Makes outfits move. Each hanging piece (a weld named "Sway") is a damped spring: it streams
-- back as you run, swings out on turns, lifts as you fall and settles when you land. Wings of
-- light ("Flap") beat. Armour has no such weld, so it stays rigid.
-- Every client moves what it sees; nothing here is sent anywhere.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Cloth = {}

Cloth.Config = {
	stiffness = 70, -- pull back to rest; heavier cloth is pulled less (stiffness / Heavy)
	damping = 9, -- how quickly a swing dies; lower is bouncier
	wind = 0.05, -- idle stir, in radians
	strength = 1, -- how much running, turning and falling move the cloth
	drag = 0.62, -- backward lean at a full run
	lift = 0.5, -- outward lift in a fall
	turn = 0.09, -- sideways swing for each radian a second of turning
	-- how far a piece may go, in radians: pitch is positive backwards, roll positive outwards
	back = { -0.12, 1.15 }, -- a piece behind the body
	front = { -0.85, 0.1 }, -- a piece in front: the legs stop it going back
	side = { -0.3, 0.35 }, -- pitch of a piece at the hip
	roll = { -0.08, 0.55 }, -- outward roll of a piece at the hip
	sway = 0.22, -- sideways roll of a piece in front or behind
}

local NEAR, FAR = 70, 140 -- updated every frame, every third frame, not at all
local STEP = 1 / 120

local welds: { [Weld]: any } = {} -- each moving weld and its spring

local function watch(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not root then
		return
	end
	local function add(d: Instance)
		if d:IsA("Weld") and (d.Name == "Sway" or d.Name == "Flap") then
			welds[d] = { root = root, pitch = 0, roll = 0, vp = 0, vr = 0, owed = 0 }
		end
	end
	character.DescendantAdded:Connect(add)
	for _, d in character:GetDescendants() do
		add(d)
	end
end

-- One spring, stepped in small fixed slices so it behaves the same at any frame rate.
local function spring(at: number, speed: number, goal: number, k: number, d: number, dt: number, low: number, high: number): (number, number)
	while dt > 0 do
		local h = math.min(dt, STEP)
		dt -= h
		speed += (k * (goal - at) - d * speed) * h
		at += speed * h
		if at < low then
			at, speed = low, math.max(speed, 0)
		elseif at > high then
			at, speed = high, math.min(speed, 0)
		end
	end
	return at, speed
end

-- How the body is moving, in its own directions.
local function motion(root: BasePart): any
	local v = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
	return {
		forward = math.clamp(-v.Z / 26, -0.5, 1.3),
		right = math.clamp(v.X / 26, -1, 1),
		fall = math.clamp(-v.Y / 60, -0.4, 1),
		turn = math.clamp(root.AssemblyAngularVelocity.Y, -8, 8),
		run = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 26, 0, 1.3),
	}
end

local function move(weld: Weld, state: any, body: any, now: number, dt: number)
	local base = weld:GetAttribute("Base") :: CFrame?
	local hinge = weld:GetAttribute("Hinge") :: CFrame?
	if not base or not hinge then
		return
	end
	local config = Cloth.Config
	local phase = (weld:GetAttribute("Phase") or 0) :: number
	local amount = (weld:GetAttribute("Amount") or 1) :: number
	if weld.Name == "Flap" then
		local beat = math.sin(now * (3 + body.run * 6) - phase * 3)
		local turn = CFrame.Angles(0, amount * (beat * (0.16 + body.run * 0.18) - body.run * 0.25), 0)
		weld.C0 = hinge * turn * hinge:Inverse() * base
		return
	end
	-- Side: 1 hangs behind, -1 in front, 0 at a hip. Older pieces say it with the sign of Amount.
	local side = (weld:GetAttribute("Side") or (if amount < 0 then -1 else 1)) :: number
	local heavy = math.max((weld:GetAttribute("Heavy") or 1) :: number, 0.25)
	local give = math.abs(amount) * config.strength
	local k = config.stiffness / heavy
	local d = config.damping / math.sqrt(heavy)
	local stir = math.sin(now * (2.2 + body.run * 7) + phase) * config.wind * (1 + body.run * 2)
	local lift = math.max(body.fall, 0) * config.lift

	local x = hinge.Position.X
	local outward = if x >= 0 then 1 else -1
	local pitch = body.forward * config.drag
	local roll = -body.right * 0.25 + body.turn * config.turn
	local limits, low, high
	if side > 0 then
		pitch += lift
		limits = config.back
	elseif side < 0 then
		pitch = pitch * 0.5 - lift
		limits = config.front
	else
		limits = config.side
		roll = roll * outward + lift + math.abs(body.forward) * 0.1
	end
	if side == 0 then
		low, high = config.roll[1], config.roll[2]
	else
		low, high = -config.sway, config.sway
	end
	state.pitch, state.vp = spring(state.pitch, state.vp, (pitch + stir) * give, k, d, dt, limits[1], limits[2])
	state.roll, state.vr = spring(state.roll, state.vr, roll * give, k, d, dt, low, high)
	-- A piece at the hip rolls outwards, whichever hip that is.
	local lean = if side == 0 then state.roll * outward else state.roll
	weld.C0 = hinge * CFrame.Angles(-state.pitch, 0, lean) * hinge:Inverse() * base
end

function Cloth.start()
	local function joined(player: Player)
		player.CharacterAdded:Connect(watch)
		if player.Character then
			task.spawn(watch, player.Character)
		end
	end
	Players.PlayerAdded:Connect(joined)
	for _, player in Players:GetPlayers() do
		joined(player)
	end

	local frame = 0
	RunService.RenderStepped:Connect(function(dt)
		frame += 1
		local now = os.clock()
		local camera = Workspace.CurrentCamera
		local eye = camera.CFrame.Position
		local bodies: { [BasePart]: any } = {}
		for weld, state in welds do
			-- Changing clothes or coming back to life takes the old welds away.
			if not weld:IsDescendantOf(Workspace) then
				welds[weld] = nil
				continue
			end
			local root = state.root :: BasePart
			local body = bodies[root]
			if body == nil then
				local far = (root.Position - eye).Magnitude
				local _, seen = camera:WorldToViewportPoint(root.Position)
				if far > FAR or (not seen and far > 20) then
					body = false
				else
					body = motion(root)
					body.every = if far > NEAR then 3 else 1
				end
				bodies[root] = body
			end
			if not body then
				state.owed = 0
				continue
			end
			state.owed = math.min(state.owed + dt, 0.1)
			if frame % body.every ~= 0 then
				continue
			end
			move(weld, state, body, now, state.owed)
			state.owed = 0
		end
	end)
end

return Cloth
