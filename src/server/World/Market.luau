-- The two village shops: an open front with a counter, goods on show and a tiled roof.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local ShopConfig = require(Shared.Config.Shop)
local Kit = require(script.Parent.Kit)
local Build = require(script.Parent.Build)

local Market = {}

local C = Color3.fromRGB
local V = Vector3.new
local W, D, HEIGHT = 18, 12, 10
local WOOD, STONE = C(132, 94, 62), C(128, 124, 128)
local PLANK, METAL, NEON = Enum.Material.WoodPlanks, Enum.Material.Metal, Enum.Material.Neon

local STYLE = {
	smith = { wall = C(186, 172, 156), roof = C(120, 62, 52), sign = "THE ANVIL  •  SWORDS" },
	goods = { wall = C(226, 210, 176), roof = C(60, 110, 96), sign = "WICKREST GOODS" },
}

local function shop(parent: Instance, id: string): ProximityPrompt
	local style = STYLE[id]
	local spot = Layout.Shops[id]
	-- Local space: floor centre at the origin, the open front on -Z.
	local cf = CFrame.lookAt(spot.position, spot.position + spot.facing)
	local model = Instance.new("Model")
	model.Name = "Shop_" .. id

	local function p(offset: Vector3, size: Vector3, color: Color3, material: Enum.Material?, collide: boolean?): Part
		return Build.block(model, cf, offset, size, color, material, collide)
	end

	p(V(0, 0.15, 0), V(W + 1, 0.4, D + 1), STONE, Enum.Material.Cobblestone)
	p(V(0, 0.34, 0), V(W, 0.2, D), C(150, 112, 78), PLANK)
	p(V(0, HEIGHT / 2, D / 2), V(W, HEIGHT, 0.7), style.wall, Enum.Material.Plaster)
	for _, s in { -1, 1 } do
		p(V(s * W / 2, HEIGHT / 2, 0), V(0.7, HEIGHT, D), style.wall, Enum.Material.Plaster)
		p(V(s * (W / 2), HEIGHT / 2, -D / 2), V(1, HEIGHT, 1), Build.TIMBER, Enum.Material.Wood)
		local flank = cf * CFrame.new(s * (W / 2 + 0.35), 0, 0) * CFrame.Angles(0, -s * math.pi / 2, 0)
		Build.frame(model, flank, D, HEIGHT, 2)
		Build.plinth(model, flank, D)
		Build.window(model, flank * CFrame.new(0, 5.6, -0.1), 2.8, 3, style.roof)
		Build.wallLantern(model, cf * CFrame.new(s * (W / 2 - 0.2), 7, -D / 2 - 0.4))
	end
	local back = cf * CFrame.new(0, 0, D / 2 + 0.35) * CFrame.Angles(0, math.pi, 0)
	Build.frame(model, back, W, HEIGHT, 3)
	Build.plinth(model, back, W)
	Build.roof(model, cf, W, D, HEIGHT, 6, style.roof, Enum.Material.ClayRoofTiles, style.wall)
	Build.chimney(model, cf, V(W * 0.3, HEIGHT + 2, D * 0.2), 5.5)

	-- Name board and striped awning
	local board = Build.trim(model, cf * CFrame.new(0, HEIGHT - 0.4, -D / 2 - 0.55), V(13, 2, 0.35))
	Kit.sign(board, style.sign, Enum.NormalId.Front)
	for i = 0, 8 do
		Build.trim(model, cf * CFrame.new(-W / 2 + 1 + i * 2, HEIGHT - 2.4, -D / 2 - 1.9) * CFrame.Angles(math.rad(-22), 0, 0), V(2, 0.25, 3.6),
			if i % 2 == 0 then style.roof else C(236, 224, 196), Enum.Material.Fabric)
	end

	-- Counter across the front, with a way past at one end
	local counter = p(V(-1.5, 1.9, -D / 2 + 1.6), V(W - 5, 3, 1.6), WOOD, PLANK)
	p(V(-1.5, 3.55, -D / 2 + 1.6), V(W - 4.5, 0.3, 2.2), Build.TIMBER, Enum.Material.Wood)

	if id == "smith" then
		-- Swords on a rack along the back wall
		local looks = { C(214, 226, 240), C(150, 154, 164), C(160, 196, 255), C(255, 196, 110) }
		p(V(0, 5.4, D / 2 - 0.6), V(13, 0.4, 0.5), Build.TIMBER, Enum.Material.Wood, false)
		for i, color in looks do
			local x = -6 + i * 2.4
			p(V(x, 5.6, D / 2 - 0.85), V(0.5, 3.6, 0.14), color, if i == 4 then NEON else METAL, false)
			p(V(x, 7.5, D / 2 - 0.85), V(1.5, 0.3, 0.25), C(214, 172, 90), METAL, false)
			p(V(x, 8.1, D / 2 - 0.85), V(0.3, 0.9, 0.25), C(70, 44, 60), Enum.Material.Fabric, false)
		end
		-- Anvil, forge and a water barrel out on the cobbles
		p(V(W / 2 + 3, 1, -2), V(1.6, 2, 1.6), C(96, 70, 48), Enum.Material.Wood)
		p(V(W / 2 + 3, 2.4, -2), V(3.2, 0.8, 1.4), C(70, 70, 80), METAL)
		p(V(W / 2 + 3, 1.6, 3), V(4, 3.2, 3.4), STONE, Enum.Material.Brick)
		local coals = p(V(W / 2 + 3, 3.3, 3), V(2, 0.2, 1.6), C(214, 82, 34), NEON, false)
		local fire = Instance.new("Fire")
		fire.Size, fire.Heat = 3, 6
		fire.Parent = coals
		Kit.light(coals, C(255, 130, 50), 18, 1.4)
		p(V(W / 2 + 3, 5.6, 4.3), V(2.6, 4.4, 0.9), STONE, Enum.Material.Brick, false)
	else
		-- Shelves of bottles, sacks and crates
		local rng = Random.new(5)
		for shelf = 0, 2 do
			local y = 3 + shelf * 2.1
			p(V(0, y, D / 2 - 0.8), V(14, 0.3, 1.2), Build.TIMBER, Enum.Material.Wood, false)
			for i = -6, 6 do
				local bottle = Kit.part(model, {
					shape = Enum.PartType.Ball, size = Vector3.one * rng:NextNumber(0.6, 0.95), cf = cf * CFrame.new(i * 1.05, y + 0.55, D / 2 - 0.9),
					color = Color3.fromHSV(rng:NextNumber(), 0.55, 0.9), mat = Enum.Material.Glass, collide = false,
				})
				bottle.CanQuery = false
			end
		end
		for i, x in { -W / 2 - 2, -W / 2 - 4.4 } do
			p(V(x, 1.2, -2 + i), V(2.2, 2.4, 2.2), WOOD, PLANK)
			Kit.pillar(model, (cf * CFrame.new(x, 1.3, 2 + i)).Position, 2.6, 2, C(176, 148, 104), Enum.Material.Fabric)
		end
	end

	local prompt = Kit.prompt(counter, "Shop", ShopConfig.Shops[id].Name)
	prompt.MaxActivationDistance = 12
	model.Parent = parent
	return prompt
end

function Market.build(parent: Instance): { [string]: ProximityPrompt }
	local prompts = {}
	for _, id in ShopConfig.Order do
		prompts[id] = shop(parent, id)
	end
	return prompts
end

return Market
