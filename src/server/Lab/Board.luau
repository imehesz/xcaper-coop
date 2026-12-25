-- Three-in-a-row rules. cells = array of 9, each "X", "O" or false. Plain logic, easy to test.
local Board = {}
local LINES = { { 1, 2, 3 }, { 4, 5, 6 }, { 7, 8, 9 }, { 1, 4, 7 }, { 2, 5, 8 }, { 3, 6, 9 }, { 1, 5, 9 }, { 3, 5, 7 } }

function Board.winner(cells) -- symbol, line
	for _, l in LINES do
		local s = cells[l[1]]
		if s and s == cells[l[2]] and s == cells[l[3]] then return s, l end
	end
	return nil
end

function Board.free(cells)
	local list = {}
	for i = 1, 9 do
		if not cells[i] then table.insert(list, i) end
	end
	return list
end

local function finisher(cells, symbol) -- a cell that completes a line
	for _, l in LINES do
		local count, gap = 0, nil
		for _, i in l do
			if cells[i] == symbol then count += 1 elseif not cells[i] then gap = i end
		end
		if count == 2 and gap then return gap end
	end
	return nil
end

-- The computer is beatable on purpose: it often misses a win or a block.
function Board.reply(cells, me, you, rng)
	local win, block = finisher(cells, me), finisher(cells, you)
	if win and rng:NextNumber() < 0.5 then return win end
	if block and rng:NextNumber() < 0.55 then return block end
	local free = Board.free(cells)
	return free[rng:NextInteger(1, #free)]
end

return Board
