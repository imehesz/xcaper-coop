-- Turning pipe tiles. tile = { shape = "straight" | "bend", turns = 0..3 }. Sides: 0 up, 1 right, 2 down, 3 left.
-- Plain logic, easy to test.
local Pipes = { SIZE = 5 }
local N = Pipes.SIZE
local STEP = { [0] = { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }
local OPEN = { straight = { 1, 3 }, bend = { 0, 1 } }

local function out(tile, into) -- come in at side `into`, leave at the other end (nil: closed on that side)
	local a, b = (OPEN[tile.shape][1] + tile.turns) % 4, (OPEN[tile.shape][2] + tile.turns) % 4
	return into == a and b or into == b and a or nil
end

-- Follow the power from the left of row `from`. Returns the lit tiles in order, and whether it gets out right of row `to`.
function Pipes.flow(tiles, from, to)
	local lit, c, r, into = {}, 1, from, 3
	while c >= 1 and c <= N and r >= 1 and r <= N do
		local i = (r - 1) * N + c
		local leave = out(tiles[i], into)
		if not leave or table.find(lit, i) then return lit, false end
		table.insert(lit, i)
		c, r, into = c + STEP[leave][1], r + STEP[leave][2], (leave + 2) % 4
	end
	return lit, c == N + 1 and r == to
end

-- A random puzzle that can be solved: tiles, from, to, and the right turns for the way through.
function Pipes.puzzle(rng)
	local from, to = rng:NextInteger(1, N), rng:NextInteger(1, N)
	local path
	repeat -- wander from left to right until the way is nice and long
		local c, r, seen = 1, from, {}
		path = {}
		while true do
			table.insert(path, { c, r })
			seen[(r - 1) * N + c] = true
			if c == N and r == to then break end
			local ways = {}
			for side = 0, 3 do
				local nc, nr = c + STEP[side][1], r + STEP[side][2]
				if nc >= 1 and nc <= N and nr >= 1 and nr <= N and not seen[(nr - 1) * N + nc] then table.insert(ways, { nc, nr }) end
			end
			if #ways == 0 then break end
			local way = ways[rng:NextInteger(1, #ways)]
			c, r = way[1], way[2]
		end
		local last = path[#path]
	until last[1] == N and last[2] == to and #path >= 8 and #path <= 14

	local tiles, answer = {}, {}
	for i = 1, N * N do tiles[i] = { shape = rng:NextNumber() < 0.5 and "straight" or "bend", turns = rng:NextInteger(0, 3) } end
	local function side(a, b)
		for s = 0, 3 do if a[1] + STEP[s][1] == b[1] and a[2] + STEP[s][2] == b[2] then return s end end
		return nil
	end
	for k, spot in path do
		local a = side(spot, path[k - 1] or { 0, from }) :: number
		local b = side(spot, path[k + 1] or { N + 1, to }) :: number
		local i = (spot[2] - 1) * N + spot[1]
		local tile = { shape = (a + b) % 2 == 0 and "straight" or "bend", turns = 0 }
		while out(tile, a) ~= b do tile.turns += 1 end
		answer[i] = tile.turns
		tiles[i] = tile
	end
	repeat -- mix them up, so that almost nothing is lit at the start
		for i in answer do tiles[i].turns = rng:NextInteger(0, 3) end
	until #Pipes.flow(tiles, from, to) <= 1
	return { tiles = tiles, from = from, to = to, answer = answer }
end

return Pipes
