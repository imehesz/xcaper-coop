-- Toy factory room 6: six marbles roll down a board. Each one flips the flaps it passes. Find the order that brings all of them home.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Pads = require(script.Parent.Pads)
local Toybox = require(script.Parent.Toybox)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local ROWS, CUPS, MANY = 3, 4, 6 -- rows of flaps, cups below them, marbles
local WIDE = 7.2 -- between two flaps of a row
local LEVEL = { 4.2, 9.4, 14.6, 20.2 } -- how far down the board each row and the cups are
local LONG, TILT = 24, rad(10)
local BALL = 2.7
local TRAY, GO = 18.6, V(20, 0, 18.6)
local DWELL = 0.35
local HOP, ROLL, GAP = 0.55, 0.42, 1 -- seconds: up to the board, from row to row, between two marbles
local COLORS = { RGB(226, 72, 60), RGB(70, 134, 226), RGB(250, 204, 60), RGB(92, 184, 92) }
local WOOD, OAK, CREAM, BRASS, TEAL, RED, GREEN, STEEL = RGB(122, 74, 46), RGB(186, 130, 84), RGB(246, 226, 188), RGB(224, 172, 78), RGB(62, 142, 136), RGB(222, 74, 58), RGB(96, 200, 100), RGB(150, 158, 166)

local Marbles = {}
Marbles.__index = Marbles

local function slot(i) return V((i - (MANY + 1) / 2) * 5.6 - 3, 0, TRAY) end
local function flap(r, i) return r * (r - 1) / 2 + i end -- the number of flap i in row r

---------------------------------------------------------------- the rules

-- flaps: 1 = leads to the left, 2 = to the right. Gives back the way of every marble: { flap, flap, flap, cup }
function Marbles.run(flaps, many)
	local now, ways = table.clone(flaps), {}
	for k = 1, many do
		local i, way = 1, {}
		for r = 1, ROWS do
			local f = flap(r, i)
			way[r] = f
			i += now[f] - 1
			now[f] = 3 - now[f] -- it flips behind the marble
		end
		way[ROWS + 1] = i
		ways[k] = way
	end
	return ways
end

-- The flaps, and the color of the marble in each place of the tray to begin with.
function Marbles.puzzle(rng)
	while true do
		local flaps = {}
		for f = 1, ROWS * (ROWS + 1) / 2 do flaps[f] = rng:NextInteger(1, 2) end
		local ways = Marbles.run(flaps, MANY)
		local kinds, start, used = 0, {}, {}
		for k, way in ways do
			local cup = way[ROWS + 1]
			start[k] = cup
			if not used[cup] then
				used[cup] = true
				kinds += 1
			end
		end
		rng:Shuffle(start)
		local right = 0
		for k, way in ways do if way[ROWS + 1] == start[k] then right += 1 end end
		if kinds == CUPS and right <= 1 then return flaps, start end
	end
end

---------------------------------------------------------------- the room

