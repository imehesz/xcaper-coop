-- Mansion room 7: turn the piles of junk until their shadows make a picture. In the second picture two pairs are roped: the left one turns the right one too.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local MANY, TURNS = 5, 4 -- piles, and how many ways each can point
local ROUNDS = 2
local ROPED = { [1] = true, [3] = true } -- in the second picture these also turn the next pile
local SHEET, WIDE, HIGH = V(0, 0, 11), 36, 22 -- the middle of the sheet on the floor, and its size
local PILE, PAD = V(9.2, 0, -9), V(0, 0, 5) -- steps between the piles and their row; where you stand
local FIRST, AGAIN = 0.35, 0.75 -- seconds until a pile turns, and until it turns again
local CHEER = 2.6
local WOOD, OAK, GOLD, ROPE = RGB(76, 54, 62), RGB(122, 84, 76), RGB(226, 168, 64), RGB(214, 178, 120)
local CLOTH, TRACE, SHADOW, MINT = RGB(226, 220, 236), RGB(178, 168, 204), RGB(38, 28, 58), RGB(90, 210, 120)

-- The pictures: five pieces each. x to the right, y up, seen from the middle of the sheet; the shapes seen from the middle of the piece.
-- o = circle (x, y, size), b = box (x, y, w, h, turn), t = triangle (x, y, w, h, turn), and with hole = true a bright spot
local function o(x, y, d, hole) return { "o", x, y, d, d, 0, hole = hole } end
local function b(x, y, w, h, turn, hole) return { "b", x, y, w, h, turn or 0, hole = hole } end
local function t(x, y, w, h, turn, hole) return { "t", x, y, w, h, turn or 0, hole = hole } end
local PICTURES = {
	{
		name = "a cat and a mouse",
		{ at = V(-12.5, -5.5, 0), o(0, 0, 3.6), t(-2.2, -0.3, 2.6, 2.4, 90), o(-0.6, 1.9, 1.8), b(3, -1, 3.4, 0.6) },
		{ at = V(-4.5, 4.2, 0), o(0, 0, 6), t(-1.9, 3.1, 2.6, 2.8, 14), t(1.9, 3.1, 2.6, 2.8, -14), t(-1.3, 0.4, 1.3, 1, 180, true), t(1.3, 0.4, 1.3, 1, 180, true) },
		{ at = V(-5.2, -4.2, 0), b(0.4, 0.3, 2, 6), o(-0.5, -2.7, 2.3), b(1.2, 2.6, 3.4, 2.2) },
		{ at = V(1.6, -3.4, 0), o(-1, 1, 6.6), o(1.8, -0.8, 6.4), b(0.4, -3.2, 8, 1.6) },
		{ at = V(11.5, -2.6, 0), b(-2.4, -4, 5.4, 1.5), b(0.6, -1.2, 1.5, 6.6), o(-0.3, 2.2, 2.6), o(-1.5, 2.8, 1.8) },
	},
	{
		name = "a haunted house",
		{ at = V(-9.5, -2, 0), b(0, -1, 4.2, 9), t(0, 5, 5.8, 3.4), b(0, 1, 1.4, 1.8, 0, true) },
		{ at = V(-1, 4.2, 0), t(0, 0, 11, 5), b(3, 1.6, 1.5, 3.4), o(3.6, 4, 1.7) },
		{ at = V(-1, -3, 0), b(0, 0, 10, 8.4), b(-2.7, 1.4, 1.9, 2, 0, true), b(2.7, 1.4, 1.9, 2, 0, true), b(0, -2.6, 2.2, 3.2, 0, true), b(0, -4.5, 4.4, 0.8), b(0, -5.2, 6, 0.8) },
		{ at = V(9.5, 6, 0), o(0, 0, 2.2), t(-0.7, 1.8, 1.2, 2.4), t(0.7, 1.8, 1.2, 2.4), t(-2.6, 0, 2.2, 3.8, 90), t(2.6, 0, 2.2, 3.8, -90), t(0, -1.6, 1.2, 1.4, 180) },
		{ at = V(11, -3.2, 0), b(0, -2, 1.3, 6.4), b(1.4, 1.8, 0.8, 4.4, -40), b(-1.4, 1.4, 0.8, 4.4, 40), b(0, 2.6, 0.7, 4), b(2.6, 0.6, 0.6, 2.6, -70) },
	},
	{
		name = "a witch on her broom",
		{ at = V(-7.6, -3.6, 0), b(1.2, 0, 9, 1), o(-3.4, 0, 1.7), b(3.6, -1.6, 1, 3), b(2.9, -2.8, 2.2, 1) },
		{ at = V(-3.4, 2.4, 0), o(0, 0, 4.2), t(-2.6, -0.3, 1.4, 2.6, 90), o(-0.7, 0.5, 0.9, true), t(0.4, -2.4, 1.6, 1.4, 180) },
		{ at = V(-2.6, 6.6, 0), b(0, -1.7, 7, 0.9), t(0.3, 0.6, 4, 4.4), t(1.5, 2.4, 1.2, 2.6, -70) },
		{ at = V(0.8, -1.6, 0), t(0.4, 0.6, 7, 6.6), b(-2.2, 0.8, 4, 1.2, 24), t(4, -0.8, 3, 4.4, -112) },
		{ at = V(10.2, -3.6, 0), b(-3, 0, 5, 1), b(-0.4, 0, 0.9, 2.6), t(1.6, 0, 5.2, 4, 90), b(3.6, 1.2, 1.4, 0.7), b(3.8, -1.2, 1.6, 0.7) },
	},
}

