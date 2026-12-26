-- Space room 5: the projector shows a constellation for a few seconds. Walk it on the floor, star by star.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Stars = require(script.Parent.Parent.Stars)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON, PLASTIC = Enum.Material.Neon, Enum.Material.SmoothPlastic

local LENGTHS = { 4, 6, 8 } -- stars per round
local SHOW, DWELL, CHEER = 4, 0.05, 1.6 -- seconds on screen, on a star before it counts, and between rounds
local STEP, MID = 6.8, V(-7.5, 0, 5.5) -- between stars, middle of the floor map
local BUTTON, REACH = V(17, 0, -11.5), 1.9
local DIM, GOLD, CYAN, GREEN, RED = RGB(96, 112, 190), RGB(255, 200, 60), RGB(70, 230, 255), RGB(80, 255, 120), RGB(255, 80, 70)

local StarMap = {}
StarMap.__index = StarMap

local function star(parent, cf, size) -- a flat, eight-pointed star
	local list = {}
	for i = 0, 1 do table.insert(list, part(parent, V(size, 0.22, size), cf * A(0, i * math.pi / 4, 0), DIM, nil, Build.SOFT)) end
	return list
end

local function paint(list, color)
	for _, p in list do p.Color, p.Material = color, color == DIM and PLASTIC or NEON end
end

local function line(parent, a, b, width, color) -- between two CFrames that lie in the same plane
	local mid, far = a:Lerp(b, 0.5), (a.Position - b.Position).Magnitude
	local look = CFrame.lookAt(mid.Position, b.Position, a.UpVector)
	return part(parent, V(width, 0.12, far), look, color, NEON, Build.SOFT)
end

function StarMap.new(room)
	local self = setmetatable({ room = room, floor = {}, small = {}, on = {}, paths = {}, round = 1, reached = 0 }, StarMap)
	local rng, m = room.rng, room.model
	for i, length in LENGTHS do self.paths[i] = Stars.path(rng, length) end
	local wide = STEP * 5 + 1
	part(m, V(wide + 0.8, 0.1, wide + 0.8), room.cf * C(MID) * C(0, 0.06, 0), RGB(240, 140, 50), nil, Build.SOFT)
	Props.sky(m, wide, wide, room.cf * C(MID) * C(0, 0.06, 0) * A(-math.pi / 2, 0, 0), 51, nil, 12)

	-- the screen lies at a slant so that it can be read from above
	self.screen = room.cf * C(17, 4.6, 8.5) * A(rad(28), 0, 0)
	part(m, V(14.6, 0.8, 14.6), self.screen * C(0, -0.5, 0), RGB(214, 208, 204))
	part(m, V(13.6, 0.2, 13.6), self.screen * C(0, -0.1, 0), RGB(14, 16, 44))
	for _, s in { -1, 1 } do part(m, V(0.6, 1, 14.9), self.screen * C(s * 7.2, -0.4, 0), RGB(240, 140, 50)) end
	part(m, V(9, 2, 5), room.cf * C(17, 1, 7.5), RGB(104, 116, 142))
	Props.add(m, "Projector", 6, room.cf * C(17, 3, -4), { CanCollide = true })

	for i = 1, Stars.COLS * Stars.ROWS do
		local c, r = Stars.spot(i)
		local off = V((c - 3) + rng:NextNumber(-0.14, 0.14), 0, (r - 3) + rng:NextNumber(-0.14, 0.14))
		local pos = MID + off * STEP
		self.floor[i] = { pos = pos, cf = room.cf * C(pos) * C(0, 0.22, 0), lit = star(m, room.cf * C(pos) * C(0, 0.22, 0), 1.7) }
		local cf = self.screen * C(off * 2.6) * C(0, 0.1, 0)
		self.small[i] = { cf = cf, lit = star(m, cf, 0.62) }
	end
	self.lines, self.shown = Build.model(m, "Lines"), Build.model(m, "Shown")

	self.ring = Build.disc(m, 6.4, 0.2, room.cf * C(BUTTON) * C(0, 0.1, 0), GOLD, NEON, Build.SOFT)
	Build.disc(m, 5.6, 0.26, room.cf * C(BUTTON) * C(0, 0.1, 0), RGB(50, 62, 96), nil, Build.SOFT)
	Build.text(part(m, V(5, 5, 0.1), room.cf * C(BUTTON) * C(0, 0.28, 0) * A(-math.pi / 2, 0, 0), DIM, nil, { Transparency = 1, CanCollide = false }), "SHOW", GOLD, 30)
	Build.light(part(m, V(1, 1, 1), room.cf * C(MID) * C(0, 9, 0), DIM, nil, Build.GHOST), RGB(150, 150, 255), 30, 0.7)
	self:again()
	return self
