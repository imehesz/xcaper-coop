-- Space room 7: a maze of orange and blue blocks. A flip pad sends one color to the ceiling and drops the other.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Flip = require(script.Parent.Parent.Flip)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local part = Build.part
local NEON = Enum.Material.Neon

local CELL, EDGE = 5, -11.6
local UP = 9.5 -- how high the blocks float
local COLORS = { RGB(255, 130, 40), RGB(60, 130, 255) }
local PAD = RGB(200, 110, 255)

local Room = {}
Room.__index = Room

local function place(c, r) return V((c - 5) * CELL, 0, EDGE + (r - 0.5) * CELL) end -- 9 x 7 cells

local function spot(i)
	local c, r = Flip.spot(i)
	return place(c * 2 - 1, r * 2 - 1)
end

function Room.new(room)
	local self = setmetatable({ room = room, blocks = {}, pads = {}, on = {}, down = 1 }, Room)
	local m, puzzle = room.model, Flip.puzzle(room.rng)
	local mid = room.cf * C(0, 0, EDGE + 3.5 * CELL)
	part(m, V(45, 0.1, 35), mid * C(0, 0.06, 0), RGB(92, 102, 134), nil, Build.SOFT)

	for _, s in { -1, 1 } do -- no way around the maze
		part(m, V(2.5, 1.6, 35), mid * C(s * 23.75, 0.8, 0), RGB(190, 200, 216))
		part(m, V(2.5, 18, 35), mid * C(s * 23.75, 9, 0), PAD, nil, { Transparency = 1 })
	end
	part(m, V(50, 1.6, 1.6), mid * C(0, 0.8, 18.3), RGB(190, 200, 216))
	part(m, V(50, 18, 1.6), mid * C(0, 9, 18.3), PAD, nil, { Transparency = 1 })

	local function wall(pos)
		local cf = room.cf * C(pos)
		part(m, V(CELL, 18, CELL), cf * C(0, 9, 0), RGB(44, 54, 88), nil, { Transparency = 1 })
		part(m, V(CELL, 2.2, CELL), cf * C(0, 1.1, 0), RGB(44, 54, 92), nil, Build.SOFT)
		part(m, V(CELL - 0.7, 0.2, CELL - 0.7), cf * C(0, 2.25, 0), RGB(70, 82, 122), nil, Build.SOFT)
	end
	for c = 2, 8, 2 do for r = 2, 6, 2 do wall(place(c, r)) end end
	for k, e in Flip.EDGES do
		local kind = puzzle.kinds[k]
		local pos = (spot(e[1]) + spot(e[2])) / 2
		if kind == 3 then wall(pos) end
		if kind ~= 1 and kind ~= 2 then continue end
		local color, cf = COLORS[kind], room.cf * C(pos)
		part(m, V(CELL - 0.2, 0.12, CELL - 0.2), cf * C(0, 0.1, 0), color, nil, Build.SOFT)
		part(m, V(CELL - 0.9, 0.16, CELL - 0.9), cf * C(0, 0.12, 0), color:Lerp(RGB(30, 36, 66), 0.75), nil, Build.SOFT)
		local block = { pos = pos, kind = kind, parts = {}, isDown = true }
		block.solid = part(m, V(CELL, 18, CELL), cf * C(0, 9, 0), color, nil, { Transparency = 1 })
		local function add(p) block.parts[p] = p.CFrame end
		add(Props.add(m, "GravBlock", V(4.7, 3.4, 4.7), cf * C(0, 1.8, 0)))
		add(Build.disc(m, 3.3, 0.24, cf * C(0, 3.5, 0), color, nil, Build.SOFT))
		add(part(m, V(4.76, 0.5, 4.76), cf * C(0, 0.55, 0), color, nil, Build.SOFT))
		add(part(m, V(4.76, 0.5, 4.76), cf * C(0, 3, 0), color, nil, Build.SOFT))
		table.insert(self.blocks, block)
	end
	for i in puzzle.pads do
		local cf = room.cf * C(spot(i))
		local ring = Build.disc(m, 4.6, 0.2, cf * C(0, 0.14, 0), PAD, NEON, Build.SOFT)
		Build.disc(m, 3.9, 0.24, cf * C(0, 0.14, 0), RGB(44, 30, 84), nil, Build.SOFT)
		Build.text(part(m, V(3.5, 3.5, 0.1), cf * C(0, 0.3, 0) * A(-math.pi / 2, 0, 0), PAD, nil, { Transparency = 1, CanCollide = false }), "FLIP", RGB(240, 215, 255), 30)
		table.insert(self.pads, { pos = spot(i), ring = ring })
	end

	self.goal = spot(puzzle.goal)
	local g = room.cf * C(self.goal)
	Build.disc(m, 4.7, 0.24, g * C(0, 0.14, 0), RGB(70, 230, 255), NEON, Build.SOFT)
	Build.disc(m, 4, 0.28, g * C(0, 0.14, 0), RGB(50, 62, 96), nil, Build.SOFT)
	self.shown = Props.add(m, "Cell", 3.4, g * C(0, 4, 0) * A(0, 0, 0.2), { Transparency = 0.35 })
	Build.light(self.shown, RGB(70, 230, 255), 12, 2)
	self:settle({}, 0)
	return self
end

-- Send every block where it belongs. A block never comes down on somebody: it waits.
function Room:settle(players, seconds)
	for _, b in self.blocks do
		local down = b.kind == self.down and not self.solved
		if down == b.isDown then continue end
		if down then
			local clear = true
			for _, p in players do
				local d = p.pos - b.pos
				if math.abs(d.X) < 3.3 and math.abs(d.Z) < 3.3 then clear = false end
			end
			if not clear then continue end
		end
		b.isDown = down
		b.solid.CanCollide = down
		for p, home in b.parts do
			local goal = { CFrame = down and home or home + V(0, UP, 0), Transparency = down and 0 or 0.88 }
			if seconds == 0 then
				p.CFrame, p.Transparency = goal.CFrame, goal.Transparency
			else
				TweenService:Create(p, TweenInfo.new(seconds, down and Enum.EasingStyle.Bounce or Enum.EasingStyle.Quad), goal):Play()
			end
		end
	end
end

function Room:step(_, players)
	if self.solved then return end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		if (p.pos - self.goal).Magnitude < 2.4 then
			self.solved = true
			self.shown:Destroy()
			self:settle(players, 0.7)
			self.room.say("Got it! All blocks are floating")
			self.room.solve(self.goal)
			return
		end
		local was, at = self.on[p.player], nil
		for _, pad in self.pads do
			local d = p.pos - pad.pos
			local reach = was == pad and 3 or 2.3 -- leave it properly before it works again
			if math.abs(d.X) < reach and math.abs(d.Z) < reach then at = pad end
		end
		if at and at ~= was then
			self.down = 3 - self.down
			self.room.say(self.down == 1 and "Flip! Blue is up, orange is down" or "Flip! Orange is up, blue is down")
		end
		self.on[p.player] = at
	end
	for player in self.on do if not seen[player] then self.on[player] = nil end end
	self:settle(players, 0.45)
end

return Room
