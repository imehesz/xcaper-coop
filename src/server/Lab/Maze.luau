-- A random maze on an n x n grid with exactly one way between any two cells. Plain logic, easy to test.
-- Cells are numbered 1..n*n, row by row.
local Maze = {}

function Maze.new(n, start, rng)
	local open, distance, stack = {}, { [start] = 0 }, { start }
	for i = 1, n * n do open[i] = {} end
	while #stack > 0 do
		local cell = stack[#stack]
		local row, col = (cell - 1) // n, (cell - 1) % n
		local options = {}
		if row > 0 then table.insert(options, cell - n) end
		if row < n - 1 then table.insert(options, cell + n) end
		if col > 0 then table.insert(options, cell - 1) end
		if col < n - 1 then table.insert(options, cell + 1) end
		for i = #options, 1, -1 do
			if distance[options[i]] then table.remove(options, i) end
		end
		if #options == 0 then
			table.remove(stack)
		else
			local to = options[rng:NextInteger(1, #options)]
			open[cell][to], open[to][cell] = true, true
			distance[to] = distance[cell] + 1
			table.insert(stack, to)
		end
	end
	local far = start
	for cell, d in distance do
		if d > distance[far] then far = cell end
	end
	return { open = open, distance = distance, far = far }
end

return Maze
