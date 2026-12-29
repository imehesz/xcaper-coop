-- Submarine room 4: crates float on the water. Each one is a bridge at one water level only; the valves set the level.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Pads = require(script.Parent.Parent.Toys.Pads)
local Sea = require(script.Parent.Sea)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part, QUIET, K = Build.part, Sea.QUIET, Sea.C

local W, H = 4, 3
local STEPX, STEPZ, FIRST = 12.5, 11, -6.5 -- between the islands; where the first row lies
local SIZE, DECK = 7.4, 3.4
local STEP, LOW = 1.2, 0.4 -- how much higher the water gets each time; the lowest water
local EDGES, VALVES = 13, 6 -- crates, and islands with a valve
local LEAST = 5 -- turns of a valve
local DWELL, MOVE = 0.45, 1.6
local BAR = 3.8 -- width of a gate
local COLORS = { RGB(236, 184, 70), RGB(214, 96, 74), RGB(80, 136, 208) }

local Flood = {}
Flood.__index = Flood

---------------------------------------------------------------- the puzzle

local function split(i) return (i - 1) % W + 1, (i - 1) // W + 1 end

function Flood.links() -- every place where a crate could be
	local list = {}
	for i = 1, W * H do
		local x, y = split(i)
		if x < W then table.insert(list, { i, i + 1 }) end
		if y < H then table.insert(list, { i, i + W }) end
	end
	return list
end

-- map: { start, goal, first = level, valves = { [island] = level }, edges = { { a, b, level } } }
local function walk(map, node, level) -- all states you can get to: [island * 10 + level] = { turns, from, valve }
	local seen, list = { [node * 10 + level] = { turns = 0 } }, { { node, level } }
	local head = 1
	while head <= #list do -- moves cost nothing, turns cost one: those wait at the end
		local at, l = list[head][1], list[head][2]
		head += 1
		local me = seen[at * 10 + l]
		for _, e in map.edges do
			local to = e[3] == l and (e[1] == at and e[2] or e[2] == at and e[1])
			if to and (not seen[to * 10 + l] or seen[to * 10 + l].turns > me.turns) then
				seen[to * 10 + l] = { turns = me.turns, from = at * 10 + l }
				table.insert(list, { to, l })
			end
		end
		local v = map.valves[at]
		if v and v ~= l then
			local old = seen[at * 10 + v]
			if not old or old.turns > me.turns + 1 then
				seen[at * 10 + v] = { turns = me.turns + 1, from = at * 10 + l }
				table.insert(list, { at, v })
			end
		end
	end
	return seen
end
Flood.walk = walk

local function best(map, seen)
	local top
	for l = 1, 3 do
		local s = seen[map.goal * 10 + l]
		if s and (not top or s.turns < seen[top].turns) then top = map.goal * 10 + l end
	end
	return top
end

function Flood.puzzle(rng)
	local spare
	for try = 1, 6000 do
		local links = Flood.links()
		rng:Shuffle(links)
		local map = { start = rng:NextInteger(1, W), goal = (H - 1) * W + rng:NextInteger(1, W), first = rng:NextInteger(1, 3), valves = {}, edges = {} }
		for i = 1, EDGES do map.edges[i] = { links[i][1], links[i][2], rng:NextInteger(1, 3) } end
		local isles = {}
		for i = 1, W * H do if i ~= map.start and i ~= map.goal then table.insert(isles, i) end end
		rng:Shuffle(isles)
		map.valves[map.start] = map.first % 3 + 1
		for i = 1, VALVES - 1 do map.valves[isles[i]] = rng:NextInteger(1, 3) end
		local seen = walk(map, map.start, map.first)
		local top = best(map, seen)
		if not top or seen[top].turns < 3 then continue end
		if seen[top].turns < LEAST and (spare or try < 200) and not (spare and seen[top].turns > spare.turns) then continue end
		local fine = true -- nobody gets stuck: from everywhere there is a way
		for state in seen do
			local node, level = state // 10, state % 10
			fine = fine and best(map, walk(map, node, level)) ~= nil
			if not fine then break end
		end
		if not fine then continue end
		map.turns = seen[top].turns
		map.way = {}
		while top do
			table.insert(map.way, 1, top)
			top = seen[top].from
		end
		if map.turns >= LEAST then return map end
		spare = map
	end
	assert(spare, "no flood found")
	return spare
end

---------------------------------------------------------------- the room

local function isle(i)
	local x, y = split(i)
	return V((x - (W + 1) / 2) * STEPX, 0, FIRST + (y - 1) * STEPZ)
end
local function water(level) return LOW + (level - 1) * STEP end

