-- Submarine room 2: three glass tanks without a scale. Pour from one into another until the golden mark is reached exactly.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Pads = require(script.Parent.Parent.Toys.Pads)
local Sea = require(script.Parent.Sea)
local V, C, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local part, QUIET, K = Build.part, Sea.QUIET, Sea.C

local ROUNDS = { { 3, 4 }, { 5, 7 } } -- the shortest way takes this many pours
local X, TANK, PAD = { -15, 0, 15 }, -5, 6.5
local BASE, WIDE = 1, 8.6
local DWELL, POUR = 0.35, 1.1
local GOLD = RGB(246, 196, 60)

local Tanks = {}
Tanks.__index = Tanks

---------------------------------------------------------------- the puzzle

local function name(s) return s[1] * 100 + s[2] * 10 + s[3] end
local function pour(caps, s, a, b)
	local many = math.min(s[a], caps[b] - s[b])
	if many == 0 then return nil end
	local new = table.clone(s)
	new[a] -= many
	new[b] += many
	return new, many
end

-- Every state you can get to: { state, far = pours, from, way }
function Tanks.explore(caps, start)
	local list, seen = { { s = start, far = 0 } }, { [name(start)] = true }
	local i = 0
	while i < #list do
		i += 1
		local here = list[i]
		for a = 1, 3 do for b = 1, 3 do
			local new = a ~= b and pour(caps, here.s, a, b)
			if new and not seen[name(new)] then
				seen[name(new)] = true
				table.insert(list, { s = new, far = here.far + 1, from = here, way = { a, b } })
			end
		end end
	end
	return list
end

