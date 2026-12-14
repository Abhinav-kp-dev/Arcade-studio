-- How each sword is swung. Every sword names three moves in Config/Swords, one for each blow of
-- its combo, and each move is a short run of key poses for the arm, torso and whole body. How
-- long a move lasts and when it strikes are in Config/Swords, shared with the server.
--
-- Angles are radians. r = sword shoulder, re = elbow bend, rw = wrist, l = other shoulder,
-- w = waist, body = whole-body turn, up = lift off the ground, fwd = lunge.
-- On the shoulder, x raises the arm forward (1.55 is level, 3 is overhead) and y sweeps it
-- across the body.
local Swings = {}

local PI = math.pi

type Pose = { [string]: any }
type Key = { number | Pose }
export type Move = { keys: { Key } }

local function v(x: number, y: number?, z: number?): { number }
	return { x, y or 0, z or 0 }
end

-- The blade laid out along the arm, for reach.
local OUT = v(-1.2)

local moves: { [string]: Move } = {}

moves.slashR = { keys = {
	{ 0, { r = v(1.55, -1.5), re = 0.25, rw = OUT, w = v(0, -0.65) } },
	{ 0.25, { r = v(1.6, -1.7), re = 0.35, rw = OUT, w = v(0, -0.75) } },
	{ 0.65, { r = v(1.5, 1.2), re = 0.1, rw = OUT, w = v(0, 0.6) } },
	{ 1, { r = v(1.35, 1.35), re = 0.2, rw = OUT, w = v(0, 0.5) } },
} }

moves.slashL = { keys = {
	{ 0, { r = v(1.55, 1.3), re = 0.5, rw = OUT, w = v(0, 0.65) } },
	{ 0.25, { r = v(1.6, 1.5), re = 0.6, rw = OUT, w = v(0, 0.75) } },
	{ 0.65, { r = v(1.5, -1.35), re = 0.05, rw = OUT, w = v(0, -0.6) } },
	{ 1, { r = v(1.35, -1.5), re = 0.15, rw = OUT, w = v(0, -0.5) } },
} }

moves.chop = { keys = {
	{ 0, { r = v(2.6), re = 0.6, rw = v(-0.3), w = v(0.15) } },
	{ 0.3, { r = v(3.05), re = 0.8, rw = v(-0.1), w = v(0.3) } },
	{ 0.6, { r = v(0.75), re = 0.05, rw = v(-0.6), w = v(-0.45) } },
	{ 1, { r = v(0.55), re = 0.2, rw = v(-0.55), w = v(-0.35) } },
} }

moves.diagDown = { keys = {
	{ 0, { r = v(2.55, -0.9), re = 0.5, rw = v(-0.8), w = v(0.1, -0.55) } },
	{ 0.25, { r = v(2.75, -1.05), re = 0.6, rw = v(-0.7), w = v(0.15, -0.65) } },
	{ 0.65, { r = v(0.75, 0.95), re = 0.1, rw = v(-0.75, 0), w = v(-0.3, 0.55) } },
	{ 1, { r = v(0.65, 1.05), re = 0.2, rw = v(-0.7), w = v(-0.25, 0.45) } },
} }

moves.diagUp = { keys = {
	{ 0, { r = v(0.6, 0.9), re = 0.2, rw = v(-0.6), w = v(-0.25, 0.55) } },
	{ 0.25, { r = v(0.45, 1.05), re = 0.3, rw = v(-0.45), w = v(-0.3, 0.65) } },
	{ 0.65, { r = v(2.45, -0.95), re = 0.15, rw = v(-0.8), w = v(0.15, -0.55) } },
	{ 1, { r = v(2.55, -1.05), re = 0.3, rw = v(-0.8), w = v(0.1, -0.45) } },
} }

moves.thrust = { keys = {
	{ 0, { r = v(0.8, -0.2), re = 1.5, rw = v(-1.55), w = v(0, -0.5) } },
	{ 0.28, { r = v(0.55, -0.25), re = 1.8, rw = v(-1.55), w = v(0.05, -0.75), fwd = -0.3 } },
	{ 0.55, { r = v(1.55, 0.1), re = 0, rw = v(-1.55), w = v(-0.2, 0.35), fwd = 1.1 } },
	{ 1, { r = v(1.5, 0.1), re = 0.15, rw = v(-1.5), w = v(-0.15, 0.3), fwd = 0.7 } },
} }

