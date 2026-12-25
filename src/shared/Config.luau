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
		{ Id = "NeonLab", Name = "NEON LAB", Tagline = "Think and remember", Angle = -75, Color = RGB(70, 225, 255), Ready = true },
		{ Id = "PharaohTomb", Name = "PHARAOH TOMB", Tagline = "Bend the light", Angle = -45, Color = RGB(255, 205, 80), Ready = false },
		{ Id = "HauntedMansion", Name = "HAUNTED MANSION", Tagline = "What do YOU see?", Angle = -15, Color = RGB(200, 110, 255), Ready = false },
		{ Id = "Submarine", Name = "SUBMARINE", Tagline = "Beat the water", Angle = 15, Color = RGB(255, 125, 70), Ready = false },
		{ Id = "ToyFactory", Name = "TOY FACTORY", Tagline = "Build it together", Angle = 45, Color = RGB(125, 235, 90), Ready = false },
		{ Id = "SpaceStation", Name = "SPACE STATION", Tagline = "Float and fix", Angle = 75, Color = RGB(120, 165, 255), Ready = false },
	},
	Lab = {
		CountIn = 4, -- seconds between arriving and the clock starting
		StragglerWait = 20, -- the clock stops this long after the first one out, at the latest
		HelpCost = 30, -- seconds added to the clock for one room's hint
		ReturnAfter = 12, -- seconds on the finish card before going back to the lobby
		-- Nine doorways. Only the Ready ones open and get a lock on the big door.
		Rooms = {
			{ Name = "ARRIVAL", Hint = "The key is in one of the boxes. Bump into them!", Color = RGB(255, 110, 90), Ready = true },
			{ Name = "SHAPES", Hint = "Pick up each shape and carry it to its matching outline", Color = RGB(255, 205, 70), Ready = true },
			{ Name = "THREE IN A ROW", Hint = "Step on X or O to pick your side. Then stand on tiles and get 3 in a row", Color = RGB(90, 160, 255), Ready = true },
			{ Name = "SPECTRUM", Hint = "Step on PLAY and watch the colors. Carry paint to tiles 1 to 9 in the same order", Color = RGB(255, 100, 230), Ready = true },
			{ Name = "GLITCH", Hint = "The walls are invisible! Wait for the flash, then walk around them to the key", Color = RGB(110, 255, 120), Ready = true },
			{ Name = "CHROMATIC", Hint = "Stand by a column to turn it. All 4 beams must match the box before it changes", Color = RGB(190, 120, 255), Ready = true },
			{ Name = "REFLECTION", Hint = "The line is a mirror. Carry each loose shape to where its twin's reflection would be", Color = RGB(255, 160, 70), Ready = true },
			{ Name = "SUDOKU", Hint = "Stand on a tile to change it. Every row, column and 2x2 block needs all 4 colors", Color = RGB(90, 225, 235), Ready = true },
			{ Name = "ALCHEMY", Hint = "Fill the tank with 4 green blocks. One machine makes copies, one turns red into green, one swaps a cat for a red block", Color = RGB(255, 225, 90), Ready = true },
		},
	},
}
