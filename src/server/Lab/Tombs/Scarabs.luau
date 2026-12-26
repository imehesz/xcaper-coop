-- Tomb room 9: the scarabs run away from you. Chase all of them into the hole.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Props = require(script.Parent.Parent.Props)
local Tomb = require(script.Parent.Parent.Tomb)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local NEON = Enum.Material.Neon

local MANY = 8
local HOLE, WIDE = V(0, 0, 4), 4 -- its middle and radius
local X, Z = 16.5, { -10.5, 18 } -- the scarabs stay this far from the walls, so you can always get behind them
local SCARED = 10 -- studs
local SLOW, FAST = 5, 15 -- how fast they run at the edge of that and right beside you. You walk 16
local STROLL = 1.8
local GOLD = RGB(255, 206, 96)

local Scarabs = {}
Scarabs.__index = Scarabs

function Scarabs.new(room)
	local self = setmetatable({ room = room, bugs = {}, home = 0 }, Scarabs)
	local m, rng = room.model, room.rng
	local hole = room.cf * C(HOLE)
	Build.disc(m, WIDE * 2 + 2.4, 0.2, hole * C(0, 0.12, 0), RGB(150, 116, 84), nil, Build.SOFT)
	self.ring = Build.disc(m, WIDE * 2 + 0.8, 0.26, hole * C(0, 0.14, 0), GOLD, NEON, Build.SOFT)
	Build.disc(m, WIDE * 2, 0.32, hole * C(0, 0.16, 0), RGB(60, 38, 28), nil, Build.SOFT)
	Build.disc(m, WIDE * 2 - 1.2, 0.36, hole * C(0, 0.17, 0.3), RGB(16, 10, 10), nil, Build.SOFT)
	Build.disc(m, WIDE * 2 - 1, 14, hole * C(0, 7, 0), GOLD, nil, { Transparency = 1 }) -- people stay out
	Tomb.pot(m, room.cf * C(-22, 0, 21.5), 4.6, RGB(190, 98, 62))
	Tomb.pot(m, room.cf * C(22, 0, 21.5), 4, RGB(214, 130, 74))
	for i = 1, MANY do
		local pos
		repeat pos = V(rng:NextNumber(-X, X), 0, rng:NextNumber(-3, Z[2])) until (pos - HOLE).Magnitude > 9
		local way = rng:NextNumber(0, math.pi * 2)
		local size = rng:NextNumber(1.5, 2)
		local root = Build.rigid(m, "Beetle", room.cf * C(pos + V(0, size / 2, 0)) * A(0, way, 0), function(p) Props.face(p, "Scarab", size, p.CFrame) end)
		self.bugs[i] = { root = root, pos = pos, way = way, size = size, quick = rng:NextNumber(0.85, 1.1) }
	end
	return self
end

-- One tick for one scarab. Returns true when it fell in.
function Scarabs:run(bug, dt, players)
	local push, close = Vector3.zero, SCARED
	for _, p in players do
		local d = bug.pos - p.pos
		if d.Magnitude < SCARED and d.Magnitude > 0.01 then
			push += d.Unit * (1 - d.Magnitude / SCARED + 0.05)
			close = math.min(close, d.Magnitude)
		end
	end
	local scared = push.Magnitude > 0.01
	local go
	if scared then
		go = push.Unit * (SLOW + (FAST - SLOW) * (1 - close / SCARED)) * bug.quick
	else
		if (bug.pos - HOLE).Magnitude < WIDE + 4 then -- it knows about the hole
			local out = bug.pos - HOLE
			bug.way = math.atan2(out.X, out.Z)
		elseif self.room.rng:NextNumber() < 0.04 then
			bug.way += self.room.rng:NextNumber(-1.6, 1.6)
		end
		go = V(math.sin(bug.way), 0, math.cos(bug.way)) * STROLL
	end
	for _, other in self.bugs do -- not on top of each other
		local d = bug.pos - other.pos
		if other ~= bug and d.Magnitude < 3.2 and d.Magnitude > 0.01 then go += d.Unit * 3 end
	end
	local want = bug.pos + go * dt
	local pos = V(math.clamp(want.X, -X, X), 0, math.clamp(want.Z, Z[1], Z[2]))
	if pos ~= want and not scared then bug.way += math.pi * 0.7 end
	local moved = pos - bug.pos
	if moved.Magnitude > 0.05 then bug.way = scared and math.atan2(moved.X, moved.Z) or bug.way end
	bug.pos = pos
	return scared and (pos - HOLE).Magnitude < WIDE - 0.3
end

function Scarabs:step(now, players)
	local dt = math.min(now - (self.last or now), 0.3)
	self.last = now
	if self.solved or #players == 0 then return end
	for i = #self.bugs, 1, -1 do
		local bug = self.bugs[i]
		local fell = self:run(bug, dt, players)
		local at = fell and HOLE - V(0, 5, 0) or bug.pos + V(0, bug.size / 2, 0)
		bug.root:SetAttribute("Goal", self.room.cf * C(at) * A(0, bug.way, 0)) -- the client runs it there
		if fell then
			table.remove(self.bugs, i)
			self.home += 1
			task.delay(1, function() bug.root:Destroy() end)
			self.room.say(`{self.home} of {MANY} scarabs are home`)
		end
	end
	if self.home < MANY then return end
	self.solved = true
	self.room.say("All scarabs are home! Your ankh is by the door")
	Build.disc(self.room.model, 7, 0.12, self.room.cf * C(0, 0.12, -17.9), RGB(14, 40, 62), nil, Build.SOFT)
	self.room.solve(V(0, 0, -16.6))
end

return Scarabs
