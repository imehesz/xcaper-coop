-- Things that move on their own in a room. The server writes the plan on the part, every client works out where it is now.
local Motion = {}

local function clear(p)
	for _, name in { "From", "To", "T0", "T1", "Hop", "Bow", "Loop", "Axis", "Radius", "Angle", "Speed", "Home" } do p:SetAttribute(name, nil) end
end

-- From one place to another. hop: how high it jumps on the way. loop: start again at the end, for ever.
-- bow: how far it swings out to the side (a Vector3), so two things can swap places.
function Motion.go(p, from, to, t0, seconds, hop, loop, bow)
	clear(p)
	p:SetAttribute("From", from)
	p:SetAttribute("To", to)
	p:SetAttribute("Hop", hop)
	p:SetAttribute("Loop", loop)
	p:SetAttribute("Bow", bow)
	p:SetAttribute("T1", t0 + math.max(seconds, 0.001))
	p:SetAttribute("T0", t0)
end

-- Round and round axis, always looking the same way. speed: radians a second.
function Motion.spin(p, axis, radius, angle, speed)
	clear(p)
	p:SetAttribute("Radius", radius)
	p:SetAttribute("Angle", angle)
	p:SetAttribute("Speed", speed)
	p:SetAttribute("Axis", axis)
end

-- Turns on the spot. phase: how far it is turned at the start of time.
function Motion.turn(p, home, speed, phase)
	clear(p)
	p:SetAttribute("Angle", phase)
	p:SetAttribute("Speed", speed)
	p:SetAttribute("Home", home)
end

Motion.stop = clear -- it stays where the server put it

function Motion.at(p, t)
	local home = p:GetAttribute("Home")
	if home then return home * CFrame.Angles(0, ((p:GetAttribute("Angle") or 0) + (p:GetAttribute("Speed") or 0) * t) % (2 * math.pi), 0) end
	local axis = p:GetAttribute("Axis")
	if axis then
		local radius, angle, speed = p:GetAttribute("Radius"), p:GetAttribute("Angle"), p:GetAttribute("Speed")
		if not (radius and angle and speed) then return nil end
		local a = (angle + speed * t) % (2 * math.pi)
		return axis * CFrame.new(math.cos(a) * radius, 0, math.sin(a) * radius)
	end
	local from, to, t0, t1 = p:GetAttribute("From"), p:GetAttribute("To"), p:GetAttribute("T0"), p:GetAttribute("T1")
	if not (from and to and t0 and t1) then return nil end
	local k = (t - t0) / (t1 - t0)
	k = p:GetAttribute("Loop") and k % 1 or math.clamp(k, 0, 1)
	return from:Lerp(to, k) + (Vector3.new(0, p:GetAttribute("Hop") or 0, 0) + (p:GetAttribute("Bow") or Vector3.zero)) * 4 * k * (1 - k)
end

return Motion
