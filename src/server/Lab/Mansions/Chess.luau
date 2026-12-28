-- Mansion room 5: lead the knight to the crown, one knight's move at a time. The lantern shows which squares are rotten.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Lantern = require(script.Parent.Lantern)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local N, CELL, MID = 6, 5.4, V(0, 0, 5) -- squares per side, their size, the middle of the board
local ROT = 15 -- rotten squares
local MOVES = { 5, 6 } -- how many moves the shortest way takes
local DWELL = 0.8 -- seconds on a square until the knight comes
local JUMPS = { { 1, 2 }, { 2, 1 }, { 2, -1 }, { 1, -2 }, { -1, -2 }, { -2, -1 }, { -2, 1 }, { -1, 2 } }
local LIGHT, DARK, WOOD, GOLD = RGB(214, 196, 178), RGB(74, 50, 92), RGB(76, 54, 62), RGB(240, 184, 60)
local ROTTEN, HOLE, HERE, GO = RGB(112, 128, 58), RGB(22, 14, 26), RGB(255, 190, 50), RGB(236, 96, 40)

local Chess = {}
Chess.__index = Chess

local function index(c, r) return (r - 1) * N + c end
local function square(i) return (i - 1) % N + 1, (i - 1) // N + 1 end
local function spot(i) -- on the floor, seen from the middle of the room
	local c, r = square(i)
	return MID + V((c - (N + 1) / 2) * CELL, 0, (r - (N + 1) / 2) * CELL)
end

function Chess.jumps(i) -- where a knight can go from square i
	local c, r = square(i)
	local list = {}
	for _, j in JUMPS do
		local x, y = c + j[1], r + j[2]
		if x >= 1 and x <= N and y >= 1 and y <= N then table.insert(list, index(x, y)) end
	end
	return list
end

-- The shortest safe way, as a list of squares, or nil.
function Chess.way(from, to, rot)
	local came, queue, at = { [from] = 0 }, { from }, 1
	while queue[at] do
		local i = queue[at]
		at += 1
		if i == to then
			local list = {}
			while i ~= from do
				table.insert(list, 1, i)
				i = came[i]
			end
			return list
		end
		for _, j in Chess.jumps(i) do
			if not rot[j] and not came[j] then
				came[j] = i
				table.insert(queue, j)
			end
		end
	end
	return nil
end

function Chess.puzzle(rng) -- from the front row to the row by the door
	while true do
		local from, to = index(rng:NextInteger(1, N), N), index(rng:NextInteger(1, N), 1)
		local free, rot = {}, {}
		for i = 1, N * N do if i ~= from and i ~= to then table.insert(free, i) end end
		rng:Shuffle(free)
		for k = 1, ROT do rot[free[k]] = true end
		local way = Chess.way(from, to, rot)
		if way and #way >= MOVES[1] and #way <= MOVES[2] then return from, to, rot, way end
	end
end

local function drawKnight(p, cf) -- cf: its foot, looking at +Z
	local coat, shade, mane = RGB(34, 30, 42), RGB(62, 55, 76), RGB(140, 84, 200)
	Build.disc(p, 3.7, 0.7, cf * C(0, 0.35, 0), shade)
	Build.disc(p, 3, 0.6, cf * C(0, 0.95, 0), coat)
	Build.disc(p, 2.4, 0.3, cf * C(0, 1.4, 0), GOLD)
	Build.blob(p, V(2, 4.6, 2.3), cf * C(0, 3.1, -0.1) * A(rad(10), 0, 0), coat) -- chest and neck
	Build.blob(p, V(1.9, 2.2, 2.3), cf * C(0, 5, 0.3), coat)
	Build.blob(p, V(1.4, 1.5, 3.2), cf * C(0, 4.6, 1.7) * A(rad(26), 0, 0), coat) -- nose
	Build.blob(p, V(1.35, 1.2, 1.2), cf * C(0, 4.05, 2.75), shade)
	for _, s in { -1, 1 } do
		Build.blob(p, V(0.55, 1.3, 0.5), cf * C(s * 0.55, 6.3, -0.1) * A(0, 0, rad(s * -12)), coat)
		Build.blob(p, V(0.4, 0.55, 0.55), cf * C(s * 0.8, 5.2, 0.95), RGB(255, 40, 40), Enum.Material.Neon)
		Build.blob(p, V(0.24, 0.26, 0.26), cf * C(s * 0.55, 4.25, 3.05), RGB(120, 96, 90))
	end
	for i, at in { V(0, 6.2, 0.1), V(0, 5.8, -0.8), V(0, 4.9, -1.3), V(0, 3.9, -1.45), V(0, 2.9, -1.45), V(0, 2, -1.4) } do Build.blob(p, V(0.9, 1.5, 1.4), cf * C(at) * A(rad(-20 + i * 6), 0, 0), mane) end
