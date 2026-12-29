-- Toy factory room 8: a turntable with four tracks. It takes one wagon at a time. Bring the wagons to the engine in the painted order.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Props = require(script.Parent.Parent.Props)
local Pads = require(script.Parent.Pads)
local Toybox = require(script.Parent.Toybox)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local MANY = 5
local TABLE, RADIUS, LONG = V(-7, 0, 3), 3.4, 3.9 -- the turntable, and how long one place on a track is
local LAST = 4 -- the track with the engine
-- way: away from the turntable. room: how many wagons fit. pad: where to stand, seen from the turntable
local TRACKS = {
	{ way = V(-1, 0, 0), room = 3, pad = V(-7.6, 0, 5) },
	{ way = V(0, 0, -1), room = 2, pad = V(5, 0, -7.2) },
	{ way = V(0, 0, 1), room = 2, pad = V(5, 0, 11) },
	{ way = V(1, 0, 0), room = MANY, pad = V(7.6, 0, 5) },
}
local TURN, ROLL, DWELL = 0.3, 0.4, 0.2
local EASY, HARD = 16, 22 -- steps the shortest way takes
local COLORS = { RGB(222, 70, 60), RGB(64, 124, 214), RGB(248, 202, 62), RGB(88, 172, 84), RGB(156, 96, 190) }
local WOOD, OAK, CREAM, BRASS, STEEL, DARK, TEAL = RGB(122, 74, 46), RGB(186, 130, 84), RGB(246, 226, 188), RGB(224, 172, 78), RGB(150, 158, 166), RGB(48, 38, 44), RGB(62, 142, 136)

local Yard = {}
Yard.__index = Yard

---------------------------------------------------------------- the rules

-- A state is what stands on each track, the deepest first, and what is on the turntable: "12|3|||0"
local function key(tracks, hold)
	local out = {}
	for t = 1, #TRACKS do out[t] = table.concat(tracks[t]) end
	return table.concat(out, "|") .. "|" .. hold
end

-- Every step can be taken back, so walking backwards from the end finds the shortest way for all starts at once.
local starts
function Yard.starts()
	if starts then return starts end
	starts = {}
	local goal = { {}, {}, {}, {} }
	for i = 1, MANY do goal[LAST][i] = i end
	local seen, line, at = { [key(goal, 0)] = 0 }, { { tracks = goal, hold = 0 } }, 1
	while line[at] do
		local s = line[at]
		at += 1
		local far = seen[key(s.tracks, s.hold)]
		if s.hold == 0 and #s.tracks[LAST] == 0 and far >= EASY and far <= HARD then table.insert(starts, { tracks = s.tracks, far = far }) end
		for t, track in TRACKS do
			local there = s.tracks[t]
			if s.hold == 0 and #there == 0 or s.hold ~= 0 and #there >= track.room then continue end
			local tracks, hold = table.clone(s.tracks), 0
			tracks[t] = table.clone(there)
			if s.hold == 0 then hold = table.remove(tracks[t]) else table.insert(tracks[t], s.hold) end
			local k = key(tracks, hold)
			if seen[k] then continue end
			seen[k] = far + 1
			table.insert(line, { tracks = tracks, hold = hold, from = nil })
		end
	end
	return starts
end

---------------------------------------------------------------- the room

local function place(t, i) return TABLE + TRACKS[t].way * (RADIUS + 0.3 + (i - 0.5) * LONG) end -- 1 = next to the turntable
local function along(t) return TRACKS[t].way.X ~= 0 and 0 or rad(90) end

local function rails(m, cf, long) -- cf: the middle, along X
	for i = 1, math.floor(long / 1.3) do part(m, V(0.6, 0.12, 3.4), cf * C((i - 0.5) * 1.3 - math.floor(long / 1.3) * 0.65, 0.16, 0), WOOD, nil, QUIET) end
	for _, s in { -1, 1 } do part(m, V(long, 0.2, 0.3), cf * C(0, 0.26, s * 1.1), STEEL, nil, QUIET) end
end

