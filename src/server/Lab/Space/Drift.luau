-- Space room 2: ice. You slide until something stops you (see Slide and the client's RoomMoves).
local Build = require(game.ReplicatedStorage.Shared.Build)
local Slide = require(game.ReplicatedStorage.Shared.Slide)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON = Enum.Material.Neon

local LEAST, MOST = 5, 8 -- slides on the shortest way
local STUFF = { { "Crate", 4.6 }, { "Crate", 4.6 }, { "Barrel", 5.4 }, { "Asteroid", 4.8 } }

local Drift = {}
Drift.__index = Drift

function Drift.new(room)
	local self = setmetatable({ room = room, last = {} }, Drift)
	local puzzle = Slide.puzzle(room.rng, LEAST, MOST)
	self.goal = Slide.position(puzzle.goal[1], puzzle.goal[2])

	local deep = Slide.ROWS * Slide.CELL
	local ice = room.cf * C(0, 0, Slide.EDGE + deep / 2)
	part(room.model, V(45, 0.2, deep), ice * C(0, 0.12, 0), RGB(150, 214, 240), nil, { Reflectance = 0.18 })
	for c = 0, Slide.COLS do part(room.model, V(0.14, 0.04, deep), ice * C((c - Slide.COLS / 2) * Slide.CELL, 0.24, 0), RGB(212, 240, 252), nil, Build.SOFT) end
	for r = 0, Slide.ROWS do part(room.model, V(45, 0.04, 0.14), ice * C(0, 0.24, (r - Slide.ROWS / 2) * Slide.CELL), RGB(212, 240, 252), nil, Build.SOFT) end
	for _ = 1, 14 do -- shine
		part(room.model, V(room.rng:NextNumber(2, 7), 0.03, 0.25), ice * C(room.rng:NextNumber(-19, 19), 0.23, room.rng:NextNumber(-15, 15)) * A(0, rad(35), 0), RGB(235, 250, 255), nil, Build.SOFT)
	end
	part(room.model, V(45, 0.24, 0.5), ice * C(0, 0.14, -deep / 2), RGB(90, 200, 255), NEON, Build.SOFT)
	for _, s in { -1, 1 } do part(room.model, V(2.5, 1.6, deep), ice * C(s * 23.75, 0.8, 0), RGB(190, 200, 216)) end
	part(room.model, V(50, 1.6, 2.5), ice * C(0, 0.8, deep / 2 + 1.25), RGB(190, 200, 216))

	local map = {}
	for i, blocked in puzzle.blocks do
		map[i] = blocked and "1" or "0"
		if blocked then
			local at = room.cf * C(Slide.position((i - 1) % Slide.COLS + 1, (i - 1) // Slide.COLS + 1))
			local kind = STUFF[room.rng:NextInteger(1, #STUFF)]
			part(room.model, V(4.8, 12, 4.8), at * C(0, 6, 0), RGB(230, 236, 245), nil, { Transparency = 1 })
			Props.add(room.model, kind[1], kind[2], at * C(0, kind[2] / 2 + 0.2, 0) * A(0, rad(kind[1] == "Crate" and room.rng:NextInteger(0, 3) * 90 or room.rng:NextInteger(0, 359)), 0))
		end
	end
	room.model:SetAttribute("Grip", nil)
	room.model:SetAttribute("Ice", table.concat(map)) -- the client slides you with this

	local pad = room.cf * C(self.goal)
	Build.disc(room.model, 4.7, 0.3, pad * C(0, 0.16, 0), RGB(70, 230, 255), NEON, Build.SOFT)
	Build.disc(room.model, 4, 0.34, pad * C(0, 0.16, 0), RGB(50, 62, 96), nil, Build.SOFT)
	self.shown = Props.add(room.model, "Cell", 3.4, pad * C(0, 6.4, 0) * A(0, 0, rad(12)), { Transparency = 0.35 })
	Build.light(self.shown, RGB(70, 230, 255), 14, 2)
	return self
end

function Drift:step(_, players)
	if self.solved then return end
	local now = {}
	for _, p in players do
		now[p.player] = p.pos
		local before = self.last[p.player]
		-- sliding past does not count: you have to stop here
		if before and (p.pos - self.goal).Magnitude < 1.5 and (p.pos - before).Magnitude < 0.3 then
			self.solved = true
			self.shown:Destroy()
			self.room.model:SetAttribute("Grip", true)
			self.room.say("Got it! Your boots grip the ice now")
			self.room.solve(self.goal)
			return
		end
	end
	self.last = now
end

return Drift
