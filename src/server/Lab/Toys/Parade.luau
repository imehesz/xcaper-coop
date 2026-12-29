-- Toy factory room 9: two wind-up toys march straight ahead until they fall off. Lay down the arrows so that both find the way home.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Pads = require(script.Parent.Pads)
local Toybox = require(script.Parent.Toybox)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local W, H, CELL, MID = 8, 6, 4.4, V(0, 0, 1)
local HOLES, ARROWS = 9, 4
local RACK, GAP = 19.6, 5.6
local STEP, DWELL = 0.5, 0.35
local DIRS = { V(1, 0, 0), V(0, 0, 1), V(-1, 0, 0), V(0, 0, -1) } -- right, down, left, up
local TOYS = { { "Robot", "Blue" }, { "Duck", "Yellow" }, { "Rocket", "Red" }, { "Top", "Purple" } }
local WOOD, OAK, CREAM, BRASS, TEAL, GREEN, RED = RGB(122, 74, 46), RGB(186, 130, 84), RGB(246, 226, 188), RGB(224, 172, 78), RGB(62, 142, 136), RGB(96, 186, 92), RGB(226, 82, 62)

local Parade = {}
Parade.__index = Parade

---------------------------------------------------------------- the rules

local function cell(x, y) return x >= 1 and x <= W and y >= 1 and y <= H and (y - 1) * W + x or nil end
local function split(i) return (i - 1) % W + 1, (i - 1) // W + 1 end
local function ahead(i, d)
	local x, y = split(i)
	return cell(x + DIRS[d].X, y + DIRS[d].Z)
end

-- Arrows that bring both toys home, as { [tile] = direction }, or nil. map: { holes, starts = { { at, d } x2 }, home }
function Parade.solve(map, many, rng)
	local arrows, budget = {}, 60000
	local function go(toy, at, d, left, steps)
		budget -= 1
		at = ahead(at, d)
		if not at or map.holes[at] or steps > 40 or budget < 0 then return false end
		if at == map.home then
			local other = map.starts[toy + 1]
			return not other or go(toy + 1, other.at, other.d, left, 0)
		end
		if at == map.starts[1].at or at == map.starts[2].at then return go(toy, at, d, left, steps + 1) end
		local here = arrows[at]
		if here then return go(toy, at, here == 0 and d or here, left, steps + 1) end
		arrows[at] = 0
		if go(toy, at, d, left, steps + 1) then return true end
		if left > 0 then
			local s = rng:NextInteger(0, 1) * 2 -- first left or first right, then straight on
			for _, turn in { 1 + s, 3 - s, 0 } do
				local new = (d - 1 + turn) % 4 + 1
				arrows[at] = new
				if go(toy, at, new, left - 1, steps + 1) then return true end
			end
		end
		arrows[at] = nil
		return false
	end
	local first = map.starts[1]
	if not go(1, first.at, first.d, many, 0) then return nil, budget < 0 end
	for i, d in arrows do if d == 0 then arrows[i] = nil end end
	return arrows
end

-- A board that needs all of the arrows: with one less there is no way.
function Parade.puzzle(rng)
	local spare
	for _ = 1, 400 do
		local tiles = {}
		for i = 1, W * H do tiles[i] = i end
		rng:Shuffle(tiles)
		local map = { holes = {}, starts = {} }
		map.home = table.remove(tiles)
		for t = 1, 2 do
			local at = table.remove(tiles)
			map.starts[t] = { at = at, d = rng:NextInteger(1, 4) }
		end
		for _ = 1, HOLES do map.holes[table.remove(tiles)] = true end
		local fine = true
		for _, s in map.starts do
			local a = ahead(s.at, s.d)
			local b = a and ahead(a, s.d)
			fine = fine and a and b and not map.holes[a] and a ~= map.home and a ~= map.starts[1].at and a ~= map.starts[2].at -- room to walk first
			local x1, y1 = split(s.at)
			local x2, y2 = split(map.home)
			fine = fine and math.abs(x1 - x2) + math.abs(y1 - y2) >= 4
		end
		if not fine then continue end
		local less, gaveUp = Parade.solve(map, ARROWS - 1, rng)
		if less or gaveUp then continue end
		local arrows = Parade.solve(map, ARROWS, rng)
		if arrows then
			local many = 0
			for _ in arrows do many += 1 end
			if many == ARROWS then return map, arrows end
			spare = spare or { map, arrows }
		end
	end
	error("no parade found")
end

---------------------------------------------------------------- the room

local function tile(i)
	local x, y = split(i)
	return MID + V((x - (W + 1) / 2) * CELL, 0, (y - (H + 1) / 2) * CELL)
end
local function rack(i) return V((i - (ARROWS + 1) / 2) * GAP, 0, RACK) end

