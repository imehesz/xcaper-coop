-- Driving a robot over a board with commands: "F" forward, "L" and "R" turn on the spot.
-- dir: 0 up (away from the camera), 1 right, 2 down, 3 left. Plain logic, easy to test.
local Program = { COLS = 6, ROWS = 5 }
local COLS, ROWS = Program.COLS, Program.ROWS
local STEP = { [0] = { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }

function Program.spot(i) return (i - 1) % COLS + 1, (i - 1) // COLS + 1 end

-- One command. Returns the new cell and direction; the cell is nil after a crash.
function Program.run(blocks, i, dir, command)
	if command == "L" then return i, (dir + 3) % 4 end
	if command == "R" then return i, (dir + 1) % 4 end
	local c, r = Program.spot(i)
	c, r = c + STEP[dir][1], r + STEP[dir][2]
	local to = (r - 1) * COLS + c
	if c < 1 or c > COLS or r < 1 or r > ROWS or blocks[to] then return nil, dir end
	return to, dir
end

-- A random board whose shortest program has least..most commands.
function Program.puzzle(rng, least, most)
	while true do
		local blocks = {}
		for _ = 1, 9 do blocks[rng:NextInteger(1, COLS * ROWS)] = true end
		local start, dir = rng:NextInteger(1, COLS * ROWS), rng:NextInteger(0, 3)
		if blocks[start] then continue end
		local first = start * 4 + dir
		local short, queue, reached = { [first] = "" }, { first }, {}
		local at = 1
		while queue[at] do
			local state = queue[at]
			local i, d = state // 4, state % 4
			reached[i] = reached[i] or short[state]
			for _, command in { "F", "L", "R" } do
				local to, nd = Program.run(blocks, i, d, command)
				if to and not short[to * 4 + nd] then
					short[to * 4 + nd] = short[state] .. command
					table.insert(queue, to * 4 + nd)
				end
			end
			at += 1
		end
		local goals = {}
		for i = 1, COLS * ROWS do
			local program = reached[i]
			if program and #program >= least and #program <= most and select(2, program:gsub("[LR]", "")) >= 3 then table.insert(goals, i) end
		end
		if #goals > 0 then
			local goal = goals[rng:NextInteger(1, #goals)]
			return { blocks = blocks, start = start, dir = dir, goal = goal, answer = reached[goal] }
		end
	end
end

return Program
