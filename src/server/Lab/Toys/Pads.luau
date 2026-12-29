-- Standing on something for a moment = using it. It counts once; step off before it counts again.
local Pads = {}

-- on: a table that belongs to the room. find(p): what this player stands on, or nil. use(player, spot) is called once.
function Pads.step(on, now, players, dwell, find, use)
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local spot = find(p)
		local was = on[p.player]
		if not was or was.spot ~= spot then
			was = { spot = spot, at = now }
			on[p.player] = was
		end
		if spot and not was.done and now - was.at >= dwell and use(p.player, spot) ~= false then was.done = true end
	end
	for player in on do if not seen[player] then on[player] = nil end end
end

return Pads