local Attic = {}
Attic.__index = Attic

---------------------------------------------------------------- the rules, without anything you can see

function Attic.moves(round, i) -- which piles turn when you stand at pile i
	return round == 2 and ROPED[i] and { i, i + 1 } or { i }
end

-- How the piles point at the start: 0 = right, 1 to 3 = quarter turns to the left. Made by turning them back from the solved picture.
function Attic.deal(rng, round)
	while true do
		local way, wrong = {}, 0
		for i = 1, MANY do way[i] = 0 end
		for i = 1, MANY do
			local back = rng:NextInteger(1, TURNS - 1)
			for _, k in Attic.moves(round, i) do way[k] = (way[k] + back) % TURNS end
		end
		for i = 1, MANY do if way[i] ~= 0 then wrong += 1 end end
		if wrong >= 4 then return way end
	end
end

---------------------------------------------------------------- the piles

local JUNK = {
	function(d) -- a chair on a box
		d.box(V(3, 1.6, 2.6), V(0, 0.8, 0), RGB(168, 126, 80))
		d.box(V(0.3, 1.62, 2.62), V(0, 0.82, 0), RGB(206, 178, 130))
		d.box(V(2, 0.35, 2), V(0, 3, 0.2), RGB(136, 74, 58))
		d.box(V(2, 2.4, 0.35), V(0, 4.2, -0.8), RGB(136, 74, 58))
		for _, x in { -0.8, 0.8 } do for _, z in { -0.6, 1 } do d.box(V(0.3, 1.4, 0.3), V(x, 2.3, z), RGB(108, 58, 48)) end end
	end,
	function(d) -- an umbrella and boots
		d.box(V(2.4, 1.4, 2.4), V(-0.6, 0.7, -0.4), RGB(92, 104, 132))
		for i = 0, 3 do d.disc(3.8 - i * 1.1, 0.35, V(0.3, 3.9 + i * 0.32, 0), i % 2 == 0 and RGB(200, 60, 80) or RGB(236, 210, 190), A(0, 0, rad(-16))) end
		d.box(V(0.22, 3.4, 0.22), V(-0.1, 2.6, 0), RGB(230, 200, 130), A(0, 0, rad(-16)))
		for _, x in { 0.9, 2 } do
			d.disc(0.9, 1.6, V(x, 0.9, 1), RGB(84, 150, 90))
			d.ball(V(1, 0.8, 1.6), V(x, 0.4, 1.4), RGB(84, 150, 90))
		end
	end,
	function(d) -- books and a globe
		for i, c in { RGB(170, 52, 62), RGB(52, 120, 128), RGB(196, 128, 56) } do d.box(V(3 - i * 0.2, 0.6, 2.2), V(0, i * 0.6 - 0.3, 0), c, A(0, i * 0.5, 0)) end
		d.disc(1.4, 0.3, V(0, 2, 0), GOLD)
		d.ball(V(2.4, 2.4, 2.4), V(0, 3.4, 0), RGB(70, 140, 210))
		for _, at in { V(0.5, 3.9, 0.9), V(-0.8, 3.2, 0.7), V(0.1, 4.3, -0.4) } do d.ball(V(1.1, 0.8, 0.8), at, RGB(110, 180, 90)) end
	end,
	function(d) -- a teapot on a trunk
		d.box(V(3.4, 1.8, 2.2), V(0, 0.9, 0), RGB(112, 70, 54))
		for _, x in { -1.1, 1.1 } do d.box(V(0.4, 1.9, 2.3), V(x, 0.92, 0), GOLD) end
		d.ball(V(2.2, 1.8, 2.2), V(0, 2.7, 0), RGB(236, 236, 246))
		d.ball(V(0.6, 0.6, 0.6), V(0, 3.7, 0), RGB(90, 130, 210))
		d.box(V(1.5, 0.45, 0.45), V(1.4, 3, 0), RGB(236, 236, 246), A(0, 0, rad(38)))
		d.disc(1.3, 0.3, V(-1.3, 2.8, 0), RGB(90, 130, 210), A(rad(90), 0, 0))
	end,
	function(d) -- a birdcage and a hat
		d.box(V(2.6, 1.2, 2.6), V(0, 0.6, 0), RGB(150, 112, 160))
		d.disc(2.3, 0.3, V(0, 1.4, 0), GOLD)
		for i = 0, 7 do d.box(V(0.14, 2.2, 0.14), V(math.sin(i * math.pi / 4) * 1, 2.6, math.cos(i * math.pi / 4) * 1), GOLD) end
		d.ball(V(2.3, 1.2, 2.3), V(0, 3.8, 0), GOLD)
		d.ball(V(0.8, 0.9, 0.8), V(0, 2.2, 0), RGB(90, 200, 230))
		d.disc(1.9, 0.2, V(1.7, 0.2, 1.7), RGB(40, 40, 52))
		d.disc(1.2, 1, V(1.7, 0.7, 1.7), RGB(40, 40, 52))
	end,
}