function Parade.new(room)
	local self = setmetatable({ room = room, on = {}, arrows = {}, laid = {}, toys = {}, rack = {} }, Parade)
	local m, cf, rng = room.model, room.cf, room.rng
	self.movers = Toybox.movers(m)
	local answer
	self.map, answer = Parade.puzzle(rng)
	local map = self.map

	-- the board
	part(m, V(W * CELL + 1.6, 0.14, H * CELL + 1.6), cf * C(MID + V(0, 0.08, 0)), WOOD, nil, Build.SOFT)
	for i = 1, W * H do
		local x, y = split(i)
		local at = cf * C(tile(i))
		local color = (x + y) % 2 == 0 and CREAM or CREAM:Lerp(TEAL, 0.24)
		part(m, V(CELL - 0.14, 0.12, CELL - 0.14), at * C(0, 0.14, 0), color, nil, Build.SOFT)
		if map.holes[i] then
			Build.disc(m, CELL - 0.3, 0.14, at * C(0, 0.16, 0), WOOD, nil, QUIET)
			Build.disc(m, CELL - 0.9, 0.16, at * C(0, 0.17, 0), RGB(34, 22, 28), nil, QUIET)
		end
	end
	local home = cf * C(tile(map.home)) -- a little stage with flags
	Build.disc(m, CELL - 0.2, 0.3, home * C(0, 0.22, 0), GREEN, nil, Build.SOFT)
	Build.disc(m, CELL - 1.1, 0.34, home * C(0, 0.24, 0), RGB(214, 240, 190), nil, Build.SOFT)
	for _, s in { -1, 1 } do
		part(m, V(0.24, 3.4, 0.24), home * C(s * 1.9, 1.7, -1.9), WOOD, nil, QUIET)
		Build.blob(m, V(0.5, 0.5, 0.5), home * C(s * 1.9, 3.5, -1.9), BRASS, nil, QUIET)
	end
	part(m, V(4, 1.5, 0.2), home * C(0, 2.6, -1.9), GREEN, nil, QUIET)
	Build.text(part(m, V(3.8, 1.4, 0.1), home * C(0, 2.6, -1.76), CREAM, nil, { Transparency = 1, CanCollide = false }), "HOME", RGB(255, 252, 240), 40)

	-- the toys and where they start
	local kinds = table.clone(TOYS)
	rng:Shuffle(kinds)
	for t, s in map.starts do
		local at, color = cf * C(tile(s.at)), Toybox.COLORS[kinds[t][2]]
		Build.disc(m, CELL - 0.3, 0.2, at * C(0, 0.18, 0), color, nil, Build.SOFT)
		local aim = at * CFrame.lookAt(V(0, 0.3, 0), V(0, 0.3, 0) + DIRS[s.d])
		Build.triangle(m, 1.7, 1, 0.12, aim * C(0, 0, -1.4) * A(rad(-90), 0, 0), CREAM, nil, QUIET)
		local toy = { start = s, name = kinds[t][1]:lower() }
		local stand = self:stand(s.at, s.d)
		toy.root = Build.rigid(self.movers, "March", stand, function(p)
			Toybox.draw(p, kinds[t][1], color, stand, 0.95, -8)
			local back = stand * C(0, 2, -1.6)
			Build.wheel(p, 0.3, 1.2, back, BRASS, nil, QUIET)
			for _, x in { -0.55, 0.55 } do Build.blob(p, V(1, 1.2, 0.3), back * C(x, 0, -0.6), BRASS, nil, QUIET) end
		end)
		self.toys[t] = toy
	end
	self:again(workspace:GetServerTimeNow())

	-- the arrows. They look the same way wherever they are: "Pieces" do not turn with whoever carries them
	local pieces = Build.model(m, "Pieces")
	part(m, V(ARROWS * GAP + 0.8, 0.2, 5.4), cf * C(0, 0.12, RACK), OAK, nil, Build.SOFT)
	local list, spots = {}, {}
	for i, d in answer do table.insert(list, { i, d }) end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	rng:Shuffle(list)
	for n, a in list do
		Build.disc(m, 4.6, 0.24, cf * C(rack(n)) * C(0, 0.14, 0), WOOD, nil, Build.SOFT)
		local at = cf * C(rack(n) + V(0, 0.4, 0))
		local arrow = { home = at, kind = "Arrow", d = a[2], rack = n }
		arrow.root = Build.rigid(pieces, "Piece", at, function(p)
			local aim = at * CFrame.lookAt(V(0, 0, 0), DIRS[a[2]])
			part(p, V(3.6, 0.2, 3.6), at, RGB(255, 248, 226), nil, QUIET)
			part(p, V(1.1, 0.24, 1.7), aim * C(0, 0.04, 0.75), RED, nil, QUIET)
			Build.triangle(p, 2.9, 1.7, 0.24, aim * C(0, 0.04, -0.8) * A(rad(-90), 0, 0), RED, nil, QUIET)
		end)
		self.arrows[n], self.rack[n] = arrow, arrow
		spots[n] = a[1]
	end
	m:SetAttribute("Answer", table.concat(spots, ",")) -- for the test bot: the tile of each arrow of the rack
	return self
end

function Parade:stand(i, d, off) return self.room.cf * C((off or tile(i)) + V(0, 0.3, 0)) * CFrame.lookAt(V(0, 0, 0), -DIRS[d]) end -- toys look at +Z

