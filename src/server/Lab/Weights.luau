-- Rules for the Scales room: secret weights, some of which add up to exactly the cat.
local Weights = {}

-- Every way to pick weights that add up to total, as lists of places.
function Weights.ways(weights, total)
	local found = {}
	for mask = 1, 2 ^ #weights - 1 do
		local sum, picked = 0, {}
		for i, w in weights do
			if bit32.btest(mask, bit32.lshift(1, i - 1)) then
				sum += w
				table.insert(picked, i)
			end
		end
		if sum == total then table.insert(found, picked) end
	end
	return found
end

-- `many` different weights from 1 to `most`. The cat needs at least three of them, and there is one way only.
function Weights.puzzle(rng, many, most)
	while true do
		local all = {}
		for i = 1, most do all[i] = i end
		rng:Shuffle(all)
		local weights = table.move(all, 1, many, 1, {})
		local cat = weights[1] + weights[2] + weights[3]
		local ways = Weights.ways(weights, cat)
		if #ways == 1 and cat >= 12 then
			rng:Shuffle(weights)
			return { weights = weights, cat = cat }
		end
	end
end

return Weights
