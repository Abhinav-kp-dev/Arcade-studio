-- Uploaded pet meshes. Written by tools/write_pet_models.py; while a species is missing here
-- the game draws its part-built version from client/Visuals/Pets instead.
-- lift: height of the pet's origin above its feet. pivot: from the parent joint.
-- offset: a mesh's centre from its joint. scale: studs per unit modelled.
return {
	fox = { lift = 0.850, scale = 0.85, joints = {
		{ name = "body", parent = nil, pivot = Vector3.new(0.000, 0.000, 0.000), meshes = {
			{ key = "body_paint", mesh = "rbxassetid://140502895434039", size = Vector3.new(0.970, 0.957, 1.362), offset = Vector3.new(0.001, 0.073, -0.006), texture = "rbxassetid://126062382106570" },
		} },
		{ name = "head", parent = "body", pivot = Vector3.new(0.000, 0.442, -0.340), meshes = {
			{ key = "head_paint", mesh = "rbxassetid://86776012084542", size = Vector3.new(1.619, 1.216, 1.164), offset = Vector3.new(-0.000, 0.580, -0.131), texture = "rbxassetid://126062382106570" },
		} },
		{ name = "lids", parent = "head", pivot = Vector3.new(0.000, 0.493, -0.034), meshes = {
			{ key = "lids_paint", mesh = "rbxassetid://140531217528968", size = Vector3.new(0.856, 0.442, 0.128), offset = Vector3.new(-0.000, -0.002, -0.106), texture = "rbxassetid://126062382106570" },
		} },
		{ name = "earL", parent = "head", pivot = Vector3.new(-0.357, 0.833, 0.034), meshes = {
			{ key = "earL_paint", mesh = "rbxassetid://116430932086536", size = Vector3.new(0.657, 0.884, 0.267), offset = Vector3.new(-0.105, 0.219, -0.013), texture = "rbxassetid://126062382106570" },
		} },
		{ name = "earR", parent = "head", pivot = Vector3.new(0.357, 0.833, 0.034), meshes = {
			{ key = "earR_paint", mesh = "rbxassetid://102474008884680", size = Vector3.new(0.657, 0.884, 0.267), offset = Vector3.new(0.105, 0.219, -0.013), texture = "rbxassetid://126062382106570" },
		} },
		{ name = "legFL", parent = "body", pivot = Vector3.new(-0.246, -0.043, -0.255), meshes = {
			{ key = "legFL_paint", mesh = "rbxassetid://130190509780495", size = Vector3.new(0.383, 0.975, 0.554), offset = Vector3.new(-0.027, -0.316, -0.116), texture = "rbxassetid://126062382106570" },
		} },
		{ name = "legFR", parent = "body", pivot = Vector3.new(0.246, -0.043, -0.255), meshes = {
			{ key = "legFR_paint", mesh = "rbxassetid://110767642175158", size = Vector3.new(0.383, 0.975, 0.562), offset = Vector3.new(0.027, -0.316, -0.112), texture = "rbxassetid://126062382106570" },
		} },
		{ name = "legBL", parent = "body", pivot = Vector3.new(-0.255, -0.068, 0.425), meshes = {
			{ key = "legBL_paint", mesh = "rbxassetid://104622652550281", size = Vector3.new(0.426, 0.924, 0.531), offset = Vector3.new(-0.017, -0.317, -0.017), texture = "rbxassetid://126062382106570" },
		} },
		{ name = "legBR", parent = "body", pivot = Vector3.new(0.255, -0.068, 0.425), meshes = {
			{ key = "legBR_paint", mesh = "rbxassetid://133302998618490", size = Vector3.new(0.426, 0.924, 0.531), offset = Vector3.new(0.017, -0.316, -0.017), texture = "rbxassetid://126062382106570" },
		} },
		{ name = "tail", parent = "body", pivot = Vector3.new(0.000, -0.017, 0.561), meshes = {
			{ key = "tail_paint", mesh = "rbxassetid://123740755513626", size = Vector3.new(0.922, 0.857, 1.110), offset = Vector3.new(-0.303, 0.055, 0.445), texture = "rbxassetid://126062382106570" },
		} },
		{ name = "tail2", parent = "tail", pivot = Vector3.new(-0.432, 0.149, 0.617), meshes = {
			{ key = "tail2_paint", mesh = "rbxassetid://129888642126861", size = Vector3.new(0.946, 1.386, 0.867), offset = Vector3.new(-0.116, 0.391, 0.017), texture = "rbxassetid://126062382106570" },
			{ key = "tail2_glow", mesh = "rbxassetid://89291722994594", size = Vector3.new(0.123, 0.257, 0.194), offset = Vector3.new(-0.242, 0.930, -0.222), color = Color3.fromRGB(255, 222, 120), glow = true, light = true },
		} },
	} },
	hare = { lift = 0.731, scale = 0.85, joints = {
		{ name = "body", parent = nil, pivot = Vector3.new(0.000, 0.000, 0.000), meshes = {
			{ key = "body_paint", mesh = "rbxassetid://88588875090070", size = Vector3.new(1.586, 1.149, 1.464), offset = Vector3.new(0.000, -0.127, -0.029), texture = "rbxassetid://88876343589583" },
		} },
		{ name = "head", parent = "body", pivot = Vector3.new(0.000, 0.238, -0.306), meshes = {
			{ key = "head_paint", mesh = "rbxassetid://93836626689480", size = Vector3.new(1.678, 1.110, 1.161), offset = Vector3.new(-0.000, 0.445, -0.163), texture = "rbxassetid://88876343589583" },
		} },
		{ name = "lids", parent = "head", pivot = Vector3.new(0.000, 0.442, -0.085), meshes = {
			{ key = "lids_paint", mesh = "rbxassetid://132046106837037", size = Vector3.new(0.833, 0.397, 0.123), offset = Vector3.new(-0.000, -0.008, -0.120), texture = "rbxassetid://88876343589583" },
		} },
		{ name = "earL", parent = "head", pivot = Vector3.new(-0.255, 0.816, 0.051), meshes = {
			{ key = "earL_paint", mesh = "rbxassetid://104747804752250", size = Vector3.new(0.639, 0.999, 0.280), offset = Vector3.new(-0.142, 0.356, -0.002), texture = "rbxassetid://88876343589583" },
		} },
		{ name = "earR", parent = "head", pivot = Vector3.new(0.255, 0.816, 0.051), meshes = {
			{ key = "earR_paint", mesh = "rbxassetid://88984840347672", size = Vector3.new(0.639, 0.999, 0.280), offset = Vector3.new(0.142, 0.356, -0.002), texture = "rbxassetid://88876343589583" },
		} },
		{ name = "sprout", parent = "head", pivot = Vector3.new(0.000, 0.901, -0.102), meshes = {
			{ key = "sprout_paint", mesh = "rbxassetid://122594521491180", size = Vector3.new(0.805, 0.747, 0.145), offset = Vector3.new(0.004, 0.276, -0.030), texture = "rbxassetid://88876343589583" },
		} },
		{ name = "legFL", parent = "body", pivot = Vector3.new(-0.272, -0.289, -0.476), meshes = {
			{ key = "legFL_paint", mesh = "rbxassetid://70764490393235", size = Vector3.new(0.429, 0.621, 0.750), offset = Vector3.new(-0.028, -0.133, -0.191), texture = "rbxassetid://88876343589583" },
		} },
		{ name = "legFR", parent = "body", pivot = Vector3.new(0.272, -0.289, -0.476), meshes = {
			{ key = "legFR_paint", mesh = "rbxassetid://98136619342091", size = Vector3.new(0.423, 0.620, 0.750), offset = Vector3.new(0.031, -0.133, -0.191), texture = "rbxassetid://88876343589583" },
		} },
		{ name = "legBL", parent = "body", pivot = Vector3.new(-0.561, -0.391, 0.153), meshes = {
			{ key = "legBL_paint", mesh = "rbxassetid://95846719493894", size = Vector3.new(0.377, 0.433, 0.841), offset = Vector3.new(-0.020, -0.120, -0.171), texture = "rbxassetid://88876343589583" },
		} },
		{ name = "legBR", parent = "body", pivot = Vector3.new(0.561, -0.391, 0.153), meshes = {
			{ key = "legBR_paint", mesh = "rbxassetid://113396452399899", size = Vector3.new(0.377, 0.433, 0.841), offset = Vector3.new(0.020, -0.120, -0.171), texture = "rbxassetid://88876343589583" },
		} },
		{ name = "tail", parent = "body", pivot = Vector3.new(-0.255, -0.119, 0.595), meshes = {
			{ key = "tail_paint", mesh = "rbxassetid://89234836560090", size = Vector3.new(0.780, 0.940, 0.792), offset = Vector3.new(-0.263, 0.121, 0.080), texture = "rbxassetid://88876343589583" },
		} },
	} },
	otter = { lift = 0.663, scale = 0.85, joints = {
		{ name = "body", parent = nil, pivot = Vector3.new(0.000, 0.000, 0.000), meshes = {
			{ key = "body_paint", mesh = "rbxassetid://99741628419544", size = Vector3.new(0.915, 1.142, 1.640), offset = Vector3.new(-0.000, 0.087, 0.088), texture = "rbxassetid://117511917933922" },
		} },
		{ name = "head", parent = "body", pivot = Vector3.new(0.000, 0.433, -0.408), meshes = {
			{ key = "head_paint", mesh = "rbxassetid://81947742216117", size = Vector3.new(1.664, 0.977, 1.123), offset = Vector3.new(-0.000, 0.430, -0.212), texture = "rbxassetid://117511917933922" },
		} },
		{ name = "lids", parent = "head", pivot = Vector3.new(0.000, 0.502, -0.119), meshes = {
			{ key = "lids_paint", mesh = "rbxassetid://73927034378162", size = Vector3.new(0.761, 0.335, 0.122), offset = Vector3.new(0.000, 0.005, -0.084), texture = "rbxassetid://117511917933922" },
		} },
		{ name = "pendant", parent = "body", pivot = Vector3.new(0.000, 0.408, -0.782), meshes = {
			{ key = "pendant_paint", mesh = "rbxassetid://135943696648519", size = Vector3.new(0.036, 0.068, 0.020), offset = Vector3.new(-0.030, -0.246, -0.096), texture = "rbxassetid://117511917933922" },
			{ key = "pendant_glow", mesh = "rbxassetid://75732792042440", size = Vector3.new(0.208, 0.322, 0.178), offset = Vector3.new(0.000, -0.183, -0.035), color = Color3.fromRGB(92, 238, 224), glow = true, light = true },
		} },
		{ name = "legFL", parent = "body", pivot = Vector3.new(-0.281, 0.068, -0.459), meshes = {
			{ key = "legFL_paint", mesh = "rbxassetid://137386692193022", size = Vector3.new(0.598, 0.868, 0.667), offset = Vector3.new(-0.068, -0.299, -0.149), texture = "rbxassetid://117511917933922" },
		} },
		{ name = "legFR", parent = "body", pivot = Vector3.new(0.281, 0.068, -0.459), meshes = {
			{ key = "legFR_paint", mesh = "rbxassetid://125235503349252", size = Vector3.new(0.598, 0.856, 0.668), offset = Vector3.new(0.068, -0.305, -0.149), texture = "rbxassetid://117511917933922" },
		} },
		{ name = "legBL", parent = "body", pivot = Vector3.new(-0.391, -0.221, 0.493), meshes = {
			{ key = "legBL_paint", mesh = "rbxassetid://78671790176493", size = Vector3.new(0.513, 0.721, 0.886), offset = Vector3.new(-0.025, -0.078, -0.058), texture = "rbxassetid://117511917933922" },
		} },
		{ name = "legBR", parent = "body", pivot = Vector3.new(0.391, -0.221, 0.493), meshes = {
			{ key = "legBR_paint", mesh = "rbxassetid://130555042449961", size = Vector3.new(0.513, 0.721, 0.887), offset = Vector3.new(0.026, -0.078, -0.058), texture = "rbxassetid://117511917933922" },
		} },
		{ name = "tail", parent = "body", pivot = Vector3.new(0.000, -0.136, 0.714), meshes = {
			{ key = "tail_paint", mesh = "rbxassetid://75603811483493", size = Vector3.new(0.902, 0.698, 1.023), offset = Vector3.new(-0.185, -0.083, 0.348), texture = "rbxassetid://117511917933922" },
		} },
		{ name = "tail2", parent = "tail", pivot = Vector3.new(-0.453, 0.062, 0.624), meshes = {
			{ key = "tail2_paint", mesh = "rbxassetid://77465401137374", size = Vector3.new(0.817, 1.128, 0.565), offset = Vector3.new(-0.148, 0.314, -0.001), texture = "rbxassetid://117511917933922" },
		} },
		{ name = "tail3", parent = "tail2", pivot = Vector3.new(-0.379, 0.777, -0.134), meshes = {
			{ key = "tail3_paint", mesh = "rbxassetid://130171679198707", size = Vector3.new(0.480, 0.448, 0.531), offset = Vector3.new(0.059, 0.057, -0.083), texture = "rbxassetid://117511917933922" },
		} },
	} },
	owl = { lift = 0.901, scale = 0.85, joints = {
		{ name = "body", parent = nil, pivot = Vector3.new(0.000, 0.000, 0.000), meshes = {
			{ key = "body_paint", mesh = "rbxassetid://124853765479582", size = Vector3.new(1.266, 1.500, 1.425), offset = Vector3.new(0.000, 0.082, 0.096), texture = "rbxassetid://140363655723948" },
		} },
		{ name = "head", parent = "body", pivot = Vector3.new(0.000, 0.383, -0.026), meshes = {
			{ key = "head_paint", mesh = "rbxassetid://122395325613517", size = Vector3.new(1.542, 1.404, 1.220), offset = Vector3.new(0.000, 0.541, -0.090), texture = "rbxassetid://140363655723948" },
			{ key = "head_glow", mesh = "rbxassetid://90487799348646", size = Vector3.new(0.253, 0.306, 0.262), offset = Vector3.new(-0.051, 0.729, -0.484), color = Color3.fromRGB(255, 218, 140), glow = true, light = true },
		} },
		{ name = "lids", parent = "head", pivot = Vector3.new(0.000, 0.340, -0.051), meshes = {
			{ key = "lids_paint", mesh = "rbxassetid://131060730635798", size = Vector3.new(0.942, 0.414, 0.112), offset = Vector3.new(0.000, -0.005, -0.207), texture = "rbxassetid://140363655723948" },
		} },
		{ name = "wingL", parent = "body", pivot = Vector3.new(-0.561, 0.391, -0.009), meshes = {
			{ key = "wingL_paint", mesh = "rbxassetid://105472289871528", size = Vector3.new(0.272, 0.923, 0.650), offset = Vector3.new(-0.073, -0.401, 0.072), texture = "rbxassetid://140363655723948" },
		} },
		{ name = "wingR", parent = "body", pivot = Vector3.new(0.561, 0.391, -0.009), meshes = {
			{ key = "wingR_paint", mesh = "rbxassetid://102098125680198", size = Vector3.new(0.272, 0.923, 0.650), offset = Vector3.new(0.073, -0.401, 0.072), texture = "rbxassetid://140363655723948" },
		} },
		{ name = "legL", parent = "body", pivot = Vector3.new(-0.255, -0.544, -0.110), meshes = {
			{ key = "legL_paint", mesh = "rbxassetid://125203387168527", size = Vector3.new(0.409, 0.455, 0.614), offset = Vector3.new(-0.017, -0.122, -0.097), texture = "rbxassetid://140363655723948" },
		} },
		{ name = "legR", parent = "body", pivot = Vector3.new(0.255, -0.544, -0.110), meshes = {
			{ key = "legR_paint", mesh = "rbxassetid://94945614292091", size = Vector3.new(0.410, 0.454, 0.614), offset = Vector3.new(0.017, -0.122, -0.097), texture = "rbxassetid://140363655723948" },
		} },
	} },
	deer = { lift = 1.088, scale = 0.85, joints = {
		{ name = "body", parent = nil, pivot = Vector3.new(0.000, 0.000, 0.000), meshes = {
			{ key = "body_paint", mesh = "rbxassetid://76446272450597", size = Vector3.new(0.783, 1.121, 1.613), offset = Vector3.new(0.000, 0.187, -0.030), texture = "rbxassetid://79114621826004" },
		} },
		{ name = "lantern", parent = "body", pivot = Vector3.new(0.002, 0.392, -0.798), meshes = {
			{ key = "lantern_paint", mesh = "rbxassetid://84394768835934", size = Vector3.new(0.289, 0.473, 0.238), offset = Vector3.new(-0.000, -0.197, -0.059), texture = "rbxassetid://79114621826004" },
			{ key = "lantern_glow", mesh = "rbxassetid://114002578408971", size = Vector3.new(0.190, 0.212, 0.156), offset = Vector3.new(0.000, -0.285, -0.059), color = Color3.fromRGB(255, 208, 104), glow = true, light = true },
		} },
		{ name = "head", parent = "body", pivot = Vector3.new(0.000, 0.595, -0.544), meshes = {
			{ key = "head_paint", mesh = "rbxassetid://119228332575106", size = Vector3.new(1.350, 1.095, 1.083), offset = Vector3.new(-0.000, 0.455, -0.141), texture = "rbxassetid://79114621826004" },
			{ key = "head_glow", mesh = "rbxassetid://83390277569362", size = Vector3.new(1.207, 0.525, 0.154), offset = Vector3.new(0.000, 1.094, 0.034), color = Color3.fromRGB(208, 118, 20), glow = true, light = true },
		} },
		{ name = "lids", parent = "head", pivot = Vector3.new(0.000, 0.383, -0.034), meshes = {
			{ key = "lids_paint", mesh = "rbxassetid://106703246730459", size = Vector3.new(0.706, 0.342, 0.120), offset = Vector3.new(-0.000, 0.003, -0.057), texture = "rbxassetid://79114621826004" },
		} },
		{ name = "earL", parent = "head", pivot = Vector3.new(-0.425, 0.493, 0.068), meshes = {
			{ key = "earL_paint", mesh = "rbxassetid://94979098733071", size = Vector3.new(0.745, 0.591, 0.200), offset = Vector3.new(-0.239, 0.103, -0.008), texture = "rbxassetid://79114621826004" },
		} },
		{ name = "earR", parent = "head", pivot = Vector3.new(0.425, 0.493, 0.068), meshes = {
			{ key = "earR_paint", mesh = "rbxassetid://108780315873014", size = Vector3.new(0.745, 0.591, 0.200), offset = Vector3.new(0.239, 0.103, -0.008), texture = "rbxassetid://79114621826004" },
		} },
		{ name = "legFL", parent = "body", pivot = Vector3.new(-0.230, -0.119, -0.340), meshes = {
			{ key = "legFL_paint", mesh = "rbxassetid://80061850336937", size = Vector3.new(0.308, 1.214, 0.323), offset = Vector3.new(-0.018, -0.398, -0.044), texture = "rbxassetid://79114621826004" },
		} },
		{ name = "legFR", parent = "body", pivot = Vector3.new(0.230, -0.119, -0.340), meshes = {
			{ key = "legFR_paint", mesh = "rbxassetid://137607126501551", size = Vector3.new(0.308, 1.214, 0.322), offset = Vector3.new(0.018, -0.398, -0.045), texture = "rbxassetid://79114621826004" },
		} },
		{ name = "legBL", parent = "body", pivot = Vector3.new(-0.255, -0.136, 0.476), meshes = {
			{ key = "legBL_paint", mesh = "rbxassetid://135627083570002", size = Vector3.new(0.368, 1.286, 0.500), offset = Vector3.new(-0.001, -0.345, 0.002), texture = "rbxassetid://79114621826004" },
		} },
		{ name = "legBR", parent = "body", pivot = Vector3.new(0.255, -0.136, 0.476), meshes = {
			{ key = "legBR_paint", mesh = "rbxassetid://91059370455897", size = Vector3.new(0.368, 1.286, 0.500), offset = Vector3.new(0.001, -0.345, 0.001), texture = "rbxassetid://79114621826004" },
		} },
		{ name = "tail", parent = "body", pivot = Vector3.new(0.000, 0.136, 0.697), meshes = {
			{ key = "tail_paint", mesh = "rbxassetid://89390962516854", size = Vector3.new(0.416, 0.565, 0.487), offset = Vector3.new(0.000, 0.157, 0.133), texture = "rbxassetid://79114621826004" },
		} },
	} },
}
