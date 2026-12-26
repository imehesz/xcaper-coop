-- Room 5: an invisible maze that only shows itself in short flashes.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Maze = require(script.Parent.Parent.Maze)
local kitty = require(script.Parent.Parent.Kitty)
local V, C, RGB = Vector3.new, CFrame.new, Color3.fromRGB

local N, CELL = 5, 10
local START = 3 -- the cell at the door
local FLASH = 0.35

local Glitch = {}
Glitch.__index = Glitch

local function center(cell) return V(((cell - 1) % N - (N - 1) / 2) * CELL, 0, ((cell - 1) // N - (N - 1) / 2) * CELL) end

function Glitch.new(room)
	local self = setmetatable({ room = room, walls = {}, lit = false, at = 0, touchingCat = false }, Glitch)
	Build.part(room.model, V(50, 0.1, 50), room.cf * C(0, 0.07, 0), RGB(24, 32, 54), nil, Build.SOFT)
	local maze = Maze.new(N, START, room.rng)
	for cell = 1, N * N do
		for _, other in { cell % N ~= 0 and cell + 1 or nil, cell + N <= N * N and cell + N or nil } do
			if maze.open[cell][other] then continue end
			local mid, sideways = (center(cell) + center(other)) / 2, other == cell + 1
			local cf = room.cf * C(mid)
			Build.part(room.model, V(sideways and 1 or 11, 17, sideways and 11 or 1), cf * C(0, 8.5, 0), RGB(0, 0, 0), nil, { Transparency = 1, Name = "Wall" })
			table.insert(self.walls, Build.part(room.model, V(sideways and 0.8 or 10.8, 2.4, sideways and 10.8 or 0.8), cf * C(0, 1.2, 0), RGB(60, 255, 170), Enum.Material.Neon, { Transparency = 1, CanCollide = false, Name = "Glow" }))
		end
	end
	self.key = room.solve(center(maze.far)) -- in plain sight; getting there is the puzzle

	local spots = {}
	for cell = 1, N * N do
		if cell ~= START and cell ~= maze.far and maze.distance[cell] > 2 then table.insert(spots, cell) end
	end
	self.cat = center(spots[room.rng:NextInteger(1, #spots)])
	for _, p in kitty(room.model, room.cf * C(self.cat)):GetChildren() do p.CanCollide = false end
	return self
end

function Glitch:light(on)
	self.lit = on
	for _, p in self.walls do p.Transparency = on and 0.25 or 1 end
end

function Glitch:step(now, players)
	local nearCat = false
	for _, p in players do
		if (p.pos - self.cat).Magnitude < 4.2 then nearCat = true end
	end
	if nearCat and not self.touchingCat then self.room.say("You found the glitch cat! Meow!", "meow") end
	self.touchingCat = nearCat

	if self.done then return end
	if self.key.holder then -- the way back is easy
		self.done = true
		self:light(true)
		self.room.say("The maze is broken! Walk back out")
	elseif now >= self.at then
		self:light(not self.lit)
		self.at = now + (self.lit and FLASH or self.room.rng:NextNumber(1.2, 2.6))
	end
end

return Glitch