-- Both back to the start: they show the way with the arrows as they lie now.
function Parade:again(now)
	for t, toy in self.toys do
		toy.at, toy.d, toy.state, toy.steps = toy.start.at, toy.start.d, "wait", 0
		toy.due = now + 0.9 + t * 0.25
		local to = self:stand(toy.at, toy.d)
		Motion.go(toy.root, toy.last or to, to, now, toy.last and 0.5 or 0, 5)
		toy.last = to
	end
end

function Parade:march(toy, now) -- one step
	local from, d = toy.last, toy.d
	local here = self.laid[toy.at]
	if here then d = here.d end
	if d ~= toy.d then -- turn first
		toy.d = d
		from = self:stand(toy.at, d)
	end
	local to = ahead(toy.at, d)
	toy.due, toy.steps = now + STEP, toy.steps + 1
	if not to or self.map.holes[to] then
		toy.last = to and self:stand(to, d) * C(0, -5, 0) or self:stand(0, d, tile(toy.at) + DIRS[d] * CELL) * C(0, -0.2, 0)
		Motion.go(toy.root, from, toy.last, now, STEP, to and 3 or 1.5)
		toy.state, toy.due = "fell", now + STEP + 0.9
		if not toy.told then -- once for every change, not all the time
			toy.told = true
			self.room.say(to and `Plop! The {toy.name} fell into a hole` or `Oops! The {toy.name} walked off the board`, "bonk")
		end
		return
	end
	toy.at, toy.last = to, self:stand(to, d)
	if to == self.map.home then
		toy.state = "home"
		local s = toy == self.toys[1] and -1 or 1
		toy.last = self:stand(0, 2, tile(to) + V(s * 0.9, 0.1, 0.2))
		Motion.go(toy.root, from, toy.last, now, STEP, 2.5)
		self.room.say(`The {toy.name} is home!`)
		return
	end
	Motion.go(toy.root, from, toy.last, now, STEP, 0.5)
end

function Parade:changed(now)
	for _, toy in self.toys do toy.told = false end
	self:again(now)
end

function Parade:drop(arrow, spot) -- onto a tile, or back on the rack
	local onRack = spot < 0
	if onRack then self.rack[-spot] = arrow else self.laid[spot] = arrow end
	arrow.rack, arrow.tile = onRack and -spot or nil, not onRack and spot or nil
	arrow.home = self.room.cf * C(onRack and rack(-spot) + V(0, 0.4, 0) or tile(spot) + V(0, 0.32, 0))
	arrow.root.CFrame = arrow.home
end

function Parade:use(player, spot, now)
	local items = self.room.items
	local held = items:holding(player)
	if held and held.kind ~= "Arrow" then return end
	local there = spot < 0 and self.rack[-spot] or self.laid[spot]
	if not held and not there then return end
	if there then
		if there.rack then self.rack[there.rack] = nil else self.laid[there.tile] = nil end
		there.rack, there.tile = nil, nil
	end
	if held then
		items:release(player)
		self:drop(held, spot)
	end
	if there then items:take(player, there) end
	self.room.say(held and "Click!" or "Stand on a tile to lay it down", held and spot > 0 and "windup" or nil)
	if spot > 0 then self:changed(now) end
end

function Parade:step(now, players)
	if self.solved then return end
	if #players == 0 then return end
	if not self.told then
		self.told = true
		self.room.say("Lay down the arrows and lead both toys home")
	end
	for _, arrow in self.arrows do -- somebody left with it
		if arrow.rack or arrow.tile or arrow.holder then continue end
		for n = 1, ARROWS do
			if not self.rack[n] then
				self:drop(arrow, -n)
				break
			end
		end
	end
	Pads.step(self.on, now, players, DWELL, function(p)
		for n = 1, ARROWS do if (p.pos - rack(n)).Magnitude < 2.5 then return -n end end
		local at = p.pos - MID
		local i = cell(math.floor(at.X / CELL + W / 2) + 1, math.floor(at.Z / CELL + H / 2) + 1)
		if not i or self.map.holes[i] or i == self.map.home or i == self.map.starts[1].at or i == self.map.starts[2].at then return nil end
		return i
	end, function(player, spot) self:use(player, spot, now) end)

	local safe = 0
	for _, toy in self.toys do
		if toy.state == "home" then
			if now >= toy.due then safe += 1 end
		elseif now >= toy.due then
			if toy.state == "fell" or toy.steps > 40 then -- up and once more
				toy.at, toy.d, toy.state, toy.steps, toy.due = toy.start.at, toy.start.d, "wait", 0, now + 1
				local to = self:stand(toy.at, toy.d)
				Motion.go(toy.root, toy.last, to, now, 0.6, 6)
				toy.last = to
			else
				toy.state = "walk"
				self:march(toy, now)
			end
		end
	end
	if safe == #self.toys then
		self.solved = true
		for _, toy in self.toys do Motion.go(toy.root, toy.last, toy.last, now, 0.5, 3) end
		self.room.say("Both toys are home! Your key is by the door")
		self.room.solve(V(0, 0, -17))
	end
end

return Parade
