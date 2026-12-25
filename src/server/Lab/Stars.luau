-- Constellations: a path over a grid of stars, always from a star to one right next to it (also diagonally),
-- so no other star is ever in the way. Plain logic, easy to test.
local Stars = { COLS = 5, ROWS = 5 }

function Stars.spot(i) return (i - 1) % Stars.COLS + 1, (i - 1) // Stars.COLS + 1 end

-- A random path of `length` stars that never visits a star twice or crosses itself.
function Stars.path(rng, length)
	while true do
		local path = { rng:NextInteger(1, Stars.COLS * Stars.ROWS) }
		local used, diagonals = { [path[1]] = true }, {}
		while #path < length do
			local c, r = Stars.spot(path[#path])
			local ways = {}
			for dc = -1, 1 do
				for dr = -1, 1 do
					local nc, nr = c + dc, r + dr
					local i = (nr - 1) * Stars.COLS + nc
					if nc < 1 or nc > Stars.COLS or nr < 1 or nr > Stars.ROWS or used[i] then continue end
					local square = math.min(c, nc) .. "," .. math.min(r, nr)
					if dc ~= 0 and dr ~= 0 and diagonals[square] then continue end
					table.insert(ways, { i, dc ~= 0 and dr ~= 0 and square or nil })
				end
			end
			if #ways == 0 then break end
			local way = ways[rng:NextInteger(1, #ways)]
			table.insert(path, way[1])
			used[way[1]] = true
			if way[2] then diagonals[way[2]] = true end
		end
		if #path == length then return path end
	end
end

return Stars
