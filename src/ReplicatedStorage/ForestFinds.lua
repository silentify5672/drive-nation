-- ForestFinds (27 Nov): the hidden spots in Timberline Forest. Reaching one the first time pays $300 and XP;
-- finding all of them pays a $3,000 bonus. Server: ForestFindsServer. Saved on the player as ForestFound (",id,id,").
-- r = how close you must get (full = true: measured in 3D, e.g. tower tops; otherwise flat, within 25 studs of height).
return {
	{ id = "HiddenCave", name = "the hidden cave", pos = Vector3.new(-5604.1, 19.0, -7715.2), r = 13 },
	{ id = "Lookout_East", name = "East lookout tower", pos = Vector3.new(-1127.0, 226.6, -7596.0), r = 8, full = true },
	{ id = "Lookout_North", name = "North lookout tower", pos = Vector3.new(-7255.0, 346.1, -7984.0), r = 8, full = true },
	{ id = "Lookout_West", name = "West lookout tower", pos = Vector3.new(-7498.0, 152.7, -3301.0), r = 8, full = true },
	{ id = "GorgeFalls", name = "Gorge Falls viewpoint", pos = Vector3.new(-5371.8, 44.4, -7577.0), r = 22 },
	{ id = "MineTunnel", name = "the old mine tunnel", pos = Vector3.new(-182.8, 20.7, -7659.0), r = 10 },
	{ id = "BeaverDam", name = "a beaver dam", pos = Vector3.new(-5275.0, -3.0, -2550.0), r = 26 },
	{ id = "QuarryCrane", name = "the quarry crane", pos = Vector3.new(280.0, 13.9, -8272.0), r = 22 },
	{ id = "HighlandView", name = "the highland viewpoint", pos = Vector3.new(-6970.0, 53.0, -8745.0), r = 18 },
	{ id = "LogLanding", name = "the log landing", pos = Vector3.new(-1903.0, 15.3, -8754.2), r = 22 },
	{ id = "HollowChurch", name = "the broken church", pos = Vector3.new(-6649.8, 7.0, -1891.0), r = 28 },
	{ id = "JettyEnd", name = "the end of the boat house jetty", pos = Vector3.new(-4654.5, 0.2, -5426.0), r = 9, full = true },
	{ id = "RopeBridge", name = "the middle of the rope bridge", pos = Vector3.new(-5491.3, 46.6, -7678.7), r = 7, full = true },
	{ id = "MarshPlatform", name = "the marsh lookout", pos = Vector3.new(-5520.0, 0.6, -3030.0), r = 9, full = true },
	{ id = "MillWheel", name = "the mill wheel", pos = Vector3.new(-3691.5, 1.5, -1705.0), r = 20 },
}
