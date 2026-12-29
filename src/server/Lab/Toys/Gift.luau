-- Toy factory room 4: six cuddly toys with odd shapes. Fit them all into the box, then the lid closes.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Pads = require(script.Parent.Pads)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local N, CELL, MID = 5, 5, V(0, 0, 4) -- the box: cells along each side, their size, its middle
local SIZES = { 5, 4, 4, 4, 4, 4 }
local SMALL = 2.1 -- a cell of a toy that is carried or waiting
local DWELL = 0.55
local HOMES = {}
for i = 1, 6 do HOMES[i] = V(i <= 3 and -19.6 or 19.6, 0, ((i - 1) % 3) * 11 - 8) end
local COLORS = { RGB(226, 82, 70), RGB(72, 134, 220), RGB(248, 200, 64), RGB(96, 180, 92), RGB(166, 106, 200), RGB(244, 144, 180) }
local WOOD, CREAM, INSIDE, RED, YELLOW, DARK = RGB(122, 74, 46), RGB(246, 226, 188), RGB(206, 176, 140), RGB(214, 80, 58), RGB(244, 190, 66), RGB(48, 38, 44)
local FITS, NOT = RGB(130, 220, 120), RGB(240, 130, 116)

local Gift = {}
Gift.__index = Gift

local function index(c, r) return (r - 1) * N + c end
local function inside(c, r) return c >= 1 and c <= N and r >= 1 and r <= N end
local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

---------------------------------------------------------------- the puzzle