end

function Chess.new(room)
	local self = setmetatable({ room = room, on = {}, squares = {}, freeAt = 0 }, Chess)
	local m = room.model
	self.from, self.to, self.rot = Chess.puzzle(room.rng)
	self.at = self.from
	m:SetAttribute("At", self.at) -- for the test bot
	m:SetAttribute("To", self.to)
	local list = {}
	for i in self.rot do table.insert(list, i) end
	m:SetAttribute("Rot", table.concat(list, ","))

	local wide = N * CELL
	part(m, V(wide + 1.8, 0.1, wide + 1.8), room.cf * C(MID + V(0, 0.07, 0)), GOLD, nil, Build.SOFT)
	part(m, V(wide + 1.2, 0.12, wide + 1.2), room.cf * C(MID + V(0, 0.07, 0)), WOOD, nil, Build.SOFT)
	for i = 1, N * N do
		local c, r = square(i)
		local cf = room.cf * C(spot(i))
		part(m, V(CELL - 0.1, 0.1, CELL - 0.1), cf * C(0, 0.1, 0), (c + r) % 2 == 0 and LIGHT or DARK, nil, Build.SOFT)
		local s = { rotten = self.rot[i], shown = 0, bits = {} }
		if s.rotten then
			local rng = Random.new(i)
			table.insert(s.bits, part(m, V(CELL - 0.5, 0.05, CELL - 0.5), cf * C(0, 0.14, 0), ROTTEN, nil, { CanCollide = false, CastShadow = false, Transparency = 1 }))
			for k = 0, 3 do -- cracks and holes
				local turn = cf * A(0, k * math.pi / 2 + rng:NextNumber(-0.4, 0.4), 0)
				table.insert(s.bits, part(m, V(0.34, 0.06, 2.1), turn * C(0, 0.15, 1.2), HOLE, nil, { CanCollide = false, CastShadow = false, Transparency = 1 }))
				table.insert(s.bits, part(m, V(0.26, 0.06, 1), turn * C(0.35, 0.15, 1.9) * A(0, 0.8, 0), HOLE, nil, { CanCollide = false, CastShadow = false, Transparency = 1 }))
			end
			table.insert(s.bits, Build.disc(m, 1.7, 0.07, cf * C(0, 0.15, 0), HOLE, nil, { CanCollide = false, CastShadow = false, Transparency = 1 }))
		end
		s.mark = Build.disc(m, 3.6, 0.06, cf * C(0, 0.2, 0), HERE, nil, { CanCollide = false, CastShadow = false, Transparency = 1 }) -- the knight can go here
		s.fill = Build.disc(m, 0.1, 0.08, cf * C(0, 0.22, 0), GO, nil, { CanCollide = false, CastShadow = false, Transparency = 1 })
		self.squares[i] = s
	end

	-- the crown it wants to get to
	local crown = room.cf * C(spot(self.to))
	part(m, V(CELL - 0.4, 0.06, CELL - 0.4), crown * C(0, 0.14, 0), GOLD, nil, Build.SOFT)
	self.crown = Build.rigid(m, "Crown", crown * C(0, 1.2, 0), function(p)
		local cf = crown * C(0, 0.5, 0)
		Build.disc(p, 2.9, 0.9, cf * C(0, 0.4, 0), RGB(255, 206, 60))
		for i = 0, 5 do
			local at = cf * A(0, i * math.pi / 3, 0) * C(0, 0, 1.25)
			part(p, V(0.8, 1.4, 0.3), at * C(0, 1.2, 0), RGB(255, 206, 60))
			Build.blob(p, V(0.7, 0.7, 0.7), at * C(0, 2.1, 0), i % 2 == 0 and RGB(230, 50, 70) or RGB(70, 130, 240))
		end
		Build.light(p, GOLD, 10, 0.8)
	end)

	local foot = self:foot(self.at)
	self.knight = Build.rigid(m, "Knight", foot, function(p) drawKnight(p, foot) end)
	self.lantern = Lantern.new(room, V(-19.5, 0, -7), 7.5)
	self:show()
	return self
