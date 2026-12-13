-- Builds mesh templates from the asset ids in Shared/Config/Models once per server, into
-- ReplicatedStorage.ArtKit so the client can use them too. Anything that fails to load is
-- simply missing, and the caller falls back to its part-built version.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config.Models)
local Pets = require(ReplicatedStorage.Shared.Config.PetModels)

local Models = {}
local folder: Folder

local function buildPart(info): MeshPart?
	local ok, part = pcall(function()
		return AssetService:CreateMeshPartAsync(Content.fromUri(info.mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	end)
	if not ok then
		warn(`[Models] mesh {info.mesh} failed: {part}`)
		return nil
	end
	part.TextureID = info.texture or ""
	-- Untextured meshes (bark and leaf clumps) take a colour and a material instead.
	if info.color then
		part.Color = info.color
	end
	part.Size = info.size
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = info.material or Enum.Material.SmoothPlastic
	-- Leaves are single sheets, so they must show from both sides.
	if info.doubleSided then
		local set, problem = pcall(function()
			part.DoubleSided = true
		end)
		if not set then
			warn(`[Models] leaves stay one-sided: {problem}`)
		end
	end
	return part
end

-- The pets' meshes, one template per species, kept apart by key for the client to joint up.
-- All are fetched at once, so the pets do not hold back the world.
local function loadPets(into: Folder, done: () -> ())
	for species, spec in Pets do
		local model = Instance.new("Model")
		model.Name = "pet_" .. species
		local wanted = {}
		for _, joint in spec.joints do
			for _, info in joint.meshes do
				table.insert(wanted, info)
			end
		end
		local left, complete = #wanted, true
		for _, info in wanted do
			task.spawn(function()
				local part = buildPart(info)
				if part then
					part.Name = info.key
					-- Plastic is matte; SmoothPlastic puts a shine on their fur.
					part.Material = if info.glow then Enum.Material.Neon else Enum.Material.Plastic
					part.Parent = model
				else
					complete = false
				end
				left -= 1
				if left == 0 then
					if complete then
						model.Parent = into
					end
					done()
				end
			end)
		end
	end
end

function Models.load()
	local old = ReplicatedStorage:FindFirstChild("ArtKit")
	if old then
		old:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "ArtKit"

	local pending = 0
	for name, spec in Config do
		pending += 1
		task.spawn(function()
			local model = Instance.new("Model")
			model.Name = name
			local complete = true
			local top = 0
			for _, info in spec.parts do
				local part = buildPart(info)
				if part then
					part.Name = info.name
					-- Templates stand on y = 0, centred on x/z.
					part.CFrame = CFrame.new(info.offset) * CFrame.fromOrientation(info.rotation.X, info.rotation.Y, info.rotation.Z)
					top = math.max(top, info.offset.Y + info.size.Y / 2)
					part.Parent = model
				else
					complete = false
				end
			end
			if complete and top > 0 then
				model:SetAttribute("Fit", spec.height / top) -- scale that reaches the target height
				model:SetAttribute("Yaw", spec.yaw)
				model.WorldPivot = CFrame.identity
				model.Parent = folder
			end
			pending -= 1
		end)
	end
	for _ in Pets do
		pending += 1
	end
	loadPets(folder, function()
		pending -= 1
	end)
	local started = os.clock()
	while pending > 0 and os.clock() - started < 20 do
		task.wait()
	end
	folder.Parent = ReplicatedStorage
	print(`[Models] {#folder:GetChildren()} mesh templates ready`)
end

-- A copy of a template with its feet at `cf`. Returns nil if that template is unavailable.
function Models.place(parent: Instance, name: string, cf: CFrame, scale: number?): Model?
	local template = folder and folder:FindFirstChild(name)
	if not template then
		return nil
	end
	local model = template:Clone() :: Model
	model:ScaleTo((template:GetAttribute("Fit") or 1) * (scale or 1))
	model:PivotTo(cf * CFrame.Angles(0, math.rad(template:GetAttribute("Yaw") or 0), 0))
	model.Parent = parent
	return model
end

return Models
