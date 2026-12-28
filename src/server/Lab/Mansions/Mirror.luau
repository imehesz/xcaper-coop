-- Mansion room 8: by lantern light the mirror half shows where the furniture used to be, the other way around. Put it back.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Lantern = require(script.Parent.Lantern)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local COLS, ROWS = { 6.8, 13.6, 20.4 }, { -9.5, -1.5, 6.5, 14.5 } -- how far from the mirror line; along the room
local SPOTS = #COLS * #ROWS
local STAND = V(0, 0, 3.7) -- where you stand, seen from the furniture
local DWELL = 0.4
local LIGHT = 6.8
local WOOD, OAK, GOLD, GLASS, MINT = RGB(76, 54, 62), RGB(122, 84, 76), RGB(236, 178, 60), RGB(74, 96, 150), RGB(90, 210, 120)

-- The furniture, about 4.5 studs high. d draws with y = 0 on the floor
local DRAW = {
	function(d) -- armchair
		local red, dark = RGB(196, 50, 62), RGB(150, 34, 50)
		d.box(V(3.6, 1.4, 3), V(0, 1.1, 0), dark)
		d.box(V(2.6, 0.7, 2.6), V(0, 2, 0.3), red)
		d.box(V(3.6, 3, 0.9), V(0, 3, -1.2), dark)
		d.box(V(2.6, 2.4, 0.4), V(0, 3.1, -0.7), red)
		for _, x in { -1.6, 1.6 } do d.box(V(0.8, 1.6, 2.8), V(x, 2.1, 0.2), dark) end
	end,
	function(d) -- grandfather clock
		local w = RGB(140, 84, 48)
		d.box(V(2.4, 1.2, 1.8), V(0, 0.6, 0), w)
		d.box(V(1.8, 3, 1.4), V(0, 2.6, 0), w)
		d.box(V(1.1, 2.3, 0.2), V(0, 2.6, 0.7), RGB(52, 32, 34))
		d.disc(0.8, 0.2, V(0, 2, 0.85), GOLD, A(rad(90), 0, 0))
		d.box(V(2.6, 2.2, 1.8), V(0, 5, 0), w)
		d.disc(1.9, 0.2, V(0, 5, 0.95), RGB(255, 246, 220), A(rad(90), 0, 0))
		d.box(V(0.18, 0.8, 0.1), V(0, 5.3, 1.1), RGB(30, 24, 36))
		d.box(V(0.6, 0.18, 0.1), V(0.24, 5, 1.1), RGB(30, 24, 36))
	end,
	function(d) -- coffin
		local lid = RGB(112, 74, 168)
		d.box(V(3, 0.9, 4.6), V(0, 0.5, 0), RGB(70, 44, 108))
		d.box(V(2.6, 0.6, 4.2), V(0, 1.2, 0), lid)
		d.box(V(0.45, 0.2, 2.8), V(0, 1.6, 0), GOLD)
		d.box(V(1.6, 0.2, 0.45), V(0, 1.61, -0.6), GOLD)
	end,
	function(d) -- gramophone
		d.box(V(2.8, 2, 2.8), V(0, 1, 0), RGB(150, 90, 54))
		d.box(V(3.1, 0.4, 3.1), V(0, 2.1, 0), RGB(110, 62, 42))
		d.disc(2.2, 0.2, V(0, 2.4, 0), RGB(28, 24, 34))
		d.disc(0.7, 0.24, V(0, 2.42, 0), RGB(210, 60, 60))
		for i = 0, 5 do d.disc(0.5 + i * 0.5, 0.4, V(0.5 - i * 0.14, 3 + i * 0.32, -0.8 + i * 0.3), i == 5 and RGB(255, 214, 110) or GOLD, A(rad(44), 0, rad(16))) end
		d.disc(2.3, 0.2, V(-0.28, 4.78, 0.84), RGB(150, 84, 30), A(rad(44), 0, rad(16)))
		d.disc(1.1, 0.2, V(-0.3, 4.86, 0.9), RGB(62, 34, 30), A(rad(44), 0, rad(16)))
	end,
	function(d) -- a plant with teeth
		d.disc(2.2, 1.6, V(0, 0.8, 0), RGB(206, 104, 62))
		d.disc(2.6, 0.4, V(0, 1.6, 0), RGB(226, 126, 80))
		d.box(V(0.4, 2, 0.4), V(0, 2.6, 0), RGB(74, 150, 66))
		for _, x in { -1, 1 } do d.ball(V(2.2, 0.4, 1), V(x * 1.1, 2.4, 0.2), RGB(92, 184, 74), A(0, 0, rad(x * 26))) end
		d.ball(V(2.6, 2.3, 2.4), V(0, 4.3, 0.2), RGB(84, 190, 80))
		d.ball(V(2, 0.9, 1), V(0, 4.1, 1), RGB(120, 24, 44))
		for i = -1, 1 do d.ball(V(0.4, 0.6, 0.3), V(i * 0.55, 4.45, 1.36), RGB(255, 252, 240)) end
	end,
	function(d) -- globe
		d.disc(2.4, 0.5, V(0, 0.25, 0), RGB(150, 90, 54))
		d.disc(0.6, 1.4, V(0, 1.1, 0), GOLD)
		d.ball(V(3.4, 3.4, 3.4), V(0, 3.4, 0), RGB(60, 140, 220))
		for _, at in { V(0.7, 4.2, 1.1), V(-1, 3.4, 1.1), V(0.2, 4.8, -0.2), V(0.9, 2.9, 1.2), V(-0.6, 4.6, 0.5) } do d.ball(V(1.5, 1, 0.9), at, RGB(120, 196, 90)) end
		d.disc(4, 0.2, V(0, 3.4, 0), GOLD)
	end,
}
local MANY = #DRAW