function Attic:draw(p, cf, shape, y, color, bright) -- one flat shape on the sheet. cf: the middle of its piece
	local at = cf * C(shape[2], y + (shape.hole and 0.03 or 0), -shape[3]) * A(0, rad(shape[6]), 0)
	local c = shape.hole and bright or color
	if shape[1] == "o" then
		Build.disc(p, shape[4], 0.04, at, c, nil, QUIET)
	elseif shape[1] == "b" then
		part(p, V(shape[4], 0.04, shape[5]), at, c, nil, QUIET)
	else
		Build.triangle(p, shape[4], shape[5], 0.04, at * A(rad(-90), 0, 0), c, nil, QUIET)
	end
end

function Attic.new(room)
	local self = setmetatable({ room = room, on = {}, piles = {}, round = 1 }, Attic)
	local m = room.model
	self.pictures = { 1, 2, 3 }
	room.rng:Shuffle(self.pictures)

	part(m, V(WIDE + 1, 0.1, HIGH + 1), room.cf * C(SHEET + V(0, 0.07, 0)), OAK, nil, Build.SOFT)
	part(m, V(WIDE, 0.12, HIGH), room.cf * C(SHEET + V(0, 0.07, 0)), CLOTH, nil, Build.SOFT)
	Build.light(part(m, V(1, 1, 1), room.cf * C(SHEET + V(0, 9, -3)), CLOTH, nil, Build.GHOST), RGB(170, 200, 255), 24, 0.7)

	for i = 1, MANY do
		local pos = V((i - (MANY + 1) / 2) * PILE.X, 0, PILE.Z)
		local foot = room.cf * C(pos)
		Build.disc(m, 6.4, 0.5, foot * C(0, 0.25, 0), WOOD)
		Build.disc(m, 5, 12, foot * C(0, 6, 0), WOOD, nil, { Transparency = 1 })
		local home = foot * C(0, 0.5, 0)
		local root = Build.rigid(m, "Pile" .. i, home, function(p)
			Build.disc(p, 5.8, 0.4, home * C(0, 0.2, 0), OAK)
			for k = 0, 3 do Build.blob(p, V(0.6, 0.4, 0.6), home * A(0, k * math.pi / 2, 0) * C(0, 0.4, 2.5), GOLD) end
			JUNK[i](Build.pen(p, home * C(0, 0.4, 0), 1))
		end)
		local pad = room.cf * C(pos + PAD)
		local ring = Build.disc(m, 4.6, 0.1, pad * C(0, 0.1, 0), GOLD, nil, Build.SOFT)
		Build.disc(m, 3.8, 0.12, pad * C(0, 0.1, 0), WOOD, nil, Build.SOFT)
		for k = 0, 2 do Build.triangle(m, 1.1, 0.8, 0.05, pad * A(0, k * math.pi * 2 / 3, 0) * C(1.05, 0.18, 0) * A(rad(-90), 0, 0), GOLD, nil, QUIET) end
		self.piles[i] = { pos = pos, pad = pos + PAD, home = home, root = root, ring = ring, angle = 0, spin = 0 }
	end
	self:start()
	return self