-- A glass marble with a twisted ribbon inside. The ribbon is a piece of its own: ToyRooms rolls it, the shine stays on top.
local function glass(parent, home, color, rng)
	local root = Build.rigid(parent, "Marble", home, function(p)
		local ball = Build.blob(p, V(BALL, BALL, BALL), home, color:Lerp(RGB(40, 0, 30), 0.12), nil, { Transparency = 0.24 }) -- real Glass mirrors the dark around the room
		ball.Name = "Glass"
		Build.blob(p, V(1.5, 0.5, 0.9), home * A(rad(62), 0, rad(-20)) * C(0, BALL / 2 - 0.42, 0), color:Lerp(RGB(255, 255, 235), 0.6), nil, QUIET) -- the light that went through
		Build.blob(p, V(0.56, 0.14, 0.32), home * A(rad(4), 0, rad(26)) * C(0, BALL / 2 - 0.06, 0), RGB(255, 255, 255), nil, QUIET)
		Build.blob(p, V(0.16, 0.1, 0.16), home * A(rad(24), 0, rad(38)) * C(0, BALL / 2 - 0.04, 0), RGB(255, 255, 255), nil, QUIET)
	end)
	local core = Build.rigid(root, "Core", home, function(p)
		local PIECES, tall = 14, BALL * 0.9
		for k = 1, PIECES do
			local y = (k - 0.5) / PIECES - 0.5
			local wide = tall * math.sqrt(1 - 4 * y * y) * 0.92
			for s, tint in { RGB(255, 252, 244), color:Lerp(RGB(30, 0, 40), 0.45) } do
				part(p, V(wide, tall / PIECES * 1.4, s == 1 and 0.34 or 0.24), home * C(0, y * tall, 0) * A(0, y * rad(200) + s * rad(90), 0), tint, nil, QUIET)
			end
		end
	end)
	core:SetAttribute("Ball", BALL / 2)
	core.Anchored = false
	local weld = Instance.new("Weld")
	weld.Name, weld.Part0, weld.Part1 = "Roll", root, core
	weld.C0 = A(rng:NextNumber(0.6, 1.2), rng:NextNumber(0, 6), 0)
	weld.Parent = core
	return root
end

function Marbles.new(room)
	local self = setmetatable({ room = room, on = {}, marbles = {}, slots = {}, flaps = {}, cups = {}, plan = {}, tries = 0 }, Marbles)
	local m, cf, rng = room.model, room.cf, room.rng
	self.movers = Toybox.movers(m)
	local start
	self.first, start = Marbles.puzzle(rng)
	self.now = table.clone(self.first)

	-- the board: v goes down it, h out of it
	local foot = cf * C(0, 0.9, 11.6)
	local top = foot * A(TILT, 0, 0)
	self.board = function(x, v, h) return top * C(x, h or 0, v - LONG) end
	local board = self.board
	part(m, V(33, 1, LONG + 1), board(0, LONG / 2, -0.5), OAK)
	part(m, V(31.4, 0.1, LONG - 0.4), board(0, LONG / 2, 0.03), CREAM, nil, QUIET)
	for _, s in { -1, 1 } do
		part(m, V(1.2, 2, LONG + 1), board(s * 16.4, LONG / 2, 0.1), TEAL)
		part(m, V(1.6, 4.6, 1.6), cf * C(s * 15, 2.3, -11), WOOD, nil, QUIET)
	end
	part(m, V(34, 2, 1.2), board(0, 0, 0.1), TEAL)
	part(m, V(33, 14, LONG), board(0, LONG / 2, 6), OAK, nil, { Transparency = 1 }) -- nobody walks on it

	-- the paths between the flaps
	local function path(x1, v1, x2, v2)
		local a, b = V(x1, 0.09, v1), V(x2, 0.09, v2)
		part(m, V(1.5, 0.06, (b - a).Magnitude), board(0, 0, 0) * CFrame.lookAt((a + b) / 2, b), RGB(222, 192, 146), nil, QUIET)
	end
	local function x(r, i) return (i - (r + 1) / 2) * WIDE end
	self.x = x
	path(0, 0.8, 0, LEVEL[1])
	for r = 1, ROWS do for i = 1, r do for s = 0, 1 do path(x(r, i), LEVEL[r], x(r + 1, i + s), LEVEL[r + 1]) end end end

	-- the flaps: a paddle that points to where the next marble goes
	for r = 1, ROWS do for i = 1, r do
		local f = flap(r, i)
		local here = board(x(r, i), LEVEL[r], 0.1)
		Build.disc(m, 3.9, 0.2, here, WOOD, nil, QUIET)
		Build.disc(m, 3.4, 0.24, here, RGB(250, 240, 214), nil, QUIET)
		self.flaps[f] = { at = here * C(0, 0.25, 0), side = WIDE / 2, down = LEVEL[r + 1] - LEVEL[r] }
		local aim = self:aim(f, self.now[f])
		self.flaps[f].root = Build.rigid(self.movers, "Flap", aim, function(p)
			part(p, V(0.8, 0.3, 1.9), aim * C(0, 0, 0.6), RED, nil, QUIET)
			Build.triangle(p, 2.3, 1.6, 0.3, aim * C(0, 0, -0.9) * A(rad(-90), 0, 0), RED, nil, QUIET)
		end)
		Motion.go(self.flaps[f].root, aim, aim, 0, 0)
	end end

	for c = 1, CUPS do
		local here = board(x(ROWS + 1, c), LEVEL[ROWS + 1] + 0.7, 0)
		part(m, V(6.4, 1.2, 5.4), here * C(0, 0.5, 0.2), COLORS[c]:Lerp(WOOD, 0.25), nil, QUIET)
		part(m, V(5.6, 0.1, 4.6), here * C(0, 1.12, 0.2), COLORS[c]:Lerp(CREAM, 0.6), nil, QUIET)
		self.cups[c] = here * C(0, 1.1 + BALL / 2, 0.2)
	end

	-- the tray
	part(m, V(MANY * 5.6 + 1, 0.3, 5.6), cf * C(-3, 0.15, TRAY), WOOD, nil, Build.SOFT)
	for i = 1, MANY do
		local at = cf * C(slot(i))
		Build.disc(m, 4.6, 0.2, at * C(0, 0.26, 0), OAK, nil, Build.SOFT)
		Build.disc(m, 3.6, 0.22, at * C(0, 0.27, 0), CREAM, nil, Build.SOFT)
		local number = Build.text(part(m, V(2, 1.8, 0.1), at * C(0, 0.3, 3.7) * A(rad(-90), 0, 0), CREAM, nil, { Transparency = 1, CanCollide = false }), tostring(i), WOOD, 40)
		self.slots[i] = { number = number, chip = Build.disc(m, 2.5, 0.12, at * C(0, 0.12, 3.7), OAK, nil, Build.SOFT) }
		local home = self:rest(i)
		local marble = { home = home, kind = "Marble", cup = start[i], slot = i }
		marble.root = glass(self.movers, home, COLORS[start[i]], rng)
		marble.root:SetAttribute("Cup", start[i]) -- for the test bot
		self.marbles[i], self.slots[i].marble = marble, marble
	end
	local go = cf * C(GO)
	Build.disc(m, 6.4, 0.3, go * C(0, 0.15, 0), WOOD, nil, Build.SOFT)
	self.button = Build.disc(m, 5.6, 0.5, go * C(0, 0.2, 0), GREEN, nil, Build.SOFT)
	Build.text(part(m, V(4, 3, 0.1), go * C(0, 0.5, 0) * A(rad(-90), 0, 0), CREAM, nil, { Transparency = 1, CanCollide = false }), "GO", RGB(255, 252, 240), 30)
	return self