moves.doubleThrust = { keys = {
	{ 0, { r = v(0.7, -0.2), re = 1.6, rw = v(-1.55), w = v(0, -0.55) } },
	{ 0.28, { r = v(1.55, 0.15), re = 0, rw = v(-1.55), w = v(-0.15, 0.3), fwd = 0.7 } },
	{ 0.48, { r = v(0.8, -0.2), re = 1.6, rw = v(-1.55), w = v(0, -0.5), fwd = 0.2 } },
	{ 0.72, { r = v(1.75, 0), re = 0, rw = v(-1.55), w = v(-0.25, 0.4), fwd = 1.3 } },
	{ 1, { r = v(1.65, 0), re = 0.1, rw = v(-1.5), w = v(-0.2, 0.3), fwd = 0.9 } },
} }

moves.backhand = { keys = {
	{ 0, { r = v(1.35, 1.7), re = 1.2, rw = v(-1.1, 0, -1.2), w = v(0, 0.75) } },
	{ 0.3, { r = v(1.45, 1.9), re = 1.35, rw = v(-1.1, 0, -1.3), w = v(0, 0.9) } },
	{ 0.62, { r = v(1.55, -1.2, 0.3), re = 0, rw = v(-1.2, 0, -1.2), w = v(0, -0.65) } },
	{ 1, { r = v(1.45, -1.35, 0.3), re = 0.1, rw = v(-1.2, 0, -0.8), w = v(0, -0.55) } },
} }

moves.uppercut = { keys = {
	{ 0, { r = v(0.35, 0.35), re = 0.3, rw = v(-0.3), w = v(-0.45, 0.35), up = -0.2 } },
	{ 0.28, { r = v(0.1, 0.5), re = 0.4, rw = v(0.1), w = v(-0.55, 0.45), up = -0.3 } },
	{ 0.62, { r = v(2.95, -0.35), re = 0.1, rw = v(-0.6), w = v(0.3, -0.3), up = 0.7 } },
	{ 1, { r = v(2.8, -0.4), re = 0.3, rw = v(-0.6), w = v(0.2, -0.2), up = 0 } },
} }

moves.flourish = { keys = {
	{ 0, { r = v(1.5, 0), re = 0.4, rw = v(-1.2, 0, 0), w = v(0, 0) } },
	{ 0.42, { r = v(2.3, -0.6), re = 0.6, rw = v(-1.2 - 2 * PI, 0, 0), w = v(0.1, -0.5) } },
	{ 0.7, { r = v(0.9, 1.1), re = 0.05, rw = v(-1.3 - 2 * PI, 0, 0), w = v(-0.25, 0.6) } },
	{ 1, { r = v(0.85, 1.15), re = 0.15, rw = v(-1.3 - 2 * PI, 0, 0), w = v(-0.2, 0.5) } },
} }

moves.cross = { keys = {
	{ 0, { r = v(2.6, -1), re = 0.5, rw = v(-0.8), w = v(0.1, -0.55) } },
	{ 0.3, { r = v(0.7, 0.95), re = 0.1, rw = v(-0.75), w = v(-0.3, 0.55) } },
	{ 0.5, { r = v(2.6, 0.95), re = 0.6, rw = v(-0.8), w = v(0.1, 0.55) } },
	{ 0.78, { r = v(0.7, -0.95), re = 0.05, rw = v(-0.75), w = v(-0.3, -0.55) } },
	{ 1, { r = v(0.65, -1), re = 0.15, rw = v(-0.7), w = v(-0.25, -0.45) } },
} }

moves.spin = { keys = {
	{ 0, { r = v(1.55, -1), re = 0.2, rw = OUT, l = v(0.3, 0, -0.9), body = v(0, 0), w = v(0, -0.4) } },
	{ 0.8, { r = v(1.55, 0.5), re = 0, rw = OUT, l = v(0.3, 0, -1.2), body = v(0, 2 * PI), w = v(0, 0.3) } },
	{ 1, { r = v(1.45, 0.8), re = 0.1, rw = OUT, l = v(0.2, 0, -0.6), body = v(0, 2 * PI), w = v(0, 0.2) } },
} }

moves.doubleSpin = { keys = {
	{ 0, { r = v(1.55, -1.1), rw = OUT, l = v(1.4, 1.1), body = v(0, 0), up = 0 } },
	{ 0.45, { r = v(1.9, 0.2), rw = OUT, l = v(1.2, -0.2), body = v(0, 2 * PI), up = 1.1 } },
	{ 0.85, { r = v(1.2, 0.6), rw = OUT, l = v(1.6, -0.6), body = v(0, 4 * PI), up = 0.2 } },
	{ 1, { r = v(1.2, 0.7), rw = OUT, l = v(0.6, -0.4), body = v(0, 4 * PI), up = 0 } },
} }

