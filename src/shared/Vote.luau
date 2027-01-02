-- "Back to the lobby?": more than half of the team has to agree. 1 of 1, 2 of 2, 2 of 3, 3 of 4.
-- Only the rules; Run asks and counts, LeaveUi shows it.
local Vote = {}
Vote.__index = Vote

function Vote.needed(size) return size // 2 + 1 end

function Vote.new(asker, endsAt)
	return setmetatable({ asker = asker, endsAt = endsAt, answers = { [asker] = true } }, Vote)
end

-- Everybody has one answer, the first one counts. Returns false if it did not.
function Vote:answer(player, yes)
	if self.answers[player] ~= nil then return false end
	self.answers[player] = yes
	return true
end

-- team: { [player] = anything }, who is still here. Returns "go", "stay" or nil (still open), and how many say yes, how many are needed.
function Vote:count(team, now)
	local size, yes, no = 0, 0, 0
	for player in team do
		size += 1
		if self.answers[player] == true then yes += 1 elseif self.answers[player] == false then no += 1 end
	end
	local need = Vote.needed(size)
	local result
	if yes >= need then result = "go"
	elseif not team[self.asker] or size - no < need or now >= self.endsAt then result = "stay" end
	return result, yes, need
end

return Vote
