-- Submarine room 3: a sea floor with sleeping mines. Every safe tile tells how many mines touch it.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Sea = require(script.Parent.Sea)
local V, C, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local part, QUIET, K = Build.part, Sea.QUIET, Sea.C

local W, H, CELL, MINES = 10, 6, 5, 13
local TOP = -12 -- where the first row begins
local INNER = 1.75 -- so close to the middle of a tile, and you are on it
local COLORS = { [0] = RGB(170, 150, 112), RGB(58, 118, 190), RGB(62, 146, 78), RGB(212, 66, 54), RGB(130, 76, 176), RGB(150, 60, 44), RGB(40, 130, 130), RGB(40, 34, 44), RGB(40, 34, 44) }

local Sonar = {}
Sonar.__index = Sonar

---------------------------------------------------------------- the puzzle

local function cell(x, y) return x >= 1 and x <= W and y >= 1 and y <= H and (y - 1) * W + x or nil end
local function split(i) return (i - 1) % W + 1, (i - 1) // W + 1 end
local AROUND = {}
for i = 1, W * H do
	local x, y = split(i)
	AROUND[i] = {}
	for dx = -1, 1 do for dy = -1, 1 do
		local n = (dx ~= 0 or dy ~= 0) and cell(x + dx, y + dy)
		if n then table.insert(AROUND[i], n) end
	end end
end

-- Only by thinking, never by guessing: which tiles can you know to be safe, starting with the first row open?
function Sonar.think(mines, count)
	local safe, bad = {}, {}
	for x = 1, W do safe[x] = true end
	local moved = true
	while moved do
		moved = false
		local facts = {}
		for i in safe do
			local open, left = {}, count[i]
			for _, n in AROUND[i] do
				if bad[n] then left -= 1 elseif not safe[n] then table.insert(open, n) end
			end
			if #open > 0 then
				if left == 0 then
					for _, n in open do safe[n] = true end
					moved = true
					break
				elseif left == #open then
					for _, n in open do bad[n] = true end
					moved = true
					break
				end
				table.insert(facts, { open = open, left = left })
			end
		end
		if moved then continue end
		for _, a in facts do -- all of a is also in b: compare the rest
			for _, b in facts do
				if a == b or #a.open >= #b.open then continue end
				local rest, inside = {}, 0
				for _, n in b.open do if table.find(a.open, n) then inside += 1 else table.insert(rest, n) end end
				if inside ~= #a.open then continue end
				if b.left == a.left then for _, n in rest do safe[n] = true end moved = true
				elseif b.left - a.left == #rest then for _, n in rest do bad[n] = true end moved = true end
				if moved then break end
			end
			if moved then break end
		end
	end
	return safe
end

local function route(safe) -- a way over these tiles, without corners cut
	local from, list = {}, {}
	for x = 1, W do
		from[x] = 0
		table.insert(list, x)
	end
	local i = 0
	while i < #list do
		i += 1
		local x, y = split(list[i])
		if y == H then
			local way, at = {}, list[i]
			while at ~= 0 do
				table.insert(way, 1, at)
				at = from[at]
			end
			return way
		end
		for _, d in { { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 } } do
			local n = cell(x + d[1], y + d[2])
			if n and safe[n] and not from[n] then
				from[n] = list[i]
				table.insert(list, n)
			end
		end
	end
	return nil
end

function Sonar.puzzle(rng)
	while true do
		local mines, count, columns = {}, {}, {}
		local n = 0
		for x = 1, W do -- one in every column, so nobody can run straight through
			mines[cell(x, rng:NextInteger(2, H))] = true
			n += 1
		end
		while n < MINES do
			local i = rng:NextInteger(W + 1, W * H)
			if not mines[i] then
				mines[i] = true
				n += 1
			end
		end
		for i = 1, W * H do
			count[i] = 0
			for _, k in AROUND[i] do if mines[k] then count[i] += 1 end end
		end
		local way = route(Sonar.think(mines, count))
		if way and #way >= H + 2 then return mines, count, way end
	end
end

---------------------------------------------------------------- the room

local function spot(i)
	local x, y = split(i)
	return V((x - (W + 1) / 2) * CELL, 0, TOP + (y - 0.5) * CELL)
end