moves.whirl = { keys = {
	{ 0, { r = v(0.6, -1.2), rw = OUT, l = v(0.3, 0, -1), body = v(0, 0), w = v(-0.3, -0.5), up = -0.4 } },
	{ 0.55, { r = v(1.7, 0), rw = OUT, l = v(0.5, 0, -1.4), body = v(0, 1.6 * PI), w = v(0, 0), up = 1.2 } },
	{ 0.82, { r = v(2.8, 0.4), rw = v(-0.6), l = v(0.3, 0, -1), body = v(0, 2 * PI), w = v(0.2, 0.3), up = 0.4 } },
	{ 1, { r = v(2.6, 0.5), rw = v(-0.6), l = v(0.2, 0, -0.5), body = v(0, 2 * PI), w = v(0.1, 0.2), up = 0 } },
} }

moves.slam = { keys = {
	{ 0, { r = v(2.5, 0.35), l = v(2.4, -0.55), re = 0.6, rw = v(-0.2), w = v(0.15), up = 0 } },
	{ 0.36, { r = v(3.15, 0.35), l = v(3, -0.55), re = 0.9, rw = v(0), w = v(0.4), up = 0.6 } },
	{ 0.6, { r = v(0.9, 0.4), l = v(1, -0.65), re = 0.05, rw = v(-0.45), w = v(-0.65), up = -0.3, fwd = 0.6 } },
	{ 1, { r = v(0.55, 0.4), l = v(0.65, -0.65), re = 0.1, rw = v(-0.5), w = v(-0.55), up = -0.2, fwd = 0.5 } },
} }

moves.cleave = { keys = {
	{ 0, { r = v(1.8, -1.6), l = v(1.3, -0.9), re = 0.5, rw = OUT, w = v(0, -0.8) } },
	{ 0.38, { r = v(2.1, -2.2), l = v(1.6, -1.2), re = 0.7, rw = OUT, w = v(0.1, -1.15), fwd = -0.3 } },
	{ 0.68, { r = v(1.15, 1.4), l = v(1.3, 0.9), re = 0, rw = OUT, w = v(-0.3, 1), fwd = 0.7, up = -0.35 } },
	{ 1, { r = v(1, 1.55), l = v(1, 0.9), re = 0.15, rw = OUT, w = v(-0.25, 0.85), fwd = 0.5, up = -0.2 } },
} }

moves.cleaveBack = { keys = {
	{ 0, { r = v(1.7, 1.4), l = v(1.4, 0.7), re = 0.9, rw = OUT, w = v(0, 0.8) } },
	{ 0.38, { r = v(1.9, 1.9), l = v(1.6, 1), re = 1.1, rw = OUT, w = v(0.1, 1.15), fwd = -0.3 } },
	{ 0.68, { r = v(1.2, -1.45), l = v(1.2, -0.9), re = 0, rw = OUT, w = v(-0.3, -1), fwd = 0.7, up = -0.35 } },
	{ 1, { r = v(1.05, -1.6), l = v(1, -0.8), re = 0.15, rw = OUT, w = v(-0.25, -0.85), fwd = 0.5, up = -0.2 } },
} }

moves.reap = { keys = {
	{ 0, { r = v(0.95, -1.7), re = 0.3, rw = v(-0.7), w = v(-0.3, -0.7), up = -0.2 } },
	{ 0.3, { r = v(0.85, -2), re = 0.4, rw = v(-0.5), w = v(-0.4, -0.9), up = -0.25 } },
	{ 0.66, { r = v(1.05, 1.5), re = 0, rw = v(-0.7), w = v(-0.4, 0.8), up = -0.2, fwd = 0.4 } },
	{ 1, { r = v(1.2, 1.7), re = 0.3, rw = v(-1.4), w = v(-0.2, 0.7), up = -0.05, fwd = 0.2 } },
} }