end

function Chess:foot(i, from) -- on square i, after coming from there. Always seen from the side: from the front nobody sees it is a horse
	local left = from and spot(i).X < spot(from).X
	return self.room.cf * C(spot(i) + V(0, 0.15, 0)) * A(rad(-14), 0, 0) * A(0, rad(left and -72 or 72), 0)
end

function Chess:show() -- mark the squares it can go to
	self.can = {}
	if not self.solved then for _, i in Chess.jumps(self.at) do self.can[i] = true end end
	for i, s in self.squares do
		s.mark.Transparency = self.can[i] and 0.1 or 1
		s.fill.Transparency = 1
	end
end

function Chess:move(i, now)
	local from = self.at
	self.at, self.can = i, {}
	for _, s in self.squares do s.mark.Transparency, s.fill.Transparency = 1, 1 end
	local knight, up, down = self.knight, self:foot(i, from), nil
	local half = CFrame.new((spot(from) + spot(i)) / 2)
	up, down = self.room.cf * half * C(0, 6, 0) * up.Rotation, up
	local function go(seconds, cf, way)
		local t = TweenService:Create(knight, TweenInfo.new(seconds, Enum.EasingStyle.Quad, way or Enum.EasingDirection.Out), { CFrame = cf })
		t:Play()
		t.Completed:Wait()
	end
	self.freeAt = now + 0.6
	local bad, won = self.rot[i], i == self.to
	if bad then self.freeAt = now + 2 end
	if won then self.solved = true end
	task.spawn(function()
		go(0.22, up)
		go(0.2, down, Enum.EasingDirection.In)
		if not knight:IsDescendantOf(workspace) then return end -- started over
		if won then
			self.crown.CFrame = down * C(0, 7.4, 0.1)
			self.lantern:putBack() -- you need your hands for the ghost
			self.room.say("The knight has its crown! Your ghost is by the door")
			self.room.solve(V(0, 0, -16.5))
		elseif bad then
			self.squares[i].broken = true -- everybody has seen it now
			self.room.say("Crack! That square was rotten. Back to the start", "bonk")
			go(0.35, down * C(0, -8, 0) * A(rad(30), 0, 0), Enum.EasingDirection.In)
			task.wait(0.4)
			if knight:IsDescendantOf(workspace) then knight.CFrame = self:foot(self.from) end
		end
	end)
	if bad then self.at = self.from end
	self.room.model:SetAttribute("At", self.at)
	self.stale = true
end

function Chess:step(now, players)
	for i, s in self.squares do
		if s.rotten then
			local lit = s.broken or self.lantern:lights(spot(i))
			local shown = math.clamp(s.shown + (lit and 0.34 or -0.34), 0, 1)
			if shown ~= s.shown then
				s.shown = shown
				for _, bit in s.bits do bit.Transparency = 1 - shown end
			end
		end
	end
	if self.solved then return end
	self.lantern:offer(players, "The light shows the rotten squares!")
	if now < self.freeAt then return end
	if self.stale then
		self.stale = nil
		self:show()
	end

	local seen, waiting = {}, {}
	for _, p in players do
		seen[p.player] = true
		local at
		for i in self.can do
			local d = p.pos - spot(i)
			if math.abs(d.X) < 2.2 and math.abs(d.Z) < 2.2 then at = i end
		end
		local on = self.on[p.player]
		if not on or on.at ~= at then
			on = { at = at, since = now }
			self.on[p.player] = on
		end
		if at then
			waiting[at] = math.max(waiting[at] or 0, (now - on.since) / DWELL)
			if now - on.since >= DWELL then
				table.clear(self.on)
				return self:move(at, now)
			end
		end
	end
	for player in self.on do if not seen[player] then self.on[player] = nil end end
	for i in self.can do
		local size = math.min(1, waiting[i] or 0) * 3.4
		local fill = self.squares[i].fill
		fill.Transparency = size > 0 and 0 or 1
		fill.Size = V(0.08, math.max(0.1, size), math.max(0.1, size))
	end
end

return Chess
