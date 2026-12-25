-- Where a flying rock of the asteroid belt is. Same clock on server and client, so both see the same rock.
local Belt = { SPAN = 60 } -- rocks fly from -SPAN/2 to SPAN/2 and start again; the walls are at 25

function Belt.x(speed, offset, t) return (offset + speed * t) % Belt.SPAN - Belt.SPAN / 2 end

-- Rocks shrink into the holes in the walls: 1 = full size, 0 = gone.
function Belt.scale(x) return math.clamp((25 - math.abs(x)) / 4, 0, 1) end

return Belt
