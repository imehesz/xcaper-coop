-- Every sound in the game. Volume is the mix; players set their own volume with the gear.
return {
	Default = { Music = 0.7, Sfx = 0.7, Muted = false }, -- for new players
	Music = { -- two versions of each tune: Use = 1 or 2
		Lobby = { Use = 2, Ids = { 139184995326863, 129664999495451 }, Volume = 0.5 },
		NeonLab = { Use = 1, Ids = { 124960565163148, 95634781908504 }, Volume = 0.5 },
		SpaceStation = { Use = 1, Ids = { 110003813270978, 127347205950505 }, Volume = 0.5 },
		PharaohTomb = { Use = 1, Ids = { 103540430692922, 104466782177785 }, Volume = 0.5 },
		HauntedMansion = { Use = 1, Ids = { 111059782436655, 135584316081802 }, Volume = 0.5 },
		ToyFactory = { Use = 1, Ids = { 78116240497738, 113337703850284 }, Volume = 0.5 },
		Submarine = { Use = 1, Ids = { 122195752697632, 121506813647868 }, Volume = 0.5 },
	},
	Sfx = {
		click = { Id = 128360052716948, Volume = 0.5 }, -- buttons
		step = { Id = 111125439501759, Volume = 0.5 }, -- something happened in the puzzle
		bad = { Id = 75093897747596, Volume = 0.6 },
		bonk = { Id = 126481344252427, Volume = 0.7 },
		splash = { Id = 116352942006184, Volume = 0.7 },
		meow = { Id = 89804871035857, Volume = 0.6 },
		key = { Id = 85185745790687, Volume = 0.8 }, -- puzzle solved, the key shows up
		pickup = { Id = 72965123707060, Volume = 0.6 },
		lock = { Id = 133548740639451, Volume = 0.8 },
		door = { Id = 105236856153438, Volume = 0.9 }, -- the way out
		win = { Id = 82938819338763, Volume = 0.9 },
		tick = { Id = 112347609154074, Volume = 0.6 },
		go = { Id = 92245150852296, Volume = 0.7 },
		hint = { Id = 99495829548153, Volume = 0.6 },
		reset = { Id = 96160391995621, Volume = 0.6 },
		enter = { Id = 74092131893845, Volume = 0.45 }, -- through a room door
		-- Haunted Mansion
		giggle = { Id = 105291459666182, Volume = 0.6 },
		wind = { Id = 105384963782527, Volume = 0.8 }, -- as long as the warning and the gust together
		creak = { Id = 86927788373206, Volume = 0.4, Speed = 1.4 },
		brew = { Id = 106785392997894, Volume = 0.7 },
		-- Toy Factory
		windup = { Id = 79853816392129, Volume = 0.5 },
		whistle = { Id = 113102696393067, Volume = 0.5 },
		marble = { Id = 126748083527896, Volume = 0.4 },
		claw = { Id = 126677705404099, Volume = 0.6 },
		-- Submarine
		sonar = { Id = 76372054218900, Volume = 0.4 },
		pop = { Id = 126733752557704, Volume = 0.7 },
		tickle = { Id = 134368773781650, Volume = 0.6 },
		valve = { Id = 138831563462697, Volume = 0.6 },
	},
}
