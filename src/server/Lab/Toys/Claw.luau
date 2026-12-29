-- Toy factory room 3: a claw machine you can walk around in. Steer with the arrows, grab the three toys that are wanted.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Toybox = require(script.Parent.Toybox)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local TABLE, WIDE = V(10.6, 0, 7), 26 -- the turning table and how wide it is
local HIGH = 1.2 -- its top
local RINGS = { { radius = 5, many = 4, speed = 0.17 }, { radius = 10, many = 6, speed = -0.105 } } -- radians a second
local REACH = 11 -- how far the claw goes from the middle
local UP, DOWN = 9, HIGH + 2.6 -- height of the claw
local SPEED, DROP = 6, 0.7 -- studs a second; seconds to go down
local CATCH = 2.7 -- how close is close enough
local PADS = {
	{ at = V(-14, 0, -0.4), way = V(0, 0, -1) },
	{ at = V(-14, 0, 14.4), way = V(0, 0, 1) },
	{ at = V(-21.4, 0, 7), way = V(-1, 0, 0) },
	{ at = V(-6.6, 0, 7), way = V(1, 0, 0) },
}
local GRAB = V(-14, 0, 7) -- in the middle: jump over it if you only want to get to the other side
local WANTED = 3
local KINDS = { "Duck", "Car", "Rocket", "Robot", "Top" }
local COLORS = { "Red", "Blue", "Yellow", "Green", "Purple" }
local WOOD, OAK, CREAM, BRASS, STEEL, RED, TEAL, YELLOW, GREEN = RGB(122, 74, 46), RGB(186, 130, 84), RGB(246, 226, 188), RGB(224, 172, 78), RGB(150, 158, 166), RGB(222, 74, 58), RGB(62, 142, 136), RGB(244, 190, 66), RGB(96, 196, 100)

local Claw = {}
Claw.__index = Claw

