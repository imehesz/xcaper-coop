-- Team pads: who is on which pad, the countdown, and the door.
-- step() is plain logic (no engine calls), so it can be tested with made-up players.
local Pads = {}

function Pads.new()
	return { state = "Idle", members = {}, used = {}, endsAt = 0 }
end

-- standing: list of players on the pad now. Returns the team when the countdown ends.
function Pads.step(pad, standing, now, rules)
	local here = {}
	for _, p in standing do here[p] = true end
	-- a team that already went has to step off before it can queue again
	for p in pad.used do
		if not here[p] then pad.used[p] = nil end
	end

	if pad.state == "Open" then
		if now < pad.endsAt then return nil end
		pad.state, pad.endsAt = "Idle", 0
	end

	-- keep everyone who stayed, in order, then let newcomers in while there is room
	local members, isMember = {}, {}
	for _, p in pad.members do
		if here[p] then
			table.insert(members, p)
			isMember[p] = true
		end
	end
	for _, p in standing do
		if #members >= rules.Max then break end
		if not isMember[p] and not pad.used[p] then
			table.insert(members, p)
			isMember[p] = true
		end
	end
	pad.members = members

	if #members == 0 then
		pad.state, pad.endsAt = "Idle", 0
		return nil
	end
	if pad.state == "Idle" then
		pad.state, pad.endsAt = "Countdown", now + rules.Wait
	end
	if #members >= rules.Max then pad.endsAt = math.min(pad.endsAt, now + rules.FullWait) end
	if now < pad.endsAt then return nil end

	pad.state, pad.endsAt = "Open", now + rules.OpenTime
	pad.members = {}
	for p in here do pad.used[p] = true end
	return members
end

return Pads