end

-- Nothing walked yet in this round: only the first star is gold.
function StarMap:again()
	self.reached = 0
	self.lines:ClearAllChildren()
	local first = self.paths[self.round][1]
	for i, s in self.floor do paint(s.lit, i == first and GOLD or DIM) end
end

function StarMap:show(on)
	self.shown:ClearAllChildren()
	self.ring.Color = on and GREEN or GOLD
	local path = self.paths[self.round]
	for i, s in self.small do
		local k = on and table.find(path, i)
		paint(s.lit, k == 1 and GOLD or k and CYAN or DIM)
		if k and k > 1 then line(self.shown, self.small[path[k - 1]].cf, s.cf, 0.3, CYAN) end
	end
end

function StarMap:walk(now, i)
	local path = self.paths[self.round]
	local done = table.find(path, i)
	if done and done <= self.reached then return end -- already part of the line
	if path[self.reached + 1] ~= i then
		if self.reached == 0 then return self.room.say("Start on the gold star", "bad") end
		self:again()
		paint(self.floor[i].lit, RED)
		self.wrong = { i = i, at = now + 0.8 }
		return self.room.say("Wrong star! Start again from the gold one", "bad")
	end
	self.reached += 1
	paint(self.floor[i].lit, self.reached == 1 and GOLD or CYAN)
	if self.reached > 1 then line(self.lines, self.floor[path[self.reached - 1]].cf, self.floor[i].cf, 0.6, CYAN) end
	if self.reached < #path then return self.room.say(`{self.reached} of {#path} stars`) end
	for _, k in path do paint(self.floor[k].lit, GREEN) end
	for _, l in self.lines:GetChildren() do l.Color = GREEN end
	self.showUntil = nil
	self:show(false)
	if self.round == #LENGTHS then
		self.solved = true
		self.room.say("The whole sky is mapped!")
		self.room.solve(MID + V(STEP / 2, 0, STEP / 2))
	else
		self.nextAt = now + CHEER
		self.room.say(`Constellation {self.round} of {#LENGTHS} done!`)
	end
end

function StarMap:step(now, players)
	if self.solved then return end
	if self.nextAt then
		if now < self.nextAt then return end
		self.nextAt = nil
		self.round += 1
		self:again()
	end
	if self.wrong and now >= self.wrong.at then
		paint(self.floor[self.wrong.i].lit, self.paths[self.round][1] == self.wrong.i and GOLD or DIM)
		self.wrong = nil
	end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local at = (p.pos - BUTTON).Magnitude < 2.9 and 0 or nil
		for i, s in self.floor do
			if (p.pos - s.pos).Magnitude < REACH then at = i end
		end
		local on = self.on[p.player]
		if not on or on.at ~= at then
			on = { at = at, since = now }
			self.on[p.player] = on
		end
		if at and not on.used and now - on.since >= DWELL then
			on.used = true
			if at == 0 then
				self.showUntil = now + SHOW
				self:show(true)
			else
				self:walk(now, at)
				if self.solved or self.nextAt then return end
			end
		end
	end
	for player in self.on do if not seen[player] then self.on[player] = nil end end
	if self.showUntil and now >= self.showUntil then
		self.showUntil = nil
		self:show(false)
	end
end

return StarMap