function Claw.new(room)
	local self = setmetatable({ room = room, toys = {}, wanted = {}, lamps = {}, got = 0, pos = V(0, 0, 0), dir = V(0, 0, 0), since = 0, state = "ready" }, Claw)
	local m, cf, rng = room.model, room.cf, room.rng
	local now = workspace:GetServerTimeNow()
	self.movers = Toybox.movers(m)
	self.mid = cf * C(TABLE)

	-- the table: two rings that turn against each other
	Build.disc(m, WIDE + 1.6, HIGH - 0.3, self.mid * C(0, (HIGH - 0.3) / 2, 0), RED)
	Build.disc(m, WIDE + 0.4, HIGH, self.mid * C(0, HIGH / 2, 0), YELLOW)
	Build.disc(m, WIDE - 0.4, HIGH + 0.06, self.mid * C(0, HIGH / 2, 0), RGB(108, 176, 214))
	Build.disc(m, 15, HIGH + 0.12, self.mid * C(0, HIGH / 2, 0), RGB(240, 214, 160))
	Build.disc(m, 4.4, HIGH + 0.5, self.mid * C(0, HIGH / 2, 0), RED)
	Build.disc(m, 2.6, HIGH + 1.2, self.mid * C(0, HIGH / 2, 0), BRASS, nil, QUIET)
	Build.disc(m, WIDE + 1, 24, self.mid * C(0, 12, 0), RED, nil, { Transparency = 1 }) -- keep off
	for r, ring in RINGS do
		for i = 1, 12 do -- dots, so you see it turn
			local dot = Build.rigid(self.movers, "Dot", self.mid, function(p) Build.disc(p, 0.8, 0.06, p.CFrame, CREAM, nil, QUIET) end)
			Motion.spin(dot, self.mid * C(0, HIGH + 0.1, 0), r == 1 and 7 or 12.2, i * math.pi / 6, ring.speed)
		end
	end

	-- ten toys: five kinds, each in two colors
	local list = {}
	for _, kind in KINDS do
		local colors = table.clone(COLORS)
		rng:Shuffle(colors)
		for i = 1, 2 do table.insert(list, { kind = kind, color = colors[i] }) end
	end
	rng:Shuffle(list)
	local n = 0
	for _, ring in RINGS do
		for i = 1, ring.many do
			n += 1
			local toy = list[n]
			toy.radius, toy.angle, toy.speed = ring.radius, i * 2 * math.pi / ring.many, ring.speed
			toy.root = Toybox.toy(self.movers, "Toy", toy.kind, Toybox.COLORS[toy.color], self.mid, 1.2)
			self:ride(toy)
			self.toys[n] = toy
		end
	end

	-- the three that are wanted, on their stands
	local pick = {}
	for i = 1, #list do pick[i] = i end
	rng:Shuffle(pick)
	part(m, V(17, 0.5, 5), cf * C(-13.4, 0.25, -12.5), OAK)
	part(m, V(16.4, 0.1, 4.4), cf * C(-13.4, 0.52, -12.5), CREAM, nil, QUIET)
	for i = 1, WANTED do
		local toy = self.toys[pick[i]]
		toy.wanted = i
		toy.root:SetAttribute("Wanted", i) -- for the test bot
		local at = cf * C(-13.4 + (i - 2) * 5.3, 0.5, -12.5)
		self.lamps[i] = { at = at, plate = Build.disc(m, 4, 0.5, at * C(0, 0.25, 0), STEEL, nil, QUIET) }
		Toybox.still(m, toy.kind, Toybox.COLORS[toy.color], at * C(0, 0.5, 0), 1.15)
	end

	-- the frame above the table
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do part(m, V(0.9, 12, 0.9), self.mid * C(x * 14.2, 6, z * 12.4), RED) end
	end
	for _, z in { -1, 1 } do part(m, V(29.4, 0.7, 0.7), self.mid * C(0, 12, z * 12.4), RED, nil, QUIET) end

	-- the claw. Cable, Bridge and Ring follow it: the client does that
	local home = self:pose(self.pos, UP)
	local set = Build.model(m, "ClawSet")
	set.WorldPivot = self.mid
	part(set, V(0.25, 1, 0.25), home * C(0, 2, 0), RGB(60, 54, 60), nil, QUIET).Name = "Cable"
	local bridge = part(set, V(0.7, 0.6, 24.8), self.mid * C(0, 12.4, 0), YELLOW, nil, QUIET)
	bridge.Name, bridge.Transparency = "Bridge", 0.35 -- so it does not hide the toys
	part(set, V(2.2, 1.2, 2.2), self.mid * C(0, 12.4, 0), TEAL, nil, QUIET).Name = "Trolley"
	local ring = Build.rigid(set, "Ring", self.mid, function(p)
		for i = 1, 16 do part(p, V(1, 0.12, 0.45), p.CFrame * A(0, i * math.pi / 8, 0) * C(0, 0, 2.1), RED, nil, QUIET) end
		for i = 0, 1 do part(p, V(1.5, 0.12, 0.35), p.CFrame * A(0, i * math.pi / 2, 0), RED, nil, QUIET) end
	end)
	ring:SetAttribute("High", HIGH + 0.2)
	ring:SetAttribute("Drop", DROP) -- the client colors it green when a grab would work
	ring:SetAttribute("Catch", CATCH - 0.3)
	self.claw = Build.rigid(self.movers, "Claw", home, function(p)
		Build.disc(p, 2, 0.8, home * C(0, 0.6, 0), STEEL, nil, QUIET)
		Build.blob(p, V(1.8, 1.4, 1.8), home * C(0, 1.1, 0), RED, nil, QUIET)
		for i = 0, 2 do
			for name, k in { Open = 38, Shut = 14 } do
				local arm = home * A(0, i * math.pi * 2 / 3 + 0.5, 0) * C(0, 0.4, 0.7) * A(rad(-k), 0, 0)
				local a = part(p, V(0.5, 2, 0.4), arm * C(0, -0.9, 0), STEEL, nil, QUIET)
				local b = part(p, V(0.45, 1.4, 0.35), arm * C(0, -1.8, 0) * A(rad(k + 24), 0, 0) * C(0, -0.6, 0), BRASS, nil, QUIET)
				a.Name, b.Name = name, name
			end
		end
	end)
	self:fingers(true)
	Motion.go(self.claw, home, home, now, 0)

	-- the arrows and the button on the floor
	part(m, V(20.8, 0.1, 20.8), cf * C(-14, 0.07, 7), WOOD, nil, Build.SOFT)
	part(m, V(20.2, 0.12, 20.2), cf * C(-14, 0.08, 7), TEAL:Lerp(CREAM, 0.15), nil, Build.SOFT)
	for _, pad in PADS do
		local at = cf * CFrame.lookAt(pad.at, pad.at + pad.way)
		pad = { at = pad.at, way = pad.way, plate = Build.disc(m, 5, 0.3, at * C(0, 0.2, 0), CREAM, nil, Build.SOFT) }
		Build.triangle(m, 3, 2, 0.12, at * C(0, 0.4, -0.7) * A(rad(-90), 0, 0), RED, nil, QUIET)
		part(m, V(1, 0.12, 1.4), at * C(0, 0.4, 0.9), RED, nil, QUIET)
		self.pads = self.pads or {}
		table.insert(self.pads, pad)
	end
	Build.disc(m, 6.2, 0.3, cf * C(GRAB + V(0, 0.15, 0)), WOOD, nil, Build.SOFT)
	self.button = Build.disc(m, 5.4, 0.5, cf * C(GRAB + V(0, 0.2, 0)), RED, nil, Build.SOFT)
	Build.text(part(m, V(5, 2.6, 0.1), cf * C(GRAB + V(0, 0.5, 0)) * A(rad(-90), 0, 0), CREAM, nil, { Transparency = 1, CanCollide = false }), "GRAB", CREAM, 34)
	return self