local function wagon(parent, name, cf, color)
	return Build.rigid(parent, name, cf, function(p)
		part(p, V(3.5, 0.4, 2.3), cf * C(0, 0.85, 0), DARK, nil, QUIET)
		part(p, V(3.3, 1.5, 2.5), cf * C(0, 1.7, 0), color, nil, { CanCollide = false })
		part(p, V(3.4, 0.3, 2.6), cf * C(0, 2.4, 0), CREAM, nil, QUIET)
		part(p, V(2.9, 0.1, 2.1), cf * C(0, 2.54, 0), color:Lerp(DARK, 0.35), nil, QUIET)
		for i, x in { -0.8, 0.1, 0.9 } do Build.blob(p, V(1.3, 1.3, 1.3), cf * C(x, 2.6, (i % 2) * 0.8 - 0.4), color:Lerp(CREAM, 0.25), nil, QUIET) end
		for _, x in { -1.1, 1.1 } do for _, z in { -1.2, 1.2 } do
			Build.disc(p, 1, 0.3, cf * C(x, 0.75, z) * A(rad(90), 0, 0), DARK, nil, QUIET)
			Build.disc(p, 0.45, 0.36, cf * C(x, 0.75, z) * A(rad(90), 0, 0), BRASS, nil, QUIET)
		end end
		for _, x in { -1.85, 1.85 } do Build.blob(p, V(0.4, 0.4, 0.4), cf * C(x, 0.85, 0), BRASS, nil, QUIET) end
	end)
end

