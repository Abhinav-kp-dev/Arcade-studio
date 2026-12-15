-- World 1 · Bellkeeper · The Road That Lies. Two signposts have been turned around. Each has a
-- plaque (WINDMILL, WAGON) and a lamp that lights when its arrow points at that landmark.
local Kit = require(script.Parent.Parent.World.Kit)

return function(run)
	local R = run:layout("Signs")
	local arena = run.arena

	run:checkpoint(R.Arrive)
	run:say({
		{ "Captain Mira", "Someone turned the signposts around. You can see the windmill and the wagon from the crossroads. Set the arrows right." },
	})
	run:waitArrival()
	run:objective("Point both signposts at the landmarks on their plaques.", run:at(0, 0, 5))

	local function lit(): number
		local n = 0
		for _, sign in arena.signs do
			if sign.lit then
				n += 1
			end
		end
		return n
	end

	for _, sign in arena.signs do
		local prompt = Kit.prompt(sign.prompt, "Turn", "Signpost", 0.2)
		prompt.Triggered:Connect(function(player)
			if not run.roster[player.UserId] then
				return
			end
			sign.aim(sign.k + 1)
			local now = sign.k == sign.want
			if now ~= sign.lit then
				sign.lit = now
				sign.setLamp(now)
				run:fx({ kind = "sound", name = if now then "Chime" else "Click" })
				if now then
					run:fx({ kind = "burst", position = sign.home + Vector3.new(0, 1, 0), color = Color3.fromRGB(255, 190, 90) })
				end
				run:note(`{lit()} of 2 posts lit`)
				run:broadcast()
			end
		end)
	end
	run:note("0 of 2 posts lit")
	run:broadcast()

	run:waitUntil(function()
		return lit() >= 2
	end)
	task.wait(1.2)
	run:claimAtBoard()
	run:say({
		{ "Captain Mira", "Windmill and wagon, both where they belong. Whoever turned those arrows wanted travellers lost." },
	})
end
