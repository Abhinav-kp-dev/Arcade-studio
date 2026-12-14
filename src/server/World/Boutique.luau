-- Silk & Spark, the outfit boutique: a raised open pavilion with a curved roof, curtains,
-- paper lanterns and the outfits worn by mannequins. Local space: ground at y = 0, front on -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared.Layout)
local OutfitModels = require(Shared.OutfitModels)
local Craft = require(script.Parent.Craft)
local Kit = require(script.Parent.Kit)
local Scenery = require(script.Parent.Scenery)

local Boutique = {}

local C = Color3.fromRGB
local V = Vector3.new
local CF, ANG = CFrame.new, CFrame.Angles
local MAT = Enum.Material

local LACQUER, DARK = C(168, 46, 50), C(58, 40, 44)
local TILE, TILE_LIGHT = C(74, 62, 104), C(96, 82, 132)
local GOLD, PAPER, PLANK = C(226, 178, 84), C(246, 238, 220), C(150, 108, 74)

function Boutique.build(parent: Instance): ProximityPrompt
	local spot = Layout.Shops.boutique
	local cf = CFrame.lookAt(spot.position, spot.position + spot.facing)
	local model = Instance.new("Model")
	model.Name = "Shop_boutique"
	local craft = Craft.new(model, cf, 41)
	local deco, solid, ball, post = craft.deco, craft.solid, craft.ball, craft.post

	-- stone footing, plank deck and a step up
	solid(CF(0, 0.5, 0), V(22, 1, 15), C(126, 118, 128), MAT.Cobblestone)
	for i = 0, 10 do
		deco(CF(-10 + i * 2, 1.02, 0), V(1.92, 0.12, 14.6), PLANK:Lerp(DARK, (i % 3) * 0.08), MAT.WoodPlanks)
	end
	solid(CF(0, 0.25, -8.3), V(9, 0.5, 1.8), C(148, 140, 150), MAT.Slate)
	deco(CF(0, 1.1, -0.5), V(6, 0.06, 10), LACQUER, MAT.Fabric)

	-- pillars and the beams across them
	for _, x in { -10.2, 10.2 } do
		for _, z in { -6.6, 6.6 } do
			post(CF(x, 5.6, z), 9, 0.8, LACQUER, MAT.Wood)
			post(CF(x, 1.35, z), 0.5, 1.4, C(110, 104, 116), MAT.Slate)
			post(CF(x, 9.7, z), 0.3, 1.1, GOLD, MAT.Metal)
		end
	end
	for _, z in { -6.6, 6.6 } do
		solid(CF(0, 10.1, z), V(22.6, 0.7, 0.7), LACQUER, MAT.Wood)
	end
	for _, x in { -10.2, 10.2 } do
		solid(CF(x, 10.1, 0), V(0.7, 0.7, 14), LACQUER, MAT.Wood)
		-- a low rail down each side
		solid(CF(x, 2.6, 2.4), V(0.35, 0.35, 8.2), DARK, MAT.Wood)
		for _, z in { -1.4, 1.2, 3.8 } do
			deco(CF(x, 1.8, z), V(0.3, 1.5, 0.3), DARK, MAT.Wood)
		end
	end

	-- the curved roof: three slopes a side, steeper toward the ridge
	local profile = { { 9.6, 10.3 }, { 6.4, 11.1 }, { 3.2, 12.6 }, { 0, 14.8 } }
	for _, side in { -1, 1 } do
		for i = 1, #profile - 1 do
			local from, to = profile[i], profile[i + 1]
			local a, b = V(0, from[2], side * from[1]), V(0, to[2], side * to[1])
			local run = CFrame.lookAt((a + b) / 2, b)
			local length = (b - a).Magnitude + 0.15
			local width = 25 - (i - 1) * 0.8
			deco(run, V(width, 0.42, length), if i % 2 == 0 then TILE_LIGHT else TILE, MAT.Slate, true)
			for k = -5, 5 do
				deco(run * CF(k * width / 11, 0.28, 0), V(0.34, 0.2, length), TILE:Lerp(DARK, 0.35), MAT.Slate)
			end
		end
		-- the gold-tipped corners flick upward
		for _, x in { -12.4, 12.4 } do
			deco(CF(x, 10.75, side * 9.6) * ANG(side * 0.45, 0, x / 12.4 * 0.35), V(0.7, 0.4, 2), TILE, MAT.Slate)
			ball(CF(x * 1.02, 11.25, side * 10.4), V(0.55, 0.55, 0.55), GOLD, MAT.Metal)
		end
	end
	deco(CF(0, 15.05, 0), V(23.4, 0.6, 0.9), GOLD, MAT.Metal)
	for _, x in { -11.9, 11.9 } do
		ball(CF(x, 15.25, 0), V(1.2, 1.2, 1.2), GOLD, MAT.Metal)
		-- gable boards close the ends
		deco(CF(x * 0.93, 11.3, 0), V(0.3, 1.9, 11), PAPER, MAT.SmoothPlastic)
		deco(CF(x * 0.93, 12.9, 0), V(0.3, 1.5, 5.6), PAPER, MAT.SmoothPlastic)
	end

	-- the back wall of paper screens
	deco(CF(0, 5.2, 6.75), V(20, 8.4, 0.2), PAPER, MAT.SmoothPlastic)
	for x = -10, 10, 2.5 do
		deco(CF(x, 5.2, 6.58), V(0.22, 8.4, 0.14), DARK, MAT.Wood)
	end
	for y = 1.2, 9.4, 2.05 do
		deco(CF(0, y, 6.58), V(20, 0.2, 0.14), DARK, MAT.Wood)
	end
	solid(CF(0, 5.2, 6.95), V(20.4, 9, 0.3), DARK, MAT.Wood)

	-- curtains over the front, and the sign
	for i = -4, 4 do
		deco(CF(i * 2.2, 9.1 - (i % 2) * 0.12, -6.75), V(2.05, 1.35, 0.16), if i % 2 == 0 then LACQUER else C(188, 62, 66), MAT.Fabric)
		deco(CF(i * 2.2, 9.1 - (i % 2) * 0.12, -6.86) * ANG(0, 0, math.pi / 4), V(0.45, 0.45, 0.06), GOLD, MAT.Metal)
	end
	-- the name stands on the front eave, where it shows from the road
	local board = deco(CF(0, 11.45, -9.5), V(10.6, 1.8, 0.35), DARK, MAT.WoodPlanks)
	Kit.sign(board, "SILK & SPARK", Enum.NormalId.Front)
	for _, x in { -5.5, 5.5 } do
		deco(CF(x, 11.45, -9.55), V(0.45, 2.2, 0.5), GOLD, MAT.Metal)
	end

	-- paper lanterns at the front corners
	for _, x in { -8.6, 8.6 } do
		deco(CF(x, 9.55, -7.1), V(0.1, 0.5, 0.1), DARK, MAT.Fabric)
		Scenery.paperLantern(model, cf * CF(x, 8, -7.1), 1.15)
	end
	local lamp = deco(CF(0, 9.4, 0), V(0.6, 0.6, 0.6), C(255, 214, 160), MAT.Neon, false, Enum.PartType.Ball)
	Kit.light(lamp, C(255, 204, 150), 26, 1.1)

	-- the counter
	local counter = solid(CF(0, 2.3, -3.6), V(7.6, 2.4, 1.5), C(116, 78, 58), MAT.WoodPlanks)
	deco(CF(0, 3.56, -3.6), V(8, 0.18, 1.8), DARK, MAT.Wood)
	deco(CF(0, 3.68, -3.6), V(2.4, 0.08, 1.9), C(86, 108, 176), MAT.Fabric)
	deco(CF(0, 2.3, -4.4), V(1.1, 1.1, 0.1), GOLD, MAT.Metal)
	-- bolts of cloth and a sewing basket on it
	local cloths = { C(104, 164, 96), C(62, 160, 178), C(196, 70, 80), C(112, 92, 200) }
	for i, color in cloths do
		local x = -3.1 + (i - 1) * 0.55
		deco(CF(x, 3.9, -3.4) * ANG(0, math.pi / 2, 0), V(1.3, 0.45, 0.45), color, MAT.Fabric, false, Enum.PartType.Cylinder)
	end
	deco(CF(2.7, 3.95, -3.6), V(1.2, 0.55, 0.9), C(176, 134, 82), MAT.WoodPlanks)
	for i, color in cloths do
		ball(CF(2.35 + (i % 2) * 0.55, 4.3, -3.8 + math.floor((i - 1) / 2) * 0.4), V(0.42, 0.42, 0.42), color, MAT.Fabric)
	end

	-- blossom in tall jars by the step
	for _, x in { -9.2, 9.2 } do
		post(CF(x, 2, -5.6), 1.9, 1.2, C(70, 104, 150), MAT.Glass)
		for k = 0, 4 do
			local lean = (k - 2) * 0.28
			local twig = CF(x, 2.9, -5.6) * ANG(0, k * 1.3, lean)
			deco(twig * CF(0, 1, 0), V(0.12, 2, 0.12), C(100, 70, 60), MAT.Wood)
			for j = 1, 3 do
				ball(twig * CF((j % 2) * 0.3 - 0.15, 0.6 + j * 0.45, 0), V(0.55, 0.55, 0.55), if j % 2 == 0 then C(255, 204, 222) else C(244, 164, 192), MAT.SmoothPlastic)
			end
		end
	end

	-- the outfits on show, the finest in the middle
	local show = { { "willow", -7.6, 2.8, 0 }, { "tidewater", -3.9, 4, 0 }, { "dawnfire", 0, 4.6, 0.9 }, { "starfall", 3.9, 4, 0 }, { "emberguard", 7.6, 2.8, 0 } }
	for _, v in show do
		local id, x, z, lift = v[1], v[2] :: number, v[3] :: number, v[4] :: number
		post(CF(x, 1.35 + lift / 2, z), 0.6 + lift, 2.6, DARK, MAT.Wood)
		post(CF(x, 1.7 + lift, z), 0.14, 2.8, GOLD, MAT.Metal)
		local stand = Instance.new("Model")
		stand.Name = "Mannequin_" .. id
		stand.Parent = model
		local body = OutfitModels.mannequin(cf * CF(x, 1.75 + lift, z), stand)
		OutfitModels.dress(id, body, stand, false)
	end

	local prompt = Kit.prompt(counter, "Outfits", "Silk & Spark")
	prompt.MaxActivationDistance = 12
	model.Parent = parent
	return prompt
end

return Boutique
