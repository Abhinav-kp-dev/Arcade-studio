--!strict
-- Old Bridge prototype contract, as data. Tune numbers here.
-- Steps in order: fight -> light -> cross -> claim.

return {
	Id = "old_bridge",
	Title = "Warden of the Old Bridge (prototype)",
	Steps = { "fight", "light", "cross", "claim" },

	Text = {
		idle = "Walk to the guild board and accept the contract.",
		fight = "Defeat the husk near the ravine. Press F or tap Attack.",
		light = "Go to the lantern and command Flicker. Press Q or tap Hold Light.",
		cross = "The old bridge is back. Cross it and seal the far anchor.",
		claim = "Return to the guild board and claim your reward.",
		done = "Contract complete!",
	},

	Reward = { Coin = 50, Reputation = 10 },

	SocketId = "near_anchor",
	SpiritCommandRange = 25,
	SpiritCommandCooldown = 0.5,

	Attack = { Damage = 15, Range = 9, Cooldown = 0.5 },

	Enemy = {
		Health = 60,
		Speed = 10,
		AggroRange = 60,
		ContactRange = 6,
		ContactDamage = 8,
		ContactCooldown = 1.2,
		MinX = -35, -- keeps the husk off the ravine
		MaxX = 38,
	},
}
