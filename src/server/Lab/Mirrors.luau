-- Rules for the Sunbeam room: a 5x5 floor with mirrors ("/" or "\") and stone blocks ("#"). Row 1 is at the door.
local Mirrors = { SIZE = 5 }
local SIZE = Mirrors.SIZE

function Mirrors.index(c, r) return (r - 1) * SIZE + c end

-- Follow the light in from the left at row `from`. Returns the corner points and which mirrors it touched;
-- the last point is where it ends: outside the floor, or in a stone block.
function Mirrors.trace(cells, from)
	local c, r, dc, dr = 0, from, 1, 0
	local points, hits, seen = { { c, r } }, 0, {}
	for _ = 1, 200 do
		c, r = c + dc, r + dr
		local cell = c >= 1 and c <= SIZE and r >= 1 and r <= SIZE and cells[Mirrors.index(c, r)]
		if cell == false then table.insert(points, { c, r }) return points, hits, seen end
		if cell then
			table.insert(points, { c, r })
			if cell == "#" then return points, hits, seen end
			if not seen[Mirrors.index(c, r)] then
				seen[Mirrors.index(c, r)] = true
				hits += 1
			end
			if cell == "/" then dc, dr = -dr, -dc else dc, dr = dr, dc end
		end
	end
	return points, hits, seen
end

function Mirrors.reaches(cells, from, to)
	local points = Mirrors.trace(cells, from)
	local last = points[#points]
	return last[1] == SIZE + 1 and last[2] == to
end

function Mirrors.turn(cells, i) cells[i] = cells[i] == "/" and "\\" or "/" end

-- true when one or two turns are already enough
local function easy(cells, from, to)
	local ids = {}
	for i, cell in cells do if cell ~= "#" then table.insert(ids, i) end end
	for a = 1, #ids do
		for b = a, #ids do
			local try = table.clone(cells)
			Mirrors.turn(try, ids[a])
			if b ~= a then Mirrors.turn(try, ids[b]) end
			if Mirrors.reaches(try, from, to) then return true end
		end
	end
	return false
end

-- Made backwards: find a long way through, then turn some of its mirrors. So there is always a solution.
function Mirrors.puzzle(rng, mirrors, blocks, touch)
	local ROWS = { 1, 3, 4, 5 } -- row 2 is where the torches hang
	while true do
		local order = table.create(SIZE * SIZE, 0)
		for i in order do order[i] = i end
		rng:Shuffle(order)
		local cells = {}
		for k = 1, mirrors do cells[order[k]] = rng:NextInteger(0, 1) == 0 and "/" or "\\" end
		local from = ROWS[rng:NextInteger(1, #ROWS)]
		local points, hits, seen = Mirrors.trace(cells, from)
		local last = points[#points]
		if hits < touch or last[1] ~= SIZE + 1 or last[2] == 2 then continue end
		local solution, to = table.clone(cells), last[2]
		-- stones where the solution does not pass
		local lit = {}
		for i = 2, #points do
			local a, b = points[i - 1], points[i]
			for s = 0, math.max(math.abs(a[1] - b[1]), math.abs(a[2] - b[2])) do
				local c, r = a[1] + math.sign(b[1] - a[1]) * s, a[2] + math.sign(b[2] - a[2]) * s
				if c >= 1 and c <= SIZE and r >= 1 and r <= SIZE then lit[Mirrors.index(c, r)] = true end
			end
		end
		local stones = 0
		for k = mirrors + 1, #order do
			if stones < blocks and not lit[order[k]] and order[k] ~= 3 then -- 3 = right in front of the door
				cells[order[k]], solution[order[k]] = "#", "#"
				stones += 1
			end
		end
		local turned = 0
		for i, cell in table.clone(cells) do
			if cell ~= "#" and rng:NextInteger(0, 1) == 1 then
				Mirrors.turn(cells, i)
				if seen[i] then turned += 1 end
			end
		end
		local _, now = Mirrors.trace(cells, from)
		if turned >= 3 and now <= 3 and not Mirrors.reaches(cells, from, to) and not easy(cells, from, to) then
			return { cells = cells, solution = solution, from = from, to = to }
		end
	end
end

return Mirrors
