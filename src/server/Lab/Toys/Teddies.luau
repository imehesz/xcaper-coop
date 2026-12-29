-- Toy factory room 7: a teddy rides past five machines. Two dress it, three paint it. Paint also covers the clothes it already wears,
-- so the order of the machines decides what comes out. Make one like the teddy in the frame.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Pads = require(script.Parent.Pads)
local Toybox = require(script.Parent.Toybox)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local MANY = 5
local BELT, PLACES, GO = -5, 6.5, V(0, 0, 17) -- z of the belt, z of the machines' places, the button
local MOUTH, OUT = V(-20, 0, BELT), V(19.4, 0, BELT)
local FRAME = V(19.4, 0, -15)
local TOP = 0.5 -- how high the belt is
local RIDE, WORK, DWELL = 0.55, 0.5, 0.35
local FUR = RGB(196, 142, 92)
local PAINTS = { RGB(222, 70, 60), RGB(64, 124, 214), RGB(248, 202, 62), RGB(88, 172, 84), RGB(156, 96, 190) }
local WOOD, OAK, CREAM, BRASS, TEAL, GREEN, STEEL, DARK = RGB(122, 74, 46), RGB(186, 130, 84), RGB(246, 226, 188), RGB(224, 172, 78), RGB(62, 142, 136), RGB(96, 200, 100), RGB(150, 158, 166), RGB(48, 38, 44)
local PARTS = { "Head", "Hat", "Body", "Scarf" }
-- what each machine does. puts: a thing to wear. paints: what gets its color, as far as the teddy has it on
local MACHINES = {
	{ puts = "Hat", says = "A hat!" },
	{ puts = "Scarf", says = "A scarf!" },
	{ paints = { "Head", "Hat", "Body", "Scarf" }, says = "Splash! From head to toe" },
	{ paints = { "Head", "Hat" }, says = "Splash! The top half" },
	{ paints = { "Body", "Scarf" }, says = "Splash! The bottom half" },
}

local Teddies = {}
Teddies.__index = Teddies

---------------------------------------------------------------- the rules

-- order: machine numbers from left to right. Gives back how the teddy looks after each: { Head = machine that gave the color or 0, Hat = nil if not worn, ... }
function Teddies.run(order)
	local look, all = { Head = 0, Body = 0 }, {}
	for i, k in order do
		look = table.clone(look)
		local machine = MACHINES[k]
		if machine.puts then look[machine.puts] = k end
		for _, name in machine.paints or {} do if look[name] then look[name] = k end end
		all[i] = look
	end
	return all
end

local function wrong(a, b)
	local out = {}
	for _, name in PARTS do if a[name] ~= b[name] then table.insert(out, name) end end
	return out
end

local function each(fn) -- every order there is
	local order, used = {}, {}
	local function add(i)
		if i > MANY then return fn(order) end
		for k = 1, MANY do
			if not used[k] then
				used[k], order[i] = true, k
				add(i + 1)
				used[k] = nil
			end
		end
	end
	add(1)
end

