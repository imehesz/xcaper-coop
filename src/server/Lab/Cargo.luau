-- Pushing crates onto marks. Plain logic: a board, and puzzles made by playing backwards from the solved board,
-- so every puzzle can be solved. Cells are numbered row by row; row 0 (by the door) is only for people.
local Cargo = { COLS = 7, ROWS = 6 }
local COLS, ROWS = Cargo.COLS, Cargo.ROWS
local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

function Cargo.spot(i) return (i - 1) % COLS + 1, (i - 1) // COLS + 1 end

function Cargo.index(c, r) return c >= 1 and c <= COLS and r >= 1 and r <= ROWS and (r - 1) * COLS + c or nil end

-- Can a crate be in this cell? crates = { [cell] = true or anything }
function Cargo.free(walls, crates, c, r)
	local i = Cargo.index(c, r)
	return i ~= nil and not walls[i] and not crates[i]
end

-- Everywhere you can walk from (c, r): { [c .. "," .. r] style number } with row 0 included, and its lowest number.
local function area(walls, crates, c, r)
	local seen, queue, low = {}, { { c, r } }, math.huge
	seen[r * COLS + c] = true
	local at = 1
	while queue[at] do
		local qc, qr = queue[at][1], queue[at][2]
		low = math.min(low, qr * COLS + qc)
		for _, d in DIRS do
			local nc, nr = qc + d[1], qr + d[2]
			local key = nr * COLS + nc
			if nc >= 1 and nc <= COLS and nr >= 0 and nr <= ROWS and not seen[key] and (nr == 0 or Cargo.free(walls, crates, nc, nr)) then
				seen[key] = true
				table.insert(queue, { nc, nr })
			end
		end
		at += 1
	end
	return seen, low
end

local function name(list, low)
	table.sort(list)
	return table.concat(list, ",") .. ":" .. low
end

-- All boards you can get to by pulling crates away from the marks, up to `most` pulls.
-- Returns those with the door side reachable and no crate on a mark, by number of pushes to solve.
local function backwards(walls, goals, most)
	local found, seen, level = {}, {}, {}
	local crates = {}
	for _, g in goals do crates[g] = true end
	for r = 0, ROWS do -- the last push can end on any side
		for c = 1, COLS do
			if r == 0 or Cargo.free(walls, crates, c, r) then
				local _, low = area(walls, crates, c, r)
				local key = name(table.clone(goals), low)
				if not seen[key] then
					seen[key] = true
					table.insert(level, { list = table.clone(goals), c = c, r = r })
				end
			end
		end
	end
	for pushes = 1, most do
		local after = {}
		for _, state in level do
			local set = {}
			for _, i in state.list do set[i] = true end
			local walk = area(walls, set, state.c, state.r)
			for k, i in state.list do
				local c, r = Cargo.spot(i)
				for _, d in DIRS do
					local pc, pr, bc, br = c + d[1], r + d[2], c + 2 * d[1], r + 2 * d[2]
					if not Cargo.free(walls, set, pc, pr) or not walk[pr * COLS + pc] then continue end
					if not (Cargo.free(walls, set, bc, br) or br == 0 and bc >= 1 and bc <= COLS) then continue end
					local list = table.clone(state.list)
					list[k] = Cargo.index(pc, pr)
					local there = {}
					for _, j in list do there[j] = true end
					local open, low = area(walls, there, bc, br)
					local key = name(list, low)
					if seen[key] then continue end
					seen[key] = true
					table.insert(after, { list = list, c = bc, r = br })
					if open[1] or low <= COLS then
						local clear = true
						for _, g in goals do if there[g] then clear = false end end
						if clear then
							found[pushes] = found[pushes] or {}
							table.insert(found[pushes], list)
						end
					end
				end
			end
		end
		level = after
	end
	return found
end

-- A random puzzle: walls, goals, crates (lists of cells) and the least number of pushes.
function Cargo.puzzle(rng, count, least, most)
	local best
	for _ = 1, 12 do
		local walls, cells = {}, {}
		for _ = 1, 9 do walls[rng:NextInteger(1, COLS * ROWS)] = true end
		for i = 1, COLS * ROWS do if not walls[i] then table.insert(cells, i) end end
		local goals = {}
		while #goals < count do
			local i = cells[rng:NextInteger(1, #cells)]
			if not table.find(goals, i) then table.insert(goals, i) end
		end
		local found = backwards(walls, goals, most)
		for pushes = most, 1, -1 do
			if found[pushes] and (not best or pushes > best.pushes) then
				best = { walls = walls, goals = goals, crates = found[pushes][rng:NextInteger(1, #found[pushes])], pushes = pushes }
				break
			end
		end
		if best and best.pushes >= least then break end
	end
	return best
end

return Cargo
