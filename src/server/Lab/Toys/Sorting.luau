-- Toy factory room 1: toys roll in one after the other. Turn the three arrows so that each toy lands in its own box.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Toybox = require(script.Parent.Toybox)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local START = V(-22, 0, 2.5)
local SWITCHES = { V(-10, 0, 2.5), V(3.5, 0, -6.5), V(3.5, 0, 11.5) }
local BOXES = { V(19, 0, -11), V(19, 0, -2), V(19, 0, 7), V(19, 0, 16) }
local END = V(-3.2, 0, 0) -- where the belt stops, seen from its box
local LEADS = { { "S2", "S3" }, { "B1", "B2" }, { "B3", "B4" } } -- where the two ways of each arrow go
local FULL = 3 -- toys per box
local SPEED, TOP = 5.5, 0.42
local SLOW, FAST = 3.6, 2.5 -- seconds between two toys: at the start, at the end
local KINDS = { { "Teddy" }, { "Train" }, { "Duck", "Yellow" }, { "Ball", "Red" }, { "Car", "Blue" }, { "Rocket", "Green" }, { "Robot", "Purple" } }
local WOOD, OAK, CREAM, BRASS, BELT, YELLOW, GREEN = RGB(122, 74, 46), RGB(186, 130, 84), RGB(246, 226, 188), RGB(224, 172, 78), RGB(74, 66, 70), RGB(244, 190, 66), RGB(96, 186, 92)
local BOX = { RGB(222, 84, 70), RGB(70, 150, 200), RGB(110, 176, 90), RGB(164, 110, 190) }

local Sorting = {}
Sorting.__index = Sorting

local function spot(name) -- "S2" or "B3"
	local n = tonumber(name:sub(2))
	return name:sub(1, 1) == "S" and SWITCHES[n] or BOXES[n] + END
end

function Sorting:belt(a, b)
	local m, cf = self.room.model, self.room.cf
	local long = (b - a).Magnitude
	local mid = cf * CFrame.lookAt((a + b) / 2, b)
	part(m, V(4.2, 0.24, long), mid * C(0, 0.14, 0), BELT, nil, Build.SOFT)
	for _, s in { -1, 1 } do part(m, V(0.45, 0.5, long), mid * C(s * 2.2, 0.25, 0), YELLOW, nil, QUIET) end
	local many = math.max(1, math.round(long / 2.6))
	for i = 1, many do -- the stripes run along
		local from, to = mid * C(0, 0.28, long / 2 - 0.2), mid * C(0, 0.28, -long / 2 + 0.2)
		local stripe = part(self.movers, V(3.5, 0.04, 0.4), from, RGB(116, 104, 104), nil, QUIET)
		Motion.go(stripe, from, to, self.t0 - i / many * long / SPEED, long / SPEED, nil, true)
	end
end

function Sorting:aim(n) return self.room.cf * CFrame.lookAt(SWITCHES[n] + V(0, 0.62, 0), spot(LEADS[n][self.way[n]]) * V(1, 0, 1) + V(0, 0.62, 0)) end