function Flood.new(room)
	local self = setmetatable({ room = room, on = {}, crates = {}, due = 0 }, Flood)
	local m, cf = room.model, room.cf
	local map = Flood.puzzle(room.rng)
	self.map, self.level = map, map.first
	m:SetAttribute("Answer", table.concat(map.way, ",")) -- for the test bot: island * 10 + level
	self.movers = Sea.movers(m)
	local edgeZ = FIRST - SIZE / 2

	-- the basin
	part(m, V(50, 0.2, 25 - edgeZ), cf * C(0, 0.1, (25 + edgeZ) / 2), K.DEEP, nil, Build.SOFT)
	self.water = part(self.movers, V(49.8, 0.3, 24.8 - edgeZ), self:surface(self.level), K.WATER, nil, { Transparency = 0.3, CanCollide = false, CastShadow = false, Name = "Water" })
	local function ghost(size, at) return part(m, size, at, K.DARK, nil, { Transparency = 1, CastShadow = false }) end
	local startX = isle(map.start).X
	for _, s in { -1, 1 } do -- the wall in front, with a gap for the stairs
		local from, to = s == -1 and -25 or startX + 2.6, s == -1 and startX - 2.6 or 25
		local wide, mid = to - from, (from + to) / 2
		part(m, V(wide, DECK, 0.8), cf * C(mid, DECK / 2, edgeZ - 0.4), K.GREEN)
		part(m, V(wide, 0.5, 1.2), cf * C(mid, DECK, edgeZ - 0.4), K.COPPER, nil, QUIET)
		ghost(V(wide, 16, 0.8), cf * C(mid, 8, edgeZ - 0.4))
	end
	for k = 1, 4 do -- stairs, with a smooth ramp in them
		part(m, V(5.2, DECK * k / 4, 1.2), cf * C(startX, DECK * k / 8, edgeZ - 4.6 + k * 1.05), k % 2 == 0 and K.COPPER or K.BRASS, nil, QUIET)
	end
	local ramp = Instance.new("WedgePart")
	ramp.Anchored, ramp.Transparency, ramp.Size = true, 1, V(5.2, DECK, 4.6)
	ramp.CFrame = cf * C(startX, DECK / 2, edgeZ - 2.3)
	ramp.Parent = m

	-- the islands
	local has = {}
	for _, e in map.edges do
		has[e[1] .. "-" .. e[2]] = true
		has[e[2] .. "-" .. e[1]] = true
	end
	for i = 1, W * H do
		local at = cf * C(isle(i))
		part(m, V(SIZE, DECK - 0.2, SIZE), at * C(0, DECK / 2 - 0.1, 0), K.WOOD)
		part(m, V(SIZE - 0.3, DECK, SIZE - 0.3), at * C(0, DECK / 2, 0), i == map.goal and K.SAND or K.COPPER:Lerp(K.CREAM, 0.25))
		local x, y = split(i)
		for k, d in { { 1, 0, i + 1, x < W }, { 0, 1, i + W, y < H }, { -1, 0, i - 1, x > 1 }, { 0, -1, i - W, y > 1 } } do
			local side = at * C(d[1] * SIZE / 2, DECK, d[2] * SIZE / 2) * A(0, k % 2 == 1 and rad(90) or 0, 0)
			if i == map.start and k == 4 then continue end -- the stairs
			local gate = d[4] and has[i .. "-" .. d[3]]
			if gate then
				for _, s in { -1, 1 } do
					local w = (SIZE - BAR) / 2
					ghost(V(w, 14, 0.4), side * C(s * (BAR + w) / 2, 7, 0))
					part(m, V(w, 0.4, 0.4), side * C(s * (BAR + w) / 2, 1.5, 0), K.CREAM, nil, QUIET)
					part(m, V(0.5, 1.8, 0.5), side * C(s * (BAR / 2 + 0.2), 0.9, 0), K.BRASS, nil, QUIET)
				end
			else
				ghost(V(SIZE, 14, 0.4), side * C(0, 7, 0))
				part(m, V(SIZE, 0.4, 0.4), side * C(0, 1.5, 0), K.CREAM, nil, QUIET)
			end
		end
		for _, a in { -1, 1 } do for _, b in { -1, 1 } do part(m, V(0.6, 2, 0.6), at * C(a * SIZE / 2, DECK + 1, b * SIZE / 2), K.BRASS, nil, QUIET) end end
		local v = map.valves[i]
		if v then
			Build.disc(m, 4.6, 0.24, at * C(0, DECK + 0.1, 0), K.DARK, nil, Build.SOFT)
			Build.disc(m, 4.1, 0.3, at * C(0, DECK + 0.12, 0), COLORS[v], nil, Build.SOFT)
			for k = 1, 10 do part(m, V(1.3, 0.3, 0.4), at * A(0, k * math.pi / 5, 0) * C(0, DECK + 0.3, 1.9), COLORS[v]:Lerp(K.DARK, 0.3), nil, QUIET) end
			Sea.floorText(m, 2.8, 2.8, at * C(0, DECK + 0.36, 0), tostring(v), RGB(255, 252, 240), 34)
		elseif i == map.goal then
			Sea.shape(m, "star", at * C(0, DECK + 0.1, 0), 5, K.CORAL)
		end
	end

	-- the crates
	for n, e in map.edges do
		local a, b, color = isle(e[1]), isle(e[2]), COLORS[e[3]]
		local along = a.Z == b.Z
		local mid = (a + b) / 2
		local gap = (along and STEPX or STEPZ) - SIZE
		local size = along and V(gap - 0.15, 3, BAR - 0.3) or V(BAR - 0.3, 3, gap - 0.15)
		local crate = { level = e[3], mid = mid, bars = {} }
		local home = self:pose(crate, self.level)
		crate.root = Build.rigid(self.movers, "Crate", home, function(p)
			part(p, size, home, color:Lerp(K.WOOD, 0.35), nil, QUIET)
			part(p, V(size.X - 0.7, 3.06, size.Z - 0.7), home, color, nil, QUIET)
			Sea.floorText(p, along and 2.6 or 2, along and 2.6 or 2, home * C(0, 1.6, along and 0 or -0.7), tostring(e[3]), RGB(255, 252, 240), 36)
		end)
		-- what you walk on, and the invisible sides
		crate.floor = part(m, V(size.X + 0.3, 1, size.Z + 0.3), cf * C(mid + V(0, DECK - 0.52, 0)), K.WOOD, nil, { Transparency = 1 })
		for _, s in { -1, 1 } do
			ghost(along and V(gap, 14, 0.4) or V(0.4, 14, gap), cf * C(mid + (along and V(0, DECK + 7, s * BAR / 2) or V(s * BAR / 2, DECK + 7, 0))))
			local bar = part(m, along and V(0.4, 14, BAR) or V(BAR, 14, 0.4), cf * C(mid + (along and V(s * gap / 2, DECK + 7, 0) or V(0, DECK + 7, s * gap / 2))), K.DARK, nil, { Transparency = 1, CastShadow = false })
			local show = part(m, along and V(0.5, 0.5, BAR) or V(BAR, 0.5, 0.5), cf * C(mid + (along and V(s * gap / 2, DECK + 1.5, 0) or V(0, DECK + 1.5, s * gap / 2))), color, nil, QUIET)
			table.insert(crate.bars, { bar = bar, show = show })
		end
		self.crates[n] = crate
	end

	-- how high is the water now?
	self.label = Sea.sign(m, 9, 2.6, cf * C(startX > 0 and -14 or 14, 1.6, -14.4), "", K.DARK)
	self:gates()
	return self
