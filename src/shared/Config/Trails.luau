-- The costume trails: one for each outfit, chosen by whatever you are wearing. Cosmetic only.
-- client/Visuals/Trails draws them.
local C = Color3.fromRGB
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local Trails = {}

-- Ids of the uploaded images in tools/trails. While one is missing, a ribbon is a plain
-- gradient and a particle uses the stock texture below. Keys: particle_<id>, ribbon_<id>.
Trails.Textures = {} :: { [string]: string }

-- ribbons: { height from the middle of the body, half thickness, sideways, colour, seconds,
-- how see-through at the start }
-- wave: how far the ribbons ripple up and down, in studs
-- particle: rate per second, size from and to, seconds, speed, fall (negative rises), glow
Trails.List = {
	rags = {
		name = "Dustbound",
		bareGround = true, -- dust has nothing to rise from on grass, so none is shown there
		wave = 0.12,
		ribbons = { { -1.6, 0.35, 0, C(206, 172, 132), 0.3, 0.72 } },
		particle = { texture = SMOKE, color = C(232, 204, 164), rate = 10, from = 0.9, to = 2, life = 0.7, speed = 0.9, fall = -0.6, glow = 0, clear = 0.2, height = -2.1 },
	},
	willow = {
		name = "Willow Wake",
		wave = 0.45,
		ribbons = { { 0.1, 0.45, -0.5, C(130, 190, 70), 0.55, 0.45 }, { -1.1, 0.3, 0.6, C(176, 214, 90), 0.45, 0.55 } },
		particle = { texture = SPARK, color = C(186, 220, 84), rate = 11, from = 0.75, to = 0.4, life = 1.3, speed = 1.2, fall = 1.2, glow = 0.4, height = -0.4 },
	},
	tidewater = {
		name = "Tidal Thread",
		wave = 0.5,
		ribbons = { { -0.1, 0.55, -0.4, C(40, 180, 220), 0.6, 0.3 }, { 0.35, 0.09, -0.4, C(232, 250, 255), 0.5, 0.2 }, { -1.3, 0.25, 0.6, C(70, 200, 235), 0.45, 0.5 } },
		particle = { texture = SPARK, color = C(110, 226, 255), rate = 13, from = 0.65, to = 0.2, life = 0.8, speed = 2.4, fall = 9, glow = 0.7, height = -0.6 },
	},
	emberguard = {
		name = "Ember Wake",
		wave = 0.3,
		ribbons = { { -0.2, 0.4, -0.45, C(255, 140, 30), 0.45, 0.25 }, { -1.0, 0.3, 0.55, C(220, 50, 30), 0.55, 0.3 }, { 0.6, 0.12, 0.3, C(255, 196, 80), 0.3, 0.3 } },
		particle = { texture = FIRE, color = C(255, 130, 40), rate = 16, from = 0.8, to = 0.1, life = 0.9, speed = 1.4, fall = -4, glow = 0.9, height = -1.2 },
	},
	starfall = {
		name = "Astral Drift",
		wave = 0.35,
		ribbons = { { 0, 0.55, -0.35, C(130, 80, 230), 0.75, 0.3 }, { -0.9, 0.22, 0.5, C(70, 210, 255), 0.7, 0.25 } },
		particle = { texture = SPARK, color = C(170, 224, 255), rate = 12, from = 0.9, to = 0.15, life = 1.4, speed = 0.7, fall = -0.3, glow = 1, height = -0.3 },
	},
	dawnfire = {
		name = "Dawn Ascension",
		wave = 0.45,
		ribbons = { { 0.3, 0.45, -0.5, C(255, 204, 80), 0.7, 0.3 }, { -0.7, 0.4, 0.45, C(255, 244, 214), 0.7, 0.3 }, { -1.3, 0.1, -0.2, C(190, 48, 58), 0.6, 0.2 } },
		particle = { texture = SPARK, color = C(255, 226, 130), rate = 14, from = 0.95, to = 0.12, life = 1.3, speed = 1.1, fall = -0.8, glow = 1, height = -0.2 },
	},
}

return Trails
