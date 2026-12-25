-- 4x4 sudoku rules. grid = 16 numbers 1..4 (or false), row by row. Plain logic, easy to test.
local Grid = {}

local BASE = { { 1, 2, 3, 4 }, { 3, 4, 1, 2 }, { 2, 1, 4, 3 }, { 4, 3, 2, 1 } }
local GROUPS = {}
for i = 0, 3 do
	local row, col, block = {}, {}, {}
	for k = 0, 3 do
		table.insert(row, i * 4 + k + 1)
		table.insert(col, k * 4 + i + 1)
		table.insert(block, (i // 2 * 2 + k // 2) * 4 + i % 2 * 2 + k % 2 + 1)
	end
	table.insert(GROUPS, row)
	table.insert(GROUPS, col)
	table.insert(GROUPS, block)
end

function Grid.solved(grid)
	for _, group in GROUPS do
		local seen = {}
		for _, i in group do
			if not grid[i] or seen[grid[i]] then return false end
			seen[grid[i]] = true
		end
	end
	return true
end

-- A random puzzle: the grid with `given` cells filled in, and one full solution.
function Grid.puzzle(given, rng)
	local function order() -- swaps inside a pair, and the pairs themselves, keep it a valid sudoku
		local first = rng:NextInteger(0, 1)
		local list = {}
		for _, pair in { first, 1 - first } do
			local a = rng:NextInteger(0, 1)
			table.insert(list, pair * 2 + a + 1)
			table.insert(list, pair * 2 + (1 - a) + 1)
		end
		return list
	end
	local rows, cols, colors, cells = order(), order(), { 1, 2, 3, 4 }, {}
	rng:Shuffle(colors)
	local solution, grid = {}, {}
	for i = 1, 16 do
		solution[i] = colors[BASE[rows[(i - 1) // 4 + 1]][cols[(i - 1) % 4 + 1]]]
		grid[i], cells[i] = false, i
	end
	rng:Shuffle(cells)
	for k = 1, given do grid[cells[k]] = solution[cells[k]] end
	return grid, solution
end

return Grid