local Mirror = {}
Mirror.__index = Mirror

local function place(i) return V(-COLS[(i - 1) % #COLS + 1], 0, ROWS[(i - 1) // #COLS + 1]) end -- spot i on the real side
local function flipped(pos) return pos * V(-1, 1, 1) end

-- Where every piece belongs and where it is now: nothing starts on its own spot.
function Mirror.deal(rng)
	local goals, now = {}, {}
	for i = 1, SPOTS do goals[i], now[i] = i, i end
	rng:Shuffle(goals)
	while true do
		rng:Shuffle(now)
		local fine = true
		for i = 1, MANY do fine = fine and goals[i] ~= now[i] end
		if fine then return goals, now end
	end
end

function Mirror.new(room)
	local self = setmetatable({ room = room, on = {}, spots = {}, things = {}, images = {}, right = 0 }, Mirror)
	local m = room.model
	local goals, starts = Mirror.deal(room.rng)
	m:SetAttribute("Goals", table.concat(goals, ",", 1, MANY)) -- for the test bot

	-- the mirror: a sheet of glass on the right half, in a golden frame
	local long, mid = 33.5, 4.6
	part(m, V(23.4, 0.1, long), room.cf * C(12.4, 0.07, mid), GLASS, nil, { CanCollide = false, Reflectance = 0.12 })
	for k, x in { 4, 12, 18 } do part(m, V(0.5 + k * 0.4, 0.02, long * 0.8), room.cf * C(x, 0.13, mid) * A(0, rad(-32), 0), RGB(120, 146, 200), nil, { CanCollide = false, CastShadow = false, Transparency = 0.55 }) end
	for _, x in { 0, 24.4 } do part(m, V(x == 0 and 1.2 or 0.8, 0.5, long + 1), room.cf * C(x, 0.2, mid), GOLD, nil, Build.SOFT) end
	for _, s in { -1, 1 } do part(m, V(25, 0.5, 0.9), room.cf * C(12.2, 0.2, mid + s * (long / 2 + 0.1)), GOLD, nil, Build.SOFT) end
	for _, s in { -1, 1 } do Build.blob(m, V(2.6, 1.4, 2.6), room.cf * C(0, 0.4, mid + s * long / 2), RGB(255, 214, 110), nil, QUIET) end

	for i = 1, SPOTS do
		local pos = place(i)
		for _, at in { pos, flipped(pos) } do
			local real = at.X < 0
			part(m, V(5, 0.1, 4.6), room.cf * C(at + V(0, 0.1, 0)), real and OAK or RGB(92, 116, 172), nil, Build.SOFT)
			part(m, V(4.5, 0.12, 4.1), room.cf * C(at + V(0, 0.1, 0)), real and RGB(92, 64, 70) or RGB(66, 86, 138), nil, Build.SOFT)
		end
		local pad = room.cf * C(pos + STAND)
		local ring = Build.disc(m, 2.8, 0.12, pad * C(0, 0.1, 0), GOLD, nil, Build.SOFT)
		Build.disc(m, 2.2, 0.14, pad * C(0, 0.1, 0), WOOD, nil, Build.SOFT)
		self.spots[i] = { pos = pos, pad = pos + STAND, ring = ring }
	end

	for n = 1, MANY do
		-- the reflection, only there in the light
		local at = flipped(place(goals[n]))
		local cf = room.cf * C(at + V(0, 0.15, 0))
		local ghostly = Build.model(m, "Image" .. n)
		DRAW[n](Build.pen(ghostly, cf, 1))
		local bits = ghostly:GetChildren()
		for _, o in bits do
			o.Color = o.Color:Lerp(RGB(110, 170, 255), 0.3)
			o.Transparency = 1
		end
		self.images[n] = { pos = at, bits = bits, shown = 0 }
		-- the real thing
		local home = self:pose(starts[n])
		local thing = { home = home, kind = "Furniture", n = n, goal = goals[n], spot = starts[n] }
		thing.root = Build.rigid(m, "Thing" .. n, home, function(p) DRAW[n](Build.pen(p, home * C(0, -2, 0), 1)) end)
		self.things[n] = thing
		self.spots[starts[n]].thing = thing
	end
	self.lantern = Lantern.new(room, V(6.6, 0, -15.6), LIGHT)
	return self
end

function Mirror:pose(i) return self.room.cf * C(place(i) + V(0, 2.15, 0)) end

function Mirror:put(thing, i) -- it stands on spot i now
	local spot = self.spots[i]
	thing.spot, spot.thing = i, thing
	thing.home = self:pose(i)
	thing.root.CFrame = thing.home
	if i ~= thing.goal then return false end
	thing.done = true
	spot.ring.Color = MINT
	self.right += 1
	return true
end

function Mirror:use(player, i) -- somebody stood in front of spot i
	local items, spot = self.room.items, self.spots[i]
	local held, there = items:holding(player), spot.thing
	if there and there.done then return end -- that one stays
	if held and held.kind == "Lantern" then
		if not there then return end
		items:release(player, held.root.CFrame) -- the lantern floats here until somebody wants it
		held = nil
	elseif held and held.kind ~= "Furniture" then
		return
	end
	if not held and not there then return end
	spot.thing = nil
	local good
	if held then
		items:release(player)
		good = self:put(held, i)
	end
	if there then -- up it goes, also when they swap
		there.spot = nil
		items:take(player, there)
	end
	if not held then return end
	if self.right == MANY then
		self.solved = true
		self.lantern:putBack()
		self.room.say("Everything is back in its place! Your ghost is by the door")
		self.room.solve(V(0, 0, -16.8))
	else
		self.room.say(good and `Yes! {self.right} of {MANY} are back` or "That is not where it was", not good and "bonk" or nil)
	end
end

function Mirror:step(now, players)
	for _, image in self.images do
		local shown = math.clamp(image.shown + ((self.solved or self.lantern:lights(image.pos)) and 0.34 or -0.34), 0, 1)
		if shown ~= image.shown then
			image.shown = shown
			for _, o in image.bits do o.Transparency = 1 - shown * 0.88 end
		end
	end
	if self.solved then return end
	for _, thing in self.things do -- somebody left with it: onto the first free spot
		if thing.spot or thing.holder then continue end
		for i, spot in self.spots do
			if not spot.thing and i ~= thing.goal then
				self:put(thing, i)
				break
			end
		end
	end
	self.lantern:offer(players, not self.told and "Shine it into the mirror half!" or nil)
	self.told = self.told or self.lantern.holder ~= nil

	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local at
		for i, spot in self.spots do if (p.pos - spot.pad).Magnitude < 2 then at = i end end
		local on = self.on[p.player]
		if not on or on.at ~= at then
			on = { at = at, since = now }
			self.on[p.player] = on
		end
		if at and not on.done and now - on.since >= DWELL then
			on.done = true -- step off before it counts again
			self:use(p.player, at)
			if self.solved then return end
		end
	end
	for player in self.on do if not seen[player] then self.on[player] = nil end end
end

return Mirror