end

function Marbles:rest(i) return self.room.cf * C(slot(i) + V(0, 0.4 + BALL / 2, 0)) end

function Marbles:aim(f, way)
	local flapAt = self.flaps[f]
	return flapAt.at * CFrame.lookAt(V(0, 0, 0), V((way == 1 and -1 or 1) * flapAt.side, 0, flapAt.down))
end

function Marbles:flip(f, way, now)
	Motion.go(self.flaps[f].root, self:aim(f, self.now[f]), self:aim(f, way), now, 0.16)
	self.now[f] = way
end

function Marbles:put(marble, i)
	marble.slot, self.slots[i].marble = i, marble
	marble.home = self:rest(i)
	marble.root.CFrame = marble.home
end

function Marbles:use(player, spot)
	local items = self.room.items
	local held = items:holding(player)
	if held and held.kind ~= "Marble" then return end
	if spot == "go" then return self:start() end
	local there = self.slots[spot].marble
	if not held and not there then return end
	self.slots[spot].marble = nil
	if held then
		items:release(player)
		self:put(held, spot)
	end
	if there then
		there.slot = nil
		Motion.stop(there.root)
		items:take(player, there)
	end
end

function Marbles:start()
	for i = 1, MANY do
		if not self.slots[i].marble then
			self.room.say("All six marbles have to be on the tray", "bonk")
			return
		end
	end
	local now = workspace:GetServerTimeNow()
	local ways = Marbles.run(self.first, MANY)
	local function at(time, fn) table.insert(self.plan, { at = now + time, fn = fn }) end
	self.running = true
	self.tries += 1
	self.button.Color = STEEL
	self.room.say("Here they go!", "marble")
	local filled, right = {}, 0
	for k, way in ways do
		local marble, cup = self.slots[k].marble, way[ROWS + 1]
		local t = 0.2 + (k - 1) * GAP
		local high = 0.2 + BALL / 2
		local from = self.board(0, 0.9, high)
		at(t, function(time) Motion.go(marble.root, marble.home, from, time, HOP, 7) end)
		t += HOP
		for r = 1, ROWS do
			local a, b = from, self.board(self.flaps[way[r]].at.Position.X - self.board(0, 0, 0).Position.X, LEVEL[r], high)
			at(t, function(time) Motion.go(marble.root, a, b, time, ROLL) end)
			t += ROLL
			local f = way[r]
			at(t + 0.08, function(time)
				self:flip(f, 3 - self.now[f], time)
				self.room.say("Clack!")
			end)
			from = b
		end
		filled[cup] = (filled[cup] or 0) + 1
		local lie = self.cups[cup] * C(((filled[cup] - 1) % 2) * 2.7 - 1.35, 0, filled[cup] > 2 and 1.6 or -0.5)
		local good = cup == marble.cup
		if good then right += 1 end
		local a = from
		at(t, function(time) Motion.go(marble.root, a, lie, time, ROLL + 0.1, 0.8) end)
		at(t + ROLL + 0.1, function() self.room.say(good and "Home!" or "Wrong cup", not good and "bonk" or nil) end)
		marble.lie = lie
	end
	local done = 0.2 + (MANY - 1) * GAP + HOP + (ROWS + 1) * ROLL + 0.7
	at(done, function(time)
		if right == MANY then
			self.solved = true
			self.room.say("Every marble is home! Your key is by the door")
			self.room.solve(V(0, 0, -17))
			return
		end
		if self.tries >= 2 then -- a little help: the numbers show their cup
			for k, way in ways do
				self.slots[k].number.TextColor3 = RGB(255, 252, 240)
				self.slots[k].chip.Color = COLORS[way[ROWS + 1]]:Lerp(WOOD, 0.15)
			end
			self.room.say(`{right} of {MANY} are home. Look, the numbers show you the colors!`)
		else
			self.room.say(`{right} of {MANY} are home. Each number always rolls the same way!`)
		end
		for _, marble in self.marbles do Motion.go(marble.root, marble.lie, marble.home, time + 1.2, 0.7, 8) end
		for f, way in self.first do if self.now[f] ~= way then self:flip(f, way, time + 1.2) end end
	end)
	at(done + 2.1, function()
		self.running = false
		self.button.Color = GREEN
	end)
	table.sort(self.plan, function(a, b) return a.at < b.at end)
end

function Marbles:step(now, players)
	while self.plan[1] and now >= self.plan[1].at do
		local job = table.remove(self.plan, 1)
		job.fn(now)
		if self.solved then
			table.clear(self.plan)
			return
		end
	end
	if self.solved or self.running then return end
	if #players > 0 and not self.told then
		self.told = true
		self.room.say("Each marble flips the arrows it passes. Swap the marbles, then press GO")
	end
	for _, marble in self.marbles do -- somebody left with it: onto a free place
		if marble.slot or marble.holder then continue end
		for i = 1, MANY do
			if not self.slots[i].marble then
				self:put(marble, i)
				break
			end
		end
	end
	Pads.step(self.on, now, players, DWELL, function(p)
		if (p.pos - GO).Magnitude < 2.9 then return "go" end
		for i = 1, MANY do if (p.pos - slot(i)).Magnitude < 2.4 then return i end end
		return nil
	end, function(player, spot) self:use(player, spot) end)
end

return Marbles
