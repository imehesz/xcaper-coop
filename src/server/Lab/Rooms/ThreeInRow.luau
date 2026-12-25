-- Room 3: choose X or O, then beat the computer at three in a row by standing on the tiles.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Board = require(script.Parent.Parent.Board)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local NEON = Enum.Material.Neon

local COLOR = { X = RGB(80, 230, 120), O = RGB(255, 90, 90) }
local BUTTONS = { O = V(-12, 0, -17), X = V(12, 0, -17) }
local STEP, DWELL, THINK = 8, 0.3, 0.7
local TILE, EDGE = RGB(46, 62, 94), RGB(122, 167, 255)

local function mark(parent, symbol, cf, size) -- list of parts
	local list = {}
	if symbol == "X" then
		for _, s in { -1, 1 } do table.insert(list, Build.part(parent, V(size, 0.25, size * 0.2), cf * A(0, s * math.pi / 4, 0), COLOR.X, NEON, Build.SOFT)) end
	else
		for i = 1, 14 do
			table.insert(list, Build.part(parent, V(size * 0.2, 0.25, size * 0.2), cf * A(0, i * math.pi / 7, 0) * C(0, 0, size * 0.38), COLOR.O, NEON, Build.SOFT))
		end
	end
	return list
end

local ThreeInRow = {}
ThreeInRow.__index = ThreeInRow

function ThreeInRow.new(room)
	local self = setmetatable({ room = room, tiles = {}, phase = "choose", on = {}, onButton = {} }, ThreeInRow)
	for symbol, pos in BUTTONS do
		local cf = room.cf * C(pos)
		Build.disc(room.model, 7, 0.4, cf * C(0, 0.2, 0), COLOR[symbol], NEON)
		Build.disc(room.model, 6.2, 0.5, cf * C(0, 0.25, 0), RGB(28, 38, 60))
		mark(room.model, symbol, cf * C(0, 0.55, 0), 3.8)
	end
	for i = 1, 9 do
		local pos = V(((i - 1) % 3 - 1) * STEP, 0, (math.floor((i - 1) / 3) - 1) * STEP + 5)
		local cf = room.cf * C(pos)
		Build.part(room.model, V(7.4, 0.2, 7.4), cf * C(0, 0.1, 0), EDGE, NEON, Build.SOFT)
		local tile = { pos = pos, base = Build.part(room.model, V(7, 0.3, 7), cf * C(0, 0.15, 0), TILE), marks = {} }
		for _, symbol in { "X", "O" } do tile.marks[symbol] = mark(room.model, symbol, cf * C(0, 0.45, 0), 5) end
		self.tiles[i] = tile
	end
	self:clear()
	return self
end

function ThreeInRow:show(i, symbol)
	self.cells[i] = symbol
	for s, list in self.tiles[i].marks do
		for _, p in list do p.Transparency = s == symbol and 0 or 1 end
	end
end

function ThreeInRow:clear()
	self.cells = {}
	for i = 1, 9 do
		self:show(i, false)
		self.tiles[i].base.Color = TILE
	end
end

-- true when the round is over
function ThreeInRow:judge(now)
	local symbol, line = Board.winner(self.cells)
	if not symbol and #Board.free(self.cells) > 0 then return false end
	for _, i in line or {} do self.tiles[i].base.Color = COLOR[symbol]:Lerp(TILE, 0.45) end
	if symbol == self.mine then
		self.phase = "solved"
		self.room.say("Three in a row! Here is the key")
		self.room.solve(V(0, 0, 21))
	else
		self.phase, self.at = "over", now + 2
		self.room.say(symbol and "The computer wins! Try again" or "A draw! Try again")
	end
	return true
end

function ThreeInRow:step(now, players)
	if self.phase == "solved" then return end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		-- buttons: choose a side, or change your mind and start over
		local button
		for symbol, pos in BUTTONS do
			if (p.pos - pos).Magnitude < 3.3 then button = symbol end
		end
		if button and self.onButton[p.player] ~= button and self.phase ~= "over" then
			self.mine, self.theirs = button, button == "X" and "O" or "X"
			self:clear()
			self.phase = "yours"
			self.room.say(`You are {button}. Stand on a tile!`)
		end
		self.onButton[p.player] = button

		-- tiles: stand still for a moment, so running across does nothing
		local cell
		for i, tile in self.tiles do
			local d = p.pos - tile.pos
			if math.abs(d.X) < 3.2 and math.abs(d.Z) < 3.2 then cell = i end
		end
		local on = self.on[p.player]
		if not on or on.cell ~= cell then
			on = { cell = cell, since = now }
			self.on[p.player] = on
		end
		if self.phase == "yours" and cell and not on.used and now - on.since >= DWELL and not self.cells[cell] then
			on.used = true
			self:show(cell, self.mine)
			if not self:judge(now) then
				self.phase, self.at = "thinking", now + THINK
				self.room.say("The computer is thinking...")
			end
		end
	end
	for player in self.on do
		if not seen[player] then self.on[player], self.onButton[player] = nil, nil end
	end

	if self.phase == "thinking" and now >= self.at then
		self:show(Board.reply(self.cells, self.theirs, self.mine, self.room.rng), self.theirs)
		if not self:judge(now) then
			self.phase = "yours"
			self.room.say(`Your turn! You are {self.mine}`)
		end
	elseif self.phase == "over" and now >= self.at then
		self:clear()
		self.phase = "yours"
		self.room.say(`New round! You are {self.mine}`)
	end
end

return ThreeInRow