end

function Flood:surface(level) return self.room.cf * C(0, water(level) - 0.15, (25 + FIRST - SIZE / 2) / 2) end
function Flood:pose(crate, level) return self.room.cf * C(crate.mid + V(0, DECK - 1.53 + (level - crate.level) * STEP, 0)) end

function Flood:gates()
	for _, crate in self.crates do
		local open = self.solved or not self.moving and crate.level == self.level
		crate.floor.CanCollide = open
		for _, b in crate.bars do
			b.bar.CanCollide = not open
			b.show.Transparency = open and 1 or 0
		end
	end
	self.label.Text = `WATER: {self.level}`
	self.label.TextColor3 = COLORS[self.level]:Lerp(K.DARK, 0.2)
end

local function on(pos) -- which island is this?
	for i = 1, W * H do
		local d = pos - isle(i)
		if math.abs(d.X) < SIZE / 2 and math.abs(d.Z) < SIZE / 2 then return i end
	end
	return nil
end

function Flood:turn(level, now, players)
	if level == self.level then
		self.room.say(`The water is at {level} already`, "bonk")
		return true
	end
	for _, p in players do
		if p.pos.Z > FIRST - SIZE / 2 and not on(p.pos) then
			self.room.say("Wait! Somebody is on a crate", "bonk")
			return false
		end
	end
	local old = self.level
	self.level, self.moving, self.due = level, true, now + MOVE
	Motion.go(self.water, self:surface(old), self:surface(level), now, MOVE)
	for _, crate in self.crates do Motion.go(crate.root, self:pose(crate, old), self:pose(crate, level), now, MOVE) end
	self:gates()
	self.room.say(level > old and "The water is rising..." or "The water is going down...", "valve")
	return true
end

function Flood:step(now, players)
	if self.solved then return end
	if #players > 0 and not self.told then
		self.told = true
		self.room.say("Crates with the number of the water are bridges. Get to the star!")
	end
	if self.moving and now >= self.due then
		self.moving = false
		self:gates()
	end
	for _, p in players do
		if p.y > DECK + 0.5 and on(p.pos) == self.map.goal and not self.moving then
			self.solved = true
			for _, crate in self.crates do -- all of them are bridges now
				Motion.go(crate.root, self:pose(crate, self.level), self:pose(crate, crate.level), now, 1)
			end
			self:gates()
			self.label.Text = "ALL OPEN"
			self.room.say("You did it! All crates are bridges now")
			self.room.solve(isle(self.map.goal) + V(0, DECK, 0))
			return
		end
	end
	Pads.step(self.on, now, players, DWELL, function(p)
		local i = p.y > DECK + 0.5 and on(p.pos)
		if i and self.map.valves[i] and (p.pos - isle(i)).Magnitude < 2.4 then return i end
		return nil
	end, function(_, i)
		if self.moving then return false end
		return self:turn(self.map.valves[i], now, players)
	end)
end

return Flood
