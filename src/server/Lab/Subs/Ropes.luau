-- Submarine room 6: buoys tied together. Carry them to other places until no two ropes cross.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Pads = require(script.Parent.Parent.Toys.Pads)
local Sea = require(script.Parent.Sea)
local V, C, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local part, QUIET, K = Build.part, Sea.QUIET, Sea.C

local ROUNDS = { { buoys = 6, ropes = 8, knots = 4 }, { buoys = 8, ropes = 12, knots = 7 } }
local COLS, ROWS, STEPX, STEPZ, MID = 5, 4, 9.6, 9.4, V(0, 0, 5)
local WOBBLE = 1.5
local NEAR = 1.5 -- a rope this close to somebody else's buoy counts as tangled
local DWELL = 0.35
local COLORS = { K.CORAL, K.YELLOW, K.BLUE, K.PURPLE, K.PINK, RGB(80, 170, 170), RGB(236, 150, 70), RGB(236, 226, 208) }
local FREE, KNOT = RGB(112, 200, 104), RGB(226, 66, 54)

local Ropes = {}
Ropes.__index = Ropes

---------------------------------------------------------------- the puzzle

local function side(a, b, c) return (b.X - a.X) * (c.Z - a.Z) - (b.Z - a.Z) * (c.X - a.X) end
local function crossing(a, b, c, d) return side(a, b, c) * side(a, b, d) < 0 and side(c, d, a) * side(c, d, b) < 0 end
local function far(p, a, b) -- from a point to a rope
	local ab = b - a
	local k = math.clamp((p - a):Dot(ab) / math.max(ab:Dot(ab), 0.001), 0, 1)
	return (p - a - ab * k).Magnitude
end

-- Which ropes are tangled? at: places of the buoys, ropes: { { buoy, buoy } }
function Ropes.tangled(at, ropes)
	local bad, many = {}, 0
	for i, r in ropes do
		for j = i + 1, #ropes do
			local s = ropes[j]
			if r[1] ~= s[1] and r[1] ~= s[2] and r[2] ~= s[1] and r[2] ~= s[2] and crossing(at[r[1]], at[r[2]], at[s[1]], at[s[2]]) then
				bad[i], bad[j] = true, true
				many += 1
			end
		end
		for b, p in at do
			if b ~= r[1] and b ~= r[2] and far(p, at[r[1]], at[r[2]]) < NEAR then
				bad[i] = true
				many += 1
			end
		end
	end
	return bad, many
end

function Ropes.pegs(rng)
	local list = {}
	for y = 1, ROWS do for x = 1, COLS do
		table.insert(list, MID + V((x - (COLS + 1) / 2) * STEPX + rng:NextNumber(-WOBBLE, WOBBLE), 0, (y - (ROWS + 1) / 2) * STEPZ + rng:NextNumber(-WOBBLE, WOBBLE)))
	end end
	return list
end

-- Lies free first (so there is a way), then the buoys are mixed up.
function Ropes.puzzle(rng, pegs, level)
	while true do
		local order = {}
		for i in pegs do order[i] = i end
		rng:Shuffle(order)
		local good, at = {}, {}
		for b = 1, level.buoys do
			good[b] = order[b]
			at[b] = pegs[order[b]]
		end
		local pairsOf, ropes, degree = {}, {}, {}
		for a = 1, level.buoys do for b = a + 1, level.buoys do table.insert(pairsOf, { a, b }) end end
		rng:Shuffle(pairsOf)
		for _, r in pairsOf do
			if #ropes == level.ropes then break end
			if (degree[r[1]] or 0) >= 4 or (degree[r[2]] or 0) >= 4 then continue end
			table.insert(ropes, r)
			local _, many = Ropes.tangled(at, ropes)
			if many > 0 then
				table.remove(ropes)
			else
				degree[r[1]] = (degree[r[1]] or 0) + 1
				degree[r[2]] = (degree[r[2]] or 0) + 1
			end
		end
		local fine = #ropes == level.ropes
		for b = 1, level.buoys do fine = fine and (degree[b] or 0) >= 2 end
		if not fine then continue end
		for _ = 1, 60 do
			rng:Shuffle(order)
			local start = {}
			for b = 1, level.buoys do
				start[b] = order[b]
				at[b] = pegs[order[b]]
			end
			local _, many = Ropes.tangled(at, ropes)
			if many >= level.knots then return ropes, start, good end
		end
	end
end

---------------------------------------------------------------- the room

function Ropes.new(room)
	local self = setmetatable({ room = room, on = {}, round = 0, due = 0 }, Ropes)
	local m, cf = room.model, room.cf
	part(m, V(49.6, 0.12, 40), cf * C(0, 0.06, 5), RGB(74, 146, 164), nil, Build.SOFT)
	self.pegs = Ropes.pegs(room.rng)
	for _, at in self.pegs do
		Build.disc(m, 4.4, 0.16, cf * C(at + V(0, 0.12, 0)), RGB(98, 170, 184), nil, Build.SOFT)
		Build.disc(m, 3.6, 0.18, cf * C(at + V(0, 0.13, 0)), RGB(62, 126, 146), nil, Build.SOFT)
	end
	self:nextRound()
	return self