local function cut(rng) -- the box in six pieces: a list of cells each, or nil if it did not work out
	local used, pieces = {}, {}
	local sizes = table.clone(SIZES)
	rng:Shuffle(sizes)
	for _, size in sizes do
		local best, least
		for c = 1, N do for r = 1, N do -- begin where it is tightest
			if used[index(c, r)] then continue end
			local open = rng:NextNumber(0, 0.5)
			for _, d in SIDES do if inside(c + d[1], r + d[2]) and not used[index(c + d[1], r + d[2])] then open += 1 end end
			if not least or open < least then best, least = { c, r }, open end
		end end
		local piece = { best }
		used[index(best[1], best[2])] = true
		while #piece < size do
			local next = {}
			for _, cell in piece do
				for _, d in SIDES do
					local c, r = cell[1] + d[1], cell[2] + d[2]
					if inside(c, r) and not used[index(c, r)] then table.insert(next, { c, r }) end
				end
			end
			if #next == 0 then return nil end
			local pick = next[rng:NextInteger(1, #next)]
			used[index(pick[1], pick[2])] = true
			table.insert(piece, pick)
		end
		table.insert(pieces, piece)
	end
	return pieces
end

local function shape(cells) -- measured from the cell in its middle, plus a name that is the same for the same shape
	local mc, mr, lc, lr, hc, hr = 0, 0, 99, 99, 0, 0
	for _, cell in cells do
		mc += cell[1] / #cells
		mr += cell[2] / #cells
		lc, lr, hc, hr = math.min(lc, cell[1]), math.min(lr, cell[2]), math.max(hc, cell[1]), math.max(hr, cell[2])
	end
	local best, near
	for _, cell in cells do
		local far = (cell[1] - mc) ^ 2 + (cell[2] - mr) ^ 2
		if not near or far < near - 0.001 then best, near = cell, far end
	end
	local out, name = {}, {}
	for _, cell in cells do
		table.insert(out, { cell[1] - best[1], cell[2] - best[2] })
		table.insert(name, (cell[1] - lc) .. "-" .. (cell[2] - lr))
	end
	table.sort(name)
	return { cells = out, name = table.concat(name, " "), wide = hc - lc + 1, deep = hr - lr + 1, at = best }
end

local function ways(pieces, most) -- how many ways there are to fill the box (stops counting at most)
	local full, used, found = {}, {}, 0
	local function fill(i)
		while i <= N * N and full[i] do i += 1 end
		if i > N * N then found += 1 return end
		local c0, r0 = (i - 1) % N + 1, (i - 1) // N + 1
		for p, piece in pieces do
			if used[p] then continue end
			for _, first in piece.cells do
				local spots, fine = {}, true
				for _, cell in piece.cells do
					local c, r = c0 + cell[1] - first[1], r0 + cell[2] - first[2]
					if not inside(c, r) or full[index(c, r)] then fine = false break end
					table.insert(spots, index(c, r))
				end
				if not fine then continue end
				for _, s in spots do full[s] = true end
				used[p] = true
				fill(i + 1)
				used[p] = nil
				for _, s in spots do full[s] = nil end
				if found >= most then return end
			end
		end
	end
	fill(1)
	return found
end

function Gift.puzzle(rng)
	local spare
	for _ = 1, 4000 do
		local cells = cut(rng)
		if not cells then continue end
		local pieces, names, fine = {}, {}, true
		for i, list in cells do
			pieces[i] = shape(list)
			fine = fine and not names[pieces[i].name] and pieces[i].wide <= 4 and pieces[i].deep <= 4
			names[pieces[i].name] = true
		end
		if not fine then continue end
		spare = pieces
		if ways(pieces, 3) <= 2 then return pieces end
	end
	return spare
end

---------------------------------------------------------------- the room

-- A cuddly toy made of cells, with a face on its middle. cf: middle of that cell, on the floor
local function draw(p, cf, cells, size, high, color)
	local has = {}
	for _, cell in cells do has[cell[1] .. "," .. cell[2]] = true end
	for _, cell in cells do
		local at = cf * C(cell[1] * size, high / 2, cell[2] * size)
		part(p, V(size * 0.86, high, size * 0.86), at, color, nil, QUIET)
		part(p, V(size * 0.62, high * 1.1, size * 0.62), at, color:Lerp(CREAM, 0.16), nil, QUIET)
		if has[(cell[1] + 1) .. "," .. cell[2]] then part(p, V(size * 0.3, high * 0.9, size * 0.7), at * C(size / 2, 0, 0), color, nil, QUIET) end
		if has[cell[1] .. "," .. (cell[2] + 1)] then part(p, V(size * 0.7, high * 0.9, size * 0.3), at * C(0, 0, size / 2), color, nil, QUIET) end
	end
	local top = cf * C(0, high * 1.08, 0)
	for _, s in { -1, 1 } do
		Build.disc(p, size * 0.27, 0.12, top * C(s * size * 0.17, 0.03, -size * 0.08), RGB(255, 252, 244), nil, QUIET)
		Build.disc(p, size * 0.15, 0.14, top * C(s * size * 0.15, 0.06, -size * 0.05), DARK, nil, QUIET)
	end
	for i = -1, 1 do part(p, V(size * 0.11, 0.1, size * 0.06), top * C(i * size * 0.09, 0.04, size * (0.2 - math.abs(i) * 0.035)) * A(0, rad(i * 28), 0), DARK, nil, QUIET) end
end

function Gift:place(i) -- cell i of the box
	return MID + V(((i - 1) % N - (N - 1) / 2) * CELL, 0, ((i - 1) // N - (N - 1) / 2) * CELL)
end

function Gift.new(room)
	local self = setmetatable({ room = room, on = {}, tiles = {}, full = {}, toys = {}, shown = {} }, Gift)
	local m, cf, rng = room.model, room.cf, room.rng
	local pieces = Gift.puzzle(rng)

	local wide = N * CELL
	part(m, V(wide + 3, 0.16, wide + 3), cf * C(MID + V(0, 0.08, 0)), WOOD, nil, Build.SOFT)
	for i = 1, N * N do
		self.tiles[i] = part(m, V(CELL - 0.2, 0.2, CELL - 0.2), cf * C(self:place(i) + V(0, 0.12, 0)), INSIDE, nil, Build.SOFT)
	end
	for k = 0, 3 do -- the sides of the box, low enough to walk over
		local side = cf * C(MID) * A(0, k * math.pi / 2, 0)
		part(m, V(wide + 2.4, 1.3, 0.9), side * C(0, 0.65, wide / 2 + 0.6), RED, nil, QUIET)
		part(m, V(2.4, 1.36, 1), side * C(0, 0.68, wide / 2 + 0.6), YELLOW, nil, QUIET)
	end

	-- the toys, waiting left and right
	local order, answer = { 1, 2, 3, 4, 5, 6 }, {}
	rng:Shuffle(order)
	local folder = Build.model(m, "Pieces")
	for n, piece in pieces do
		local spot = HOMES[order[n]]
		Build.disc(m, 8.6, 0.12, cf * C(spot + V(0, 0.09, 0)), WOOD, nil, Build.SOFT)
		Build.disc(m, 8, 0.14, cf * C(spot + V(0, 0.1, 0)), CREAM:Lerp(COLORS[n], 0.35), nil, Build.SOFT) -- each toy only goes back to its own
		-- its middle on the stand, not the middle of its face
		local mc, mr = 0, 0
		for _, cell in piece.cells do
			mc += cell[1] / #piece.cells
			mr += cell[2] / #piece.cells
		end
		local shift = C(-mc * SMALL, 0, -mr * SMALL)
		local home = cf * C(spot + V(0, 0.3, 0))
		local toy = { home = home, kind = "Toy", n = n, cells = piece.cells, color = COLORS[n], spot = spot }
		toy.root = Build.rigid(folder, "Piece", home, function(p) draw(p, home * shift, piece.cells, SMALL, 1, COLORS[n]) end)
		self.toys[n] = toy
		answer[n] = index(piece.at[1], piece.at[2])
	end
	m:SetAttribute("Answer", table.concat(answer, ",")) -- for the test bot: where the middle of each toy goes
	m:SetAttribute("Homes", table.concat(order, ","))
	return self
end

function Gift:spots(toy, i) -- the cells it covers with its middle on cell i. Second result: does it fit?
	local c0, r0 = (i - 1) % N + 1, (i - 1) // N + 1
	local list, fits = {}, true
	for _, cell in toy.cells do
		local c, r = c0 + cell[1], r0 + cell[2]
		if inside(c, r) then
			table.insert(list, index(c, r))
			fits = fits and not self.full[index(c, r)]
		else
			fits = false
		end
	end
	return list, fits
end

function Gift:cell(pos) -- which cell of the box is this?
	local d = pos - MID
	local c, r = math.floor(d.X / CELL + N / 2) + 1, math.floor(d.Z / CELL + N / 2) + 1
	return inside(c, r) and index(c, r) or nil
end

function Gift:use(player, spot)
	local items = self.room.items
	local held = items:holding(player)
	if held and held.kind ~= "Toy" then return end
	if type(spot) == "string" then -- at a stand
		local toy = self.toys[tonumber(spot:sub(2))]
		if held == toy then items:release(player)
		elseif not held and not toy.holder and not toy.big then items:take(player, toy) end
		return
	end
	if held then
		local list, fits = self:spots(held, spot)
		if not fits then return end -- stays red until you go somewhere else
		items:release(player, held.home * C(0, -40, 0)) -- the small one is out of sight while the big one lies there
		for _, i in list do self.full[i] = held end
		held.big, held.list = Build.model(self.room.model, "Big"), list
		draw(held.big, self.room.cf * C(self:place(spot) + V(0, 0.2, 0)), held.cells, CELL, 1.5, held.color)
		local count = 0
		for _ in self.full do count += 1 end
		if count == N * N then self:close() else self.room.say(`{N * N - count} squares to go`) end
		return
	end
	local toy = self.full[spot]
	if toy and items:take(player, toy) then
		toy.big:Destroy()
		toy.big = nil
		for _, i in toy.list do self.full[i] = nil end
	end
end

function Gift:close()
	self.solved = true
	for _, tile in self.tiles do tile.Color = INSIDE end
	local m, at, wide = self.room.model, self.room.cf * C(MID), N * CELL
	part(m, V(wide + 3, 1, wide + 3), at * C(0, 2.2, 0), RED:Lerp(CREAM, 0.1), nil, Build.SOFT)
	part(m, V(wide + 3.1, 1.1, 3), at * C(0, 2.2, 0), YELLOW, nil, QUIET)
	part(m, V(3, 1.12, wide + 3.1), at * C(0, 2.2, 0), YELLOW, nil, QUIET)
	for _, s in { -1, 1 } do
		Build.blob(m, V(7.4, 2.4, 4.4), at * C(s * 3.6, 3.7, 0) * A(0, rad(s * 24), rad(s * 14)), YELLOW:Lerp(CREAM, 0.2), nil, QUIET)
		Build.blob(m, V(3.6, 1.6, 2), at * C(s * 4, 4.2, 0) * A(0, rad(s * 24), rad(s * 14)), YELLOW:Lerp(WOOD, 0.35), nil, QUIET)
	end
	Build.blob(m, V(3, 2.4, 3), at * C(0, 3.8, 0), YELLOW, nil, QUIET)
	self.room.say("It all fits! Your key is by the door")
	self.room.solve(V(0, 0, -15))
end

function Gift:step(now, players)
	if self.solved then return end
	if #players > 0 and not self.told then
		self.told = true
		self.room.say("Pack all six toys into the box, without a gap")
	end
	for _, toy in self.toys do -- somebody walked out with it: back on its stand
		if not toy.holder and not toy.big then toy.root.CFrame = toy.home end
	end
	Pads.step(self.on, now, players, DWELL, function(p)
		for n, toy in self.toys do
			if (p.pos - toy.spot).Magnitude < 3.8 then return "h" .. n end
		end
		return self:cell(p.pos)
	end, function(player, spot) return self:use(player, spot) end)
	if self.solved then return end

	-- where would it go?
	local paint = {}
	for _, p in players do
		local toy, i = self.room.items:holding(p.player), self:cell(p.pos)
		if toy and toy.kind == "Toy" and i then
			local list, fits = self:spots(toy, i)
			for _, s in list do paint[s] = fits and FITS or NOT end
		end
	end
	for i, tile in self.tiles do
		local color = paint[i] or INSIDE
		if self.shown[i] ~= color then
			self.shown[i], tile.Color = color, color
		end
	end
end

return Gift
