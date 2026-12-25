-- Every number and name worth tuning lives here.
local RGB = Color3.fromRGB

return {
	Team = {
		Max = 4, -- players per escape
		Wait = 12, -- seconds from the first player on a pad to the start
		FullWait = 3, -- once the team is full
		OpenTime = 6, -- how long the door stays open
		PadRadius = 6.5,
	},
	-- Left to right around the lobby. Angle: degrees from the back wall.
	Rooms = {
		{ Id = "NeonLab", Name = "NEON LAB", Tagline = "Think and remember", Angle = -75, Color = RGB(70, 225, 255), Ready = false },
		{ Id = "PharaohTomb", Name = "PHARAOH TOMB", Tagline = "Bend the light", Angle = -45, Color = RGB(255, 205, 80), Ready = false },
		{ Id = "HauntedMansion", Name = "HAUNTED MANSION", Tagline = "What do YOU see?", Angle = -15, Color = RGB(200, 110, 255), Ready = false },
		{ Id = "Submarine", Name = "SUBMARINE", Tagline = "Beat the water", Angle = 15, Color = RGB(255, 125, 70), Ready = false },
		{ Id = "ToyFactory", Name = "TOY FACTORY", Tagline = "Build it together", Angle = 45, Color = RGB(125, 235, 90), Ready = false },
		{ Id = "SpaceStation", Name = "SPACE STATION", Tagline = "Float and fix", Angle = 75, Color = RGB(120, 165, 255), Ready = false },
	},
}
