-- Mansion room 4: light up the six guests, then seat them so that every picture card is happy.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Mansion = require(script.Parent.Parent.Mansion)
local Lantern = require(script.Parent.Lantern)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local GHOSTS, CELL, FIRST_HAT, HATS = 95150726739124, 340, 3, 7 -- the picture sheet, see Portraits
local ZOOM = 274 -- pixels of a picture that fit on a card: the head and the hat
local SEATS = 6 -- around the table; seat 1 is the golden chair
local CHAIR, PAD = 7.4, 11 -- how far from the middle of the table the chairs are, and where you stand
local WAIT, WAITPAD = {}, 4 -- where the guests wait, and where you stand in front of them
for i = 1, SEATS do WAIT[i] = V(i <= 3 and -21.2 or 21.2, 0, ((i - 1) % 3 - 1) * 9 - 1) end
local DWELL = 0.4 -- seconds on a pad until it counts, so you can walk past
local SIZE = 4.6
local WOOD, OAK, DARK, GOLD, WINE, CREAM = RGB(76, 54, 62), RGB(122, 84, 76), RGB(42, 28, 44), RGB(236, 178, 60), RGB(122, 34, 64), RGB(250, 232, 200)
local HAPPY, ANGRY, PLAIN = RGB(80, 200, 100), RGB(214, 60, 66), RGB(120, 100, 112)

local Dinner = {}
Dinner.__index = Dinner

-- The hats of the picture sheet, about 2 studs wide. cf: on top of the head.
local function brim(p, cf, wide, color) Build.disc(p, wide, 0.2, cf, color, nil, QUIET) end
local function cone(p, cf, wide, high, color, other)
	for i = 0, 5 do Build.disc(p, wide * (1 - i / 6.5), high / 6 + 0.05, cf * C(0, (i + 0.5) * high / 6, 0), i % 2 == 1 and other or color, nil, QUIET) end
end
local WEAR = {
	[3] = function(p, cf) -- top hat
		brim(p, cf, 3, RGB(40, 40, 52))
		Build.disc(p, 1.9, 1.9, cf * C(0, 1, 0), RGB(40, 40, 52), nil, QUIET)
		Build.disc(p, 2, 0.45, cf * C(0, 0.4, 0), RGB(130, 126, 140), nil, QUIET)
	end,
	[4] = function(p, cf) -- crown
		Build.disc(p, 2.3, 0.7, cf * C(0, 0.3, 0), RGB(255, 200, 50), nil, QUIET)
		for i = 0, 5 do
			local at = cf * A(0, i * math.pi / 3, 0) * C(0, 0, 1)
			part(p, V(0.6, 1.1, 0.25), at * C(0, 0.9, 0), RGB(255, 200, 50), nil, QUIET)
			Build.blob(p, V(0.55, 0.55, 0.55), at * C(0, 1.6, 0), i % 2 == 0 and RGB(230, 50, 70) or RGB(70, 130, 240), nil, QUIET)
		end
	end,
	[5] = function(p, cf) -- bow
		for _, s in { -1, 1 } do Build.blob(p, V(1.9, 1.5, 0.9), cf * C(s * 1.05, 0.5, 0) * A(0, 0, rad(s * 22)), RGB(255, 110, 170), nil, QUIET) end
		Build.blob(p, V(0.9, 0.9, 1.1), cf * C(0, 0.4, 0), RGB(226, 70, 136), nil, QUIET)
	end,
	[6] = function(p, cf) -- witch hat
		brim(p, cf, 3.6, RGB(112, 58, 180))
		cone(p, cf, 2.1, 2.5, RGB(112, 58, 180), RGB(112, 58, 180))
		Build.disc(p, 2.15, 0.4, cf * C(0, 0.35, 0), RGB(255, 180, 50), nil, QUIET)
	end,
	[7] = function(p, cf) -- pirate hat
		Build.blob(p, V(3.6, 1.5, 1.7), cf * C(0, 0.4, 0), RGB(44, 44, 58), nil, QUIET)
		Build.blob(p, V(2, 1.9, 1.3), cf * C(0, 0.8, 0), RGB(44, 44, 58), nil, QUIET)
		Build.blob(p, V(1.2, 1.2, 0.8), cf * C(0, 1.15, 0.5), RGB(255, 250, 240), nil, QUIET)
		for _, s in { -1, 1 } do Build.blob(p, V(0.34, 0.4, 0.3), cf * C(s * 0.27, 1.35, 0.86), RGB(30, 28, 40), nil, QUIET) end
		part(p, V(3.2, 0.3, 0.3), cf * C(0, 0.15, 0.85), RGB(230, 176, 70), nil, QUIET)
	end,
	[8] = function(p, cf) -- chef hat
		Build.disc(p, 2, 1.1, cf * C(0, 0.5, 0), RGB(236, 240, 248), nil, QUIET)
		for i = 0, 3 do Build.blob(p, V(1.6, 1.3, 1.6), cf * A(0, i * math.pi / 2, 0) * C(0, 1.4, 0.6), RGB(255, 255, 255), nil, QUIET) end
	end,
	[9] = function(p, cf) -- party hat
		cone(p, cf, 2, 2.3, RGB(236, 60, 70), RGB(255, 250, 244))
		Build.blob(p, V(0.8, 0.8, 0.8), cf * C(0, 2.5, 0), RGB(236, 60, 70), nil, QUIET)
	end,
}