function Sorting.new(room)
	local self = setmetatable({ room = room, way = {}, arrows = {}, on = {}, toys = {}, boxes = {}, sweep = {}, right = 0, t0 = workspace:GetServerTimeNow() }, Sorting)
	local m, cf, rng = room.model, room.cf, room.rng
	self.movers = Toybox.movers(m)

	-- which toy goes where
	local kinds = table.clone(KINDS)
	rng:Shuffle(kinds)
	self.kinds = kinds

	self:belt(START, SWITCHES[1])
	for n, lead in LEADS do for _, name in lead do self:belt(SWITCHES[n], spot(name)) end end

	-- the machine they come out of
	local mouth = cf * C(-22.4, 0, 2.5)
	part(m, V(5, 7, 9), mouth * C(0, 3.5, 0), RGB(62, 142, 136))
	part(m, V(5.6, 1, 9.6), mouth * C(0, 7, 0), YELLOW)
	part(m, V(0.3, 4.6, 5), mouth * C(2.5, 2.4, 0), RGB(40, 28, 32), nil, QUIET)
	for i = -2, 2 do part(m, V(0.2, 1.7, 0.9), mouth * C(2.7, 4, i), i % 2 == 0 and BOX[1] or CREAM, nil, QUIET) end
	Build.disc(m, 2.2, 3, mouth * C(-0.6, 8.5, -2.4), BOX[1], nil, QUIET)
	Build.disc(m, 2.7, 0.6, mouth * C(-0.6, 10, -2.4), YELLOW, nil, QUIET)
	Build.wheel(m, 2.6, 0.5, mouth * C(0, 4, 4.6), BRASS, nil, QUIET)
	Build.wheel(m, 1.6, 0.6, mouth * C(0, 4, 4.6), CREAM, nil, QUIET)

	-- the arrows
	for n, at in SWITCHES do
		self.way[n] = rng:NextInteger(1, 2)
		Build.disc(m, 6.2, 0.36, cf * C(at + V(0, 0.2, 0)), WOOD, nil, Build.SOFT)
		Build.disc(m, 5.6, 0.4, cf * C(at + V(0, 0.22, 0)), CREAM, nil, Build.SOFT)
		local aim = self:aim(n)
		local arrow = Build.rigid(self.movers, "Arrow" .. n, aim, function(p)
			local red = RGB(226, 82, 62)
			part(p, V(1.3, 0.16, 2.6), aim * C(0, 0, 0.9), red, nil, QUIET)
			Build.triangle(p, 3.4, 2.4, 0.16, aim * C(0, 0, -1.4) * A(rad(-90), 0, 0), red, nil, QUIET)
		end)
		Motion.go(arrow, aim, aim, self.t0, 0)
		arrow:SetAttribute("Way", self.way[n]) -- for the test bot
		self.arrows[n] = arrow
	end

	-- the boxes, each with its toy on a pole behind it
	for b, at in BOXES do
		local here, color = cf * C(at), BOX[b]
		part(m, V(5.4, 0.4, 7.8), here * C(0, 0.2, 0), color:Lerp(WOOD, 0.4))
		for _, s in { -1, 1 } do
			part(m, V(5.4, 2, 0.4), here * C(0, 1, s * 3.8), color)
			part(m, V(0.4, s == -1 and 1 or 2, 7.8), here * C(s * 2.6, s == -1 and 0.5 or 1, 0), color)
		end
		for i = 1, FULL do Build.disc(m, 1.9, 0.1, here * C(0, 0.44, (i - 2) * 2.4), color:Lerp(CREAM, 0.4), nil, QUIET) end
		part(m, V(0.6, 4.4, 0.6), here * C(4.2, 2.2, 0), WOOD)
		Build.disc(m, 4.2, 0.4, here * C(4.2, 4.4, 0), CREAM, nil, QUIET)
		Toybox.still(m, kinds[b][1], Toybox.COLORS[kinds[b][2]], here * C(4.2, 4.6, 0), 1.05)
		self.boxes[b] = { at = here, inside = {}, color = color }
	end
	Build.light(part(m, V(1, 1, 1), cf * C(19, 9, 2), CREAM, nil, Build.GHOST), RGB(255, 226, 180), 24, 0.35)
	return self
end

function Sorting:flip(n, now)
	local from = self:aim(n)
	self.way[n] = 3 - self.way[n]
	self.arrows[n]:SetAttribute("Way", self.way[n])
	Motion.go(self.arrows[n], from, self:aim(n), now, 0.18)
	self.room.say("Clack!")
end

