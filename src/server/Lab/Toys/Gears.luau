-- Toy factory room 5: lead the motor to both machines with gears. Neighbors turn opposite ways, and three in a triangle get stuck.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Pads = require(script.Parent.Pads)
local Toybox = require(script.Parent.Toybox)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local COLS, ROWS, STEP = 5, 4, 7.2 -- pegs, every second row is half a step to the right
local HOLES = 3 -- pegs that are missing
local LEAST, MOST = 4, 6 -- gears the shortest way takes
local TEETH, SPEED = 12, 0.9 -- radians a second
local DWELL = 0.35
local RACK = 20.6 -- z of the gears that wait
local ORANGE, BLUE, STILL, STUCK = RGB(244, 146, 50), RGB(72, 142, 226), RGB(186, 178, 168), RGB(214, 70, 60)
local WAY = { [1] = ORANGE, [-1] = BLUE }
local WOOD, OAK, CREAM, BRASS, DARK, STEEL, GREEN = RGB(122, 74, 46), RGB(186, 130, 84), RGB(246, 226, 188), RGB(224, 172, 78), RGB(52, 40, 44), RGB(140, 148, 156), RGB(96, 200, 100)

local Gears = {}
Gears.__index = Gears

local MANY = COLS * ROWS
local PLACE, BESIDE = {}, {}
for i = 1, MANY do
	local c, r = (i - 1) % COLS, (i - 1) // COLS
	PLACE[i] = V((c - 2) * STEP + (r % 2 == 1 and STEP / 4 or -STEP / 4), 0, (r - 1.5) * STEP * math.sqrt(3) / 2 + 2.4)
end
for i = 1, MANY do
	BESIDE[i] = {}
	for j = 1, MANY do if i ~= j and (PLACE[i] - PLACE[j]).Magnitude < STEP + 0.1 then table.insert(BESIDE[i], j) end end
end

---------------------------------------------------------------- the rules

-- there[i] = a gear on peg i. Gives back which way everything turns that the motor reaches, and whether it is stuck.
function Gears.turn(there, motor)
	local way, list, stuck = { [motor] = 1 }, { motor }, false
	local k = 1
	while list[k] do
		local i = list[k]
		k += 1
		for _, j in BESIDE[i] do
			if not there[j] then continue end
			if not way[j] then
				way[j] = -way[i]
				table.insert(list, j)
			elseif way[j] == way[i] then
				stuck = true
			end
		end
	end
	return way, stuck
end

local function steps(from, gone) -- from one peg to all others
	local far, list, k = { [from] = 0 }, { from }, 1
	while list[k] do
		for _, j in BESIDE[list[k]] do
			if not far[j] and not gone[j] then
				far[j] = far[list[k]] + 1
				table.insert(list, j)
			end
		end
		k += 1
	end
	return far
end