moves.leap = { keys = {
	{ 0, { r = v(1.4), re = 0.8, w = v(-0.35), up = -0.25 } },
	{ 0.4, { r = v(3.1), re = 0.8, rw = v(-0.1), l = v(2.2, -0.4), w = v(0.35), up = 2.8, fwd = 0.5 } },
	{ 0.66, { r = v(0.6), re = 0.05, rw = v(-0.35), l = v(0.5, -0.4), w = v(-0.55), up = -0.2, fwd = 1.1 } },
	{ 1, { r = v(0.55), re = 0.2, rw = v(-0.4), l = v(0.3, -0.2), w = v(-0.4), up = -0.1, fwd = 0.8 } },
} }

moves.leapSlam = { keys = {
	{ 0, { r = v(1.6, 0.35), l = v(1.6, -0.55), re = 0.8, w = v(-0.4), up = -0.35, body = v(0, 0) } },
	{ 0.4, { r = v(3.2, 0.35), l = v(3.05, -0.55), re = 0.9, rw = v(0.1), w = v(0.5), up = 4.2, fwd = 0.6, body = v(0.25, 0) } },
	{ 0.64, { r = v(0.95, 0.4), l = v(1.05, -0.65), re = 0, rw = v(-0.2), w = v(-0.7), up = -0.35, fwd = 1.2, body = v(-0.3, 0) } },
	{ 1, { r = v(0.5, 0.4), l = v(0.6, -0.65), re = 0.1, rw = v(-0.3), w = v(-0.6), up = -0.25, fwd = 1, body = v(-0.2, 0) } },
} }

-- The two techniques are the same with any sword.
moves.ash = { keys = {
	{ 0, { r = v(1.5, -2.2), rw = OUT, w = v(0, -0.9) } },
	{ 1, { r = v(1.5, 2.2), rw = OUT, w = v(0, 0.9) } },
} }
moves.reed = { keys = {
	{ 0, { r = v(1.55), rw = v(-1.55), w = v(-0.3), fwd = 0.6 } },
	{ 1, { r = v(1.55), rw = v(-1.55), w = v(-0.3), fwd = 0.6 } },
} }

-- Not a sword move: the whole body turns over once, for a dodge or the second jump.
moves.roll = { keys = {
	{ 0, { body = v(0), up = 0 } },
	{ 0.35, { body = v(-PI * 0.7), up = 1.1 } },
	{ 0.65, { body = v(-PI * 1.35), up = 1.2 } },
	{ 1, { body = v(-PI * 2), up = 0 } },
} }

Swings.moves = moves

function Swings.get(name: string): Move
	return moves[name] or moves.slashR
end

local function blend(a: any, b: any, t: number): any
	if type(a) == "table" or type(b) == "table" then
		local p, q = a or { 0, 0, 0 }, b or { 0, 0, 0 }
		return { p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t }
	end
	local p, q = a or 0, b or 0
	return p + (q - p) * t
end

local function angles(value: { number }): CFrame
	return CFrame.Angles(value[1], value[2], value[3])
end

-- Joint transforms at point `p` (0 to 1) of a move. Joints the move never poses are absent,
-- so the walking animation keeps them.
function Swings.pose(move: Move, p: number): { [string]: CFrame }
	local keys = move.keys
	local a, b = keys[1], keys[#keys]
	for i = 1, #keys - 1 do
		if p >= keys[i][1] and p <= keys[i + 1][1] then
			a, b = keys[i], keys[i + 1]
			break
		end
	end
	local from, to = a[2] :: Pose, b[2] :: Pose
	local span = (b[1] :: number) - (a[1] :: number)
	local t = if span > 0 then math.clamp((p - (a[1] :: number)) / span, 0, 1) else 1
	t = t * t * (3 - 2 * t)

	local function value(name: string): any
		if from[name] == nil and to[name] == nil then
			return nil
		end
		return blend(from[name], to[name], t)
	end

	local out = {}
	local r = value("r")
	if r then
		out.RightShoulder = angles(r)
		out.RightElbow = CFrame.Angles(value("re") or 0.15, 0, 0)
		out.RightWrist = angles(value("rw") or { -0.6, 0, 0 })
	end
	local l = value("l")
	if l then
		out.LeftShoulder = angles(l)
		out.LeftElbow = CFrame.Angles(0.35, 0, 0)
	end
	local w = value("w")
	if w then
		out.Waist = angles(w)
	end
	local body, up, fwd = value("body"), value("up"), value("fwd")
	if body or up or fwd then
		local turn = body or { 0, 0, 0 }
		out.Root = CFrame.new(0, up or 0, -(fwd or 0)) * CFrame.Angles(turn[1], turn[2], 0)
	end
	return out
end

return Swings
