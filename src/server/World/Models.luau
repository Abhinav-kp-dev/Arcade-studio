-- Builds mesh templates from the asset ids in Shared/Config/Models once per server, into
-- ReplicatedStorage.ArtKit so the client can use them too. Anything that fails to load is
-- simply missing, and the caller falls back to its part-built version.
local AssetService = game:GetService("AssetService")
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config.Models)
local Pets = require(ReplicatedStorage.Shared.Config.PetModels)
local Outfits = require(ReplicatedStorage.Shared.Config.OutfitMeshes)
local Crypt = require(ReplicatedStorage.Shared.Config.CryptMeshes)
local Props = require(ReplicatedStorage.Shared.Config.PropMeshes)

local Models = {}
local folder: Folder

local function buildPart(info, material: Enum.Material?): MeshPart?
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
	part.Material = material or info.material or Enum.Material.SmoothPlastic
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

-- The outfits' meshes, one template per outfit, for OutfitModels to copy onto a body. An
-- outfit with a mesh that fails to load is left out, so it is never half worn.
local function loadOutfits(into: Folder, done: () -> ())
	local waiting = 1
	local function finished()
		waiting -= 1
		if waiting == 0 then
			done()
		end
	end
	for id, meshes in Outfits do
		waiting += 1
		local model = Instance.new("Model")
		model.Name = "outfit_" .. id
		local left, complete = #meshes, true
		for _, info in meshes do
			task.spawn(function()
				-- an outfit names its material as a word, set below
				local part = buildPart(info, Enum.Material.Fabric)
				if part then
					part.Name = info.key
					if info.color then
						part.Material = Enum.Material.Neon
					elseif info.material == "Metal" then
						part.Material = Enum.Material.Metal
						part.Reflectance = 0.06
					end
					part.Massless = true
					part.CastShadow = false
					part.Parent = model
				else
					complete = false
				end
				left -= 1
				if left == 0 then
					if complete then
						model.Parent = into
					end
					finished()
				end
			end)
		end
	end
	finished()
end

-- The crypt's sculpted models. A game script cannot set PBR maps itself, so each is loaded
-- whole (our own uploads), which brings its SurfaceAppearances with it.
-- Puts one crypt model together from its asset, mesh by mesh. Nil if a mesh is missing.
-- How far a part reaches along the model's own axes.
local function reach(part: BasePart): Vector3
	local turned = part.CFrame.Rotation * part.Size
	return Vector3.new(math.abs(turned.X), math.abs(turned.Y), math.abs(turned.Z))
end

-- A sculpted model (crypt piece or town prop) as a template: its meshes sized and placed as the
-- manifest says.
local function assembleSculpt(label: string, spec: any, asset: Instance): Model?
	local parts: { BasePart } = {}
	for _, d in asset:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	local model = Instance.new("Model")
	model.Name = label
	local listed: { [string]: boolean } = {}
	for _, info in spec.meshes do
		listed[info.name] = true
	end
	for _, info in spec.meshes do
		-- The importer splits a mesh that has several materials (the glowing eyes, say) into
		-- "name", "name2", "name3"... They are placed together, as the one mesh they were. A numbered
		-- name the manifest lists for itself (the Stalker's "tail2") is a mesh of its own.
		local pieces: { BasePart } = {}
		local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
		for _, part in parts do
			local split = not listed[part.Name] and string.match(part.Name, "^" .. info.name .. "%d+$") ~= nil
			if part.Name == info.name or split then
				table.insert(pieces, part)
				local half = reach(part) / 2
				low, high = low:Min(part.Position - half), high:Max(part.Position + half)
			end
		end
		if #pieces == 0 then
			warn(`[Models] {label} has no mesh {info.name}`)
			model:Destroy()
			return nil
		end
		-- the manifest's size and place win, whatever scale the importer used
		local middle = (low + high) / 2
		local scale = info.size / (high - low):Max(Vector3.one * 0.001)
		for _, part in pieces do
			local turn = part.CFrame.Rotation -- keep any turn the importer put on the part itself
			local along = turn:Inverse() * scale
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Size *= Vector3.new(math.abs(along.X), math.abs(along.Y), math.abs(along.Z))
			part.CFrame = CFrame.new(info.center + (part.Position - middle) * scale) * turn
			if info.glow then
				for _, child in part:GetChildren() do
					if child:IsA("SurfaceAppearance") then
						child:Destroy()
					end
				end
				if part:IsA("MeshPart") then
					part.TextureID = ""
				end
				part.Material = Enum.Material.Neon
				part.Color = info.glow
			else
				part.Color = Color3.new(1, 1, 1)
				part.Material = Enum.Material.SmoothPlastic
			end
			part.Parent = model
		end
	end
	model.WorldPivot = CFrame.identity
	return model
end
local function loadSculpted(config: any, prefix: string, imported: string, into: Folder, done: () -> ())
	-- A model brought in with Studio's 3D Importer and left in ServerStorage (CryptImports or
	-- PropImports), named after the piece, is used ahead of an asset id.
	local imports = game:GetService("ServerStorage"):FindFirstChild(imported)
	for name, spec in config do
		task.spawn(function()
			-- whatever goes wrong with one, the rest load and the game does not wait on it
			local ok, problem = pcall(function()
				local own = imports and imports:FindFirstChild(name)
				local asset: Instance
				if own then
					asset = own:Clone()
				elseif spec.asset then
					asset = InsertService:LoadAsset(spec.asset)
				else
					return -- not brought in yet: the part-built version stands
				end
				local model = assembleSculpt(prefix .. name, spec, asset)
				if model then
					model.Parent = into
				end
				asset:Destroy()
			end)
			if not ok then
				warn(`[Models] {prefix}{name} failed: {problem}`)
			end
			done()
		end)
	end
end

local cryptLeft = 0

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
	pending += 1
	loadOutfits(folder, function()
		pending -= 1
	end)
	for _ in Props do
		pending += 1
	end
	loadSculpted(Props, "prop_", "PropImports", folder, function()
		pending -= 1
	end)
	local started = os.clock()
	while pending > 0 and os.clock() - started < 20 do
		task.wait()
	end
	folder.Parent = ReplicatedStorage
	print(`[Models] {#folder:GetChildren()} mesh templates ready`)

	-- The crypt's models load afterwards, so the town never waits for a dungeon. Whoever builds
	-- the crypt calls Models.awaitCrypt first.
	cryptLeft = 0
	for _ in Crypt do
		cryptLeft += 1
	end
	loadSculpted(Crypt, "crypt_", "CryptImports", folder, function()
		cryptLeft -= 1
		if cryptLeft == 0 then
			print("[Models] crypt templates ready")
		end
	end)
end

-- Waits for the crypt's models to arrive, for at most `limit` seconds. Anything still missing
-- after that is drawn part-built.
function Models.awaitCrypt(limit: number)
	local started = os.clock()
	while cryptLeft > 0 and os.clock() - started < limit do
		task.wait()
	end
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
