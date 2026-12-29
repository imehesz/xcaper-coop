-- Mansion room 1: the lantern shows the ghosts in the paintings. Stand in front of the one that does not fit.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON = Enum.Material.Neon

local PEOPLE, GHOSTS, CELL = 111079860281082, 95150726739124, 340 -- the two 3x3 picture sheets (image ids) and one picture in pixels
local PLAIN, CHEEKY, FIRST_HAT, HATS = 1, 2, 3, 7 -- pictures on the ghost sheet: 1 plain, 2 with its tongue out, 3 to 9 with hats
local ROUNDS = 3
local LIGHT = 7 -- studs around the lantern
local DWELL = 1.3 -- seconds in front of a painting until it counts
local CHEER = 1.8 -- seconds the right one laughs before the next round
local PAD = V(0, 0, 5.4) -- where to stand, seen from the painting
local POST = V(-7.5, 0, -2.5)
local HANG = 7.4 -- as high as a carried lantern, so its circle lies on the floor either way
local WOOD, OAK, GHOST, GOLD = RGB(76, 54, 62), RGB(122, 84, 76), RGB(130, 255, 180), RGB(255, 206, 96)

local Portraits = {}
Portraits.__index = Portraits

local function image(gui, sheet, n)
	local i = Instance.new("ImageLabel")
	i.Size, i.BorderSizePixel, i.BackgroundTransparency = UDim2.fromScale(1, 1), 0, 1
	i.Image, i.ImageRectSize = "rbxassetid://" .. sheet, Vector2.new(CELL, CELL)
	i.ImageRectOffset = Vector2.new((n - 1) % 3, (n - 1) // 3) * CELL
	i.Parent = gui
	return i
end

-- Which ghost is in which painting (nil = none), and which painting does not fit.
function Portraits.deal(rng, round)
	local odd = rng:NextInteger(1, 9)
	local ghosts = {}
	if round == 1 then
		ghosts[odd] = CHEEKY
	elseif round == 2 then
		for i = 1, 9 do ghosts[i] = i == odd and CHEEKY or PLAIN end
	else -- four pairs of hats and one alone
		local hats = {}
		for i = 1, HATS do hats[i] = FIRST_HAT + i - 1 end
		rng:Shuffle(hats)
		local deck = { hats[1], hats[1], hats[2], hats[2], hats[3], hats[3], hats[4], hats[4] }
		rng:Shuffle(deck)
		table.insert(deck, odd, hats[5])
		ghosts = deck
	end
	return ghosts, odd
end

function Portraits.new(room)
	local self = setmetatable({ room = room, paintings = {}, on = {}, round = 1 }, Portraits)
	local m = room.model
	local people = { 1, 2, 3, 4, 5, 6, 7, 8, 9 }
	room.rng:Shuffle(people)
	for i, who in people do
		local pos = V(((i - 1) % 3 - 1) * 15, 0, ((i - 1) // 3 - 1) * 13 + 4)
		local foot = room.cf * C(pos)
		local cf = foot * C(0, 3.6, 0) * A(rad(-46), 0, 0) -- leaning back, to be seen from above
		for _, s in { -1, 1 } do
			part(m, V(0.6, 7.6, 0.6), foot * C(s * 2.6, 3.4, -0.9) * A(rad(-46), 0, 0), WOOD, nil, Build.SOFT)
			part(m, V(0.6, 6, 0.6), foot * C(s * 2.6, 2.6, -2.6) * A(rad(16), 0, 0), WOOD, nil, Build.SOFT)
		end
		part(m, V(7.4, 0.7, 1.4), cf * C(0, -4.2, 0.3), OAK, nil, Build.SOFT)
		Props.face(m, "Frame", V(0.7, 8, 8.6), cf)
		part(m, V(7.6, 9, 4.6), foot * C(0, 4.5, -0.6), WOOD, nil, { Transparency = 1 }) -- nobody walks through a painting
		local canvas = part(m, V(6.2, 6.2, 0.1), cf * C(0, 0, 0.32), RGB(40, 24, 50), nil, { CanCollide = false, CastShadow = false, Name = "Canvas" .. i })
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 0
		local face = image(g, PEOPLE, who)
		face.ImageColor3 = RGB(200, 186, 214)
		local ghost = image(g, GHOSTS, PLAIN)
		ghost.ImageTransparency, ghost.ZIndex = 1, 2
		g.Parent = canvas
		local at = room.cf * C(pos + PAD)
		local ring = Build.disc(m, 5.2, 0.1, at * C(0, 0.08, 0), OAK, nil, Build.SOFT)
		Build.disc(m, 4.5, 0.12, at * C(0, 0.09, 0), WOOD, nil, Build.SOFT)
		local fill = Build.disc(m, 0.1, 0.14, at * C(0, 0.1, 0), GOLD, NEON, { CanCollide = false, Transparency = 1 })
		self.paintings[i] = { pos = pos, pad = pos + PAD, canvas = canvas, ghost = ghost, ring = ring, fill = fill, shown = 0 }
	end

	-- the lantern on its post
	local post = room.cf * C(POST)
	Build.disc(m, 3, 0.5, post * C(-1.9, 0.25, 0), WOOD, nil, Build.SOFT)
	Build.disc(m, 0.7, 10.2, post * C(-1.9, 5.1, 0), OAK, nil, Build.SOFT)
	part(m, V(2.6, 0.5, 0.5), post * C(-0.8, 9.9, 0), OAK, nil, Build.SOFT)
	part(m, V(0.2, 0.9, 0.2), post * C(0, 9.4, 0), WOOD, nil, Build.SOFT)
	local home = post * C(0, HANG, 0)
	local root = Build.rigid(m, "Lantern", home, function(p)
		Props.face(p, "Lantern", 3.6, home)
		part(p, V(1.3, 1.5, 1.3), home * C(0, -0.35, 0), GHOST, NEON, { Transparency = 0.3 })
		Build.disc(p, LIGHT * 2, 0.06, home * C(0, 0.14 - HANG, 0), GHOST, NEON, { Transparency = 0.8, CastShadow = false })
		Build.light(p, GHOST, 17, 2.2)
	end)
	self.lantern = { root = root, home = home, kind = "Lantern" }
	self:start()
	return self
end

function Portraits:start()
	local ghosts, odd = Portraits.deal(self.room.rng, self.round)
	self.odd = odd
	self.room.model:SetAttribute("Odd", odd) -- for the test bot
	for i, p in self.paintings do
		p.kind, p.shown = ghosts[i], 0
		p.ghost.ImageTransparency = 1
		if p.kind then p.ghost.ImageRectOffset = Vector2.new((p.kind - 1) % 3, (p.kind - 1) // 3) * CELL end
	end
end

function Portraits:pick(i, now)
	if i ~= self.odd then
		self:start()
		self.room.say("Not that one! The ghosts swapped places", "bonk")
		return
	end
	local p = self.paintings[i]
	p.ring.Color, p.ring.Material = GHOST, NEON
	if self.round < ROUNDS then
		self.nextAt = now + CHEER
		self.room.say(`Found it! {self.round} of {ROUNDS}`, "giggle")
		return
	end
	self.solved = true
	self.room.say("You found them all! Your ghost is by the door")
	if self.lantern.holder then self.room.items:release(self.lantern.holder) end -- you need your hands for the ghost
	Build.disc(self.room.model, 7, 0.12, self.room.cf * C(0, 0.12, -19.5), RGB(52, 30, 70), nil, Build.SOFT)
	self.room.solve(V(0, 0, -18.2))
end

function Portraits:step(now, players)
	-- ghosts come out in the light. The one that was found stays
	local light = self.room.cf:PointToObjectSpace(self.lantern.root.Position) * V(1, 0, 1)
	for i, p in self.paintings do
		local lit = p.kind and ((p.pos - light).Magnitude < LIGHT or i == self.odd and (self.nextAt or self.solved))
		local shown = math.clamp(p.shown + (lit and 0.34 or -0.34), 0, 1)
		if shown ~= p.shown then
			p.shown, p.ghost.ImageTransparency = shown, 1 - shown
		end
	end
	if self.solved then return end

	if not self.lantern.holder then
		for _, p in players do
			if (p.pos - POST).Magnitude < 3.4 and self.room.items:take(p.player, self.lantern) then
				self.room.say("Look at the paintings in the green light!")
				break
			end
		end
	end

	if self.nextAt then
		if now < self.nextAt then return end
		self.nextAt = nil
		self.round += 1
		for _, p in self.paintings do p.ring.Color, p.ring.Material = OAK, Enum.Material.SmoothPlastic end
		self:start()
	end

	local seen, waiting = {}, {}
	for _, p in players do
		seen[p.player] = true
		local spot
		for i, painting in self.paintings do
			if (p.pos - painting.pad).Magnitude < 2.6 then spot = i end
		end
		local on = self.on[p.player]
		if not on or on.spot ~= spot then
			on = { spot = spot, at = now }
			self.on[p.player] = on
		end
		if spot and not on.done then
			waiting[spot] = math.max(waiting[spot] or 0, math.min(1, (now - on.at) / DWELL))
			if now - on.at >= DWELL then
				on.done = true -- one try per visit: step off before trying again
				self:pick(spot, now)
				break
			end
		end
	end
	for player in self.on do
		if not seen[player] then self.on[player] = nil end
	end
	for i, p in self.paintings do -- the pads fill up while you wait
		local size = (waiting[i] or 0) * 4.5
		p.fill.Transparency = size > 0 and 0.2 or 1
		p.fill.Size = V(0.14, math.max(0.1, size), math.max(0.1, size))
	end
end

return Portraits
