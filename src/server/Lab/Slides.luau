-- Rules for the Broken Mural: eight pieces and one gap on 3x3. cells[place] = piece, GAP is the empty one.
local Slides = { GAP = 9 }

local function near(i)
	local list, r, c = {}, (i - 1) // 3, (i - 1) % 3
	if r > 0 then table.insert(list, i - 3) end
	if r < 2 then table.insert(list, i + 3) end
	if c > 0 then table.insert(list, i - 1) end
	if c < 2 then table.insert(list, i + 1) end
	return list
end

-- Slides the piece at place i into the gap. Returns where it went, or nil if it cannot move.
function Slides.move(cells, i)
	for _, k in near(i) do
		if cells[k] == Slides.GAP then
			cells[k], cells[i] = cells[i], Slides.GAP
			return k
		end
	end
	return nil
end

function Slides.right(cells) -- how many pieces are where they belong
	local n = 0
	for i = 1, 8 do if cells[i] == i then n += 1 end end
	return n
end

-- Every position up to `most` moves away from the finished picture, as text -> moves.
function Slides.around(most)
	local start = { 1, 2, 3, 4, 5, 6, 7, 8, 9 }
	local seen, edge = { [table.concat(start)] = 0 }, { start }
	for step = 1, most do
		local further = {}
		for _, cells in edge do
			for _, i in near(table.find(cells, Slides.GAP)) do
				local copy = table.clone(cells)
				Slides.move(copy, i)
				local key = table.concat(copy)
				if not seen[key] then
					seen[key] = step
					table.insert(further, copy)
				end
			end
		end
		edge = further
	end
	return seen, edge
end

-- A picture that takes exactly `moves` slides to repair.
function Slides.puzzle(rng, moves)
	local _, edge = Slides.around(moves)
	return edge[rng:NextInteger(1, #edge)]
end

return Slides
