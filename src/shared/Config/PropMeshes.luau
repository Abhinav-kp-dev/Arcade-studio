-- Sculpted props for the town (tools/make_street_lantern.py, baked PBR maps inside). Written by
-- tools/write_prop_meshes.py. center and size are in the model's own space, origin on the ground.
return {
	streetlamp = { asset = 128684988193760, meshes = {
		{ name = "stone", center = Vector3.new(0.0003, 0.6092, -0.003), size = Vector3.new(1.5838, 1.2617, 1.5765) },
		{ name = "wood", center = Vector3.new(0.9797, 5.4283, 0.0), size = Vector3.new(2.5393, 8.5567, 0.58) },
		{ name = "gold", center = Vector3.new(0.7476, 5.415, 0.0), size = Vector3.new(2.2151, 8.39, 0.72) },
		{ name = "red", center = Vector3.new(0.0004, 5.0449, -0.001), size = Vector3.new(0.6099, 0.7135, 0.5793) },
		{ name = "iron", center = Vector3.new(0.8745, 8.3276, 0.0), size = Vector3.new(1.535, 2.4066, 0.284) },
		{ name = "shade", center = Vector3.new(1.5, 7.24, 0.0), size = Vector3.new(1.8, 2.54, 1.8) },
		{ name = "shadered", center = Vector3.new(1.5, 6.2634, 0.0), size = Vector3.new(1.5519, 2.6733, 1.5519) },
		{ name = "shadegold", center = Vector3.new(1.5, 7.231, 0.0), size = Vector3.new(1.9273, 3.022, 1.9221) },
		{ name = "shade_glow", center = Vector3.new(1.5, 7.05, 0.0), size = Vector3.new(1.6, 1.72, 1.6), glow = Color3.fromRGB(246, 158, 78) },
	} },
}