-- The look to make, the order the machines stand in at first, one order that works, and how many do.
function Teddies.puzzle(rng)
	while true do
		local answer, start = { 1, 2, 3, 4, 5 }, { 1, 2, 3, 4, 5 }
		rng:Shuffle(answer)
		rng:Shuffle(start)
		local want, many = Teddies.run(answer)[MANY], 0
		each(function(order) if #wrong(Teddies.run(order)[MANY], want) == 0 then many += 1 end end)
		local covered = (want.Hat ~= 1 and 1 or 0) + (want.Scarf ~= 2 and 1 or 0)
		if many <= 6 and covered >= 1 and #wrong(Teddies.run(start)[MANY], want) >= 3 then return want, start, answer, many end
	end
end

---------------------------------------------------------------- the teddy

local DRAW = {
	Head = function(d, color)
		d.ball(V(2.4, 2.2, 2.1), V(0, 3.1, 0), color)
		for _, s in { -1, 1 } do d.ball(V(0.95, 0.95, 0.6), V(s * 0.95, 4, 0), color) end
	end,
	Hat = function(d, color)
		d.disc(2.1, 0.24, V(0, 4.1, 0), color)
		d.disc(1.35, 1.1, V(0, 4.7, 0), color)
	end,
	Body = function(d, color)
		d.ball(V(2.5, 2.6, 2.1), V(0, 1.2, 0), color)
		for _, s in { -1, 1 } do
			d.ball(V(0.85, 1.6, 0.9), V(s * 1.3, 1.5, 0.2), color, A(rad(-20), 0, rad(s * 24)))
			d.ball(V(1, 1, 1.4), V(s * 0.75, 0.4, 0.7), color)
		end
	end,
	Scarf = function(d, color)
		d.disc(2.35, 0.5, V(0, 2.12, 0), color)
		d.box(V(0.62, 1.35, 0.3), V(0.6, 1.45, 1.12), color, A(rad(6), 0, rad(8)))
	end,
	Face = function(d)
		d.ball(V(1.1, 0.85, 0.7), V(0, 2.8, 0.85), CREAM)
		d.ball(V(0.42, 0.3, 0.3), V(0, 3, 1.2), DARK)
		for _, s in { -1, 1 } do d.ball(V(0.3, 0.36, 0.26), V(s * 0.5, 3.4, 0.92), DARK) end
	end,
}

local function piece(p, name, cf, s, color) -- one group of parts, all called name
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = p
	DRAW[name](Build.pen(folder, cf, s), color)
	return folder
end

local function lean(cf, s) return cf * C(0, 0.4 * s, 0) * A(rad(-28), 0, 0) end

local function teddy(p, cf, s, colors) -- colors: { Head = color, ... }, only what it has
	cf = lean(cf, s)
	for name, color in colors do piece(p, name, cf, s, color) end
	piece(p, "Face", cf, s)
end

function Teddies:colors(look)
	local out = {}
	for name, k in look do out[name] = k == 0 and FUR or self.tint[k]:Lerp(DARK, name == "Scarf" and 0.2 or name == "Hat" and 0.1 or 0) end -- still to be seen on the same color
	return out
end

function Teddies:dress(look) -- the one on the belt
	local colors = self:colors(look)
	for _, name in PARTS do
		for _, p in self.bear[name]:GetChildren() do
			p.Transparency = colors[name] and 0 or 1
			p.Color = colors[name] or CREAM
		end
	end
end

---------------------------------------------------------------- the room

local function slot(i) return V((i - (MANY + 1) / 2) * 6.6, 0, PLACES) end

function Teddies.new(room)
	local self = setmetatable({ room = room, on = {}, slots = {}, machines = {}, plan = {}, tint = table.clone(PAINTS) }, Teddies)
	local m, cf, rng = room.model, room.cf, room.rng
	rng:Shuffle(self.tint)
	self.movers = Toybox.movers(m)
	local start, answer
	self.want, start, answer = Teddies.puzzle(rng)
	m:SetAttribute("Answer", table.concat(answer, ",")) -- for the test bot

	-- the belt
	part(m, V(44, 0.3, 5.4), cf * C(0, 0.2, BELT), RGB(74, 66, 70), nil, Build.SOFT)
	for _, s in { -1, 1 } do part(m, V(44, 0.6, 0.5), cf * C(0, 0.3, BELT + s * 2.8), RGB(244, 190, 66), nil, QUIET) end
	for i = -10, 10 do part(m, V(0.35, 0.04, 4.6), cf * C(i * 2.05, 0.37, BELT), RGB(104, 94, 96), nil, QUIET) end
	local mouth = cf * C(-23, 0, BELT)
	part(m, V(3.6, 8, 8), mouth * C(0, 4, 0), TEAL)
	part(m, V(4.2, 1, 8.6), mouth * C(0, 8, 0), RGB(244, 190, 66))
	part(m, V(0.3, 6, 5), mouth * C(1.8, 3.1, 0), RGB(40, 28, 32), nil, QUIET)

	-- the teddy in the frame
	local frame = cf * C(FRAME)
	part(m, V(8.6, 0.4, 6.6), frame * C(0, 0.2, 0), BRASS, nil, Build.SOFT)
	part(m, V(7.6, 0.44, 5.6), frame * C(0, 0.22, 0), CREAM, nil, Build.SOFT)
	part(m, V(8.6, 9, 0.5), frame * C(0, 4.5, -3.2), BRASS)
	part(m, V(7.4, 7.8, 0.6), frame * C(0, 4.5, -3.15), RGB(126, 186, 196), nil, QUIET)
	teddy(m, frame * C(0, 0.45, 0.6), 1.3, self:colors(self.want))
	Build.disc(m, 6.4, 0.2, cf * C(OUT) * C(0, 0.3, 0), CREAM, nil, Build.SOFT)

	-- the machines: a post with an arm behind the belt, and in front the place for the part that decides what it does
	for i = 1, MANY do
		local at = cf * C(slot(i))
		local post = cf * C(slot(i).X, 0, BELT - 4.4)
		local stripe = part(m, V(1.2, 0.1, 14.6), cf * C(slot(i).X, 0.08, 0.2), CREAM, nil, Build.SOFT)
		part(m, V(1.6, 6.4, 1.6), post * C(0, 3.2, 0), STEEL, nil, QUIET)
		local tank = Build.disc(m, 2.9, 1.8, post * C(0, 6.6, 0), CREAM, nil, QUIET)
		Build.disc(m, 3.1, 0.3, post * C(0, 7.6, 0), BRASS, nil, QUIET)
		part(m, V(0.9, 0.8, 1.6), post * C(0, 6.2, 1.7), STEEL, nil, QUIET)
		Build.disc(m, 1.5, 0.7, post * C(0, 5.8, 2.5), BRASS, nil, QUIET)
		Build.disc(m, 5.6, 0.2, at * C(0, 0.18, 0), WOOD, nil, Build.SOFT)
		Build.disc(m, 4.8, 0.22, at * C(0, 0.2, 0), CREAM, nil, Build.SOFT)
		Build.text(part(m, V(2, 1.8, 0.1), at * C(0, 0.24, 4) * A(rad(-90), 0, 0), CREAM, nil, { Transparency = 1, CanCollide = false }), tostring(i), WOOD, 40)
		self.slots[i] = { tank = tank, stripe = stripe }

		local k = start[i]
		local home, color = self:rest(i), self.tint[k]
		local machine = { home = home, kind = "Machine", what = k }
		machine.root = Build.rigid(self.movers, "Machine", home, function(p)
			Build.disc(p, 4, 0.5, home * C(0, 0.25, 0), color, nil, QUIET)
			Build.disc(p, 3.4, 0.54, home * C(0, 0.27, 0), color:Lerp(CREAM, 0.5), nil, QUIET)
			local colors, puts = { Head = RGB(250, 240, 220), Body = RGB(250, 240, 220) }, MACHINES[k].puts -- a pale teddy shows what it does
			if puts then colors[puts] = color end
			for _, name in MACHINES[k].paints or {} do if colors[name] then colors[name] = color end end
			teddy(p, home * C(0, 0.4, -0.2), 0.9, colors)
		end)
		machine.root:SetAttribute("What", k)
		self.machines[k] = machine
		self:put(machine, i)
	end

	local go = cf * C(GO)
	Build.disc(m, 6.4, 0.3, go * C(0, 0.15, 0), WOOD, nil, Build.SOFT)
	self.button = Build.disc(m, 5.6, 0.5, go * C(0, 0.2, 0), GREEN, nil, Build.SOFT)
	Build.text(part(m, V(4, 3, 0.1), go * C(0, 0.5, 0) * A(rad(-90), 0, 0), CREAM, nil, { Transparency = 1, CanCollide = false }), "GO", RGB(255, 252, 240), 30)

	local from = self:belt(MOUTH.X)
	self.bear = Build.rigid(self.movers, "Bear", from, function(p) teddy(p, from, 1.3, { Head = FUR, Body = FUR, Hat = FUR, Scarf = FUR }) end)
	self:dress({ Head = 0, Body = 0 })
	Motion.go(self.bear, from, from, 0, 0)
	self.at = from
	return self
end

function Teddies:belt(x) return self.room.cf * C(x, TOP, BELT + 0.4) end
function Teddies:rest(i) return self.room.cf * C(slot(i) + V(0, 0.3, 0)) end

function Teddies:put(machine, i)
	self.slots[i].machine = machine
	machine.slot, machine.home = i, self:rest(i)
	machine.root.CFrame = machine.home
	self:light(i)
end

function Teddies:light(i) -- the tank shows the color of what is plugged in
	local place = self.slots[i]
	local color = place.machine and self.tint[place.machine.what] or CREAM
	place.tank.Color, place.stripe.Color = color, color:Lerp(CREAM, 0.35)
end

function Teddies:use(player, spot)
	local items = self.room.items
	local held = items:holding(player)
	if held and held.kind ~= "Machine" then return end
	if spot == "go" then return self:start() end
	local there = self.slots[spot].machine
	if not held and not there then return end
	self.slots[spot].machine = nil
	if held then
		items:release(player)
		self:put(held, spot)
	end
	if there then
		there.slot = nil
		items:take(player, there)
	end
	self:light(spot)
	self.room.say(held and "Click!" or "Put it on another number")
end

function Teddies:start()
	local order = {}
	for i = 1, MANY do
		local machine = self.slots[i].machine
		if not machine then
			self.room.say("All five machines have to be in place", "bonk")
			return
		end
		order[i] = machine.what
	end
	local now, looks = workspace:GetServerTimeNow(), Teddies.run(order)
	local function at(time, fn) table.insert(self.plan, { at = now + time, fn = fn }) end
	self.running = true
	self.button.Color = STEEL
	self.room.say("Here comes a new teddy!")
	self:dress({ Head = 0, Body = 0 })
	local a = self:belt(MOUTH.X)
	Motion.go(self.bear, a, a, now, 0)
	local t = 0.4
	local function ride(x)
		local from, to = a, self:belt(x)
		local seconds = RIDE * (to.Position - from.Position).Magnitude / 6.6
		at(t, function(time) Motion.go(self.bear, from, to, time, seconds) end)
		t += seconds
		a = to
	end
	for i, k in order do
		ride(slot(i).X)
		local here = a
		at(t + 0.12, function(time)
			Motion.go(self.bear, here, here, time, 0.3, 1.4)
			self:dress(looks[i])
			self.room.say(MACHINES[k].says)
		end)
		t += WORK
	end
	ride(OUT.X)
	at(t + 0.2, function(time)
		local bad = wrong(looks[MANY], self.want)
		if #bad == 0 then
			self.solved = true
			Motion.go(self.bear, a, a, time, 0.6, 3)
			self.room.say("Just like the picture! Your key is by the door")
			self.room.solve(V(0, 0, -17))
			return
		end
		for i, name in bad do bad[i] = name:lower() end
		local list = #bad > 1 and table.concat(bad, ", ", 1, #bad - 1) .. " and " .. bad[#bad] or bad[1]
		self.room.say(`Not the same yet. Look at the {list}`, "bonk")
		self.running = false
		self.button.Color = GREEN
	end)
end

function Teddies:step(now, players)
	while self.plan[1] and now >= self.plan[1].at do table.remove(self.plan, 1).fn(now) end
	if self.solved or self.running then return end
	if #players > 0 and not self.told then
		self.told = true
		self.room.say("Make a teddy like the one in the frame. Swap the machines, then press GO")
	end
	for _, machine in self.machines do -- somebody left with it: onto a free place
		if machine.slot or machine.holder then continue end
		for i = 1, MANY do
			if not self.slots[i].machine then
				self:put(machine, i)
				break
			end
		end
	end
	Pads.step(self.on, now, players, DWELL, function(p)
		if (p.pos - GO).Magnitude < 2.9 then return "go" end
		for i = 1, MANY do if (p.pos - slot(i)).Magnitude < 2.6 then return i end end
		return nil
	end, function(player, spot) self:use(player, spot) end)
end

return Teddies
