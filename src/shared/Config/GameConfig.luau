--!strict
-- Shared tuning values. Edit numbers here without touching game logic.

return {
	GameName = "Lantern Oath",
	MaxPlayers = 12, -- initial test cap, revise after measuring
	StartingCurrency = 0,
	-- Enemy health multiplier by party size (tuning guesses, playtest them)
	PartyHealthScale = { 1.0, 1.45, 1.85, 2.2 },
	MaxPartySize = 4,
}
