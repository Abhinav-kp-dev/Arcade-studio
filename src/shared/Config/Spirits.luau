-- The three spirit species. All have the same ability; they differ in looks and movement.
-- Names are preset so nothing a player types is ever shown to others.
return {
	Order = { "fox", "owl", "hare" },
	fox = {
		Name = "Fox", Blurb = "Quick and curious. Trots at your heel.",
		Names = { "Flicker", "Ember", "Cinder", "Maple", "Tansy", "Pip" },
		Color = Color3.fromRGB(240, 132, 52),
	},
	owl = {
		Name = "Owl", Blurb = "Quiet and watchful. Glides beside your shoulder.",
		Names = { "Wisp", "Juniper", "Sorrel", "Moth", "Luma", "Hush" },
		Color = Color3.fromRGB(130, 170, 210),
	},
	hare = {
		Name = "Hare", Blurb = "Bright and restless. Bounds ahead of you.",
		Names = { "Clover", "Bramble", "Thistle", "Moss", "Nib", "Dash" },
		Color = Color3.fromRGB(228, 210, 170),
	},
}