---------------------------------------------------------------- the rules, without anything you can see

local function near(a, b) return (a - b) % SEATS == 1 or (b - a) % SEATS == 1 end

-- true = happy, false = angry, nil = somebody is still missing. at[guest] = seat
function Dinner.judge(rule, at)
	local a, b = at[rule[2]], at[rule[3]]
	if rule[1] == "gold" then return a and a == 1 end
	if not a or not b then return nil end
	return near(a, b) == (rule[1] == "near")
end

-- How many ways there are to make everybody happy.
function Dinner.ways(rules)
	local at, taken, found = {}, {}, 0
	local function sit(g)
		if g > SEATS then found += 1 return end
		for seat = 1, SEATS do
			if taken[seat] then continue end
			at[g], taken[seat] = seat, true
			local fine = true
			for _, rule in rules do if Dinner.judge(rule, at) == false then fine = false break end end
			if fine then sit(g + 1) end
			at[g], taken[seat] = nil, nil
		end
	end
	sit(1)
	return found
end

-- One guest for the golden chair, two pairs of friends, three pairs who can not stand each other.
function Dinner.puzzle(rng)
	while true do
		local at = {}
		for i = 1, SEATS do at[i] = i end
		rng:Shuffle(at)
		local friends, others, king = {}, {}, nil
		for a = 1, SEATS do
			if at[a] == 1 then king = a end
			for b = a + 1, SEATS do table.insert(near(at[a], at[b]) and friends or others, { a, b }) end
		end
		rng:Shuffle(friends)
		rng:Shuffle(others)
		local rules = { { "gold", king } }
		for i = 1, 2 do table.insert(rules, { "near", friends[i][1], friends[i][2] }) end
		for i = 1, 3 do table.insert(rules, { "far", others[i][1], others[i][2] }) end
		local ways = Dinner.ways(rules)
		if ways <= 6 then return rules, at, ways end
	end
end

---------------------------------------------------------------- the room

local function frame(parent, x, y, w, h, color, round, turn)
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size, f.BorderSizePixel = Vector2.new(0.5, 0.5), UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), 0
	f.BackgroundColor3, f.Rotation, f.ZIndex = color, turn or 0, 2
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius, c.Parent = UDim.new(round, 0), f
	end
	f.Parent = parent
	return f
end