end

function Ropes:nextRound()
	self.round += 1
	if self.set then self.set:Destroy() end
	local m, cf = Build.model(self.room.model, "Tangle"), self.room.cf
	self.set = m
	local ropes, start, good = Ropes.puzzle(self.room.rng, self.pegs, ROUNDS[self.round])
	self.room.model:SetAttribute("Answer", table.concat(good, ",")) -- for the test bot: the peg of each buoy
	self.ropes, self.buoys, self.lines, self.full = ropes, {}, {}, {}
	for i in ropes do self.lines[i] = part(m, V(0.7, 0.5, 1), cf, FREE, nil, QUIET) end
	for b, peg in start do
		local home = cf * C(self.pegs[peg] + V(0, 1.2, 0))
		local buoy = { kind = "Buoy", home = home, peg = peg, n = b }
		buoy.root = Build.rigid(m, "Buoy", home, function(p)
			Build.disc(p, 3.4, 0.9, home * C(0, -0.4, 0), COLORS[b], nil, QUIET)
			Build.disc(p, 3.5, 0.3, home * C(0, -0.4, 0), K.CREAM, nil, QUIET)
			Build.blob(p, V(2.6, 2.4, 2.6), home * C(0, 0.3, 0), COLORS[b], nil, QUIET)
			Build.disc(p, 0.5, 1.4, home * C(0, 1.8, 0), K.DARK, nil, QUIET)
			Build.blob(p, V(0.9, 0.9, 0.9), home * C(0, 2.6, 0), K.CREAM, nil, QUIET)
		end)
		buoy.root:SetAttribute("N", b) -- for the test bot
		self.buoys[b], self.full[peg] = buoy, buoy
	end
	self:draw({})
end

function Ropes:draw(players) -- the ropes follow whoever carries a buoy. Returns how many knots there are
	local at = {}
	for b, buoy in self.buoys do at[b] = self.pegs[buoy.peg] end
	for _, p in players do
		local held = self.room.items:holding(p.player)
		if held and held.kind == "Buoy" then at[held.n] = p.pos end
	end
	local bad, many = Ropes.tangled(at, self.ropes)
	for i, r in self.ropes do
		local a, b = at[r[1]] + V(0, 0.8, 0), at[r[2]] + V(0, 0.8, 0)
		local line, long, color = self.lines[i], math.max(0.1, (a - b).Magnitude), bad[i] and KNOT or FREE
		if (line.Size.Z - long) ^ 2 > 0.0001 then line.Size = V(0.7, 0.5, long) end
		local aim = self.room.cf * ((a - b).Magnitude > 0.05 and CFrame.lookAt((a + b) / 2, b) or C(a))
		if line.CFrame ~= aim then line.CFrame = aim end
		if line.Color ~= color then line.Color = color end
	end
	return many
end

function Ropes:use(player, peg)
	local items = self.room.items
	local held, there = items:holding(player), self.full[peg]
	if held and held.kind ~= "Buoy" then return end
	if not held then
		if there and items:take(player, there) then self.room.say("Carry it to a free place") end
		return
	end
	if there and there ~= held then
		self.room.say("There is a buoy already", "bonk")
		return
	end
	self.full[held.peg] = nil
	held.peg, self.full[peg] = peg, held
	held.home = self.room.cf * C(self.pegs[peg] + V(0, 1.2, 0))
	items:release(player)
	self.placed = true
end

function Ropes:step(now, players)
	if self.solved then return end
	if #players > 0 and not self.told then
		self.told = true
		self.room.say("Untangle the ropes! Red ones cross, green ones are free")
	end
	if self.won then
		if now < self.won then return end
		self.won = nil
		self:nextRound()
	end
	Pads.step(self.on, now, players, DWELL, function(p)
		for i, at in self.pegs do if (p.pos - at).Magnitude < 2.4 then return i end end
		return nil
	end, function(player, peg) return self:use(player, peg) end)
	local many = self:draw(players)
	if self.placed then
		self.placed = nil
		if many > 0 then self.room.say(many == 1 and "Only 1 knot left!" or `{many} knots left`) end
	end
	local busy = false
	for _, b in self.buoys do busy = busy or b.holder ~= nil end
	if many == 0 and not busy then
		if self.round == #ROUNDS then
			self.solved = true
			self.room.say("No more knots! Your pearl is by the door")
			self.room.solve(V(0, 0, -15.5))
			return
		end
		self.room.say("Untangled! Here is a bigger mess")
		self.won = now + 2
	end
end

return Ropes