end

function Attic:start()
	if self.stuff then self.stuff:Destroy() end
	local m = Build.model(self.room.model, "Picture")
	self.stuff, self.picture = m, PICTURES[self.pictures[self.round]]
	self.way = Attic.deal(self.room.rng, self.round)
	for i, piece in self.picture do
		if type(piece) ~= "table" then continue end
		local pile = self.piles[i]
		local cf = self.room.cf * C(SHEET + V(piece.at.X, 0, -piece.at.Y))
		for _, shape in piece do if type(shape) == "table" then self:draw(m, cf, shape, 0.16, TRACE, CLOTH) end end
		pile.flat = cf
		pile.angle = self.way[i] * 90
		local turned = cf * A(0, rad(pile.angle), 0) -- built turned: outside the world a moved root leaves its parts behind
		pile.shadow = Build.rigid(m, "Shadow" .. i, turned, function(p)
			for _, shape in piece do if type(shape) == "table" then self:draw(p, turned, shape, 0.24 + i * 0.012, SHADOW, CLOTH) end end
		end)
	end
	if self.round == 2 then -- ropes: this one also turns the next
		for i in ROPED do
			local a, z = self.piles[i].pos, self.piles[i + 1].pos
			for _, s in { -1, 1 } do part(m, V(PILE.X - 5.6, 0.3, 0.3), self.room.cf * C((a + z) / 2 + V(0, 0.75, s * 0.9)), ROPE, nil, QUIET) end
			Build.triangle(m, 1.8, 1.3, 0.2, self.room.cf * C((a + z) / 2 + V(0, 0.8, 0)) * A(0, rad(-90), 0) * A(rad(-90), 0, 0), ROPE, nil, QUIET)
		end
	end
	self:tell()
end

function Attic:tell()
	for i, pile in self.piles do pile.ring.Color = self.way[i] == 0 and MINT or GOLD end -- green = this one fits
	self.room.model:SetAttribute("Ways", table.concat(self.way, ",")) -- for the test bot
end

function Attic:turn(i, now)
	for _, k in Attic.moves(self.round, i) do
		local pile = self.piles[k]
		self.way[k] = (self.way[k] - 1) % TURNS
		pile.angle -= 90
		pile.spin -= 90
		local how = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		TweenService:Create(pile.shadow, how, { CFrame = pile.flat * A(0, rad(pile.angle), 0) }):Play()
		TweenService:Create(pile.root, how, { CFrame = pile.home * A(0, rad(pile.spin), 0) }):Play()
	end
	self:tell()
	for k = 1, MANY do if self.way[k] ~= 0 then return self.room.say(nil) end end
	if self.round < ROUNDS then
		self.nextAt = now + CHEER
		self.room.say(`It is {self.picture.name}! One more picture`, "key")
		return
	end
	self.solved = true
	self.room.say(`It is {self.picture.name}! Your ghost is by the door`)
	self.room.solve(V(0, 0, -16.5))
end

function Attic:step(now, players)
	if self.solved then return end
	if self.nextAt then
		if now < self.nextAt then return end
		self.nextAt = nil
		self.round += 1
		table.clear(self.on)
		self:start()
		self.room.say("A rope turns the next pile too! Do the left one first")
		return
	end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local at
		for i, pile in self.piles do if (p.pos - pile.pad).Magnitude < 2.5 then at = i end end
		local on = self.on[p.player]
		if not on or on.at ~= at then
			on = { at = at, nextAt = now + FIRST }
			self.on[p.player] = on
		end
		if at and now >= on.nextAt then
			on.nextAt = now + AGAIN
			self:turn(at, now)
			if self.way[at] == 0 then on.nextAt = math.huge end -- it fits: step off before it turns again
			if self.solved or self.nextAt then return end
		end
	end
	for player in self.on do if not seen[player] then self.on[player] = nil end end
end

return Attic
