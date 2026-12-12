--!strict
-- Same-server parties of 1-4: invite/leave, pings (Follow, Danger, Light Here), health scaling
-- at mission start, close roster when the encounter starts, reconnects. Owner: backend.

local Parties = {}

function Parties.start()
	print("[Parties] started")
end

return Parties
