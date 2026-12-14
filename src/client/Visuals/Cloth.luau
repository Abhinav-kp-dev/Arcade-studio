-- Makes outfits move: coat tails and capes stream out as you run, and wings of light beat.
-- Every client moves what it sees; nothing here is sent anywhere.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Cloth = {}

local RANGE = 140 -- beyond this nobody can tell

local welds: { [Weld]: BasePart } = {} -- each moving weld and the body's root

local function watch(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not root then
		return
	end
	local function add(d: Instance)
		if d:IsA("Weld") and (d.Name == "Sway" or d.Name == "Flap") then
			welds[d] = root
		end
	end
	character.DescendantAdded:Connect(add)
	for _, d in character:GetDescendants() do
		add(d)
	end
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

	local speeds: { [BasePart]: number } = {}
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		local eye = Workspace.CurrentCamera.CFrame.Position
		local seen: { [BasePart]: boolean } = {}
		for weld, root in welds do
			if not weld:IsDescendantOf(Workspace) then
				welds[weld] = nil
				continue
			end
			if (root.Position - eye).Magnitude > RANGE then
				continue
			end
			if not seen[root] then
				seen[root] = true
				local v = root.AssemblyLinearVelocity
				local run = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 26, 0, 1.3)
				local lift = math.clamp(-v.Y / 60, 0, 0.8) -- falling also lifts the cloth
				speeds[root] = (speeds[root] or 0) + (math.max(run, lift) - (speeds[root] or 0)) * math.min(1, dt * 8)
			end
			local speed = speeds[root] or 0
			local base = weld:GetAttribute("Base") :: CFrame?
			local hinge = weld:GetAttribute("Hinge") :: CFrame?
			if not base or not hinge then
				continue
			end
			local phase = (weld:GetAttribute("Phase") or 0) :: number
			local amount = (weld:GetAttribute("Amount") or 1) :: number
			local turn
			if weld.Name == "Flap" then
				local beat = math.sin(now * (3 + speed * 6) - phase * 3)
				turn = CFrame.Angles(0, amount * (beat * (0.16 + speed * 0.18) - speed * 0.25), 0)
			else
				local flutter = math.sin(now * (3 + speed * 9) + phase) * (0.04 + speed * 0.12)
				turn = CFrame.Angles(-(speed * 0.75 + flutter) * amount, 0, 0)
			end
			weld.C0 = hinge * turn * hinge:Inverse() * base
		end
	end)
end

return Cloth
