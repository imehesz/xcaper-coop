-- Toy factory room 2: paint the whole floor. Every tile exactly once; walking back takes the last tile back.
local Build = require(game.ReplicatedStorage.Shared.Build)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local N, CELL, MIDZ = 6, 6, 5 -- tiles along each side, their size, where the middle of the floor is
local HOLES = 5 -- tiles with something on them
local PLAIN, WOOD, OAK, CREAM, WHITE, STEEL = RGB(232, 222, 204), RGB(122, 74, 46), RGB(170, 114, 72), RGB(246, 226, 188), RGB(255, 252, 244), RGB(150, 158, 166)
local CANS = { RGB(222, 70, 60), RGB(64, 124, 214), RGB(248, 202, 62), RGB(88, 172, 84), RGB(156, 96, 190), RGB(244, 140, 50) }

local Paint = {}
Paint.__index = Paint

local function place(i) return V(((i - 1) % N - (N - 1) / 2) * CELL, 0, ((i - 1) // N - (N - 1) / 2) * CELL + MIDZ) end

local function near(a, b) -- side by side?
	local dc, dr = math.abs((a - 1) % N - (b - 1) % N), math.abs((a - 1) // N - (b - 1) // N)
	return dc + dr == 1
end

local BESIDE = {}
for i = 1, N * N do
	BESIDE[i] = {}
	for j = 1, N * N do if near(i, j) then table.insert(BESIDE[i], j) end end
end

-- One way over every free tile, or nil if there is none or it takes too long to find.
function Paint.route(blocked, start)
	local used, way, tries, all = {}, { start }, 0, 0
	for i = 1, N * N do if not blocked[i] then all += 1 end end
	used[start] = true
	local function open(i)
		local many = 0
		for _, j in BESIDE[i] do if not used[j] and not blocked[j] then many += 1 end end
		return many
	end
	local function walk(i)
		if #way == all then return true end
		tries += 1
		if tries > 1500 then return false end
		local next = {}
		for _, j in BESIDE[i] do if not used[j] and not blocked[j] then table.insert(next, { j, open(j) }) end end
		table.sort(next, function(a, b) return a[2] < b[2] end) -- the loneliest tile first
		for _, o in next do
			used[o[1]] = true
			table.insert(way, o[1])
			if walk(o[1]) then return true end
			used[o[1]] = nil
			table.remove(way)
		end
		return false
	end
	return walk(start) and way or nil
end

function Paint.puzzle(rng)
	for _ = 1, 300 do
		local blocked, many = {}, 0
		while many < HOLES do
			local i = rng:NextInteger(1, N * N)
			local alone = not blocked[i]
			for _, j in BESIDE[i] do alone = alone and not blocked[j] end -- spread out
			if alone then
				blocked[i] = true
				many += 1
			end
		end
		local start
		repeat start = rng:NextInteger(1, N * N) until not blocked[start]
		local way = Paint.route(blocked, start)
		if way then return blocked, way end
	end
	return {}, Paint.route({}, 1)
end

local function can(m, cf, s, color) -- a tin of paint, running over a little
	Build.disc(m, 3.2 * s, 3.2 * s, cf * C(0, 1.6 * s, 0), STEEL)
	Build.disc(m, 3.3 * s, 1.5 * s, cf * C(0, 1.5 * s, 0), color, nil, QUIET)
	Build.disc(m, 3.4 * s, 0.3 * s, cf * C(0, 3.2 * s, 0), STEEL, nil, QUIET)
	Build.disc(m, 2.9 * s, 0.1, cf * C(0, 3.36 * s, 0), color, nil, QUIET)
	for i, x in { -0.9, 0.1, 0.8 } do Build.blob(m, V(0.6, 1.4 + i % 2, 0.4) * s, cf * C(x * s, (2.8 - i % 2 * 0.3) * s, math.sqrt(2.7 - x * x) * s), color, nil, QUIET) end
end

function Paint.new(room)
	local self = setmetatable({ room = room, way = {}, done = {}, tiles = {}, total = 0 }, Paint)
	local m, cf, rng = room.model, room.cf, room.rng
	local answer
	self.blocked, answer = Paint.puzzle(rng)
	self.start = answer[1]
	m:SetAttribute("Answer", table.concat(answer, ",")) -- for the test bot

	local wide = N * CELL
	part(m, V(wide + 1.6, 0.14, wide + 1.6), cf * C(0, 0.07, MIDZ), WOOD, nil, Build.SOFT)
	for i = 1, N * N do
		local at = cf * C(place(i))
		if self.blocked[i] then
			part(m, V(CELL - 0.4, 0.2, CELL - 0.4), at * C(0, 0.12, 0), OAK, nil, Build.SOFT)
			can(m, at * A(0, rad(rng:NextNumber(-30, 30)), 0), 1.15, CANS[rng:NextInteger(1, #CANS)])
			part(m, V(4, 9, 4), at * C(0, 4.5, 0), OAK, nil, { Transparency = 1 })
		else
			self.total += 1
			local edge = part(m, V(CELL - 0.3, 0.2, CELL - 0.3), at * C(0, 0.12, 0), PLAIN:Lerp(OAK, 0.35), nil, Build.SOFT)
			local top = part(m, V(CELL - 0.9, 0.24, CELL - 0.9), at * C(0, 0.13, 0), PLAIN, nil, Build.SOFT)
			self.tiles[i] = { edge = edge, top = top }
		end
	end
	local mark = part(m, V(CELL - 1, CELL - 1, 0.1), cf * C(place(self.start) + V(0, 0.24, 0)) * A(rad(-90), 0, 0), WHITE, nil, { Transparency = 1, CanCollide = false })
	self.mark = Build.text(mark, "START", RGB(198, 68, 52), 30)

	-- big tins and a brush along the walls
	for i, at in { V(-22, 0, -8), V(22.3, 0, -9), V(22, 0, 19), V(-22.2, 0, 14) } do can(m, cf * C(at) * A(0, rad(i * 30), 0), 1.3, CANS[i]) end
	local brush = cf * C(-22, 0.5, 2) * A(0, rad(12), 0)
	part(m, V(1, 0.6, 6), brush * C(0, 0, -2.4), OAK, nil, QUIET)
	part(m, V(2, 0.8, 1), brush * C(0, 0, 1), STEEL, nil, QUIET)
	part(m, V(2, 0.7, 2), brush * C(0, 0, 2.4), CANS[4], nil, QUIET)
	return self
end

function Paint:color(k) return Color3.fromHSV((k - 1) / self.total * 0.86, 0.62, 0.95) end -- the finished floor is a rainbow

function Paint:show() -- the tile you go on from has a white edge
	for i, tile in self.tiles do
		local k = self.done[i]
		tile.top.Color = k and self:color(k) or PLAIN
		tile.edge.Color = k and (k == #self.way and WHITE or self:color(k):Lerp(WOOD, 0.25)) or PLAIN:Lerp(OAK, 0.35)
	end
	self.mark.Text = #self.way == 0 and "START" or ""
end

function Paint:step(_, players)
	if self.solved then return end
	if #players > 0 and not self.told then
		self.told = true
		self.room.say("Go to START and paint every tile exactly once")
	end
	for _, p in players do
		if p.y > 5.5 then continue end -- jumping does not paint
		for i in self.tiles do
			local d = p.pos - place(i)
			if math.abs(d.X) > 2.3 or math.abs(d.Z) > 2.3 then continue end
			local head = self.way[#self.way]
			if i == head then break end
			if not head and i == self.start or head and not self.done[i] and near(head, i) then
				table.insert(self.way, i)
				self.done[i] = #self.way
				self:show()
				if #self.way == self.total then
					self.solved = true
					self.room.say("What a floor! Your key is by the door")
					self.room.solve(V(0, 0, -16))
					return
				end
				local free = false
				for _, j in BESIDE[i] do free = free or self.tiles[j] ~= nil and not self.done[j] end
				self.room.say(free and `{#self.way} of {self.total} tiles` or "Stuck! Walk back the way you came")
			elseif i == self.way[#self.way - 1] then -- one step back
				self.done[head] = nil
				table.remove(self.way)
				self:show()
				self.room.say(`One back: {#self.way} of {self.total}`)
			elseif head and not self.done[i] and self.lost ~= #self.way then
				self.lost = #self.way
				self.room.say("Go on from the tile with the white edge")
			end
			break
		end
	end
end

return Paint
