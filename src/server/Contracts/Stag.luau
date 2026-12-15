-- World 1 · Rainwood Rootvault · The Stag's Wake. Three walls of roots cross a long yard. Stand on
-- the glowing mark before one and the stag sees you: it paws the ground and lowers its horns (the
-- red lane is where it will run), then charges down that lane and rams the roots apart. Step out of
-- the lane and it breaks the barrier; stay in it and the charge catches you, which only sends you
-- back to the safe ground. Nothing here can hurt anyone: the stag is a scripted figure, not an enemy,
-- and the hit is a position test against its path.
local Workspace = game:GetService("Workspace")

local World = require(script.Parent.Parent.Services.WorldService)
local Stage3 = require(script.Parent.Parent.World.Stage3)

local LANE = 10.4 -- the width of the red lane, studs
local HIT = LANE / 2 -- how close the stag's middle may pass to a member
local WINDUP = 1.8 -- seconds it paws before it charges
local SPEED = 60 -- studs a second, charging
local GOLD = Color3.fromRGB(255, 200, 110)

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- How far the point q is from the segment a-b (all flat).
local function segmentDistance(q: Vector3, a: Vector3, b: Vector3): number
	local ab = b - a
	local t = math.clamp((q - a):Dot(ab) / math.max(ab:Dot(ab), 1e-4), 0, 1)
	return (q - (a + ab * t)).Magnitude
end

