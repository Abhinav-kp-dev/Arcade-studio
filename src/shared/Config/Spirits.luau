-- The five spirit species. All have the same ability; they differ in looks and movement.
-- Names are preset so nothing a player types is ever shown to others. "hare" is the sprout
-- rabbit: the id is what older saves hold.
return {
	Order = { "fox", "hare", "otter", "owl", "deer" },
	fox = {
		Name = "Flame fox", Blurb = "Quick and curious. Trots at your heel, tail alight.",
		Names = { "Flicker", "Ember", "Cinder", "Maple", "Tansy", "Pip" },
		Color = Color3.fromRGB(232, 122, 48),
	},
	hare = {
		Name = "Sprout rabbit", Blurb = "Bright and restless. A new leaf on its head.",
		Names = { "Clover", "Bramble", "Thistle", "Moss", "Nib", "Dash" },
		Color = Color3.fromRGB(150, 186, 96),
	},
	otter = {
		Name = "Tide otter", Blurb = "Playful and bold. Carries a drop of the marsh.",
		Names = { "Ripple", "Pebble", "Brook", "Skip", "Minnow", "Dew" },
		Color = Color3.fromRGB(96, 150, 210),
	},
	owl = {
		Name = "Moon owl", Blurb = "Quiet and watchful. Glides beside your shoulder.",
		Names = { "Wisp", "Juniper", "Sorrel", "Moth", "Luma", "Hush" },
		Color = Color3.fromRGB(150, 122, 184),
	},
	deer = {
		Name = "Lantern deer", Blurb = "Gentle and brave. Its antlers light the path.",
		Names = { "Amber", "Hazel", "Glim", "Fawn", "Taper", "Sol" },
		Color = Color3.fromRGB(226, 172, 96),
	},
}