end

function Claw:ride(toy) Motion.spin(toy.root, self.mid * C(0, HIGH + 0.06, 0), toy.radius, toy.angle, toy.speed) end
function Claw:pose(pos, high) return self.mid * C(pos.X, high, pos.Z) end

function Claw:fingers(open)
	for _, p in self.claw:GetDescendants() do
		if p.Name == "Open" then p.Transparency = open and 0 or 1 end
		if p.Name == "Shut" then p.Transparency = open and 1 or 0 end
	end
end

function Claw:where(now) -- of the claw, seen from the middle of the table
	local p = self.pos + self.dir * SPEED * (now - self.since)
	return V(math.clamp(p.X, -REACH, REACH), 0, math.clamp(p.Z, -REACH, REACH))
end

function Claw:steer(dir, now)
	local pos = self:where(now)
	-- not through the edge
	if math.abs(pos.X) >= REACH and dir.X * pos.X > 0 then dir *= V(0, 0, 1) end
	if math.abs(pos.Z) >= REACH and dir.Z * pos.Z > 0 then dir *= V(1, 0, 0) end
	if dir == self.dir then return end
	self.pos, self.dir, self.since = pos, dir, now
	local far = 99
	if dir.X ~= 0 then far = math.min(far, REACH - pos.X * dir.X) end
	if dir.Z ~= 0 then far = math.min(far, REACH - pos.Z * dir.Z) end
	if dir.Magnitude == 0 then far = 0 end
	Motion.go(self.claw, self:pose(pos, UP), self:pose(pos + dir * far, UP), now, far / SPEED)
end

function Claw:grab(now)
	self:steer(V(0, 0, 0), now)
	self.state, self.due = "down", now + DROP
	self.room.sound("claw")
	self.button.Color = STEEL
	Motion.go(self.claw, self:pose(self.pos, UP), self:pose(self.pos, DOWN), now, DROP)
end

function Claw:catch(now) -- it is all the way down: is there something?
	local best, how = nil, CATCH
	for _, toy in self.toys do
		if toy.gone then continue end
		local at = self.mid:PointToObjectSpace(Motion.at(toy.root, now).Position)
		local far = (V(at.X, 0, at.Z) - self.pos).Magnitude
		if far < how then best, how = toy, far end
	end
	self.state, self.due, self.has = "up", now + DROP, best
	self:fingers(false)
	Motion.go(self.claw, self:pose(self.pos, DOWN), self:pose(self.pos, UP), now, DROP)
	if best then
		Motion.go(best.root, self:pose(self.pos, HIGH), self:pose(self.pos, UP - 2.6), now, DROP)
		self.room.say("Got something!")
	else
		self.room.say("Missed! The table turns, so aim a little ahead", "bonk")
	end
end

function Claw:deliver(now)
	local toy = self.has
	self.has = nil
	self:fingers(true)
	self.state, self.due = "wait", now + 0.5
	if not toy then return end
	local from = self:pose(self.pos, UP - 2.6)
	if toy.wanted then
		toy.gone = true
		self.got += 1
		self.state, self.due = "wait", now + 0.8
		self.flying = { toy = toy, at = now + 0.8 }
		Motion.go(toy.root, from, self.lamps[toy.wanted].at * C(0, 0.5, 0), now, 0.8, 5)
		self.room.say(`Yes! {self.got} of {WANTED}`)
	else
		self:ride(toy)
		self.room.say("Nobody wants that one. Look at the stands by the door!", "bonk")
	end
end

function Claw:step(now, players)
	if self.solved then return end
	if #players > 0 and not self.told then
		self.told = true
		self.room.say("Fish the three toys on the stands out of the machine")
	end
	if self.state ~= "ready" and now >= self.due then
		if self.state == "down" then self:catch(now)
		elseif self.state == "up" then self:deliver(now)
		else
			self.state = "ready"
			self.button.Color = RED
			if self.flying then
				self.flying.toy.root:Destroy()
				self.lamps[self.flying.toy.wanted].plate.Color = GREEN
				self.flying = nil
				if self.got == WANTED then
					self.solved = true
					self.room.say("That is all of them! Your key is by the door")
					self.room.solve(V(4, 0, -14))
					return
				end
			end
		end
	end

	local dir, pressed = V(0, 0, 0), false
	for _, pad in self.pads do
		local on = false
		for _, p in players do on = on or (p.pos - pad.at).Magnitude < 2.6 end
		if on then dir += pad.way end
		if on ~= pad.on then
			pad.on = on
			pad.plate.Color = on and YELLOW or CREAM
		end
	end
	for _, p in players do pressed = pressed or (p.pos - GRAB).Magnitude < 2.5 and p.y < 4.6 end
	if self.state == "ready" then
		self:steer(dir, now)
		if pressed and not self.pressed then self:grab(now) end
		self.pressed = pressed
	elseif not pressed then
		self.pressed = false
	end
end

return Claw