function Sonar.new(room)
	local self = setmetatable({ room = room, tiles = {}, open = {}, safeAt = {} }, Sonar)
	local m, cf = room.model, room.cf
	local way
	self.mines, self.count, way = Sonar.puzzle(room.rng)
	m:SetAttribute("Answer", table.concat(way, ",")) -- for the test bot
	part(m, V(W * CELL, 0.12, H * CELL), cf * C(0, 0.07, TOP + H * CELL / 2), K.DEEP, nil, Build.SOFT)
	for i = 1, W * H do
		local x, y = split(i)
		self.tiles[i] = part(m, V(CELL - 0.2, 0.4, CELL - 0.2), cf * C(spot(i) + V(0, 0.1, 0)), (x + y) % 2 == 0 and RGB(58, 116, 140) or RGB(66, 126, 150), nil, Build.SOFT)
	end
	for x = 1, W do self:show(x) end
	-- the other side
	part(m, V(50, 0.4, 7), cf * C(0, 0.1, TOP + H * CELL + 3.4), K.SAND, nil, Build.SOFT)
	for _, x in { -20, -9, 11, 21 } do
		for k = -1, 1 do Build.blob(m, V(0.7, 3 - math.abs(k), 0.4), cf * C(x + k * 0.7, 1.2, 23) * CFrame.Angles(0, 0, math.rad(-k * 16)), RGB(72, 158, 112), nil, QUIET) end
	end
	Sea.shape(m, "star", cf * C(0, 0.36, 21.4), 4.4, K.CORAL)
	return self
end

function Sonar:show(i)
	if self.open[i] then return end
	self.open[i] = true
	local x, y = split(i)
	local n = self.count[i]
	self.tiles[i].Color = (x + y) % 2 == 0 and K.SAND or K.SAND:Lerp(K.CREAM, 0.4)
	if n > 0 then Sea.floorText(self.room.model, 3.6, 3.6, self.room.cf * C(spot(i) + V(0, 0.36, 0)), tostring(n), COLORS[n], 27) end
	if n == 0 then for _, k in AROUND[i] do self:show(k) end end -- nothing near: open all around
end

function Sonar:mine(i, color)
	self.tiles[i].Color = color
	local at = self.room.cf * C(spot(i) + V(0, 1.2, 0))
	Build.blob(self.room.model, V(2.6, 2.6, 2.6), at, K.DARK, nil, QUIET)
	for k = 0, 7 do Build.disc(self.room.model, 0.5, 0.8, at * CFrame.Angles(0, k * math.pi / 4, 0) * CFrame.Angles(math.rad(50), 0, 0) * C(0, 1.5, 0), K.STEEL, nil, QUIET) end
	Build.disc(self.room.model, 0.9, 0.5, at * C(0, 1.4, 0), K.RED, nil, QUIET)
end

function Sonar:step(now, players)
	if self.solved then return end
	if #players > 0 and not self.told then
		self.told = true
		self.room.say("The numbers count the mines around a tile. Find the safe way!")
	end
	for _, p in players do
		if p.pos.Z > TOP + H * CELL + 1 then
			self.solved = true
			for i = 1, W * H do -- all mines out: the way back is free
				if self.mines[i] then
					if not self.open[i] then self:mine(i, RGB(150, 186, 160)) end
				else
					self:show(i)
				end
			end
			self.room.say("You made it! The mines are switched off")
			self.room.solve(V(0, 0, 21.4))
			return
		end
		local x = math.floor((p.pos.X + W * CELL / 2) / CELL) + 1
		local y = math.floor((p.pos.Z - TOP) / CELL) + 1
		local i = cell(x, y)
		if not i then continue end
		local off = p.pos - spot(i)
		if math.abs(off.X) > INNER or math.abs(off.Z) > INNER then continue end
		if self.mines[i] then
			if (self.safeAt[p.player] or 0) > now then continue end
			self.safeAt[p.player] = now + 1
			if not self.open[i] then
				self.open[i] = true
				self:mine(i, K.CORAL)
			end
			local source = part(self.room.model, V(3, 0.2, 3), self.room.cf * C(spot(i) + V(0, 1, 0)), K.WATER, nil, Build.GHOST)
			local e = Sea.spray(source, 0, 16)
			e:Emit(40)
			task.delay(2, function() source:Destroy() end)
			self.room.say("Blub! A mine. Back to the start", "splash")
			self.room.back(p.player)
		elseif not self.open[i] then
			self:show(i)
			self.room.say(self.count[i] == 1 and "1 mine around you" or `{self.count[i]} mines around you`, "sonar")
		end
	end
end

return Sonar
