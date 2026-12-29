-- Submarine room 9: a cannon and a tank full of bubbles. Three of one color pop. Shoot the way free to the pearl.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Sea = require(script.Parent.Sea)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part, QUIET, K = Build.part, Sea.QUIET, Sea.C

local LANES, FILLED, DEEPEST = 9, 5, 10 -- across; columns full of bubbles at the start; more than this is too many
local DIA, STEPX, STEPZ = 3.1, 2.8, 3.2
local X0, Z0 = -22, -10.6 -- the first bubble
local ZMIN, ZMAX = Z0 - 1.6, Z0 + (LANES - 1) * STEPZ + 1.6 -- a shot bounces here
local GUN = V(12.4, 0, (ZMIN + ZMAX) / 2)
local FENCE = 8.6
local HIGH = 1.7
local HIT = 2.7 -- a shot sticks this close to a bubble
local MOST, TURN, SPEED = rad(64), { rad(8), rad(24) }, 46 -- how far the cannon turns; how fast at first and after a while; the shot
local PEARL = 5 -- its lane, in the first column
local COLORS = { RGB(230, 92, 76), RGB(246, 200, 74), RGB(82, 146, 220), RGB(122, 194, 104) }
local PADS = { { at = V(18.6, 0, GUN.Z - 8), dir = -1 }, { at = V(18.6, 0, GUN.Z + 8), dir = 1 } }
local FIRE = V(18.6, 0, GUN.Z)

local Bubbles = {}
Bubbles.__index = Bubbles

---------------------------------------------------------------- the rules

local function key(i, j) return i * 100 + j end
local function real(i, j) return i >= 1 and j >= 1 and j <= (i % 2 == 0 and LANES - 1 or LANES) end
local function place(i, j) return V(X0 + (i - 1) * STEPX, 0, Z0 + (j - 1) * STEPZ + (i % 2 == 0 and STEPZ / 2 or 0)) end
local function around(i, j)
	local s = i % 2 == 0 and 0 or -1
	local list = {}
	for _, n in { { i, j - 1 }, { i, j + 1 }, { i - 1, j + s }, { i - 1, j + s + 1 }, { i + 1, j + s }, { i + 1, j + s + 1 } } do
		if real(n[1], n[2]) then table.insert(list, n) end
	end
	return list
end
Bubbles.place = place

