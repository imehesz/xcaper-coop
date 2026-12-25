-- Sliding on ice: you go straight until something stops you. Plain logic, used by server and client.
-- blocks = list of COLS * ROWS booleans, row by row. Row 0 is the safe floor by the door.
local Slide = { COLS = 9, ROWS = 7, CELL = 5, EDGE = -12.5 } -- EDGE: z where the ice starts
local COLS, ROWS = Slide.COLS, Slide.ROWS
local DIRS = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }

function Slide.index(c, r) return (r - 1) * COLS + c end

function Slide.position(c, r) return Vector3.new((c - (COLS + 1) / 2) * Slide.CELL, 0, Slide.EDGE + (r - 0.5) * Slide.CELL) end

-- Where you stop. r = 0 means you left the ice.
function Slide.run(blocks, c, r, dc, dr)
	while true do
		local nc, nr = c + dc, r + dr
		if nr == 0 and dr < 0 then return c, 0 end
		if nc < 1 or nc > COLS or nr < 1 or nr > ROWS or blocks[Slide.index(nc, nr)] then return c, r end
		c, r = nc, nr
	end
end

-- Slides needed to stop on each cell, coming in from the door side.
local function distances(blocks)
	local far, queue = {}, {}
	local function reach(c, r, steps)
		if r > 0 and not far[Slide.index(c, r)] then
			far[Slide.index(c, r)] = steps
			table.insert(queue, { c, r })
		end
	end
	for c = 1, COLS do
		if not blocks[Slide.index(c, 1)] then
			local ec, er = Slide.run(blocks, c, 0, 0, 1)
			reach(ec, er, 1)
		end
	end
	local at = 1
	while queue[at] do
		local c, r = queue[at][1], queue[at][2]
		for _, d in DIRS do
			local nc, nr = Slide.run(blocks, c, r, d[1], d[2])
			reach(nc, nr, far[Slide.index(c, r)] + 1)
		end
		at += 1
	end
	return far, queue
end

-- Can you still get out (or to the goal) from everywhere you can end up? Otherwise it would be a trap.
local function fair(blocks, queue, goal)
	local good, changed = { [goal] = true }, true
	while changed do
		changed = false
		for _, spot in queue do
			local i = Slide.index(spot[1], spot[2])
			if good[i] then continue end
			for _, d in DIRS do
				local c, r = Slide.run(blocks, spot[1], spot[2], d[1], d[2])
				if r == 0 or good[Slide.index(c, r)] then
					good[i], changed = true, true
					break
				end
			end
		end
	end
	for _, spot in queue do if not good[Slide.index(spot[1], spot[2])] then return false end end
	return true
end

-- A random puzzle: blocks, the goal cell and how many slides the shortest way takes.
function Slide.puzzle(rng, least, most)
	local best
	for _ = 1, 600 do
		local blocks = table.create(COLS * ROWS, false)
		for _ = 1, 12 do blocks[rng:NextInteger(1, COLS * ROWS)] = true end
		local far, queue = distances(blocks)
		for _, spot in queue do
			local i = Slide.index(spot[1], spot[2])
			local steps = far[i]
			if steps <= most and (not best or steps > best.steps) and fair(blocks, queue, i) then
				best = { blocks = blocks, goal = spot, steps = steps }
			end
		end
		if best and best.steps >= least then break end
	end
	return best
end

return Slide
