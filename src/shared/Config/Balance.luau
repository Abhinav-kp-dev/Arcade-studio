-- Combat numbers. All are tuning guesses until real players test them.
return {
	Attack = { Cooldown = 0.38, ComboReset = 1.1, Damage = { 12, 12, 20 }, Stagger = { 7, 7, 14 }, Range = 10 },
	Dodge = { Cooldown = 1.1, Invuln = 0.45, Speed = 62, Time = 0.22 },
	ReedStep = { Cooldown = 5, Invuln = 0.35, Speed = 82, Time = 0.22, Damage = 14, Stagger = 10, Range = 14 },
	AshArc = { Cooldown = 8, Damage = 26, Stagger = 18, Range = 13, StaggeredBonus = 2 },
	Spirit = { Range = 22, Cooldown = 0.5 },
	-- Range: how close it must be to strike. Size: how much room it takes. Phases lists the
	-- moves it cycles through; Attacks says what each does. at: where the mark is drawn.
	Enemies = {
		husk = { Name = "Husk", Level = 4, Health = 60, Speed = 9, Aggro = 48, Range = 6.5, Damage = 10, StaggerMax = 40, StaggerTime = 1.4,
			Attacks = { hit = { shape = "circle", at = "front", a = 5, windup = 0.8, recover = 1.1, pose = "strike" } } },
		blot = { Name = "Ink Blot", Level = 3, Health = 46, Speed = 8, Aggro = 60, Range = 30, Keep = 18, Damage = 9, StaggerMax = 30, StaggerTime = 1.4,
			Attacks = { hit = { shape = "circle", at = "target", a = 5, windup = 0.9, recover = 1.8, pose = "cast", travel = 30 } } },
		orin = { Name = "Warden Orin", Level = 15, Health = 900, Speed = 8, Aggro = 90, Range = 14, Damage = 18, StaggerMax = 100, StaggerTime = 7,
			Boss = true, Kneels = true, Size = 3.5,
			Phases = { { "sweep", "overhead" }, { "sweep", "ring", "overhead" } },
			Attacks = {
				sweep = { shape = "arc", a = 15, b = 180, windup = 1.15, recover = 1.3, pose = "sweep" },
				overhead = { shape = "rect", a = 7, b = 19, windup = 1.6, recover = 2.4, mult = 1.5, pose = "overhead" },
				ring = { shape = "circle", a = 18, windup = 1.7, recover = 1.9, pose = "ring" },
			} },

		-- Out in Bellkeeper's Heights
		bellbat = { Name = "Bell Bat", Level = 6, Health = 34, Speed = 12, Aggro = 70, Range = 18, Keep = 9, Damage = 8, StaggerMax = 24, StaggerTime = 1.3,
			Attacks = { hit = { shape = "circle", at = "target", a = 4, windup = 1.1, recover = 1.8, pose = "cast" } } },
		stoneling = { Name = "Stoneling", Level = 8, Health = 76, Speed = 7, Aggro = 70, Range = 6, Damage = 11, StaggerMax = 55, StaggerTime = 1.6,
			Attacks = { hit = { shape = "circle", at = "front", a = 5, windup = 1.1, recover = 1.4, pose = "strike" } } },
		-- Bellkeeper's Crypt (E). Every number here is for playtesting. Flags, all off elsewhere:
		-- Leash: only minds players inside its own hall.
		-- Sight: needs a clear line to strike. Unstick: steps aside when blocked. Area: only one
		-- area attack is live in a fight at a time.
		sprite = { Name = "Crystal Sprite", Level = 6, Health = 32, Speed = 10, Aggro = 70, Range = 26, Keep = 13, Damage = 8, StaggerMax = 24, StaggerTime = 1.3,
			Sight = true, Unstick = true, Leash = true,
			Attacks = { hit = { shape = "circle", at = "target", a = 4, windup = 1.1, recover = 2.1, pose = "cast", travel = 30 } } },
		pebble = { Name = "Pebble Golem", Level = 6, Health = 80, Speed = 6, Aggro = 70, Range = 6.5, Damage = 11, StaggerMax = 55, StaggerTime = 1.6,
			Sight = true, Unstick = true, Leash = true, Size = 2.2,
			Attacks = { hit = { shape = "circle", at = "front", a = 5.5, windup = 1.2, recover = 1.7, pose = "strike" } } },
		stalker = { Name = "Stone Stalker", Level = 7, Health = 58, Speed = 10, Aggro = 70, Range = 14, Damage = 10, StaggerMax = 36, StaggerTime = 1.4,
			Sight = true, Unstick = true, Leash = true, Size = 2.2,
			Attacks = { hit = { shape = "rect", a = 5, b = 16, windup = 0.95, recover = 2.0, pose = "charge", dash = 13 } } },
		sentry = { Name = "Runic Sentry", Level = 8, Health = 52, Speed = 4, Aggro = 70, Range = 32, Keep = 12, Damage = 10, StaggerMax = 34, StaggerTime = 1.5,
			Sight = true, Unstick = true, Leash = true,
			Attacks = { hit = { shape = "circle", at = "target", a = 4.5, windup = 1.3, recover = 2.4, pose = "cast", travel = 32 } } },
		warden = { Name = "Mountain Warden", Level = 9, Health = 140, Speed = 6, Aggro = 90, Range = 8.5, Damage = 13, StaggerMax = 80, StaggerTime = 2,
			Sight = true, Unstick = true, Leash = true, Size = 3,
			Attacks = { hit = { shape = "arc", a = 9, b = 150, windup = 1.35, recover = 2.0, pose = "sweep" } } },
		ringer = { Name = "Abyssal Ringer", Level = 9, Health = 85, Speed = 4.5, Aggro = 90, Range = 11, Damage = 9, StaggerMax = 50, StaggerTime = 1.8,
			Sight = true, Unstick = true, Leash = true, Size = 2.4,
			Attacks = { hit = { shape = "pulse", a = 15, b = 2.5, speed = 9, windup = 1.4, recover = 3.2, pose = "ring", area = true } } },
		bellkeeper = { Name = "The Bellkeeper", Level = 10, Health = 800, Speed = 6, Aggro = 120, Range = 16, Damage = 13, StaggerMax = 90, StaggerTime = 4.5,
			Boss = true, Resets = true, Sight = true, Unstick = true, Leash = true, Size = 4,
			Phases = { { "slam", "marks", "slam", "toll", "pulse" }, { "toll", "slam", "pulse", "marks" } },
			Attacks = {
				slam = { shape = "circle", a = 13, windup = 1.6, recover = 2.4, pose = "overhead", area = true }, -- Bell Slam
				pulse = { shape = "pulse", a = 34, b = 4, speed = 13, windup = 1.5, recover = 3.2, pose = "ring", area = true }, -- Ringing Pulse
				marks = { shape = "spots", a = 6, count = 3, windup = 1.8, recover = 2.0, pose = "cast", area = true }, -- Mark of the Bell
				toll = { shape = "summon", a = 0, windup = 2.0, recover = 2.2, pose = "toll" }, -- Keeper's Toll
			} },

		-- Drowned Lantern Archive (D)
		wisp = { Name = "Lantern Wisp", Level = 18, Health = 72, Speed = 9, Aggro = 80, Range = 28, Keep = 15, Damage = 15, StaggerMax = 30, StaggerTime = 1.3,
			Attacks = { hit = { shape = "circle", at = "target", a = 5, windup = 0.9, recover = 1.6, pose = "cast", travel = 34 } } },
		jarcrab = { Name = "Jar Crab", Level = 21, Health = 150, Speed = 7.5, Aggro = 70, Range = 7, Damage = 19, StaggerMax = 70, StaggerTime = 1.5,
			Attacks = { hit = { shape = "arc", a = 8, b = 140, windup = 0.95, recover = 1.3, pose = "strike" } } },
		archivist = { Name = "The Archivist", Level = 25, Health = 2070, Speed = 8, Aggro = 120, Range = 18, Damage = 22, StaggerMax = 130, StaggerTime = 4,
			Boss = true, Resets = true, Size = 4.5,
			Phases = { { "tail", "spouts", "lunge" }, { "spouts", "tail", "lunge", "spouts" } },
			Attacks = {
				tail = { shape = "arc", a = 17, b = 220, windup = 1.1, recover = 1.6, pose = "sweep" },
				spouts = { shape = "spots", a = 6, count = 5, windup = 1.15, recover = 1.4, pose = "cast" },
				lunge = { shape = "rect", a = 9, b = 28, windup = 1.05, recover = 1.8, mult = 1.2, pose = "charge", dash = 22 },
			} },

		-- Rainwood Rootvault (C)
		sporeling = { Name = "Sporeling", Level = 32, Health = 144, Speed = 11, Aggro = 80, Range = 6, Damage = 22, StaggerMax = 60, StaggerTime = 1.2,
			Attacks = { hit = { shape = "circle", a = 8, windup = 0.85, recover = 1.3, pose = "ring" } } },
		rootling = { Name = "Rootling", Level = 35, Health = 168, Speed = 9, Aggro = 90, Range = 30, Keep = 16, Damage = 24, StaggerMax = 55, StaggerTime = 1.2,
			Attacks = { hit = { shape = "spots", a = 4.5, count = 3, windup = 0.95, recover = 1.6, pose = "cast" } } },
		stag = { Name = "Ruin Stagguard", Level = 40, Health = 3600, Speed = 11, Aggro = 130, Range = 20, Damage = 31, StaggerMax = 170, StaggerTime = 3.5,
			Boss = true, Resets = true, Size = 5,
			Phases = { { "antlers", "charge", "roots", "stomp" }, { "charge", "roots", "antlers", "stomp", "roots", "charge" } },
			Attacks = {
				antlers = { shape = "arc", a = 16, b = 170, windup = 0.9, recover = 1.3, pose = "sweep" },
				charge = { shape = "rect", a = 10, b = 40, windup = 1.0, recover = 1.6, mult = 1.2, pose = "charge", dash = 34 },
				roots = { shape = "spots", a = 6, count = 7, windup = 1.0, recover = 1.3, pose = "cast" },
				stomp = { shape = "circle", a = 19, windup = 1.15, recover = 1.8, mult = 1.1, pose = "ring" },
			} },
	},
}
