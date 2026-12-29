-- Submarine room 7: a pearl hides under a shell, the shells change places. Which one is it under?
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Pads = require(script.Parent.Parent.Toys.Pads)
local Sea = require(script.Parent.Sea)
local V, C, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local part, QUIET, K = Build.part, Sea.QUIET, Sea.C

local ROUNDS = {
	{ shells = 3, swaps = 5, pace = 0.85, fakes = 0 },
	{ shells = 4, swaps = 7, pace = 0.68, fakes = 1 },
	{ shells = 5, swaps = 9, pace = 0.56, fakes = 2 },
}
local GAP, ROW, PAD = 9, 0, 9.5 -- between the shells; where they are; where you stand
local TOP, UP = 1.4, 6.4 -- the table; how high a shell is lifted
local DWELL = 0.7

local Shuffle = {}
Shuffle.__index = Shuffle

-- The moves of one round: { a, b } swap places, { a } only pretends. Never the same pair twice in a row.
function Shuffle.moves(rng, round)
	local list, last = {}, nil
	for _ = 1, round.swaps do
		local a, b
		repeat
			a = rng:NextInteger(1, round.shells)
			b = rng:NextInteger(1, round.shells)
		until a ~= b and math.abs(a - b) <= 2 and (round.shells < 3 or math.min(a, b) * 10 + math.max(a, b) ~= last)
		last = math.min(a, b) * 10 + math.max(a, b)
		table.insert(list, { a, b })
	end
	for _ = 1, round.fakes do table.insert(list, rng:NextInteger(2, #list), { rng:NextInteger(1, round.shells) }) end
	return list
end

function Shuffle.new(room)
	local self = setmetatable({ room = room, on = {}, round = 1, due = 0, state = "idle", shells = {}, pads = {} }, Shuffle)
	local m, cf = room.model, room.cf
	self.movers = Sea.movers(m)
	part(m, V(42, TOP, 8.6), cf * C(0, TOP / 2, ROW), K.COPPER)
	part(m, V(41.2, TOP + 0.1, 7.8), cf * C(0, TOP / 2, ROW), K.SAND, nil, QUIET)
	part(m, V(42, 14, 8.6), cf * C(0, 7, ROW), K.DARK, nil, { Transparency = 1, CastShadow = false }) -- nobody climbs onto the table
	self.pearl = Build.rigid(self.movers, "Prize", cf * C(0, -6, 0), function(p) Build.blob(p, V(2.6, 2.6, 2.6), p.CFrame, RGB(238, 158, 180), nil, QUIET) end)
	self:deal(workspace:GetServerTimeNow())
	return self
end

function Shuffle:at(i, high) return self.room.cf * C((i - (self.many + 1) / 2) * GAP, TOP + (high or 0), ROW) end

local function draw(p, cf, color) -- a closed shell, standing on cf
	Build.blob(p, V(5.6, 2.4, 5.2), cf * C(0, 0.9, 0), color:Lerp(K.CREAM, 0.35), nil, QUIET)
	Build.blob(p, V(6, 4.6, 5.6), cf * C(0, 1.6, 0), color, nil, QUIET)
	for i = -2, 2 do -- the ribs run together at the back
		Build.blob(p, V(1.05, 4.7, 5.5), cf * C(0, 1.62, -1) * CFrame.Angles(0, math.rad(i * 21), 0) * C(0, 0, 0.95), color:Lerp(K.CREAM, i % 2 == 0 and 0.28 or 0.12), nil, QUIET)
	end
	for _, s in { -1, 1 } do Build.blob(p, V(1.8, 1.2, 1.4), cf * C(s * 1.2, 1.2, -2.7), color:Lerp(K.DARK, 0.12), nil, QUIET) end
end

function Shuffle:deal(now) -- shells for this round on the table
	for _, s in self.shells do s.root:Destroy() end
	for _, p in self.pads do p:Destroy() end
	self.shells, self.pads = {}, {}
	self.many = ROUNDS[self.round].shells
	for i = 1, self.many do
		local home = self:at(i)
		local root = Build.rigid(self.movers, "Shell", home, function(p) draw(p, home, K.CORAL) end) -- all the same
		Motion.go(root, home, home, now, 0)
		self.shells[i] = { root = root, spot = i }
		local pad = Build.model(self.room.model, "Pad")
		local at = self.room.cf * C((i - (self.many + 1) / 2) * GAP, 0, PAD)
		Build.disc(pad, 6.4, 0.24, at * C(0, 0.12, 0), K.COPPER, nil, Build.SOFT)
		Build.disc(pad, 5.6, 0.3, at * C(0, 0.14, 0), K.CREAM, nil, Build.SOFT)
		self.pads[i] = pad
	end
	self.has = self.room.rng:NextInteger(1, self.many) -- the shell with the pearl
end

function Shuffle:hide() self.pearl.CFrame = self.room.cf * C(0, -6, 0) end
function Shuffle:show(i) self.pearl.CFrame = self:at(i, 1.3) end
function Shuffle:lift(shell, now, up)
	local low, high = self:at(shell.spot), self:at(shell.spot, UP) * C(0, 0, -2.4)
	Motion.go(shell.root, up and low or high, up and high or low, now, 0.45)
end

function Shuffle:wait(state, now, seconds) self.state, self.due = state, now + seconds end

function Shuffle:next(now) -- one more move, or time to choose
	self.move += 1
	local round = ROUNDS[self.round]
	local move = self.moves[self.move]
	if not move then
		self.state = "choose"
		self.room.model:SetAttribute("Answer", self.shells[self.has].spot) -- for the test bot
		self.room.say("Where is it? Stand in front of a shell")
		return
	end
	local function find(spot) for _, s in self.shells do if s.spot == spot then return s end end end
	local a, b = find(move[1]), move[2] and find(move[2])
	local side = self.room.cf:VectorToWorldSpace(V(0, 0, 2.6))
	if b then
		local from, to = self:at(a.spot), self:at(b.spot)
		Motion.go(a.root, from, to, now, round.pace, 0, nil, side)
		Motion.go(b.root, to, from, now, round.pace, 0, nil, -side)
		a.spot, b.spot = b.spot, a.spot
	else -- just a hop
		Motion.go(a.root, self:at(a.spot), self:at(a.spot), now, round.pace * 0.8, 2.4)
	end
	self:wait("move", now, round.pace + 0.08)
end

function Shuffle:step(now, players)
	if self.solved then return end
	local choosing = self.state == "choose"
	Pads.step(self.on, now, players, choosing and DWELL or 0, function(p)
		for i = 1, self.many do
			if (p.pos - V((i - (self.many + 1) / 2) * GAP, 0, PAD)).Magnitude < 3.1 then return i end
		end
		return nil
	end, function(_, i)
		if not choosing or self.state ~= "choose" then return end -- standing there early does not count: step off and on again
		self:pick(i, now)
	end)
	if self.state == "choose" or now < self.due then return end

	if self.state == "idle" then
		if #players == 0 then return end
		self.moves, self.move = Shuffle.moves(self.room.rng, ROUNDS[self.round]), 0
		self:show(self.shells[self.has].spot)
		self:lift(self.shells[self.has], now, true)
		self.room.say(self.round == 1 and "Watch the pearl closely!" or `Round {self.round} of {#ROUNDS}: watch the pearl!`)
		self:wait("shown", now, 2)
	elseif self.state == "shown" then
		self:lift(self.shells[self.has], now, false)
		self:wait("ready", now, 0.8)
	elseif self.state == "ready" then
		self:hide()
		self:next(now)
	elseif self.state == "move" then
		self:next(now)
	elseif self.state == "right" then
		if self.round == #ROUNDS then
			self.solved = true
			self:hide()
			self.room.say("You have sharp eyes! Your pearl is by the door")
			self.room.solve(V(0, 0, -15))
			return
		end
		self:hide()
		self.round += 1
		self:deal(now)
		self:wait("idle", now, 0.6)
	elseif self.state == "wrong" then -- all down again, once more
		for _, s in self.shells do if s.up then self:lift(s, now, false) s.up = nil end end
		self:wait("idle", now, 0.8)
	end
end

function Shuffle:pick(i, now)
	local right = self.shells[self.has].spot == i
	self:show(self.shells[self.has].spot)
	for _, s in self.shells do
		if s.spot == i or s == self.shells[self.has] then
			s.up = true
			self:lift(s, now, true)
		end
	end
	self.room.say(right and "Yes! There it is" or "Not here... Watch again!", right and "step" or "bonk")
	self:wait(right and "right" or "wrong", now, 1.8)
end

return Shuffle
