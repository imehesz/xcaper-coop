-- Room 8: color sudoku. Stand on an open tile and it steps through the colors.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Grid = require(script.Parent.Parent.Grid)
local Palette = require(script.Parent.Parent.Palette)
local V, C, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local NEON = Enum.Material.Neon

local GIVEN = 8
local DWELL, NEXT = 0.5, 1.4 -- seconds until a tile changes, and until it changes again
local AT = { -13.9, -5, 5, 13.9 } -- a wider gap in the middle, so the 2x2 blocks stand out
local MID = 4
local TILE, EDGE, STEEL = RGB(46, 62, 94), RGB(122, 167, 255), RGB(150, 162, 188)

local Sudoku = {}
Sudoku.__index = Sudoku

function Sudoku.new(room)
	local self = setmetatable({ room = room, tiles = {}, on = {} }, Sudoku)
	self.grid = Grid.puzzle(GIVEN, room.rng)
	for _, x in { -9.45, 9.45 } do
		for _, z in { -9.45, 9.45 } do Build.part(room.model, V(18.2, 0.12, 18.2), room.cf * C(x, 0.07, z + MID), RGB(92, 112, 150), nil, Build.SOFT) end
	end
	for i = 1, 16 do
		local pos = V(AT[(i - 1) % 4 + 1], 0, AT[(i - 1) // 4 + 1] + MID)
		local cf, given = room.cf * C(pos), self.grid[i]
		local edge = Build.part(room.model, V(8.4, 0.2, 8.4), cf * C(0, 0.12, 0), given and STEEL or EDGE, not given and NEON or nil, Build.SOFT)
		local base = Build.part(room.model, V(7.8, 0.3, 7.8), cf * C(0, 0.16, 0), given and Palette[given].color or TILE, nil, { Name = "Tile" .. i })
		if given then -- bolted down
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do Build.disc(room.model, 1, 0.3, cf * C(x * 3.1, 0.35, z * 3.1), STEEL, nil, Build.SOFT) end
			end
		end
		self.tiles[i] = { pos = pos, base = base, edge = edge, given = given ~= false }
	end
	return self
end

function Sudoku:change(i)
	self.grid[i] = (self.grid[i] or 0) % 4 + 1
	self.tiles[i].base.Color = Palette[self.grid[i]].color
	local left = 0
	for _, color in self.grid do if not color then left += 1 end end
	if left > 0 then
		self.room.say(left == 1 and "1 tile left" or `{left} tiles left`)
	elseif Grid.solved(self.grid) then
		self.solved = true
		for _, tile in self.tiles do tile.edge.Color, tile.edge.Material = RGB(80, 255, 120), NEON end
		self.room.say("Solved! Here is the key")
		self.room.solve(V(0, 0, MID))
	else
		self.room.say("Not quite right yet", "bad")
	end
end

function Sudoku:step(now, players)
	if self.solved then return end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local cell
		for i, tile in self.tiles do
			local d = p.pos - tile.pos
			if math.abs(d.X) < 3.6 and math.abs(d.Z) < 3.6 then cell = i end
		end
		local on = self.on[p.player]
		if not on or on.cell ~= cell then
			on = { cell = cell, at = now + DWELL }
			self.on[p.player] = on
		end
		if cell and now >= on.at and not self.tiles[cell].given then
			on.at = now + NEXT
			self:change(cell)
			if self.solved then return end
		end
	end
	for player in self.on do
		if not seen[player] then self.on[player] = nil end
	end
end

return Sudoku