return function(run)
	local R = run:layout("Stag")
	local arena = run.arena
	local live = true
	run:onCleanup(function()
		live = false
	end)
	local function W(v: Vector3): Vector3
		return Stage3.world(run, v)
	end
	local function hold(seconds: number)
		local untilAt = os.clock() + seconds
		while live and os.clock() < untilAt do
			task.wait(0.05)
		end
	end

	-- The stag: a bare actor part the client draws as the Ruin Stagguard. It is in no one's target
	-- list and never attacks; this script moves it and sets its state.
	local root = Instance.new("Part")
	root.Name = "stag"
	root.Size = Vector3.one
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root:SetAttribute("Kind", "stag")
	root:SetAttribute("DisplayName", "Rainwood Stag")
	root:SetAttribute("Health", 1)
	root:SetAttribute("MaxHealth", 1)
	root:SetAttribute("State", "idle")
	root:SetAttribute("StateStart", Workspace:GetServerTimeNow())
	root:SetAttribute("StateDur", 0)
	local feet, look = W(arena.yards[1].stagStart), Vector3.xAxis
	root.CFrame = CFrame.lookAt(feet, feet + look)
	root.Parent = World.Actors
	run:onCleanup(function()
		root:Destroy()
	end)

	local function place(at: Vector3, facing: Vector3?)
		feet = at
		look = facing or look
		root.CFrame = CFrame.lookAt(feet, feet + look)
	end
	local function setState(state: string, duration: number?, pose: string?)
		root:SetAttribute("Pose", pose)
		root:SetAttribute("StateDur", duration or 0)
		root:SetAttribute("StateStart", Workspace:GetServerTimeNow())
		root:SetAttribute("State", state)
	end
	local function walkTo(goal: Vector3, speed: number)
		local from = feet
		local flatGoal = flat(goal - from)
		if flatGoal.Magnitude < 0.5 then
			return
		end
		local facing = flatGoal.Unit
		local time = flatGoal.Magnitude / speed
		local start = os.clock()
		while live do
			local alpha = math.min((os.clock() - start) / time, 1)
			place(from:Lerp(goal, alpha), facing)
			if alpha >= 1 then
				break
			end
			task.wait(0.05)
		end
	end

	-- where the members' feet are (world), for those who are inside
	local function members(): { Vector3 }
		local list = {}
		for _, player in run:members() do
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp and run.inside[player.UserId] then
				table.insert(list, hrp.Position)
			end
		end
		return list
	end

	-- One charge at one barrier. Returns "broke" or "hit".
	local function attempt(i: number): string
		local yard = arena.yards[i]
		local mark = W(yard.mark)
		local stopX = W(Vector3.new(yard.barrierX, 0, 0)).X - 6.2 -- where the stag's middle meets the roots

		yard.markGlow(true)
		run:objective("Stand on the glowing mark before the roots and let the stag see you.", mark)
		local held, target = 0, mark
		run:waitUntil(function()
			local on = nil
			for _, q in members() do
				if (flat(q) - flat(mark)).Magnitude < 5 then
					on = q
				end
			end
			if on then
				held += 0.15
				target = on
			else
				held = 0
			end
			return held >= 1
		end)
		yard.markGlow(false)

		-- it turns to look, then paws the ground and lowers its horns; the red lane is its path
		local dir = flat(target - feet)
		dir = if dir.Magnitude > 1 then dir.Unit else Vector3.xAxis
		if dir.X < 0.6 then
			dir = Vector3.new(0.6, 0, if dir.Z >= 0 then 0.8 else -0.8)
		end
		local length = math.max((stopX - feet.X) / dir.X, 10)
		place(feet, dir)
		run:objective("Move sideways out of the red lane before it charges.", mark)
		root:SetAttribute("Shape", "rect")
		root:SetAttribute("Origin", feet)
		root:SetAttribute("Dir", dir)
		root:SetAttribute("ShapeA", LANE)
		root:SetAttribute("ShapeB", length)
		setState("windup", WINDUP, "charge")
		hold(WINDUP)
		if not live then
			return "hit"
		end

		-- the charge: it follows the lane at speed, and every step tests what it swept through
		root:SetAttribute("Shape", nil)
		setState("recover", 2, "charge")
		local from = feet
		local started, refreshed = os.clock(), os.clock()
		local last = from
		while live do
			task.wait(0.05)
			local travelled = math.min((os.clock() - started) * SPEED, length)
			local at = from + dir * travelled
			for _, q in members() do
				if segmentDistance(flat(q), flat(last), flat(at)) < HIT then
					setState("idle")
					place(at)
					return "hit"
				end
			end
			place(at)
			last = at
			if os.clock() - refreshed > 0.5 then
				refreshed = os.clock()
				root:SetAttribute("StateStart", Workspace:GetServerTimeNow())
			end
			if travelled >= length then
				break
			end
		end

		-- it meets the roots and they give way
		setState("staggered", 1.6)
		yard.barrier.collapse()
		run:fx({ kind = "sound", name = "Rumble" })
		run:fx({ kind = "shake", amount = 1.2 })
		run:fx({ kind = "burst", position = W(Vector3.new(yard.barrierX, 5, yard.mark.Z)), color = GOLD })
		hold(1.6)
		setState("idle")
		return "broke"
	end

	run:checkpoint(R.Arrive)
	run:say({
		{ "Captain Mira", "That stag is the only thing in Rainwood strong enough to break those roots. It is not hostile. It is just very hard to stand in front of." },
	})
	run:waitArrival()
	run:note("0 of 3 barriers broken")

	for i = 1, 3 do
		local yard = arena.yards[i]
		run:checkpoint(W(yard.safe))
		local result = ""
		repeat
			result = attempt(i)
			if result == "hit" and live then
				run:fx({ kind = "toast", text = "The charge catches you. Back to safe ground; the stag lines up again." })
				run:fx({ kind = "sound", name = "Rumble" })
				run:resetTo(W(yard.safe), W(yard.mark))
				hold(0.5)
				setState("idle")
				place(W(yard.stagStart), Vector3.xAxis)
				hold(1.6)
			end
		until result == "broke" or not live
		run:note(`{i} of 3 barriers broken`)
		run:broadcast()
		run:fx({ kind = "sound", name = "Chime" })
		-- it trots on through the gap to wait at the next barrier
		if i < 3 then
			walkTo(W(arena.yards[i + 1].stagStart), 15)
		else
			task.spawn(walkTo, W(arena.archAt) + Vector3.new(-14, 0, 12), 13)
		end
	end

	run:objective("The last barrier is broken. Pass through it.", W(Vector3.new(arena.yards[3].barrierX + 12, 0, 0)))
	run:waitPast(function(position: Vector3)
		return run:localPos(position).X > arena.yards[3].barrierX + 8
	end)
	arena.arch(true)
	run:fx({ kind = "sound", name = "Chime" })
	task.wait(1.4)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "It walked off like it had done nothing. Rainwood's old guardian does not explain itself." },
	})
end
