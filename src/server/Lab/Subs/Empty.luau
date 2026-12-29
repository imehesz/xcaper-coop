-- Stands in for a submarine room that has no puzzle yet: the pearl is just there, so the hall can be tried out.
local Empty = {}
Empty.__index = Empty

function Empty.new(room)
	room.say("Nothing here yet. Just take the pearl!")
	room.solve(Vector3.new(0, 0, 4))
	return setmetatable({}, Empty)
end

function Empty:step() end

return Empty
