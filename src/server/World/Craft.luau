-- Hand-built detail shared by the cottages and the shops: beams, separate stones and
-- overlapping slates. Every position is in the building's own space: ground at y = 0, front on -Z.
local Kit = require(script.Parent.Kit)

local Craft = {}

local V = Vector3.new
local CF, ANG = CFrame.new, CFrame.Angles

function Craft.new(model: Instance, cf: CFrame, seed: number)
	local rng = Random.new(seed)
	local craft = {
		rng = rng,
		-- Called with every detail part while set, e.g. to tag a roof so it can fade.
		onDetail = nil :: ((BasePart) -> ())?,
	}

	local function detail(part: BasePart)
		part.CanQuery = false
		part.CanTouch = false
		if craft.onDetail then
			craft.onDetail(part)
		end
	end

	function craft.pick(list: { Color3 }): Color3
		return list[rng:NextInteger(1, #list)]
	end
	function craft.jitter(amount: number): number
		return rng:NextNumber(-amount, amount)
	end

	-- Detail nobody collides with.
	function craft.deco(at: CFrame, size: Vector3, color: Color3, material: Enum.Material?, shadow: boolean?, shape: Enum.PartType?): Part
		local part = Kit.part(model, { size = size, cf = cf * at, color = color, mat = material or Enum.Material.Wood, shape = shape, collide = false, shadow = shadow == true })
		detail(part)
		return part
	end
	-- Something you can stand on or walk into.
	function craft.solid(at: CFrame, size: Vector3, color: Color3, material: Enum.Material?): Part
		return Kit.part(model, { size = size, cf = cf * at, color = color, mat = material })
	end
	function craft.wedge(at: CFrame, size: Vector3, color: Color3, material: Enum.Material?): WedgePart
		local part = Kit.wedge(model, { size = size, cf = cf * at, color = color, mat = material, collide = false, shadow = false })
		detail(part)
		return part
	end
	-- A squashed ball of any proportions.
	function craft.ball(at: CFrame, size: Vector3, color: Color3, material: Enum.Material?): Part
		local part = craft.deco(at, size, color, material or Enum.Material.SmoothPlastic)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		return part
	end
	-- An upright cylinder.
	function craft.post(at: CFrame, height: number, diameter: number, color: Color3, material: Enum.Material?): Part
		return craft.deco(at * ANG(0, 0, math.pi / 2), V(height, diameter, diameter), color, material, false, Enum.PartType.Cylinder)
	end
	-- A beam between two points lying in a plane whose normal is `normal`.
	function craft.bar(from: Vector3, to: Vector3, wide: number, deep: number, color: Color3, normal: Vector3?, material: Enum.Material?): Part
		local a, b = cf * from, cf * to
		local part = Kit.part(model, {
			size = V(wide, deep, (b - a).Magnitude),
			cf = CFrame.lookAt((a + b) / 2, b, cf:VectorToWorldSpace(normal or V(0, 0, 1))),
			color = color,
			mat = material or Enum.Material.Wood,
			collide = false,
			shadow = false,
		})
		detail(part)
		return part
	end
	-- An iron-framed lantern with crossed panes, hanging with its middle at `at`.
	function craft.lantern(at: CFrame, scale: number)
		local iron, metal = Color3.fromRGB(46, 42, 44), Enum.Material.Metal
		local function part(offset: Vector3, size: Vector3, color: Color3, material: Enum.Material?): Part
			return craft.deco(at * CF(offset * scale), size * scale, color, material)
		end
		local glass = part(V(0, 0, 0), V(1, 1.2, 1), Color3.fromRGB(198, 108, 38), Enum.Material.Neon)
		for _, x in { -0.54, 0.54 } do
			for _, z in { -0.54, 0.54 } do
				part(V(x, 0, z), V(0.16, 1.3, 0.16), iron, metal)
			end
		end
		for _, turn in { 0, math.pi / 2, math.pi, -math.pi / 2 } do
			for _, tilt in { 0.7, -0.7 } do
				craft.deco(at * ANG(0, turn, 0) * CF(0, 0, -0.53 * scale) * ANG(0, 0, tilt), V(0.08, 1.45, 0.05) * scale, iron, metal)
			end
		end
		part(V(0, 0.72, 0), V(1.45, 0.24, 1.45), iron, metal)
		part(V(0, 0.96, 0), V(0.95, 0.26, 0.95), iron, metal)
		part(V(0, 1.2, 0), V(0.4, 0.28, 0.4), iron, metal)
		part(V(0, -0.7, 0), V(1.25, 0.22, 1.25), iron, metal)
		part(V(0, -0.94, 0), V(0.5, 0.26, 0.5), iron, metal)
		Kit.light(glass, Color3.fromRGB(255, 176, 88), 13, 0.8)
	end

	-- A cut stone with its corners knocked off.
	function craft.stone(at: CFrame, w: number, h: number, d: number, color: Color3, material: Enum.Material?)
		craft.deco(at, V(w, math.max(0.1, h - 0.26), d), color, material or Enum.Material.Slate)
		craft.deco(at, V(math.max(0.2, w - 0.36), h, d - 0.06), color, material or Enum.Material.Slate)
	end
	-- Overlapping slates on a slope whose eave is at local Z = down * length / 2.
	function craft.slates(slope: CFrame, x0: number, x1: number, length: number, down: number, exposure: number, width: number, colors: { Color3 }, each: ((BasePart) -> ())?)
		local rows = math.ceil(length / exposure - 0.25)
		for row = 0, rows - 1 do
			local z = down * (length / 2 - exposure * row - exposure / 2)
			local x = x0 - (row % 2) * width / 2
			while x < x1 - 0.1 do
				local w = width * rng:NextNumber(0.85, 1.15)
				local from, to = math.max(x, x0), math.min(x + w, x1)
				if to - from > 0.35 then
					local tile = craft.deco(slope * CF((from + to) / 2, 0.5 + craft.jitter(0.035), z) * ANG(-down * 0.11, craft.jitter(0.03), craft.jitter(0.012)),
						V(to - from - 0.07, 0.2, exposure + 0.4), craft.pick(colors), Enum.Material.Slate)
					if each then
						each(tile)
					end
				end
				x += w
			end
		end
	end

	return craft
end

return Craft