-- motor, two machines (peg and the way they want to turn), missing pegs, and one answer.
function Gears.puzzle(rng)
	local spare
	for _ = 1, 60 do
		local gone = {}
		for _ = 1, HOLES do gone[rng:NextInteger(1, MANY)] = true end
		local motor = rng:NextInteger(0, ROWS - 1) * COLS + 1
		local one, two = rng:NextInteger(1, MANY), rng:NextInteger(1, MANY)
		if gone[motor] or gone[one] or gone[two] or one >= two then continue end
		local far, between = steps(motor, gone), steps(one, gone)
		if (far[one] or 0) < 3 or (far[two] or 0) < 3 or (between[two] or 0) < 2 then continue end
		local free = {}
		for i = 1, MANY do if not gone[i] and i ~= motor and i ~= one and i ~= two then table.insert(free, i) end end

		-- try every handful of gears, small ones first
		local there, best, chosen = { [motor] = true, [one] = true, [two] = true }, {}, {}
		local function try(first, left)
			if left == 0 then
				local way, stuck = Gears.turn(there, motor)
				if not stuck and way[one] and way[two] then
					local name = way[one] * 2 + way[two]
					if not best[name] then best[name] = { answer = table.clone(chosen), want = { [one] = way[one], [two] = way[two] } } end
				end
				return
			end
			for k = first, #free - left + 1 do
				there[free[k]] = true
				table.insert(chosen, free[k])
				try(k + 1, left - 1)
				table.remove(chosen)
				there[free[k]] = nil
			end
		end
		for size = 2, MOST do try(1, size) end
		-- the hardest colors that are not too hard
		local pick
		for _, name in { -3, -1, 1, 3 } do
			local b = best[name]
			if b and (not pick or #b.answer > #pick.answer) then pick = b end
		end
		if pick then
			local puzzle = { motor = motor, want = pick.want, answer = pick.answer, gone = gone }
			spare = spare or puzzle
			if #pick.answer >= LEAST then return puzzle end
		end
	end
	return spare or Gears.puzzle(rng)
end

---------------------------------------------------------------- the room

-- A gear lying flat. Everything called "Tint" changes color with the way it turns.
local function draw(p, cf, dia, color)
	local k = dia / STEP
	Build.disc(p, 6.3 * k, 0.8 * k, cf, color, nil, QUIET).Name = "Tint"
	for i = 1, TEETH do part(p, V(1.1 * k, 0.8 * k, 0.82 * k), cf * A(0, i * 2 * math.pi / TEETH, 0) * C(3.45 * k, 0, 0), color, nil, QUIET).Name = "Tint" end
	Build.disc(p, 4.9 * k, 0.9 * k, cf, CREAM, nil, QUIET)
	for i = 0, 2 do part(p, V(4.9 * k, 0.94 * k, 0.8 * k), cf * A(0, i * math.pi / 3, 0), color, nil, QUIET).Name = "Tint" end
	Build.disc(p, 1.8 * k, 1.3 * k, cf, BRASS, nil, QUIET)
end

local function paint(root, color)
	for _, p in root:GetChildren() do if p.Name == "Tint" then p.Color = color end end
end

local function curl(m, cf, radius, way, color) -- a round arrow on the floor
	for i = 0, 8 do part(m, V(0.7, 0.08, radius * 0.2), cf * A(0, rad(i * 15 - 60), 0) * C(radius, 0, 0), color, nil, QUIET) end
	-- turning to the left (seen from above) is +, and that is where the head points
	local tip = cf * A(0, rad(way * 72), 0) * C(radius, 0, 0) * A(0, way == 1 and 0 or math.pi, 0)
	Build.triangle(m, 2.2, 1.7, 0.08, tip * A(rad(-90), 0, 0), color, nil, QUIET)
end

function Gears.new(room)
	local self = setmetatable({ room = room, on = {}, there = {}, wheels = {}, gears = {}, lamps = {} }, Gears)
	local m, cf, rng = room.model, room.cf, room.rng
	local puzzle = Gears.puzzle(rng)
	self.puzzle = puzzle
	self.movers = Toybox.movers(m)
	m:SetAttribute("Answer", table.concat(puzzle.answer, ",")) -- for the test bot

	part(m, V(42, 0.12, 31), cf * C(0, 0.07, 2.4), WOOD, nil, Build.SOFT)
	part(m, V(41, 0.14, 30), cf * C(0, 0.08, 2.4), RGB(104, 142, 136), nil, Build.SOFT)
	for i = 1, MANY do
		if puzzle.gone[i] then continue end
		local at = cf * C(PLACE[i])
		Build.disc(m, 4.4, 0.1, at * C(0, 0.13, 0), RGB(78, 112, 108), nil, Build.SOFT)
		Build.disc(m, 1, 1, at * C(0, 0.5, 0), BRASS, nil, QUIET)
	end

	-- the motor: always turns to the left
	self:wheel(puzzle.motor)
	local hub = cf * C(PLACE[puzzle.motor] + V(0, 1.2, 0))
	Build.disc(m, 3.2, 1.2, hub * C(0, 0.5, 0), STEEL, nil, QUIET)
	Build.disc(m, 2.2, 1.6, hub * C(0, 0.6, 0), DARK, nil, QUIET)
	Build.text(part(m, V(2.2, 2.2, 0.1), hub * C(0, 1.46, 0) * A(rad(-90), 0, 0), CREAM, nil, { Transparency = 1, CanCollide = false }), "GO", CREAM, 40)

	-- the machines: a toy that wants to dance, on a ring in the color of its way
	local toys = { { "Robot", "Purple" }, { "Rocket", "Red" }, { "Duck", "Yellow" }, { "Top", "Green" } }
	rng:Shuffle(toys)
	local n = 0
	for i, way in puzzle.want do
		n += 1
		local at = cf * C(PLACE[i])
		Build.disc(m, 9.4, 0.16, at * C(0, 0.12, 0), DARK, nil, Build.SOFT)
		Build.disc(m, 9, 0.2, at * C(0, 0.12, 0), WAY[way], nil, Build.SOFT)
		self:wheel(i)
		local toy = Toybox.toy(self.movers, "Dancer", toys[n][1], Toybox.COLORS[toys[n][2]], at * C(0, 1.4, 0), 1)
		self.lamps[i] = { dancer = toy, ring = Build.disc(m, 3.4, 0.3, at * C(0, 1.25, 0), WAY[way], nil, QUIET) }
	end

	-- what the colors mean
	for i, way in { 1, -1 } do
		local at = cf * C(i == 1 and -21.6 or 21.6, 0.16, 20.2)
		Build.disc(m, 5.6, 0.1, at, CREAM, nil, Build.SOFT)
		curl(m, at * C(0, 0.1, 0) * A(0, math.pi / 2, 0), 1.7, way, WAY[way])
	end

	-- the gears to place: one more than you need
	local many = #puzzle.answer + 1
	part(m, V(many * 5 + 1, 0.3, 5), cf * C(0, 0.15, RACK), OAK, nil, Build.SOFT)
	for i = 1, many do
		local spot = V((i - (many + 1) / 2) * 5, 0, RACK)
		local home = cf * C(spot + V(0, 0.7, 0))
		local gear = { home = home, kind = "Gear", n = i, spot = spot }
		gear.root = Build.rigid(m, "Loose", home, function(p) draw(p, home, 4.4, STILL) end)
		self.gears[i] = gear
	end
	self:look()
	return self
end

function Gears:wheel(i) -- a gear on peg i
	local at = self.room.cf * C(PLACE[i] + V(0, 0.75, 0))
	local root = Build.rigid(self.movers, "Wheel", at, function(p) draw(p, at, STEP, STILL) end)
	self.wheels[i], self.there[i] = { root = root, at = at }, true
end

function Gears:look() -- what turns now, and which way?
	local way, stuck = Gears.turn(self.there, self.puzzle.motor)
	local good = not stuck
	for i, wheel in self.wheels do
		local w = way[i]
		-- teeth into gaps: gears of one color start with a tooth, the others with a gap
		Motion.turn(wheel.root, wheel.at, w and not stuck and w * SPEED or 0, w == -1 and math.pi / TEETH or 0)
		paint(wheel.root, w and (stuck and STUCK or WAY[w]) or STILL)
	end
	for i, want in self.puzzle.want do
		local lamp, w = self.lamps[i], not stuck and way[i] or nil
		local at = self.room.cf * C(PLACE[i] + V(0, 1.4, 0))
		lamp.ring.Color = w == want and GREEN or WAY[want]
		if w == want then Motion.turn(lamp.dancer, at, w * 3, 0) else Motion.go(lamp.dancer, at, at, 0, 0) end
		good = good and w == want
	end
	return good, stuck, way
end

function Gears:use(player, spot)
	local items = self.room.items
	local held = items:holding(player)
	if held and held.kind ~= "Gear" then return end
	if type(spot) == "string" then
		local gear = self.gears[tonumber(spot:sub(2))]
		if held then
			if held == gear then items:release(player) end
		elseif not gear.holder and not gear.peg then
			items:take(player, gear)
		end
		return
	end
	local there = self.wheels[spot]
	if held and not there then
		items:release(player, held.home * C(0, -40, 0))
		held.peg = spot
		self:wheel(spot)
		self.wheels[spot].gear = held
	elseif not held and there and there.gear then
		items:take(player, there.gear)
		there.gear.peg = nil
		there.root:Destroy()
		self.wheels[spot], self.there[spot] = nil, nil
	else
		return
	end
	local good, stuck, way = self:look()
	if good then
		self.solvedAt = workspace:GetServerTimeNow() + 1.2 -- let them dance first
		self.room.say("They dance!")
	elseif stuck then
		self.room.say("Stuck! Three gears that all touch can not turn", "bonk")
	elseif held then
		local wrong = false
		for i, want in self.puzzle.want do wrong = wrong or way[i] == -want end
		self.room.say(wrong and "Wrong way round! The colors have to match" or way[spot] and "Click!" or "This one does not touch anything that turns")
	end
end

function Gears:step(now, players)
	if self.solved then return end
	if self.solvedAt then
		if now >= self.solvedAt then
			self.solved = true
			self.room.say("Both machines run! Your key is by the door")
			self.room.solve(V(0, 0, -17))
		end
		return
	end
	if #players > 0 and not self.told then
		self.told = true
		self.room.say("Bring the turning to both toys, each in its own color")
	end
	for _, gear in self.gears do
		if not gear.holder and not gear.peg then gear.root.CFrame = gear.home end
	end
	Pads.step(self.on, now, players, DWELL, function(p)
		for n, gear in self.gears do if (p.pos - gear.spot).Magnitude < 2.4 then return "g" .. n end end
		for i = 1, MANY do if not self.puzzle.gone[i] and (p.pos - PLACE[i]).Magnitude < 2.6 then return i end end
		return nil
	end, function(player, spot) self:use(player, spot) end)
end

return Gears
