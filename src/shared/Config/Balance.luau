-- Combat numbers. All are tuning guesses until real players test them.
return {
	Attack = { Cooldown = 0.38, ComboReset = 1.1, Damage = { 12, 12, 20 }, Stagger = { 7, 7, 14 }, Range = 10 },
	Dodge = { Cooldown = 1.1, Invuln = 0.45, Speed = 62, Time = 0.22 },
	ReedStep = { Cooldown = 5, Invuln = 0.35, Speed = 82, Time = 0.22, Damage = 14, Stagger = 10, Range = 14 },
	AshArc = { Cooldown = 8, Damage = 26, Stagger = 18, Range = 13, StaggeredBonus = 2 },
	Spirit = { Range = 22, Cooldown = 0.5 },
	Enemies = {
		husk = { Name = "Husk", Health = 60, Speed = 9, Aggro = 48, Range = 6.5, Windup = 0.8, Recover = 1.1, Damage = 10, Radius = 5, StaggerMax = 40, StaggerTime = 1.4 },
		blot = { Name = "Ink Blot", Health = 46, Speed = 8, Aggro = 60, Range = 30, Keep = 18, Windup = 0.9, Recover = 1.8, Damage = 9, Radius = 5, ProjectileSpeed = 30, StaggerMax = 30, StaggerTime = 1.4 },
		orin = { Name = "Warden Orin", Health = 900, Speed = 8, Aggro = 90, Damage = 18, StaggerMax = 100, StaggerTime = 7 },
	},
}