function Yard.new(room)
	local self = setmetatable({ room = room, on = {}, plan = {}, tracks = {}, wagons = {}, arrows = {}, angle = 0, busy = 0 }, Yard)
	local m, cf, rng = room.model, room.cf, room.rng
	self.movers = Toybox.movers(m)
	local colors = table.clone(COLORS)
	rng:Shuffle(colors)
	local all = Yard.starts()
	local start = all[rng:NextInteger(1, #all)]
	m:SetAttribute("Far", start.far)

	-- the ground of the yard, and the tracks on it
	part(m, V(47.4, 0.08, 9), cf * C(0, 0.07, TABLE.Z), RGB(150, 186, 120), nil, Build.SOFT)
	part(m, V(9, 0.08, 27), cf * C(TABLE.X, 0.08, TABLE.Z), RGB(150, 186, 120), nil, Build.SOFT)
	for t, track in TRACKS do
		local long = track.room * LONG
		local mid = cf * C(TABLE + track.way * (RADIUS + 0.3 + long / 2)) * A(0, along(t), 0)
		if t == LAST then -- painted in the color of the wagon that belongs there. The first one goes to the engine
			for i = 1, MANY do
				part(m, V(LONG - 0.25, 0.1, 6), cf * C(place(t, MANY + 1 - i)) * C(0, 0.1, 0), colors[i], nil, QUIET)
			end
			rails(m, mid, long)
			local shed = cf * C(TABLE + V(RADIUS + long + 4, 0, 0))
			rails(m, shed, 7.4)
			self.engine = Build.rigid(self.movers, "Engine", shed, function(p) Props.face(p, "Train", 5.4, shed * C(0, 2.9, 0) * A(rad(-14), 0, 0), { CastShadow = false }) end)
			self.shed = shed
			Motion.go(self.engine, shed, shed, 0, 0)
		else
			rails(m, mid, long)
			local stop = cf * CFrame.lookAt(TABLE + track.way * (RADIUS + 0.7 + long), TABLE)
			part(m, V(3.6, 1.1, 0.6), stop * C(0, 1.3, 0), RGB(222, 74, 58), nil, QUIET)
			for _, x in { -1.2, 1.2 } do part(m, V(0.5, 1.4, 0.5), stop * C(x, 0.7, 0), WOOD, nil, QUIET) end
			part(m, V(0.9, 1.12, 0.62), stop * C(0, 1.3, 0), CREAM, nil, QUIET)
		end
		-- the pad: its arrow shows which way the wagon will go
		local at = cf * C(TABLE + track.pad)
		Build.disc(m, 5, 0.24, at * C(0, 0.16, 0), WOOD, nil, Build.SOFT)
		Build.disc(m, 4.4, 0.28, at * C(0, 0.18, 0), t == LAST and RGB(190, 226, 160) or CREAM, nil, Build.SOFT)
		local aim = self:aim(t, false)
		self.arrows[t] = Build.rigid(self.movers, "Arrow" .. t, aim, function(p)
			local red = RGB(226, 82, 62)
			part(p, V(0.9, 0.14, 1.7), aim * C(0, 0, 0.7), red, nil, QUIET)
			Build.triangle(p, 2.4, 1.7, 0.14, aim * C(0, 0, -0.9) * A(rad(-90), 0, 0), red, nil, QUIET)
		end)
		Motion.go(self.arrows[t], aim, aim, 0, 0)
	end

	-- the turntable
	local mid = cf * C(TABLE)
	Build.disc(m, RADIUS * 2 + 0.9, 0.24, mid * C(0, 0.12, 0), WOOD, nil, Build.SOFT)
	self.table = Build.rigid(self.movers, "Table", mid, function(p)
		Build.disc(p, RADIUS * 2 + 0.3, 0.2, mid * C(0, 0.18, 0), OAK, nil, QUIET)
		part(p, V(RADIUS * 2, 0.12, 3.4), mid * C(0, 0.26, 0), CREAM, nil, QUIET)
		for _, s in { -1, 1 } do part(p, V(RADIUS * 2, 0.16, 0.3), mid * C(0, 0.38, s * 1.1), STEEL, nil, QUIET) end
	end)
	Motion.go(self.table, mid, mid, 0, 0)

	for t in TRACKS do
		self.tracks[t] = {}
		for i, w in start.tracks[t] do
			local at = self:spot(t, i)
			local root = wagon(self.movers, "Wagon", at, colors[w])
			root:SetAttribute("Number", w) -- for the test bot
			root:SetAttribute("Track", t)
			Motion.go(root, at, at, 0, 0)
			self.tracks[t][i] = { number = w, root = root, at = at }
		end
	end
	return self
end

function Yard:spot(t, i) return self.room.cf * C(place(t, TRACKS[t].room + 1 - i)) * A(0, along(t), 0) end -- where the i-th wagon of track t stands
function Yard:middle(angle) return self.room.cf * C(TABLE + V(0, 0.12, 0)) * A(0, angle, 0) end

function Yard:aim(t, loaded) -- an empty turntable fetches, a loaded one brings
	local at = TABLE + TRACKS[t].pad + V(0, 0.42, 0)
	return self.room.cf * CFrame.lookAt(at, at + TRACKS[t].way * (loaded and 1 or -1))
end

function Yard:later(time, fn) table.insert(self.plan, { at = time, fn = fn }) end

function Yard:use(t)
	local now = workspace:GetServerTimeNow()
	if now < self.busy then return false end -- it is still turning; stay and it goes right after
	local track, hold = self.tracks[t], self.hold
	if hold and #track >= TRACKS[t].room then
		self.room.say("This track is full", "bonk")
		return
	elseif not hold and #track == 0 then
		self.room.say("No wagon here", "bonk")
		return
	end

	local old, new = self.angle, along(t)
	local wait = old ~= new and TURN or 0
	self.angle = new
	if wait > 0 then
		local home = self.room.cf * C(TABLE)
		Motion.go(self.table, home * A(0, old, 0), home * A(0, new, 0), now, TURN)
	end
	self.busy = now + wait + ROLL
	local mid = self:middle(new)
	if hold then
		if wait > 0 then Motion.go(hold.root, self:middle(old), mid, now, TURN) end
		table.insert(track, hold)
		self.hold = nil
		local to = self:spot(t, #track)
		hold.at = to
		hold.root:SetAttribute("Track", t)
		self:later(now + wait, function(time) Motion.go(hold.root, mid, to, time, ROLL) end)
		self:later(self.busy, function() self:check(t) end)
	else
		local top = table.remove(track)
		self.hold = top
		top.root:SetAttribute("Track", 0)
		local from = top.at
		self:later(now + wait, function(time)
			Motion.go(top.root, from, mid, time, ROLL)
			self.room.say("Where does it go?")
		end)
	end
	for k in TRACKS do Motion.go(self.arrows[k], self:aim(k, hold ~= nil), self:aim(k, hold == nil), now, 0.2) end
	return
end

function Yard:check(t)
	local train = self.tracks[LAST]
	if t ~= LAST then return self.room.say("Clack!") end
	local right = 0
	for i, w in train do if w.number == i then right += 1 end end
	if train[#train].number ~= #train then
		self.room.say("Hmm, this place has another color", "bonk")
	elseif right < MANY then
		self.room.say(`{right} of {MANY} wagons are right`, "whistle")
	else
		self.solved = true
		self.room.say("Choo choo! Your key is by the door")
		local now = workspace:GetServerTimeNow()
		Motion.go(self.engine, self.shed, self.shed, now, 0.4, 2)
		for i, w in train do self:later(now + i * 0.14, function(time) Motion.go(w.root, w.at, w.at, time, 0.4, 2) end) end
		self.room.solve(V(0, 0, -17))
	end
end

function Yard:step(now, players)
	while self.plan[1] and now >= self.plan[1].at do table.remove(self.plan, 1).fn(now) end
	if self.solved then return end
	if #players > 0 and not self.told then
		self.told = true
		self.room.say("Bring every wagon to its color behind the engine")
	end
	Pads.step(self.on, now, players, DWELL, function(p)
		for t, track in TRACKS do if (p.pos - TABLE - track.pad).Magnitude < 2.6 then return t end end
		return nil
	end, function(_, t) return self:use(t) end)
end

return Yard
