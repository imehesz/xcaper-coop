-- Submarine room 5: fish you touch swim behind you in a line. Bring the whole school home, but never touch your own tail.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Sea = require(script.Parent.Sea)
local V, C, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local QUIET, K = Sea.QUIET, Sea.C

local ROUNDS = { { fish = 4, jelly = 0 }, { fish = 7, jelly = 2 }, { fish = 10, jelly = 3 } }
local HOME, WIDE = V(0, 0, 18), 4.6 -- the ring they live in
local GAP, FIRST = 2.9, 3.1 -- between two fish; between you and the first one
local TOUCH, SOFT = 1.35, 4 -- so close to your tail is too close; the first fish do not count
local CATCH, STING = 2.7, 2.5
local HIGH = 2
local ROCKS = { V(-10, 0, -3), V(10.5, 0, -1), V(-13, 0, 11), V(13, 0, 12), V(0, 0, 5) }
local COLORS = { RGB(240, 140, 60), RGB(244, 200, 80), RGB(110, 180, 120), RGB(150, 120, 210), RGB(236, 120, 140), RGB(90, 160, 220) }

local School = {}
School.__index = School

function School.new(room)
	local self = setmetatable({ room = room, tails = {}, fish = {}, jellies = {}, round = 0, due = 0, home = 0 }, School)
	local m, cf, rng = room.model, room.cf, room.rng
	self.movers = Sea.movers(m)
	Build.part(m, V(49.6, 0.12, 49.6), cf * C(0, 0.06, 0), RGB(74, 146, 164), nil, Build.SOFT) -- the sea
	for _ = 1, 26 do Build.disc(m, rng:NextNumber(1, 3.4), 0.05, cf * C(rng:NextNumber(-23, 23), 0.14, rng:NextNumber(-20, 23)), RGB(92, 164, 180), nil, QUIET) end
	-- home: a ring of corals
	local at = cf * C(HOME)
	Build.disc(m, WIDE * 2, 0.16, at * C(0, 0.12, 0), K.SAND, nil, Build.SOFT)
	for i = 1, 18 do Build.blob(m, V(1.4, 0.9, 1.4), at * CFrame.Angles(0, i * math.pi / 9, 0) * C(0, 0.3, WIDE), i % 2 == 0 and K.CORAL or K.PINK, nil, QUIET) end
	Sea.floorText(m, 6.4, 2.6, at * C(0, 0.3, 0), "HOME", K.DARK, 26)
	for i, rock in ROCKS do
		local s = 3.4 + i % 3 * 0.5
		Build.disc(m, s, 5, cf * C(rock + V(0, 2.5, 0)), K.STEEL, nil, { Transparency = 1 }) -- bump into this
		Build.blob(m, V(s * 1.15, 3.4, s * 1.1), cf * C(rock + V(0, 0.8, 0)), RGB(116, 120, 124), nil, QUIET)
		Build.blob(m, V(s * 0.7, 2.6, s * 0.7), cf * C(rock + V(s * 0.3, 0.8, s * 0.35)), RGB(134, 138, 138), nil, QUIET)
		for k = -1, 1 do Build.blob(m, V(0.6, 2.6 - math.abs(k) * 0.6, 0.6), cf * C(rock + V(k * 0.8 - 0.4, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(-k * 22)), i % 2 == 0 and K.CORAL or K.PINK, nil, QUIET) end
	end
	return self
end

function School:spots(many) -- places for the fish: apart from each other, the rocks, the door and home
	local rng, list = self.room.rng, {}
	for try = 1, 4000 do
		if #list == many then break end
		local at = V(rng:NextNumber(-20, 20), 0, rng:NextNumber(-12, 20))
		local fine = (at - HOME).Magnitude > WIDE + 4.5
		for _, r in ROCKS do fine = fine and (at - r).Magnitude > 5 end
		for _, o in list do fine = fine and (at - o).Magnitude > (try < 2000 and 7 or 4.5) end
		if fine then table.insert(list, at) end
	end
	return list
end

function School:swim(fish) -- round and round on its own spot
	Motion.turn(fish.root, fish.cf * C(0, 0, 0), 0.8, fish.phase)
end

function School:nextRound(now)
	self.round += 1
	local r = ROUNDS[self.round]
	for _, f in self.fish do f.root:Destroy() end
	for _, j in self.jellies do j:Destroy() end
	self.fish, self.jellies, self.tails, self.home = {}, {}, {}, 0
	for i, at in self:spots(r.fish) do
		local cf = self.room.cf * C(at + V(0, HIGH, 0))
		local fish = { at = at, cf = cf, phase = i * 1.7, free = 0 }
		fish.root = Build.rigid(self.movers, "Fish", cf, function(p) Sea.fish(p, cf, 1.2, COLORS[(i - 1) % #COLORS + 1]) end)
		self:swim(fish)
		self.fish[i] = fish
	end
	for i = 1, r.jelly do
		local axis = self.room.cf * C(({ V(-12, 0, 4), V(12, 0, 5), V(0, 0, -4) })[i] + V(0, HIGH, 0))
		local jelly = Build.rigid(self.movers, "Jelly", axis, function(p)
			local d = Build.pen(p, axis, 1)
			d.ball(V(3.2, 2.4, 3.2), V(0, 0.8, 0), K.PINK)
			d.ball(V(2.4, 1.2, 2.4), V(0, 1.6, 0), K.PINK:Lerp(K.CREAM, 0.4))
			for k = 0, 5 do d.ball(V(0.4, 2, 0.4), V(math.cos(k * math.pi / 3), -0.7, math.sin(k * math.pi / 3)), K.PURPLE) end
			for _, s in { -1, 1 } do d.ball(V(0.5, 0.6, 0.4), V(s * 0.6, 0.9, 1.4), K.DARK) end
		end)
		Motion.spin(jelly, axis, i == 3 and 7 or 6.4, i * 2, i % 2 == 0 and 0.62 or -0.62)
		self.jellies[i] = jelly
	end
	self.room.say(self.round == 1 and "Fish follow you! Bring them all home, but do not touch your tail" or `More fish! {r.fish} this time, and watch out for the jellyfish`)
end

function School:scatter(player, now, why)
	local tail = self.tails[player]
	self.tails[player] = nil
	if not tail then return end
	for _, f in tail.fish do
		f.holder, f.free = nil, now + 1.2
		Motion.go(f.root, f.last, f.cf, now, 1, 3)
		f.settle = now + 1.1
	end
	if why and #tail.fish > 0 then self.room.say(why, "bonk") end
end

local function along(trail, far) -- the place so many studs back on the way you came. Second result: which way to look
	for i = #trail, 2, -1 do
		local a, b = trail[i], trail[i - 1]
		local long = (a - b).Magnitude
		if far <= long then return a:Lerp(b, far / long), a - b end
		far -= long
	end
	return trail[1], (trail[2] or trail[1]) - trail[1]
end

function School:step(now, players)
	if self.solved then return end
	if self.round == 0 or self.due > 0 and now >= self.due then
		if #players == 0 then return end
		self.due = 0
		self:nextRound(now)
	end
	if self.due > 0 then return end
	for _, f in self.fish do
		if f.settle and now >= f.settle then
			f.settle = nil
			if not f.holder and not f.safe then self:swim(f) end
		end
	end
	local here = {}
	for _, p in players do here[p.player] = true end
	for player in self.tails do if not here[player] then self:scatter(player, now) end end

	for _, p in players do
		local tail = self.tails[p.player]
		if not tail then
			tail = { trail = { p.pos }, fish = {} }
			self.tails[p.player] = tail
		end
		local trail = tail.trail
		if (trail[#trail] - p.pos).Magnitude > 0.35 then
			table.insert(trail, p.pos)
			if #trail > 160 then table.remove(trail, 1) end
		end

		-- the line behind you
		for k, f in tail.fish do
			local at, way = along(trail, FIRST + (k - 1) * GAP)
			if not f.at2 or (at - f.at2).Magnitude > 0.05 then
				f.at2 = at
				if way.Magnitude > 0.01 then f.face = CFrame.Angles(0, math.atan2(-way.Z, way.X), 0) end
				local to = self.room.cf * C(at + V(0, HIGH, 0)) * (f.face or C())
				Motion.go(f.root, f.last, to, now, (f.joined or 0) > now and 0.35 or 0.12)
				f.last = to
			end
		end
		local hit
		for k, f in tail.fish do
			if k >= SOFT and (f.joined or 0) < now and (f.at2 - p.pos).Magnitude < TOUCH then hit = "Oops, you touched your tail! They all swam off" end
		end
		for _, j in self.jellies do
			local at = self.room.cf:PointToObjectSpace(Motion.at(j, now).Position)
			if #tail.fish > 0 and (V(at.X, 0, at.Z) - p.pos).Magnitude < STING then hit = "Eek, a jellyfish! Your fish swam off" end
		end
		if hit then
			self:scatter(p.player, now, hit)
			continue
		end

		for _, f in self.fish do
			if not f.holder and not f.safe and now >= f.free and (f.at - p.pos).Magnitude < CATCH then
				f.holder, f.joined, f.at2, f.settle = p.player, now + 1, nil, nil
				f.last = f.cf
				table.insert(tail.fish, f)
				local left = 0
				for _, o in self.fish do if not o.holder and not o.safe then left += 1 end end
				self.room.say(left > 0 and `Got one! {left} more` or "That is all of them. Take them home!")
			end
		end

		local isHome = (p.pos - HOME).Magnitude < WIDE - 0.6
		if isHome and #tail.fish > 0 then
			local left = 0
			for _, o in self.fish do if not o.holder and not o.safe then left += 1 end end
			if left > 0 then
				if not tail.warned then self.room.say(`Still {left} out there. Bring them all in one go!`, "bonk") end
				tail.warned = true
			else
				for _, f in tail.fish do
					self.home += 1
					f.safe, f.holder = true, nil
					local a = self.home * math.pi * 2 / #self.fish
					Motion.go(f.root, f.last, self.room.cf * C(HOME + V(math.cos(a) * 3, HIGH, math.sin(a) * 3)) * CFrame.Angles(0, -a - math.pi / 2, 0), now, 0.8, 3)
				end
				tail.fish = {}
				if self.home == #self.fish then
					if self.round == #ROUNDS then
						self.solved = true
						for _, j in self.jellies do j:Destroy() end
						self.room.say("The whole school is home! Your pearl is by the door")
						self.room.solve(V(0, 0, -15))
						return
					end
					self.room.say("All home!")
					self.due = now + 2
					return
				end
			end
		elseif not isHome then
			tail.warned = nil
		end
	end
end

return School