function Dinner:card(i, rule) -- leaning on the floor, to be read from above
	local m = self.room.model
	local cf = self.room.cf * C((i - (SEATS + 1) / 2) * 7.3, 2, 20) * A(rad(-46), 0, 0)
	local edge = part(m, V(7.25, 4.3, 0.5), cf, PLAIN, nil, QUIET)
	local face = part(m, V(6.8, 3.5, 0.1), cf * C(0, 0, 0.28), CREAM, nil, QUIET)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 0
	local function picture(guest, x)
		local p = Instance.new("ImageLabel")
		p.AnchorPoint, p.Position, p.Size, p.BorderSizePixel = Vector2.new(0.5, 0.5), UDim2.fromOffset(x, 70), UDim2.fromOffset(116, 116), 0
		p.Image, p.ImageRectSize = "rbxassetid://" .. GHOSTS, Vector2.new(ZOOM, ZOOM)
		p.ImageRectOffset = Vector2.new((self.hats[guest] - 1) % 3, (self.hats[guest] - 1) // 3) * CELL + Vector2.new(38, 2)
		p.Parent = g
	end
	picture(rule[2], 60)
	if rule[1] == "gold" then -- a golden chair
		frame(g, 222, 48, 46, 56, GOLD, 0.2)
		frame(g, 222, 48, 28, 36, WINE, 0.2)
		frame(g, 222, 84, 58, 16, GOLD, 0.3)
		for _, s in { -1, 1 } do frame(g, 222 + s * 22, 104, 9, 30, GOLD) end
		frame(g, 144, 70, 30, 8, DARK) -- goes to
		frame(g, 150, 64, 18, 7, DARK, nil, 45)
		frame(g, 150, 76, 18, 7, DARK, nil, -45)
	else
		picture(rule[3], 212)
		frame(g, 136, 70, 62, 62, CREAM, 0.5)
		if rule[1] == "near" then -- a heart
			local red = RGB(236, 60, 96)
			for _, s in { -1, 1 } do frame(g, 136 + s * 8, 63, 23, 23, red, 0.5) end
			frame(g, 136, 71, 23, 23, red, nil, 45)
		else -- a cross
			for _, s in { -1, 1 } do frame(g, 136, 70, 46, 12, RGB(44, 30, 40), 0.3, s * 45) end
		end
	end
	g.Parent = face
	return edge
end

local function chair(m, cf, gold) -- +Z looks at the table
	local wood = gold and GOLD or OAK
	part(m, V(3.4, 0.5, 3), cf * C(0, 1.4, 0), wood, nil, QUIET)
	part(m, V(2.8, 0.3, 2.4), cf * C(0, 1.7, 0), WINE, nil, QUIET)
	part(m, V(3.4, 4.6, 0.5), cf * C(0, 3.4, -1.5), wood, nil, QUIET)
	part(m, V(2.4, 3.2, 0.2), cf * C(0, 3.6, -1.2), WINE, nil, QUIET)
	for _, x in { -1.4, 1.4 } do
		for _, z in { -1.2, 1.2 } do part(m, V(0.45, 1.3, 0.45), cf * C(x, 0.6, z), wood, nil, QUIET) end
		Build.blob(m, V(0.8, 0.8, 0.8), cf * C(x, 5.9, -1.5), gold and RGB(255, 220, 120) or WOOD, nil, QUIET)
	end
	part(m, V(3.4, 8, 3.2), cf * C(0, 4, -0.2), wood, nil, { Transparency = 1 }) -- nobody walks through
end

function Dinner.new(room)
	local self = setmetatable({ room = room, guests = {}, seats = {}, on = {}, cards = {}, hats = {} }, Dinner)
	local m, rng = room.model, room.rng
	for i = 1, HATS do self.hats[i] = FIRST_HAT + i - 1 end
	rng:Shuffle(self.hats)
	local answer
	self.rules, answer = Dinner.puzzle(rng)
	m:SetAttribute("Answer", table.concat(answer, ",")) -- seat of each guest, for the test bot

	-- the table
	Build.disc(m, 27, 0.08, room.cf * C(0, 0.07, 0), GOLD, nil, Build.SOFT)
	Build.disc(m, 26, 0.1, room.cf * C(0, 0.08, 0), WINE, nil, Build.SOFT)
	Build.disc(m, 3, 2.6, room.cf * C(0, 1.3, 0), WOOD)
	Build.disc(m, 10.4, 0.6, room.cf * C(0, 2.8, 0), OAK)
	Build.disc(m, 10.7, 0.3, room.cf * C(0, 3.05, 0), CREAM, nil, QUIET)
	Build.disc(m, 6, 0.32, room.cf * C(0, 3.07, 0), WINE, nil, QUIET)
	Build.disc(m, 10, 16, room.cf * C(0, 8, 0), OAK, nil, { Transparency = 1 })
	for i, at in { V(0, 3.2, 0), V(1.2, 3.2, 0.7), V(-1.1, 3.2, 0.8) } do Mansion.candle(m, room.cf * C(at), 1.8 - i * 0.35, 0.7) end
	Build.light(part(m, V(1, 1, 1), room.cf * C(0, 7, 0), CREAM, nil, Build.GHOST), RGB(255, 196, 120), 22, 0.65)

	self.pads = {}
	local function pad(pos, kind, n)
		local ring = Build.disc(m, 4.4, 0.1, room.cf * C(pos + V(0, 0.13, 0)), kind == "seat" and n == 1 and GOLD or OAK, nil, Build.SOFT)
		Build.disc(m, 3.7, 0.12, room.cf * C(pos + V(0, 0.14, 0)), WOOD, nil, Build.SOFT)
		table.insert(self.pads, { pos = pos, kind = kind, n = n, ring = ring })
	end
	for i = 1, SEATS do
		local way = A(0, rad(i * 60 - 90), 0)
		local cf = room.cf * way * C(0, 0, CHAIR) * A(0, math.pi, 0)
		chair(m, cf, i == 1)
		Build.disc(m, 1.9, 0.1, room.cf * way * C(0, 3.25, 4), RGB(240, 240, 250), nil, QUIET)
		local look = ({ 180, 180, -45, -20, 20, 45 })[i]
		self.seats[i] = { cf = room.cf * C(way * V(0, 1.9 + SIZE / 2, CHAIR - 0.2)) * A(0, rad(look), 0) }
		pad(way * V(0, 0, PAD), "seat", i)
	end

	-- the guests, waiting along the walls
	local places = { 1, 2, 3, 4, 5, 6 }
	rng:Shuffle(places)
	for g = 1, SEATS do
		local spot = WAIT[places[g]]
		local side = spot.X < 0 and 1 or -1
		local home = room.cf * C(spot + V(0, SIZE / 2 + 0.3, 0)) * A(0, rad(side * 50), 0)
		Build.disc(m, 4.4, 0.2, room.cf * C(spot + V(0, 0.1, 0)), WINE, nil, Build.SOFT)
		local guest = { home = home, kind = "Guest", n = g, spot = spot, hidden = {} }
		guest.root = Build.rigid(m, "Guest" .. g, home, function(p)
			guest.body = Mansion.ghost(p, home, SIZE)
			guest.body.Transparency = 0.72
			local hat = Build.model(p, "Hat")
			WEAR[self.hats[g]](hat, home * C(0, SIZE * 0.45, 0))
			guest.hidden = hat:GetChildren()
			for _, o in guest.hidden do o.Transparency = 1 end
		end)
		self.guests[g] = guest
		pad(spot + V(side * WAITPAD, 0, 0), "wait", g)
	end

	for i, rule in self.rules do self.cards[i] = self:card(i, rule) end
	self.lantern = Lantern.new(room, V(-7.5, 0, -15), 6)
	return self
end

function Dinner:look() -- how does everybody feel about it?
	local at, happy = {}, 0
	for i, seat in self.seats do if seat.guest then at[seat.guest.n] = i end end
	for i, rule in self.rules do
		local mood = Dinner.judge(rule, at)
		self.cards[i].Color = mood and HAPPY or mood == false and ANGRY or PLAIN
		if mood then happy += 1 end
	end
	return happy
end

function Dinner:use(player, pad) -- somebody stood on a pad
	local items = self.room.items
	local held = items:holding(player)
	if held and held.kind ~= "Guest" then return end
	if pad.kind == "wait" then
		local guest = self.guests[pad.n]
		if held == guest then
			items:release(player)
		elseif not held and guest.lit and not guest.holder and not guest.seat then
			items:take(player, guest)
		end
		return
	end
	local seat = self.seats[pad.n]
	local was = seat.guest
	if not held and not was then return end
	seat.guest = nil
	if held then
		items:release(player, seat.cf)
		seat.guest, held.seat = held, pad.n
	end
	if was then -- they swap, or it just gets up
		was.seat = nil
		items:take(player, was)
	end
	local happy = self:look()
	if happy == #self.rules then
		local full = true
		for _, s in self.seats do full = full and s.guest ~= nil end
		if full then
			self.solved = true
			self.room.say("Everybody is happy! Your ghost is by the door")
			self.room.solve(V(0, 0, -16))
			return
		end
	end
	if held then self.room.say(`{happy} of {#self.rules} cards are happy`) end
end

function Dinner:step(now, players)
	if self.solved then return end
	if not self.allLit then
		self.lantern:offer(players, "Shine on the guests: who is who?")
		local dark = 0
		for _, guest in self.guests do
			if not guest.lit and self.lantern.holder and self.lantern:lights(guest.spot) then
				guest.lit, guest.body.Transparency = true, 0
				for _, o in guest.hidden do o.Transparency = 0 end
				self.room.say("There you are!", "giggle")
			end
			if not guest.lit then dark += 1 end
		end
		if dark == 0 then
			self.allLit = true
			self.lantern:putBack()
			self.room.say("Now seat them so all the cards turn green")
		end
	end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local spot
		for i, pad in self.pads do if (p.pos - pad.pos).Magnitude < 2.4 then spot = i end end
		local on = self.on[p.player]
		if not on or on.spot ~= spot then
			on = { spot = spot, at = now }
			self.on[p.player] = on
		end
		if spot and not on.done and now - on.at >= DWELL then
			on.done = true -- step off before it counts again
			self:use(p.player, self.pads[spot])
			if self.solved then return end
		end
	end
	for player in self.on do if not seen[player] then self.on[player] = nil end end
end

return Dinner
