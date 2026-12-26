-- The gravity maze: 5 x 4 spots with 31 passages between them. A passage is open, a wall, or a block of group 1 or 2.
-- Only one group is down at a time; walking onto a flip pad swaps them. Plain logic, easy to test.
local Flip = { COLS = 5, ROWS = 4 }
local COLS, ROWS = Flip.COLS, Flip.ROWS

function Flip.spot(i) return (i - 1) % COLS + 1, (i - 1) // COLS + 1 end

-- All passages: { a, b } between two spots.
local EDGES = {}
for i = 1, COLS * ROWS do
	local c, r = Flip.spot(i)
	if c < COLS then table.insert(EDGES, { i, i + 1 }) end
	if r < ROWS then table.insert(EDGES, { i, i + COLS }) end
end
Flip.EDGES = EDGES

-- Can you pass? kind: 0 open, 3 wall, 1 or 2 a block. down = the group that is down.
local function open(kind, down) return kind == 0 or kind ~= 3 and kind ~= down end

-- Every state you can get into from the door. State = spot (0 = floor by the door) * 10 + group that is down.
local function explore(kinds, pads)
	local near = {}
	for k, e in EDGES do
		for side = 1, 2 do
			near[e[side]] = near[e[side]] or {}
			table.insert(near[e[side]], { to = e[3 - side], kind = kinds[k] })
		end
	end
	local info, queue = { [1] = { steps = 0, flips = 0 } }, { 1 }
	local back = {} -- who leads here
	local at = 1
	while queue[at] do
		local state = queue[at]
		local i, down = state // 10, state % 10
		local function go(to)
			local flips = pads[to] and 1 or 0
			local after = to * 10 + (flips == 1 and 3 - down or down)
			back[after] = back[after] or {}
			table.insert(back[after], state)
			if not info[after] then
				info[after] = { steps = info[state].steps + 1, flips = info[state].flips + flips }
				table.insert(queue, after)
			end
		end
		if i == 0 then
			for c = 1, COLS do go(c) end
		else
			if i <= COLS then go(0) end
			for _, way in near[i] do if open(way.kind, down) then go(way.to) end end
		end
		at += 1
	end
	return info, back, queue
end

-- From everywhere you can end up, can you still reach the goal?
local function fair(back, queue, goal)
	local good, list = {}, {}
	for down = 1, 2 do
		good[goal * 10 + down] = true
		table.insert(list, goal * 10 + down)
	end
	local at = 1
	while list[at] do
		for _, from in back[list[at]] or {} do
			if not good[from] then good[from] = true table.insert(list, from) end
		end
		at += 1
	end
	for _, state in queue do if not good[state] then return false end end
	return true
end

-- A random maze: kinds per passage, flip pads, the goal, and the length of the shortest way.
function Flip.puzzle(rng)
	local best
	for _ = 1, 400 do
		local kinds, pads = {}, {}
		for k in EDGES do
			local x = rng:NextNumber()
			kinds[k] = x < 0.24 and 0 or x < 0.42 and 3 or x < 0.71 and 1 or 2
		end
		for _ = 1, 4 do pads[rng:NextInteger(1, COLS * ROWS)] = true end
		local info, back, queue = explore(kinds, pads)
		for goal = COLS + 1, COLS * ROWS do
			if pads[goal] then continue end
			local a, b = info[goal * 10 + 1], info[goal * 10 + 2]
			local way = a and b and (a.steps < b.steps and a or b) or a or b
			if way and way.flips >= 2 and (not best or way.flips * 3 + way.steps > best.flips * 3 + best.steps) and fair(back, queue, goal) then
				best = { kinds = kinds, pads = pads, goal = goal, steps = way.steps, flips = way.flips }
			end
		end
		if best and best.flips >= 3 and best.steps >= 9 then break end
	end
	return best
end

return Flip
