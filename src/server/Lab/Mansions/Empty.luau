-- Stands in for a mansion room that has no puzzle yet: the ghost is just there, so the hall can be tried out.
local Empty = {}
Empty.__index = Empty

function Empty.new(room)
	room.say("Nothing here yet. Just take the ghost!")
	room.solve(Vector3.new(0, 0, 4))
	return setmetatable({}, Empty)
end

function Empty:step() end

return Empty