-- grid[key] = { i, j, color }, color 0 is the pearl
function Bubbles.fill(rng)
	local grid = {}
	for i = 1, FILLED do for j = 1, i % 2 == 0 and LANES - 1 or LANES do
		local color = rng:NextInteger(1, #COLORS)
		if rng:NextNumber() < 0.42 then -- often the same as one next to it
			local near = {}
			for _, n in around(i, j) do
				local b = grid[key(n[1], n[2])]
				if b and b.color > 0 then table.insert(near, b.color) end
			end
			if #near > 0 then color = near[rng:NextInteger(1, #near)] end
		end
		grid[key(i, j)] = { i = i, j = j, color = i == 1 and j == PEARL and 0 or color }
	end end
	return grid
end

-- Where a shot goes: the corners of its way, and the cell it sticks to (nil: nowhere), or "pearl"
function Bubbles.shot(grid, angle)
	local pos, dir = GUN, V(-math.cos(angle), 0, math.sin(angle))
	pos += dir * 3
	local corners = { pos }
	for _ = 1, 400 do
		pos += dir * 0.3
		if pos.Z < ZMIN + DIA / 2 and dir.Z < 0 or pos.Z > ZMAX - DIA / 2 and dir.Z > 0 then
			dir = V(dir.X, 0, -dir.Z)
			table.insert(corners, pos)
		end
		local touch = pos.X <= X0
		for _, b in grid do
			if (place(b.i, b.j) - pos).Magnitude < HIT then
				if b.color == 0 then
					table.insert(corners, pos)
					return corners, "pearl"
				end
				touch = true
			end
		end
		if touch then
			local best, near
			for i = 1, DEEPEST + 2 do for j = 1, LANES do
				if real(i, j) and not grid[key(i, j)] then
					local far = (place(i, j) - pos).Magnitude
					if not near or far < near then best, near = { i, j }, far end
				end
			end end
			table.insert(corners, place(best[1], best[2]))
			return corners, best
		end
	end
	return corners, nil
end

-- Puts it in. Returns what pops and what falls because nothing holds it any more
function Bubbles.land(grid, i, j, color)
	local new = { i = i, j = j, color = color }
	grid[key(i, j)] = new
	local group, seen, head = { new }, { [new] = true }, 1
	while head <= #group do
		local b = group[head]
		head += 1
		for _, n in around(b.i, b.j) do
			local o = grid[key(n[1], n[2])]
			if o and not seen[o] and o.color == color then
				seen[o] = true
				table.insert(group, o)
			end
		end
	end
	if #group < 3 then return {}, {} end
	for _, b in group do grid[key(b.i, b.j)] = nil end
	local held, list = {}, {}
	for _, b in grid do if b.i == 1 then held[b] = true table.insert(list, b) end end
	head = 1
	while head <= #list do
		local b = list[head]
		head += 1
		for _, n in around(b.i, b.j) do
			local o = grid[key(n[1], n[2])]
			if o and not held[o] then
				held[o] = true
				table.insert(list, o)
			end
		end
	end
	local fall = {}
	for k, b in grid do if not held[b] then table.insert(fall, b) end end
	for _, b in fall do grid[key(b.i, b.j)] = nil end
	return group, fall
end

---------------------------------------------------------------- the room

function Bubbles.new(room)
	local self = setmetatable({ room = room, angle = 0, dir = 0, last = workspace:GetServerTimeNow(), dots = {}, gone = {} }, Bubbles)
	local m, cf = room.model, room.cf
	self.movers = Sea.movers(m)
	local wide, deep, mid = FENCE + 25, ZMAX - ZMIN, (ZMIN + ZMAX) / 2
	part(m, V(wide, 0.14, deep), cf * C((FENCE - 25) / 2, 0.08, mid), RGB(38, 92, 118), nil, Build.SOFT)
	for i = 1, 5 do part(m, V(wide, 0.05, 0.5), cf * C((FENCE - 25) / 2, 0.17, ZMIN + i * deep / 6), RGB(52, 108, 134), nil, QUIET) end
	for _, z in { ZMIN, ZMAX } do
		part(m, V(wide, 1.6, 0.9), cf * C((FENCE - 25) / 2, 0.8, z + (z == ZMIN and -0.5 or 0.5)), K.COPPER)
		part(m, V(wide, 14, 0.5), cf * C((FENCE - 25) / 2, 7, z + (z == ZMIN and -0.5 or 0.5)), K.DARK, nil, { Transparency = 1 })
	end
	part(m, V(0.7, 0.8, deep), cf * C(FENCE, 0.4, mid), K.COPPER)
	part(m, V(0.5, 14, deep), cf * C(FENCE, 7, mid), K.DARK, nil, { Transparency = 1 })
	part(m, V(0.4, 0.3, deep), cf * C(X0 + (DEEPEST - 0.4) * STEPX, 0.2, mid), K.CORAL, nil, QUIET) -- not further than this

	-- the cannon
	local gun = cf * C(GUN)
	Build.disc(m, 7, 0.8, gun * C(0, 0.4, 0), K.WOOD)
	Build.disc(m, 6, 1, gun * C(0, 0.5, 0), K.BRASS, nil, QUIET)
	Build.disc(m, 4, 14, gun * C(0, 7, 0), K.DARK, nil, { Transparency = 1 })
	self.gun = Build.rigid(self.movers, "Gun", self:aim(), function(p)
		local at = p.CFrame -- looks at -X
		Build.wheel(p, 3.3, 5, at * A(0, rad(90), 0) * C(0, 0, -1.6), K.GREEN, nil, QUIET)
		Build.wheel(p, 3.9, 0.9, at * A(0, rad(90), 0) * C(0, 0, -3.8), K.COPPER, nil, QUIET)
		Build.wheel(p, 3.7, 0.7, at * A(0, rad(90), 0) * C(0, 0, -0.6), K.COPPER, nil, QUIET)
		Build.blob(p, V(3.6, 3.4, 3.4), at * C(0.8, 0, 0), K.GREEN, nil, QUIET)
		Build.blob(p, V(1.2, 1.2, 1.2), at * C(2.7, 0, 0), K.BRASS, nil, QUIET)
	end)
	for i = 1, 14 do self.dots[i] = Build.blob(m, V(0.7, 0.4, 0.7), cf, RGB(255, 246, 220), nil, { CanCollide = false, CastShadow = false, Transparency = 0.15 }) end

	-- what you stand on
	for _, pad in PADS do
		local at = cf * C(pad.at)
		pad = { at = pad.at, dir = pad.dir, plate = Build.disc(m, 5.6, 0.3, at * C(0, 0.15, 0), K.CREAM, nil, Build.SOFT) }
		local look = at * A(0, pad.dir > 0 and math.pi or 0, 0)
		Build.triangle(m, 3.2, 2.2, 0.14, look * C(0, 0.36, -0.6) * A(rad(-90), 0, 0), K.CORAL, nil, QUIET)
		part(m, V(1.1, 0.14, 1.5), look * C(0, 0.36, 1.1), K.CORAL, nil, QUIET)
		self.pads = self.pads or {}
		table.insert(self.pads, pad)
	end
	Build.disc(m, 6.4, 0.3, cf * C(FIRE + V(0, 0.15, 0)), K.WOOD, nil, Build.SOFT)
	self.button = Build.disc(m, 5.6, 0.5, cf * C(FIRE + V(0, 0.2, 0)), K.RED, nil, Build.SOFT)
	Sea.floorText(m, 5, 2.6, cf * C(FIRE + V(0, 0.52, 0)), "FIRE", K.CREAM, 34)
	Build.disc(m, 4.4, 0.3, cf * C(GUN + V(0, 0.15, 8.4)), K.COPPER, nil, Build.SOFT)
	Sea.floorText(m, 5, 1.8, cf * C(GUN + V(0, 0.2, 11.8)), "NEXT", K.CREAM, 40)
	self:start()
	return self
end

function Bubbles:aim() return self.room.cf * C(GUN + V(0, HIGH + 0.5, 0)) * A(0, self.angle, 0) end

function Bubbles:ball(color, at)
	local cf = self.room.cf * C(at + V(0, HIGH, 0))
	return Build.rigid(self.movers, "Ball", cf, function(p)
		if color == 0 then
			Build.blob(p, V(3.1, 3.1, 3.1), cf, RGB(250, 236, 214), nil, QUIET)
			Sea.shape(p, "star", cf * C(0, 1.5, 0), 2, K.CORAL)
			for i = 0, 3 do part(p, V(3.3, 0.24, 0.24), cf * A(0, i * math.pi / 4, 0), K.BRASS, nil, QUIET) end
			Build.disc(p, 3.4, 0.24, cf, K.BRASS, nil, QUIET)
		else
			Build.blob(p, V(DIA, DIA, DIA), cf, COLORS[color], nil, { Transparency = 0.12, CanCollide = false, CastShadow = false })
			Build.blob(p, V(0.9, 0.4, 0.6), cf * A(rad(24), 0, rad(26)) * C(0, 1.36, 0), COLORS[color]:Lerp(RGB(255, 255, 255), 0.65), nil, QUIET)
		end
	end)
end

function Bubbles:start() -- a full tank
	for _, b in self.grid or {} do b.root:Destroy() end
	for _, name in { "loaded", "after" } do
		if self[name] then self[name].root:Destroy() self[name] = nil end
	end
	self.grid = Bubbles.fill(self.room.rng)
	for _, b in self.grid do b.root = self:ball(b.color, place(b.i, b.j)) end
	self:load()
	self:dotted()
	self:tell()
end

function Bubbles:color() -- only colors that are still there
	local list = {}
	for _, b in self.grid do if b.color > 0 and not table.find(list, b.color) then table.insert(list, b.color) end end
	return #list > 0 and list[self.room.rng:NextInteger(1, #list)] or 1
end

function Bubbles:load()
	local now = workspace:GetServerTimeNow()
	local top, side = GUN + V(-1, 2.4, 0), GUN + V(0, 0, 8.4)
	if not self.after then
		local color = self:color()
		self.after = { color = color, root = self:ball(color, side) }
	end
	self.loaded = self.after
	Motion.go(self.loaded.root, self.room.cf * C(side + V(0, HIGH, 0)), self.room.cf * C(top + V(0, HIGH, 0)), now, 0.35, 2)
	local color = self:color()
	self.after = { color = color, root = self:ball(color, side) }
end

function Bubbles:dotted() -- the way it will fly
	local corners = Bubbles.shot(self.grid, self.angle)
	local n, left = 0, 2
	for c = 2, #corners do
		local a, b = corners[c - 1], corners[c]
		local long = (b - a).Magnitude
		while left < long and n < #self.dots do
			n += 1
			self.dots[n].CFrame = self.room.cf * C(a:Lerp(b, left / long) + V(0, HIGH, 0))
			left += 2.6
		end
		left -= long
	end
	for i = n + 1, #self.dots do self.dots[i].CFrame = self.room.cf * C(GUN + V(0, 0.4, 0)) end
end

function Bubbles:tell() -- for the test bot
	local list = {}
	for _, b in self.grid do table.insert(list, `{b.i}:{b.j}:{b.color}`) end
	self.room.model:SetAttribute("Grid", table.concat(list, ","))
	self.room.model:SetAttribute("Loaded", self.loaded and self.loaded.color)
	self.room.model:SetAttribute("Aim", self.angle)
end

function Bubbles:fire(now)
	local corners, cell = Bubbles.shot(self.grid, self.angle)
	if not cell then return end
	local ball = self.loaded
	self.loaded = nil
	self.button.Color = K.STEEL
	local legs, t = {}, now
	for c = 2, #corners do
		local a, b = corners[c - 1] + V(0, HIGH, 0), corners[c] + V(0, HIGH, 0)
		local took = (b - a).Magnitude / SPEED
		table.insert(legs, { a = self.room.cf * C(a), b = self.room.cf * C(b), at = t, took = took })
		t += took
	end
	self.flying = { ball = ball, cell = cell, legs = legs, leg = 0, done = t }
end

function Bubbles:pop(b, now, fall)
	table.insert(self.gone, { root = b.root, at = now + 0.4 })
	local at = self.room.cf * C(place(b.i, b.j) + V(0, HIGH, 0))
	Motion.go(b.root, at, at * C(fall and 5 or 0, -HIGH - 3, 0), now, 0.4, fall and 3 or 6)
end

function Bubbles:landed(now)
	local shot = self.flying
	self.flying = nil
	if shot.cell == "pearl" then
		self.solved = true
		shot.ball.root:Destroy()
		for _, b in self.grid do self:pop(b, now, true) end
		task.delay(1, function() for _, g in self.gone do g.root:Destroy() end end)
		for _, d in self.dots do d:Destroy() end
		if self.after then self.after.root:Destroy() end
		self.room.say("Bullseye! The pearl is free, it is by the door")
		self.room.solve(V(0, 0, -16.4))
		return
	end
	local i, j = shot.cell[1], shot.cell[2]
	local group, fall = Bubbles.land(self.grid, i, j, shot.ball.color)
	local new = self.grid[key(i, j)] or group[1]
	new.root = shot.ball.root
	local rest = self.room.cf * C(place(i, j) + V(0, HIGH, 0))
	Motion.go(new.root, rest, rest, now, 0)
	for _, b in group do self:pop(b, now) end
	for _, b in fall do self:pop(b, now, true) end
	if #group > 0 then self.room.say(#fall > 0 and `Pop! {#group} and {#fall} more fell off` or `Pop! {#group} at once`, "pop")
	elseif i > DEEPEST then
		self.room.say("The tank is too full! Here is a new one", "bonk")
		self:start()
		self.button.Color = K.RED
		return
	end
	self:load()
	self:dotted()
	self:tell()
	self.button.Color = K.RED
end

function Bubbles:step(now, players)
	local dt = math.clamp(now - self.last, 0, 0.2)
	self.last = now
	if self.solved then return end
	if #players > 0 and not self.told then
		self.told = true
		self.room.say("Three of one color pop. Shoot the way free to the pearl and hit it!")
	end
	for n = #self.gone, 1, -1 do
		if now >= self.gone[n].at then
			self.gone[n].root:Destroy()
			table.remove(self.gone, n)
		end
	end
	if self.flying then
		local s = self.flying
		local leg = s.legs[s.leg + 1]
		if leg and now >= leg.at - 0.05 then
			s.leg += 1
			Motion.go(s.ball.root, leg.a, leg.b, leg.at, leg.took)
		end
		if now >= s.done then self:landed(now) end
		if self.solved then return end
	end

	local dir, pressed = 0, false
	for _, pad in self.pads do
		local on = false
		for _, p in players do on = on or (p.pos - pad.at).Magnitude < 2.9 end
		if on then dir += pad.dir end
		if on ~= pad.on then
			pad.on = on
			pad.plate.Color = on and K.YELLOW or K.CREAM
		end
	end
	if dir ~= 0 then
		local from = self:aim()
		self.turning = math.min(1, (self.turning or 0) + dt * 0.7)
		self.angle = math.clamp(self.angle + dir * (TURN[1] + (TURN[2] - TURN[1]) * self.turning) * dt, -MOST, MOST)
		Motion.go(self.gun, from, self:aim(), now, 0.1)
		self:dotted()
		self.room.model:SetAttribute("Aim", self.angle)
	else
		self.turning = nil
	end
	for _, p in players do pressed = pressed or (p.pos - FIRE).Magnitude < 2.7 and p.y < 4.6 end
	if pressed and not self.pressed and self.loaded and not self.flying then self:fire(now) end
	self.pressed = pressed
end

return Bubbles
