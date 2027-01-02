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
		{ Id = "PharaohTomb", Name = "PHARAOH TOMB", Tagline = "Bend the light", Angle = -45, Color = RGB(255, 205, 80), Ready = true },
		{ Id = "HauntedMansion", Name = "HAUNTED MANSION", Tagline = "Light up the ghosts", Angle = -15, Color = RGB(200, 110, 255), Ready = true },
		{ Id = "Submarine", Name = "SUBMARINE", Tagline = "Beat the water", Angle = 15, Color = RGB(255, 125, 70), Ready = true },
		{ Id = "ToyFactory", Name = "TOY FACTORY", Tagline = "Build it together", Angle = 45, Color = RGB(125, 235, 90), Ready = true },
		{ Id = "SpaceStation", Name = "SPACE STATION", Tagline = "Float and fix", Angle = 75, Color = RGB(120, 165, 255), Ready = true },
	},
	Lab = {
		CountIn = 4, -- seconds between arriving and the clock starting
		StragglerWait = 20, -- the clock stops this long after the first one out, at the latest
		HelpCost = 30, -- seconds added to the clock for one room's hint
		VoteTime = 20, -- seconds the team has to answer "back to the lobby?"
		VoteAgain = 15, -- seconds until somebody can ask again after a no
		ReturnAfter = 12, -- seconds on the finish card before going back to the lobby
	},
	-- Sold for Robux: takes seconds off the clock. Id = the developer product; 0 = not for sale yet (free in Studio).
	TimeItem = {
		Id = 3759069949,
		Price = 15, -- only shown until Roblox tells the real price
		Seconds = 15,
		Max = 3, -- per run, for the whole team together; also the most one player can hold
	},
	Records = {
		Top = 25, -- places on each screen above a door
		Refresh = 15, -- seconds between looking up one list and the next (records from other servers)
	},
	-- One entry per playable door. Nine doorways each; only the Ready ones open and count for the way out.
	Escapes = {
		NeonLab = {
			Thing = "key",
			Text = {
				Pick = "Pick a room and find its key",
				Out = "Take the key out through the blue door",
				Deliver = "Put the key in the keyhole by the big door!",
				Run = "RUN through the big door!",
				Used = "opened lock",
				Open = "THE BIG DOOR IS OPEN! GET OUT!",
				Won = "YOU ESCAPED!",
			},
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
		PharaohTomb = {
			Thing = "ankh",
			Text = {
				Pick = "Pick a room and find its golden ankh",
				Out = "Take the ankh out through the blue door",
				Deliver = "Put the ankh in the wall next to the big cat!",
				Run = "RUN out into the sun!",
				Used = "placed ankh",
				Open = "THE CAT IS AWAKE! GET OUT!",
				Won = "YOU ESCAPED!",
			},
			Rooms = {
				{ Name = "SUNBEAM", Hint = "Stand by a mirror to turn it. Lead the sunbeam to the sun disc on the right wall", Color = RGB(255, 90, 100), Ready = true },
				{ Name = "SCALES", Hint = "Carry treasures to the empty bowl: together they must weigh as much as the cat. What is in stays in: too heavy means starting over", Color = RGB(255, 205, 70), Ready = true },
				{ Name = "SLEEPY MUMMY", Hint = "Fetch the ankh and bring it back. Stand still while the mummy has its eyes open! You are safe on the green floor", Color = RGB(90, 140, 255), Ready = true },
				{ Name = "PICTURE PAIRS", Hint = "Stand on a stone to turn it over. Remember the pictures and find all 8 pairs", Color = RGB(200, 120, 255), Ready = true },
				{ Name = "PYRAMID", Hint = "Move the whole pyramid to the golden plate. Carry one slab at a time, and never put a big one on a smaller one", Color = RGB(90, 225, 120), Ready = true },
				{ Name = "TORCHES", Hint = "Stand by a fire bowl to light it or put it out. Its neighbors along the lines change too. Light all nine!", Color = RGB(255, 140, 50), Ready = true },
				{ Name = "BROKEN MURAL", Hint = "Stand on a piece next to the gap and it slides over. Make it look like the small picture", Color = RGB(70, 220, 225), Ready = true },
				{ Name = "CROCODILE RIVER", Hint = "Bring all three across, one at a time. When the raft leaves, the cat chases the mouse and the mouse eats the cheese. You may also take one back!", Color = RGB(170, 230, 80), Ready = true },
				{ Name = "SCARAB HERDING", Hint = "The scarabs run away from you. Get behind them and chase them all into the hole", Color = RGB(255, 120, 200), Ready = true },
			},
		},
		HauntedMansion = {
			Thing = "ghost",
			Text = {
				Pick = "Pick a room and find its little ghost",
				Out = "Take the ghost back out through the door",
				Deliver = "Bring the ghost home to its picture frame!",
				Run = "RUN out into the night!",
				Used = "brought home ghost",
				Open = "THE FRONT DOOR IS OPEN! GET OUT!",
				Won = "YOU ESCAPED!",
			},
			Rooms = {
				{ Name = "FAMILY PORTRAITS", Hint = "Take the lantern: its light shows the ghosts in the paintings. Then stand in front of the one that does not fit. In round 3, every ghost has a twin but one!", Color = RGB(255, 205, 70), Ready = true },
				{ Name = "WITCH'S KITCHEN", Hint = "Carry 4 ingredients to the pot. Green bubbles in the book: that many of them are right. The book remembers all your tries. Find the right 4!", Color = RGB(110, 255, 120), Ready = true },
				{ Name = "SHY GHOST", Hint = "It only sneaks up on you while you look away. Walk past a trap and let it follow you in. Ghosts do not like lamps: you are safe in the light, but it cannot get through", Color = RGB(120, 230, 220), Ready = true },
				{ Name = "DINNER PARTY", Hint = "First shine the lantern on every guest. Then carry them to the chairs. A heart: side by side. A cross: not side by side. Green cards are happy. Stand by a chair to swap guests", Color = RGB(255, 100, 110), Ready = true },
				{ Name = "HAUNTED CHESS", Hint = "Stand on a golden dot and the knight jumps there. Bring it to the crown. The lantern shows the rotten squares: do not send the knight there!", Color = RGB(150, 170, 255), Ready = true },
				{ Name = "THE LIBRARY", Hint = "Stand on an arrow to slide that bookcase one step. Clear the way so the golden one can roll out on the right", Color = RGB(255, 150, 60), Ready = true },
				{ Name = "SHADOW ATTIC", Hint = "Stand on a circle to turn that pile of junk. Its shadow turns too. Make the shadows fit the gray picture: the circle turns green when one fits. A rope turns the next pile too, so do the left one first", Color = RGB(200, 110, 255), Ready = true },
				{ Name = "MAGIC MIRROR", Hint = "Shine the lantern into the mirror half: it shows where the furniture used to be. Like in a real mirror, left and right are swapped. Carry it back to the same distance from the golden line", Color = RGB(90, 200, 255), Ready = true },
				{ Name = "CANDLE RUN", Hint = "Take a flame and walk up to every candle. When the curtains flutter the wind is coming: hide on the blue floor behind the furniture", Color = RGB(255, 120, 200), Ready = true },
			},
		},
		ToyFactory = {
			Thing = "key",
			Text = {
				Pick = "Pick a workshop and find its wind-up key",
				Out = "Take the key out through the blue door",
				Deliver = "Put the key into the board next to the robot!",
				Run = "RUN through the robot's belly!",
				Used = "wound up key",
				Open = "THE ROBOT IS AWAKE! GET OUT!",
				Won = "YOU ESCAPED!",
			},
			Rooms = {
				{ Name = "SORTING BELT", Hint = "Step on a round arrow to turn it. Look which toy comes next, then turn the arrows so it rolls to the box with the same toy", Color = RGB(235, 96, 76), Ready = true },
				{ Name = "PAINT FLOOR", Hint = "You can not cross your own paint. Fill the corners and edges first, and walk back the way you came to undo", Color = RGB(250, 176, 60), Ready = true },
				{ Name = "CLAW MACHINE", Hint = "Stand on an arrow to move the claw; the ring shows where it goes down. The toys turn. Press GRAB when the ring is green", Color = RGB(90, 150, 235), Ready = true },
				{ Name = "GIFT BOX", Hint = "Stand still on a green spot to put a toy down. Start in the corners, and stand on a toy with empty hands to take it out again", Color = RGB(110, 190, 90), Ready = true },
				{ Name = "GEAR WORKS", Hint = "Gears that touch have different colors: orange, blue, orange, blue. If a toy gets the wrong color, take a way that is one gear longer or shorter", Color = RGB(230, 140, 60), Ready = true },
				{ Name = "MARBLE DROP", Hint = "Press GO and watch: into which cup does marble 1 roll? It always takes that way, so put a marble in that color on place 1", Color = RGB(80, 190, 190), Ready = true },
				{ Name = "TEDDY MACHINE", Hint = "Paint also covers the hat and the scarf, but only if the teddy already wears them. If they should keep their own color, put them on after the paint", Color = RGB(240, 130, 170), Ready = true },
				{ Name = "TRAIN YARD", Hint = "Stand by a track to fetch its first wagon, then by another track to send it there. Find the color next to the engine first, and park the others on the side tracks", Color = RGB(160, 120, 220), Ready = true },
				{ Name = "WIND-UP PARADE", Hint = "Both toys follow the same arrows. You need all four. Start at the flags: from which side can a toy walk straight home?", Color = RGB(240, 205, 80), Ready = true },
			},
		},
		Submarine = {
			Thing = "pearl",
			Text = {
				Pick = "Pick a room and find its pearl",
				Out = "Take the pearl out through the blue door",
				Deliver = "Put the pearl into its shell next to the octopus!",
				Run = "RUN through the round hatch!",
				Used = "brought pearl",
				Open = "THE OCTOPUS IS AWAKE! GET OUT!",
				Won = "YOU ESCAPED!",
			},
			Rooms = {
				{ Name = "LEAKY PIPES", Hint = "Look at the shape of the hole, fetch that patch from the front and stand on the leak. The fewer leaks are open, the slower the water rises", Color = RGB(226, 96, 76), Ready = true },
				{ Name = "WATER TANKS", Hint = "Stand by the tank you pour from, then by the one you pour into. It stops when one is empty or the other one is full. Going back and forth between two tanks leaves odd amounts", Color = RGB(80, 140, 220), Ready = true },
				{ Name = "SONAR", Hint = "Start with a 1 that touches only one dark tile: that is a mine. Then look which other numbers have all their mines already. The tiles left over are safe", Color = RGB(110, 190, 96), Ready = true },
				{ Name = "FLOOD GATES", Hint = "The water shows a number. Crates with that number are bridges now. Stand on a valve to set the water to the number on it, and look which bridges you need next", Color = RGB(236, 184, 70), Ready = true },
				{ Name = "FISH PARADE", Hint = "Make wide turns, never sharp ones. Leave the fish close to home for last, and wait until the jellyfish has passed", Color = RGB(240, 140, 70), Ready = true },
				{ Name = "TANGLED ROPES", Hint = "Stand on a buoy to pick it up, stand on a free place to put it down. Buoys with only two ropes are easy: move those to the outside first", Color = RGB(170, 122, 84), Ready = true },
				{ Name = "PEARL SHUFFLE", Hint = "Do not look at all the shells, only follow the one with the pearl. A shell that only hops stays where it is. If you miss it, you can watch again", Color = RGB(232, 130, 160), Ready = true },
				{ Name = "CHEEKY OCTOPUS", Hint = "Wait near the gold in the middle, so no hatch is far away. An arm with a flower only says hello: do not stand next to it", Color = RGB(156, 104, 206), Ready = true },
				{ Name = "BUBBLE CANNON", Hint = "Stand on an arrow to aim, then on FIRE. The dots show the way, also off the walls. Pop bubbles near the left wall: everything that hangs on them falls too", Color = RGB(84, 190, 190), Ready = true },
			},
		},
		SpaceStation = {
			Thing = "power cell",
			Helmets = true,
			Text = {
				Pick = "Pick a room and find its power cell",
				Out = "Take the power cell out through the blue door",
				Deliver = "Plug the power cell in next to the airlock!",
				Run = "RUN to the escape pod!",
				Used = "plugged in power cell",
				Open = "THE POD HAS POWER! GET IN!",
				Won = "LIFT OFF!",
			},
			-- Gravity and Jump (height in studs) change how you move inside that room.
			Rooms = {
				{ Name = "AIRLOCK", Hint = "Low gravity: you jump high and far. The round discs drop when you stand on them too long", Color = RGB(255, 120, 90), Ready = true, Gravity = 45, Jump = 7, Pit = true },
				{ Name = "DRIFT", Hint = "On the ice you slide until something stops you. Come to a stop right on the glowing pad", Color = RGB(90, 200, 255), Ready = true },
				{ Name = "POWER LINES", Hint = "Stand on a tile to turn it. Make one long pipe from the reactor to the machine on the right", Color = RGB(255, 200, 70), Ready = true },
				{ Name = "ASTEROID BELT", Hint = "The bright floors are safe. Wait for a gap between the rocks, then run", Color = RGB(200, 140, 255), Ready = true, Pit = true },
				{ Name = "STAR MAP", Hint = "Step on SHOW and remember the lines. Then walk them on the floor, starting at the gold star", Color = RGB(255, 235, 130), Ready = true },
				{ Name = "CARGO BAY", Hint = "Walk against a crate to push it. Put one on every X. You can jump over crates", Color = RGB(255, 160, 80), Ready = true },
				{ Name = "GRAVITY FLIP", Hint = "FLIP pads swap the blocks: one color floats up, the other comes down. Find the way to the power cell", Color = RGB(120, 160, 255), Ready = true },
				{ Name = "SPACE GARDEN", Hint = "Each plant wants the color above it. Get that drink from a tank. Two drinks make it bloom, but do not let it wait", Color = RGB(120, 240, 130), Ready = true },
				{ Name = "ROBOT REPAIR", Hint = "Step on the arrows to write a program, then on GO. Left and right turn the robot on the spot", Color = RGB(255, 130, 190), Ready = true },
			},
		},
	},
}
