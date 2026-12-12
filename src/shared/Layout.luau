-- World coordinates. Ground level is H studs up so the place's Baseplate never fills a gap.
-- Town at the centre; Rain Trail west; Marker Road north; Old Bridge east.
local H = 40

local function at(x: number, y: number, z: number): Vector3
	return Vector3.new(x, H + y, z)
end

return {
	H = H,
	at = at,
	Spawn = at(0, 0, 4),
	Board = at(-9, 0, -14),
	Mira = at(-3, 0, -15),
	Rook = at(9, 0, -12),
	Nera = at(14, 0, 12),
	Den = at(-27, 0, 20),
	Rain = {
		Checkpoint = at(-46, 0, 0),
		FarCheckpoint = at(-112, 0, 0),
		Husk = at(-126, 0, 5),
		Lantern = at(-136, 0, -2),
		Socket = at(-103, 0, 0),
		Bounds = { -146, -103, -24, 24 },
	},
	Marker = {
		Checkpoint = at(0, 0, -46),
		FarCheckpoint = at(0, 0, -138),
		Ledge = at(-16, 0, -76),
		Beacon = at(14, 0, -68),
		Sign = at(0, 0, -168),
		NearBounds = { -26, 26, -77, -38 },
		FarBounds = { -26, 26, -176, -133 },
	},
	Warden = {
		Checkpoint = at(47, 0, 0),
		Orin = at(80, 0, 0),
		Socket = at(95, 0, -12),
		Far = at(162, 0, 0),
		Bounds = { 57, 96, -25, 25 },
		FarBounds = { 153, 190, -20, 20 },
	},
}