function Sorting:spawn(now)
	local want = {}
	for b, box in self.boxes do
		local many = #box.inside
		for _, toy in self.toys do if toy.kind == b then many += 1 end end
		if many < FULL then table.insert(want, b) end
	end
	if #want == 0 then return false end
	local rng = self.room.rng
	local b = want[rng:NextInteger(1, #want)]
	if b == self.last then b = want[rng:NextInteger(1, #want)] end -- not too often the same twice
	self.last = b
	local from = self.room.cf * C(START + V(0, TOP, 0))
	local toy = { kind = b, to = "S1", from = START }
	toy.root = Toybox.toy(self.movers, "Toy", self.kinds[b][1], Toybox.COLORS[self.kinds[b][2]], from, 0.95)
	toy.root:SetAttribute("Kind", b) -- for the test bot
	table.insert(self.toys, toy)
	self:send(toy, "S1", now)
	return true
end

function Sorting:send(toy, name, now)
	local a, b = toy.from, spot(name)
	local seconds = (b - a).Magnitude / SPEED
	local up = V(0, TOP, 0)
	Motion.go(toy.root, self.room.cf * C(a + up), self.room.cf * C(b + up), now, seconds)
	toy.root:SetAttribute("Next", name)
	toy.to, toy.from, toy.due = name, b, now + seconds
end

function Sorting:throwOut(root, from, now) -- up in the air and back into the machine
	Motion.go(root, from, self.room.cf * C(-22, 7.5, 2.5), now, 0.9, 9)
	table.insert(self.sweep, { root = root, at = now + 0.9 })
end

function Sorting:land(toy, b, now)
	local box = self.boxes[b]
	local edge = self.room.cf * C(toy.from + V(0, TOP, 0))
	if toy.kind ~= b then
		self:throwOut(toy.root, edge, now)
		if not box.full and #box.inside > 0 then
			self:throwOut(table.remove(box.inside), box.at * C(0, 0.5, #box.inside * 2.4 - 2.4), now)
			self.right -= 1
		end
		self.room.say("Oops! That toy does not live in this box", "bonk")
		return
	end
	table.insert(box.inside, toy.root)
	self.right += 1
	Motion.go(toy.root, edge, box.at * C(0, 0.5, (#box.inside - 2) * 2.4), now, 0.45, 2.5)
	if #box.inside == FULL then
		box.full, box.closeAt = true, now + 0.8
	end
	self.room.say(`{self.right} of {FULL * #BOXES} toys packed`)
end

function Sorting:close(box) -- a lid with a ribbon
	local m, at = self.room.model, box.at
	part(m, V(6, 0.7, 8.4), at * C(0, 2.3, 0), box.color:Lerp(CREAM, 0.2))
	part(m, V(6.1, 0.8, 1.1), at * C(0, 2.3, 0), CREAM, nil, QUIET)
	part(m, V(1.1, 0.82, 8.5), at * C(0, 2.3, 0), CREAM, nil, QUIET)
	for _, s in { -1, 1 } do Build.blob(m, V(1.1, 1, 2.2), at * C(0, 3.1, s * 1) * A(rad(-s * 22), 0, 0), YELLOW, nil, QUIET) end
	Build.disc(m, 2.2, 0.3, at * C(4.2, 4.42, 0), GREEN, nil, QUIET)
	for _, root in box.inside do root:Destroy() end
end

function Sorting:step(now, players)
	for i = #self.sweep, 1, -1 do
		if now >= self.sweep[i].at then table.remove(self.sweep, i).root:Destroy() end
	end
	if self.solved then return end
	if #players == 0 then -- nobody here: the belt stands still
		for _, toy in self.toys do toy.root:Destroy() end
		table.clear(self.toys)
		table.clear(self.on)
		self.nextAt = nil
		return
	end
	if not self.told then
		self.told = true
		self.room.say("Step on an arrow to turn it. Every toy into its own box!")
	end

	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local on
		for n, at in SWITCHES do if (p.pos - at).Magnitude < 2.7 and p.y < 5 then on = n end end
		if on and self.on[p.player] ~= on then self:flip(on, now) end
		self.on[p.player] = on
	end
	for player in self.on do if not seen[player] then self.on[player] = nil end end

	self.nextAt = self.nextAt or now + 1.5
	if now >= self.nextAt then
		self.nextAt = self:spawn(now) and now + SLOW + (FAST - SLOW) * self.right / (FULL * #BOXES) or now + 0.3
	end
	for i = #self.toys, 1, -1 do
		local toy = self.toys[i]
		if now < toy.due then continue end
		local n = tonumber(toy.to:sub(2))
		if toy.to:sub(1, 1) == "S" then
			self:send(toy, LEADS[n][self.way[n]], now)
		else
			table.remove(self.toys, i)
			self:land(toy, n, now)
		end
	end
	local open = 0
	for _, box in self.boxes do
		if box.closeAt and now >= box.closeAt then
			box.closeAt = nil
			self:close(box)
		end
		if not box.full or box.closeAt then open += 1 end
	end
	if open == 0 then
		self.solved = true
		self.room.say("All packed! Your key is by the door")
		self.room.solve(V(0, 0, -15))
	end
end

return Sorting