function Tanks.puzzle(rng, least, most)
	while true do
		local caps = {}
		while #caps < 3 do
			local c = rng:NextInteger(2, 9)
			if not table.find(caps, c) then table.insert(caps, c) end
		end
		if math.max(caps[1], caps[2], caps[3]) < 7 then continue end
		local start = {}
		for i = 1, 3 do start[i] = rng:NextNumber() < 0.5 and caps[i] or 0 end
		local firsts, picks = {}, {}
		for _, e in Tanks.explore(caps, start) do
			for i = 1, 3 do
				local key = i * 10 + e.s[i]
				if not firsts[key] then -- in order of distance, so this is the shortest way
					firsts[key] = e
					if e.far >= least and e.far <= most and e.s[i] > 0 and e.s[i] < caps[i] then table.insert(picks, { tank = i, want = e.s[i], entry = e }) end
				end
			end
		end
		if #picks > 0 then
			local pick = picks[rng:NextInteger(1, #picks)]
			local way, e = {}, pick.entry
			while e.from do
				table.insert(way, 1, e.way[1] .. e.way[2])
				e = e.from
			end
			return { caps = caps, start = start, tank = pick.tank, want = pick.want, way = way }
		end
	end
end

---------------------------------------------------------------- the room

function Tanks.new(room)
	local self = setmetatable({ room = room, on = {}, round = 0, due = 0, pads = {} }, Tanks)
	local m, cf = room.model, room.cf
	self.movers = Sea.movers(m)
	for i, x in X do
		local at = cf * C(x, 0, PAD)
		Build.disc(m, 7, 0.3, at * C(0, 0.15, 0), K.COPPER, nil, Build.SOFT)
		self.pads[i] = Build.disc(m, 6.2, 0.36, at * C(0, 0.18, 0), K.CREAM, nil, Build.SOFT)
		Sea.shape(m, "drop", at * C(0, 0.4, 0), 4, K.BLUE)
	end
	self:nextRound()
	return self
end

function Tanks:pose(i, amount) return self.room.cf * C(X[i], BASE + (amount == 0 and -0.2 or 0.1) + amount - self.caps[i] / 2, TANK) end

function Tanks:nextRound()
	self.round += 1
	if self.set then self.set:Destroy() end
	for _, p in self.movers:GetChildren() do p:Destroy() end
	local m, cf = Build.model(self.room.model, "Tanks"), self.room.cf
	self.set = m
	local range = ROUNDS[self.round]
	local puzzle = Tanks.puzzle(self.room.rng, range[1], range[2])
	self.caps, self.now, self.tank, self.want = puzzle.caps, table.clone(puzzle.start), puzzle.tank, puzzle.want
	self.room.model:SetAttribute("Answer", table.concat(puzzle.way, ",")) -- for the test bot
	self.from, self.labels, self.water = nil, {}, {}
	for i, x in X do
		local cap, at = self.caps[i], cf * C(x, 0, TANK)
		Build.disc(m, WIDE + 1.4, BASE, at * C(0, BASE / 2, 0), K.COPPER)
		Build.disc(m, WIDE, cap + 0.6, at * C(0, BASE + cap / 2 + 0.3, 0), RGB(214, 238, 240), nil, { Transparency = 0.78, CastShadow = false })
		for k = 1, 20 do -- the rim: open, so you can look in
			part(m, V(1.5, 0.5, 0.5), at * CFrame.Angles(0, k * math.pi / 10, 0) * C(0, BASE + cap + 0.6, WIDE / 2), K.BRASS, nil, QUIET)
		end
		local face = at * C(0, BASE + 0.1, WIDE / 2 + 0.05)
		for k = 1, cap do part(m, V(k == cap and 2.4 or 1.4, 0.16, 0.14), face * C(0, k, 0), K.DARK, nil, QUIET) end
		if i == self.tank then -- the golden mark
			for k = 1, 24 do part(m, V(1.3, 0.34, 0.4), at * CFrame.Angles(0, k * math.pi / 12, 0) * C(0, BASE + 0.1 + self.want, WIDE / 2 + 0.16), GOLD, nil, QUIET) end
			for _, s in { -1, 1 } do Build.triangle(m, 1.6, 1.4, 0.4, face * C(s * 5.4, self.want, 0) * CFrame.Angles(0, 0, math.rad(s * 90)), GOLD, nil, QUIET) end
		end
		local water = Build.disc(self.movers, WIDE - 0.6, cap, self:pose(i, self.now[i]), RGB(44, 128, 190), nil, { Transparency = 0.08, CanCollide = false, CastShadow = false })
		water.Name = "Water"
		self.water[i] = water
		self.labels[i] = Sea.sign(m, 6.4, 2.4, cf * C(x, 1.7, TANK + WIDE / 2 + 2.2), "", K.DARK, i == self.tank and GOLD:Lerp(K.CREAM, 0.35) or nil)
	end
	self:write()
end

local function lie(cf) return cf * CFrame.Angles(0, 0, math.pi / 2) end -- the way Build.disc lays a cylinder

function Tanks:write()
	for i, label in self.labels do label.Text = i == self.tank and `{self.now[i]}, want {self.want}` or `{self.now[i]} of {self.caps[i]}` end
	for i, pad in self.pads do pad.Color = self.from == i and GOLD or K.CREAM end
end

function Tanks:use(i, now)
	if not self.from then
		if self.now[i] == 0 then self.room.say("This tank is empty", "bonk") return end
		self.from = i
		self.room.say("Now stand by the tank to pour it into")
	elseif self.from == i then
		self.from = nil
	else
		local a = self.from
		self.from = nil
		local new, many = pour(self.caps, self.now, a, i)
		if not new then
			self.room.say("That tank is full already", "bonk")
		else
			for _, k in { a, i } do Motion.go(self.water[k], lie(self:pose(k, self.now[k])), lie(self:pose(k, new[k])), now + 0.2, POUR - 0.2) end
			for k = 1, 9 do
				local from, to = self.room.cf * C(X[a], BASE + self.caps[a] + 1, TANK), self.room.cf * C(X[i], BASE + self.caps[i] + 1, TANK)
				local drop = Build.blob(self.movers, V(1.4, 1.4, 1.4), from, K.WATER, nil, QUIET)
				Motion.go(drop, from, to, now + k * 0.08, 0.5, 4)
				task.delay(0.55 + k * 0.08, function() drop:Destroy() end)
			end
			self.now, self.busy = new, now + POUR
			self.room.say(`Splash! {many} poured`, "splash")
		end
	end
	self:write()
end

function Tanks:step(now, players)
	if self.solved then return end
	if #players > 0 and not self.told then
		self.told = true
		self.room.say("Pour until the water is exactly at the golden mark")
	end
	if self.busy then
		if now < self.busy then return end
		self.busy = nil
		if self.now[self.tank] == self.want then
			if self.round == #ROUNDS then
				self.solved = true
				self.room.say("Exactly right! Your pearl is by the door")
				self.room.solve(V(0, 0, -15.5))
				return
			end
			self.room.say("Exactly right! One more")
			self.won = now + 2
		end
	end
	if self.won then
		if now < self.won then return end
		self.won = nil
		self:nextRound()
	end
	Pads.step(self.on, now, players, DWELL, function(p)
		for i, x in X do if (p.pos - V(x, 0, PAD)).Magnitude < 3.2 then return i end end
		return nil
	end, function(_, i)
		if self.busy then return false end
		self:use(i, now)
	end)
end

return Tanks
