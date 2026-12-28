-- Builds one team's haunted mansion: the entrance hall, the graveyard outside, and the room shells.
local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Build = require(Shared.Build)
local Shell = require(script.Parent.Shell)
local Props = require(script.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part, text, model = Build.part, Build.text, Build.model
local NEON = Enum.Material.Neon
local ROOMS = Config.Escapes.HauntedMansion.Rooms
local PLUM, VIOLET = RGB(74, 44, 98), RGB(98, 60, 126) -- the wallpaper stripes
local WOOD, OAK, DARK = RGB(76, 54, 62), RGB(106, 78, 78), RGB(42, 28, 44)
local GOLD, WINE, CREAM = RGB(226, 168, 64), RGB(122, 34, 64), RGB(250, 232, 200)
local GHOST, FIRE = RGB(130, 255, 180), RGB(255, 186, 110)
local QUIET = { CanCollide = false, CastShadow = false }

local Mansion = {}
Mansion.HALL = V(110, 40, 112)
Mansion.KEYHOLE = V(27, 10, -54.6) -- the middle of the nine picture frames, seen from the middle of the hall
Mansion.ROOM = 50
local HW, HH, HD = Mansion.HALL.X / 2, Mansion.HALL.Y, Mansion.HALL.Z / 2
local DOOR = 9 -- half as wide as the front door

local function flat(r, g, b) return RGB(r * 0.62, g * 0.62, b * 0.62) end -- neon comes out much brighter than its color
local MOON = flat(134, 176, 226)

local function slot(n) -- frame n, looking out of the wall
	return C(Mansion.KEYHOLE + V(((n - 1) % 3 - 1) * 5.4, (1 - math.floor((n - 1) / 3)) * 6.3, -0.9))
end

local function portal(n, at) -- doorway n: 1-4 on the left wall, 5-9 on the right
	return n <= 4 and at * C(-HW, 0, 36 - (n - 1) * 24) * A(0, rad(90), 0) or at * C(HW, 0, -42 + (n - 5) * 21) * A(0, rad(-90), 0)
end

-- A wall with striped wallpaper from x0,y0 to x1,y1. +Z of cf looks at the players.
local function wallpaper(m, cf, x0, x1, y0, y1, stripe)
	part(m, V(x1 - x0, y1 - y0, 3), cf * C((x0 + x1) / 2, (y0 + y1) / 2, -1.6), PLUM)
	for i = math.floor(x0 / stripe / 2), math.ceil(x1 / stripe / 2) do -- counted from the middle, so pieces of one wall match
		local a, b = math.max(x0, (i * 2 - 0.5) * stripe), math.min(x1, (i * 2 + 0.5) * stripe)
		if b - a > 0.05 then part(m, V(b - a, y1 - y0, 0.1), cf * C((a + b) / 2, (y0 + y1) / 2, -0.06), VIOLET, nil, QUIET) end
	end
end

-- Wood panels along the foot of a wall.
local function panels(m, cf, x0, x1, h, wide)
	if x1 - x0 < 1 then return end
	local mid = (x0 + x1) / 2
	part(m, V(x1 - x0, h, 0.4), cf * C(mid, h / 2, 0), WOOD, nil, QUIET)
	part(m, V(x1 - x0, h * 0.1, 1), cf * C(mid, h, 0.2), OAK, nil, QUIET)
	part(m, V(x1 - x0, h * 0.14, 0.9), cf * C(mid, h * 0.07, 0.15), OAK, nil, QUIET)
	local count = math.max(1, math.round((x1 - x0) / wide))
	local step = (x1 - x0) / count
	for i = 1, count do
		part(m, V(step * 0.7, h * 0.6, 0.3), cf * C(x0 + (i - 0.5) * step, h * 0.54, 0.16), OAK:Lerp(WOOD, 0.4), nil, QUIET)
		part(m, V(step * 0.5, h * 0.42, 0.3), cf * C(x0 + (i - 0.5) * step, h * 0.54, 0.24), OAK, nil, QUIET)
	end
end

-- cf: middle of the foot, +Z into the room. Round on top.
local function window(m, cf, w, h)
	part(m, V(w + 1.4, h, 0.7), cf * C(0, h / 2, 0), OAK, nil, QUIET)
	Build.wheel(m, w + 1.4, 0.7, cf * C(0, h, 0), OAK, nil, QUIET)
	part(m, V(w, h, 0.5), cf * C(0, h / 2, 0.2), MOON, NEON, QUIET)
	Build.wheel(m, w, 0.5, cf * C(0, h, 0.2), MOON, NEON, QUIET)
	part(m, V(0.35, h + w / 2, 0.3), cf * C(0, (h + w / 2) / 2, 0.55), WOOD, nil, QUIET)
	for i = 1, 3 do part(m, V(w, 0.35, 0.3), cf * C(0, h * i / 3, 0.56), WOOD, nil, QUIET) end
	part(m, V(w + 2.6, 0.7, 1.7), cf * C(0, 0, 0.5), OAK, nil, QUIET)
end

local function flame(m, cf, size) -- cf: on the wick. The client makes it flicker
	Build.blob(m, V(0.62, 1.25, 0.62) * size, cf * C(0, 0.5 * size, 0), RGB(255, 142, 40), NEON, { Transparency = 0.25, CanCollide = false, CastShadow = false, Name = "Flame" })
	Build.blob(m, V(0.34, 0.75, 0.34) * size, cf * C(0, 0.4 * size, 0), RGB(255, 226, 130), NEON, QUIET)
end

local function candle(m, cf, h, wide)
	Build.disc(m, wide, h, cf * C(0, h / 2, 0), CREAM, nil, QUIET)
	flame(m, cf * C(0, h, 0), wide * 1.2)
end

local function sconce(m, cf, range) -- cf: on the wall, +Z away from it
	Props.face(m, "Sconce", 3.6, cf * C(0, 0, Mansion.SCONCE.Out))
	for _, s in { -1, 1 } do flame(m, cf * C(s * Mansion.SCONCE.X, Mansion.SCONCE.Y, Mansion.SCONCE.Z), 1.3) end
	Build.light(part(m, V(1, 1, 1), cf * C(0, 3.5, 3), FIRE, nil, Build.GHOST), FIRE, range or 26, 0.45)
end
Mansion.SCONCE = { Out = 0.9, X = 1.62, Y = 1.7, Z = 0.9 } -- where the flames sit on the model

-- A cobweb in an upper corner. cf: the corner, +Z into the room. side 1 = grows to the right, -1 = to the left.
local function cobweb(m, cf, side, size)
	local function at(angle, r) return V(math.cos(rad(angle)) * r * side, -math.sin(rad(angle)) * r, 0) end
	local function thread(a, b)
		local d = b - a
		part(m, V(d.Magnitude, 0.12, 0.05), cf * C((a + b) / 2) * A(0, 0, math.atan2(d.Y, d.X)), RGB(214, 206, 228), nil, { CanCollide = false, CastShadow = false, Transparency = 0.35 })
	end
	local angles = { 3, 31, 59, 87 }
	for i, angle in angles do
		thread(V(0, 0, 0), at(angle, size * (i % 2 == 0 and 1 or 0.86)))
		if angles[i + 1] then
			for _, r in { 0.3, 0.55, 0.8 } do thread(at(angle, r * size), at(angles[i + 1], r * size)) end
		end
	end
end

-- Doorway surround of carved wood on top of the plain one.
local function surround(d, cf)
	for _, s in { -1, 1 } do
		part(d, V(2.2, 13.6, 2.8), cf * C(s * 5.9, 6.8, 0.4) * A(0, 0, rad(s * 0.8)), OAK)
		part(d, V(3, 1.4, 3.4), cf * C(s * 5.9, 0.7, 0.5), WOOD)
	end
	part(d, V(15, 1.8, 3.4), cf * C(0, 14.2, 0.5) * A(0, 0, rad(-1)), OAK)
	Build.triangle(d, 13, 2.6, 2.4, cf * C(0, 16.3, 0.4) * A(0, 0, rad(-1)), WOOD)
	Build.blob(d, V(1.5, 1.5, 0.8), cf * C(0, 16, 1.7), GOLD)
end

local function dim(d) -- the doorways light up less than in the lab: there are candles everywhere already
	for _, l in d:GetDescendants() do if l:IsA("PointLight") then l.Brightness = 0.22 end end
end

local function gradient(m, w, h, cf, colors) -- a painted sky, on the +Z side
	local p = part(m, V(w, h, 0.4), cf, colors[1], nil, QUIET)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 1, 0, 2000
	local f = Instance.new("Frame")
	f.Size, f.BorderSizePixel, f.BackgroundColor3 = UDim2.fromScale(1, 1), 0, Color3.new(1, 1, 1)
	local s, keys = Instance.new("UIGradient"), {}
	for i, c in colors do keys[i] = ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c) end
	s.Color, s.Rotation, s.Parent = ColorSequence.new(keys), 90, f
	f.Parent, g.Parent = g, p
end

-- No neon in this house: a doorway is a dark hole with colored mist creeping out. glow: how much color there is in the dark.
local function haunt(d, cf, color, glow)
	for _, p in d:GetChildren() do if p.Name == "Edge" or p.Name == "Sheet" then p:Destroy() end end
	local night = RGB(10, 6, 20)
	gradient(d, 9.2, 12.4, cf * C(0, 6.2, 0.3), { night, night, night:Lerp(color, glow * 0.45), night:Lerp(color, glow) })
	local mist = Instance.new("ParticleEmitter")
	mist.Texture, mist.Color, mist.LightEmission, mist.LightInfluence = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(color:Lerp(RGB(190, 190, 220), 0.35)), 0.25, 0
	mist.Rate, mist.Lifetime, mist.Speed, mist.EmissionDirection = 7, NumberRange.new(2.5, 4), NumberRange.new(0.8, 2), Enum.NormalId.Back
	mist.SpreadAngle, mist.Rotation, mist.RotSpeed = Vector2.new(12, 30), NumberRange.new(0, 360), NumberRange.new(-14, 14)
	mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 4.4) })
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.74), NumberSequenceKeypoint.new(1, 1) })
	mist.Name = "Mist"
	mist.Parent = part(d, V(8, 1.4, 0.4), cf * C(0, 0.9, 1), color, nil, Build.GHOST)
end

-- Two wooden doors standing open. The client shuts them when the ghost of the room is home.
local function leaves(d, cf)
	for _, s in { -1, 1 } do
		local leaf = model(d, s == -1 and "LeafL" or "LeafR")
		local hinge = cf * C(s * 4.7, 0, 1.9) * A(0, rad(s * Mansion.AJAR), 0)
		local mid = hinge * C(-s * 2.32, 6.1, 0)
		part(leaf, V(4.6, 12, 0.5), mid, RGB(84, 54, 60), nil, QUIET)
		for _, y in { -3.1, 2.6 } do
			for _, z in { -0.26, 0.26 } do part(leaf, V(3.2, y > 0 and 5.4 or 4.2, 0.1), mid * C(0, y, z), DARK, nil, QUIET) end
			part(leaf, V(1.5, 0.5, 0.7), mid * C(s * 1.5, y * 1.6, 0), GOLD, nil, QUIET)
		end
		Build.blob(leaf, V(0.7, 0.7, 1.5), mid * C(-s * 1.8, -0.4, 0), GOLD, nil, QUIET)
		leaf.WorldPivot = hinge
	end
end
Mansion.AJAR = 100 -- degrees

local function eyes(d, cf) -- somebody in there. The client opens and shuts them
	local m = model(d, "Eyes")
	for _, s in { -1, 1 } do
		Build.blob(m, V(0.75, 0.95, 0.2), cf * C(s * 0.62, 7, 0.62), flat(255, 232, 130), NEON, { Transparency = 1, CanCollide = false, CastShadow = false })
		Build.blob(m, V(0.26, 0.55, 0.2), cf * C(s * 0.62, 7, 0.7), RGB(20, 12, 24), nil, { Transparency = 1, CanCollide = false, CastShadow = false })
	end
	m.WorldPivot = cf * C(0, 7, 0.62)
end

local function grave(m, cf, h, color)
	part(m, V(h * 0.72, h * 0.7, 1), cf * C(0, h * 0.35, 0), color)
	Build.wheel(m, h * 0.72, 1, cf * C(0, h * 0.7, 0), color)
	for i, w in { 0.4, 0.26 } do part(m, V(h * w, 0.24, 0.1), cf * C(0, h * (0.78 - i * 0.16), 0.52), color:Lerp(DARK, 0.5), nil, QUIET) end
	Build.blob(m, V(h, 0.9, 2.6), cf * C(0, 0, 1), RGB(62, 92, 84), nil, QUIET)
end

local function deadTree(m, cf, h)
	local bark = RGB(52, 38, 62)
	local at = cf
	for i = 0, 4 do
		Build.disc(m, 2.2 - i * 0.36, h / 5 + 0.5, at * C(0, h / 10, 0), bark, nil, QUIET)
		at *= C(0, h / 5, 0) * A(rad(i % 2 == 0 and 7 or -5), 0, rad(i % 2 == 0 and -13 or 15))
		if i >= 1 then
			local branch = at * A(0, i * 2.3, 0) * A(0, 0, rad(-58))
			Build.disc(m, 0.75, h * 0.34, branch * C(0, h * 0.17, 0), bark, nil, QUIET)
			Build.disc(m, 0.45, h * 0.2, branch * C(0, h * 0.32, 0) * A(0, 0, rad(46)) * C(0, h * 0.1, 0), bark, nil, QUIET)
		end
	end
end

local function outside(m, at) -- the graveyard at night. Partly neon, so the dark light of the hall does not reach it
	local out = model(m, "Outside")
	local sky = { RGB(22, 20, 66), RGB(46, 40, 110), RGB(98, 72, 160), RGB(150, 110, 190) }
	gradient(out, 520, 220, at * C(0, 85, -HD - 230), sky)
	for _, s in { -1, 1 } do gradient(out, 260, 220, at * C(s * 200, 85, -HD - 110) * A(0, rad(-s * 90), 0), sky) end
	gradient(out, 520, 260, at * C(0, 190, -HD - 110) * A(math.pi / 2, 0, 0), { sky[1], sky[1] })
	for k = 0, 3 do Build.blob(out, V(44 + k * 13, 44 + k * 13, 1), at * C(-26, 66, -HD - 222 - k), RGB(210, 226, 255), NEON, { Transparency = k == 0 and 0 or 0.66 + k * 0.09, CanCollide = false, CastShadow = false }) end
	local rng = Random.new(7)
	for _ = 1, 50 do
		local size = rng:NextNumber(0.5, 1.4)
		Build.blob(out, V(size, size, 0.4), at * C(rng:NextNumber(-190, 190), rng:NextNumber(60, 170), -HD - 226), RGB(230, 232, 255), NEON, QUIET)
	end
	part(out, V(400, 2, 230), at * C(0, -4, -HD - 117), flat(52, 78, 84), NEON, QUIET)
	for i, d in { V(-90, 0, -150), V(80, 0, -160), V(0, 0, -190), V(150, 0, -110), V(-160, 0, -110) } do
		Build.blob(out, V(150, 40 + i % 3 * 12, 60), at * C(d.X, -8, -HD + d.Z), flat(44, 44, 92):Lerp(flat(60, 56, 112), i % 3 / 2), NEON, QUIET)
	end
	for i, d in { V(-32, 13, -36), V(35, 15, -44), V(-46, 16, -64), V(54, 13, -72), V(14, 14, -84) } do deadTree(out, at * C(d.X, -3, -HD + d.Z) * A(0, i * 1.7, 0), d.Y + 6) end
	for i, d in { V(-30, 5, -20), V(-36, 6, -52), V(30, 6, -24), V(38, 5, -34), V(-14, 6, -62), V(0, 5, -72), V(16, 6.5, -60), V(28, 5, -66), V(-28, 6, -78), V(-42, 5, -38) } do
		grave(out, at * C(d.X, -3, -HD + d.Z) * A(0, rad(i * 37 % 40 - 20), rad(i * 53 % 16 - 8)), d.Y, RGB(128, 126, 158):Lerp(RGB(96, 96, 134), i % 3 / 2))
	end
	for i = 1, 14 do -- mist over the ground
		Build.blob(out, V(rng:NextNumber(30, 60), 3, rng:NextNumber(12, 22)), at * C(rng:NextNumber(-90, 90), -2 + i % 3 * 0.6, -HD - rng:NextNumber(58, 110)), RGB(140, 160, 210), nil, { Transparency = 0.72, CanCollide = false, CastShadow = false })
	end
end

local function hall(lab, at)
	local m, rng = model(lab, "Hall"), Random.new(4)
	part(m, V(HW * 2 + 6, 2, HD * 2 + 6), at * C(0, -1, 0), DARK)
	for x = -11, 11 do -- floor boards
		local z = -HD
		while z < HD - 0.1 do
			local long = math.min(rng:NextNumber(16, 34), HD - z)
			if HD - z - long < 6 then long = HD - z end
			part(m, V(4.62, 0.06, long - 0.16), at * C(x * 4.78, 0.02, z + long / 2), OAK:Lerp(WOOD, rng:NextNumber(0, 0.9)), nil, Build.SOFT)
			z += long
		end
	end
	part(m, V(26, 0.06, 98), at * C(0, 0.06, -3), WINE, nil, Build.SOFT) -- the carpet
	for _, s in { -1, 1 } do part(m, V(0.8, 0.07, 98), at * C(s * 12.2, 0.07, -3), GOLD, nil, Build.SOFT) end

	local left, right = at * C(-HW, 0, 0) * A(0, rad(90), 0), at * C(HW, 0, 0) * A(0, rad(-90), 0)
	local back, front = at * C(0, 0, -HD), at * C(0, 0, HD) * A(0, math.pi, 0)
	wallpaper(m, left, -HD - 3, HD + 3, 0, HH, 2.4)
	wallpaper(m, right, -HD - 3, HD + 3, 0, HH, 2.4)
	wallpaper(m, front, -HW, HW, 0, HH, 2.4)
	wallpaper(m, back, -HW, -DOOR - 0.5, 0, 21, 2.4)
	wallpaper(m, back, DOOR + 0.5, HW, 0, 21, 2.4)
	wallpaper(m, back, -HW, HW, 21, HH, 2.4)
	-- panels between the doorways. Along the left wall x is -z, along the right wall it is z
	for _, side in { { left, { -36, -12, 12, 36 } }, { right, { -42, -21, 0, 21, 42 } } } do
		local x = -HD
		for _, door in side[2] do
			panels(m, side[1], x, door - 7, 8, 5)
			x = door + 7
		end
		panels(m, side[1], x, HD, 8, 5)
	end
	panels(m, front, -HW, HW, 8, 6)
	panels(m, back, -HW, -DOOR - 3.6, 8, 6)
	panels(m, back, Mansion.KEYHOLE.X + 9, HW, 8, 6)
	for _, wall in { { left, HD * 2 }, { right, HD * 2 }, { front, HW * 2 }, { back, HW * 2 } } do
		part(m, V(wall[2], 3, 2), wall[1] * C(0, HH - 1.5, 0.4), WOOD, nil, QUIET)
		part(m, V(wall[2], 0.8, 2.6), wall[1] * C(0, HH - 3.2, 0.5), OAK, nil, QUIET)
	end

	part(m, V(HW * 2 + 6, 2, HD * 2 + 6), at * C(0, HH + 1, 0), RGB(50, 34, 72), nil, { Name = "Ceiling" })
	for _, z in { -36, -12, 12, 36 } do part(m, V(HW * 2, 2, 3), at * C(0, HH - 0.8, z), WOOD, nil, QUIET) end
	for _, s in { -1, 1 } do
		cobweb(m, back * C(s * HW, HH - 3.6, 0.9), -s, 11)
		cobweb(m, front * C(s * HW, HH - 3.6, 0.9), -s, 11)
		cobweb(m, back * C(s * (DOOR + 4), 20, 0.7), s, 5)
	end

	-- the chandelier
	Props.face(m, "Chandelier", 17, at * C(0, HH - 9.5, -6))
	part(m, V(0.7, 4, 0.7), at * C(0, HH - 2, -6), DARK, nil, QUIET)
	for _, ring in Mansion.CHANDELIER do -- radius, height, candles, turn
		for i = 1, ring[3] do flame(m, at * C(0, HH - 9.5 + ring[2], -6) * A(0, rad(ring[4] + i * 360 / ring[3]), 0) * C(ring[1], 0, 0), 1.3) end
	end
	Build.light(part(m, V(1, 1, 1), at * C(0, HH - 14, -6), FIRE, nil, Build.GHOST), FIRE, 58, 0.7)

	-- wooden posts between the doors, candles on each
	local function post(x, z, look, lit)
		local cf = at * C(x, 0, z) * A(0, look, 0)
		part(m, V(3.6, HH, 3.6), cf * C(0, HH / 2, 0), WOOD)
		part(m, V(2.4, HH, 4.2), cf * C(0, HH / 2, 0), OAK)
		for _, y in { 1, 9, HH - 4.4 } do part(m, V(4.8, 1.8, 4.8), cf * C(0, y, 0), WOOD, nil, QUIET) end
		if lit then sconce(m, cf * C(0, 13.5, 2.1)) end
	end
	for _, z in { 48, 24, 0, -24, -48 } do post(-HW + 1.8, z, rad(90), true) end
	for _, z in { 52, 31.5, 10.5, -10.5, -31.5, -52 } do post(HW - 1.8, z, rad(-90), math.abs(z) < 52) end
	for _, s in { -1, 1 } do post(s * 19, HD - 1.8, math.pi, true) end

	-- doorways, their numbers and the lines to the picture frames
	local portals = {}
	for n, room in ROOMS do
		local cf = portal(n, at)
		local d = Shell.doorway(m, "Door" .. n, cf, room.Color, room.Ready, WOOD)
		surround(d, cf)
		haunt(d, cf, room.Color, 0.42)
		leaves(d, cf)
		eyes(d, cf)
		part(d, V(13, 6.6, 0.8), cf * C(0, 21.2, 0.4), DARK)
		part(d, V(12.4, 6, 0.8), cf * C(0, 21.2, 0.5), OAK)
		text(part(d, V(6, 3.6, 0.1), cf * C(0, 22.2, 0.95), OAK, nil, { Transparency = 1, Name = "Number" }), tostring(n), room.Color:Lerp(Color3.new(1, 1, 1), 0.35), 26)
		text(part(d, V(11.6, 1.9, 0.1), cf * C(0, 19.4, 0.95), OAK, nil, { Transparency = 1 }), room.Name, CREAM, 40)
		window(m, cf * C(0, 26.6, 0.1), 5, 4.6)
		if room.Ready then
			portals[n] = cf
			Build.light(part(d, V(1, 1, 1), cf * C(0, 5, 9), room.Color, nil, Build.GHOST), room.Color, 18, 0.35)
			local line = model(m, "Line" .. n)
			Shell.line(line, n, at, cf, Mansion.HALL, Mansion.KEYHOLE, room.Color)
			for _, p in line:GetChildren() do p.Material = Enum.Material.SmoothPlastic end -- painted, not glowing
		end
		dim(d)
	end

	---------------------------------------------------------------- the front door
	local d = at * C(0, 0, -HD)
	for _, s in { -1, 1 } do
		part(m, V(3.2, 22.6, 3.6), d * C(s * (DOOR + 1.9), 11.3, 0.4) * A(0, 0, rad(s * 1.6)), OAK)
		part(m, V(4.4, 1.6, 4.6), d * C(s * (DOOR + 1.9), 0.8, 0.6), WOOD)
	end
	part(m, V(27, 2.8, 4), d * C(0, 22.4, 0.5) * A(0, 0, rad(-2)), OAK)
	part(m, V(29, 1, 4.8), d * C(0, 24.1, 0.6) * A(0, 0, rad(-2)), WOOD)
	part(m, V(DOOR * 2 + 1, 22, 2), d * C(0, 11, 0), WOOD, nil, { Transparency = 1, Name = "VaultBlocker" }) -- the only solid bit of the door
	local vault = model(m, "Vault")
	for _, s in { -1, 1 } do
		local leaf = model(vault, s == -1 and "Left" or "Right")
		local mid = d * C(s * (DOOR + 0.3) / 2, 0, -0.5)
		part(leaf, V(DOOR + 0.2, 21.2, 1.3), mid * C(0, 10.6, 0), RGB(84, 46, 52))
		for i, y in { 4.6, 15.4 } do
			part(leaf, V(6.4, i == 1 and 6 or 8.4, 0.3), mid * C(0, y, 0.7), DARK)
			part(leaf, V(5.4, i == 1 and 5 or 7.4, 0.5), mid * C(0, y, 0.72), RGB(108, 62, 60))
		end
		for _, y in { 2, 10, 19.8 } do part(leaf, V(3.4, 0.9, 0.3), mid * C(s * 2.8, y, 0.75), GOLD) end -- hinges
		Build.blob(leaf, V(1.3, 1.3, 1.2), d * C(s * 1.3, 8.6, 0.9), GOLD)
		leaf.WorldPivot = d * C(s * (DOOR + 0.3), 0, -0.5)
	end
	local knocker = Props.face(vault.Right, "Knocker", 6.4, d * C(0, 13.6, 1.3))
	knocker.Size *= V(0.45, 1, 1) -- the model is a whole round head
	for _, p in vault:GetDescendants() do if p:IsA("BasePart") then p.CanCollide = false end end
	vault.WorldPivot = d

	---------------------------------------------------------------- one picture frame per ghost
	local k = at * C(Mansion.KEYHOLE)
	local locks = model(m, "Locks")
	for n, room in ROOMS do
		local cf = at * slot(n)
		local lock = model(locks, "Lock" .. n)
		Props.face(lock, "Frame", 6, cf)
		part(lock, V(3.7, 4.6, 0.1), cf * C(0, 0, 0.2), RGB(40, 24, 50), nil, QUIET) -- the picture of the model has holes in it
		if room.Ready then
			part(lock, V(3.1, 4.1, 0.1), cf * C(0, 0, 0.36), flat(40, 150, 110), NEON, { Name = "Glow", Transparency = 1, CanCollide = false, CastShadow = false })
			Mansion.ghost(lock, cf * C(0, 0, 0.7), 3.4, { Name = "Ghost", Transparency = 1, CastShadow = false }, 0.35)
			text(part(lock, V(2.6, 2.6, 0.1), cf * C(0, 0, 0.45), DARK, nil, { Transparency = 1, CanCollide = false, Name = "Number" }), tostring(n), RGB(168, 140, 190), 38)
		end
	end
	local mat = at * C(Mansion.KEYHOLE.X, 0, -HD + 7)
	Build.disc(m, 10, 0.14, mat * C(0, 0.09, 0), flat(110, 255, 170), NEON, Build.SOFT)
	Build.disc(m, 9, 0.16, mat * C(0, 0.1, 0), RGB(66, 38, 84), nil, Build.SOFT)
	Build.light(part(m, V(1, 1, 1), k * C(0, 1, 7), GOLD, nil, Build.GHOST), RGB(255, 214, 160), 20, 0.6)

	-- signs: what to do, and the clock
	part(m, V(27, 8.4, 1), k * C(2, 16.8, -0.7), DARK)
	part(m, V(26, 7.4, 1), k * C(2, 16.8, -0.6), OAK)
	text(part(m, V(24.6, 6.8, 0.1), k * C(2, 16.8, 0), OAK, nil, { Transparency = 1 }), "Find the little ghosts.\nBring them home.\nGET OUT!", CREAM, 24)
	part(m, V(21, 9.4, 1.2), at * C(-29, 27.4, -HD + 0.5), GOLD)
	text(part(m, V(19.4, 7.8, 0.4), at * C(-29, 27.4, -HD + 1.1), RGB(34, 22, 44), nil, { Name = "Clock" }), "00:00", GHOST, 14)

	-- windows and the moonlight coming in
	for _, w in { { back, -23, 3, 8, 13 }, { back, -47, 9, 6, 7 }, { back, 47, 10, 6, 7 }, { front, 0, 10, 9, 14 }, { front, -37, 10, 7, 12 }, { front, 37, 10, 7, 12 } } do
		window(m, w[1] * C(w[2], w[3], 0.1), w[4], w[5])
	end
	local pane = part(m, V(1, 1, 1), back * C(-23, 12, 0.6), MOON, nil, Build.GHOST)
	for i, x in { -2, 2 } do
		local top, foot = Instance.new("Attachment"), Instance.new("Attachment")
		top.Position, foot.Position = V(x, 4, 0), V(x + 10, -12, 24)
		top.Parent, foot.Parent = pane, pane
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = top, foot, true, 1
		b.Width0, b.Width1, b.Color, b.LightEmission, b.LightInfluence = 5, 9, ColorSequence.new(RGB(130, 180, 255)), 0.7, 0
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72 + i * 0.04), NumberSequenceKeypoint.new(0.6, 0.9), NumberSequenceKeypoint.new(1, 1) })
		b.Parent = pane
	end
	Build.light(part(m, V(1, 1, 1), back * C(-23, 10, 9), MOON, nil, Build.GHOST), RGB(120, 170, 255), 34, 0.6)
	Build.light(part(m, V(1, 1, 1), front * C(0, 16, 10), MOON, nil, Build.GHOST), RGB(120, 170, 255), 40, 0.4)
	local dust = Instance.new("ParticleEmitter")
	dust.Size, dust.Rate, dust.Lifetime, dust.Speed = NumberSequence.new(0.16), 14, NumberRange.new(6, 9), NumberRange.new(0.4, 1.2)
	dust.Color, dust.LightEmission, dust.SpreadAngle = ColorSequence.new(RGB(190, 210, 255)), 1, Vector2.new(180, 180)
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 1) })
	dust.Parent = part(m, V(70, 26, 70), at * C(0, 16, 0), GOLD, nil, Build.GHOST)

	-- the vampire cat, candles beside the door
	Props.face(m, "VampireCat", 10, at * C(-37, 5, -HD + 9) * A(0, rad(38), 0), { CanCollide = true })
	Build.light(part(m, V(1, 1, 1), at * C(-33, 10, -HD + 18), GOLD, nil, Build.GHOST), RGB(255, 210, 160), 18, 0.5)
	for _, s in { -1, 1 } do
		for _, c in { { 14.6, 5, 5.4, 1.5 }, { 16.4, 3.4, 6.6, 1.3 }, { 14.4, 4, 7.4, 1.2 } } do candle(m, at * C(s * c[1], 0, -HD + c[2]), c[3] * 0.62, c[4]) end
		Build.light(part(m, V(1, 1, 1), at * C(s * 15, 6, -HD + 6), FIRE, nil, Build.GHOST), FIRE, 24, 0.5)
	end
	for _, x in { -30, 30 } do for _, z in { -26, 26 } do Build.light(part(m, V(1, 1, 1), at * C(x, 24, z), GOLD, nil, Build.GHOST), RGB(214, 190, 255), 44, 0.16) end end

	---------------------------------------------------------------- the way out
	local exit = model(m, "Exit")
	local pad = at * C(0, 0, -HD - 26)
	part(exit, V(46, 3, 50), pad * C(0, -1.5, 0), RGB(56, 72, 78))
	for x = -2, 2 do for z = -2, 2 do part(exit, V(rng:NextNumber(7.6, 8.8), 0.1, rng:NextNumber(8.4, 9.6)), pad * C(x * 9.1, 0.02, z * 9.9) * A(0, rad(rng:NextNumber(-3, 3)), 0), RGB(118, 116, 146):Lerp(RGB(92, 92, 126), rng:NextNumber()), nil, Build.SOFT) end end
	for _, s in { -1, 1 } do
		part(exit, V(1, 60, 50), pad * C(s * 22.6, 30, 0), DARK, nil, { Transparency = 1 })
		for i = 0, 9 do -- iron fence
			part(exit, V(0.5, 6, 0.5), pad * C(s * 21.6, 3, -22 + i * 4.9), RGB(44, 40, 60), nil, QUIET)
			Build.blob(exit, V(0.9, 1.3, 0.9), pad * C(s * 21.6, 6.3, -22 + i * 4.9), RGB(44, 40, 60), nil, QUIET)
		end
		for _, y in { 1.2, 5 } do part(exit, V(0.4, 0.4, 48), pad * C(s * 21.6, y, 0), RGB(44, 40, 60), nil, QUIET) end
		part(exit, V(HW, HH + 14, 3), at * C(s * (HW / 2 + DOOR + 0.5), HH / 2 + 7, -HD - 3.4), RGB(70, 52, 92)) -- the outer wall
	end
	part(exit, V(HW, HH - 7, 3), at * C(0, 21.6 + (HH - 7) / 2, -HD - 3.5), RGB(70, 52, 92))
	part(exit, V(46, 60, 1), pad * C(0, 30, -25), DARK, nil, { Transparency = 1 })
	Build.light(part(exit, V(1, 1, 1), pad * C(0, 14, 0), MOON, nil, Build.GHOST), RGB(160, 190, 255), 50, 1)
	outside(m, at)
	return portals
end
Mansion.CHANDELIER = { { 8.2, -3.9, 10, 18 }, { 5.2, 0.3, 6, 0 } } -- where the flames sit on the model

-- An empty room. Its pivot is the middle of the floor; the way back is in the -Z wall.
local function roomShell(lab, n, cf)
	local m, room = model(lab, "Room" .. n), ROOMS[n]
	local R, rng = Mansion.ROOM / 2, Random.new(n)
	m.WorldPivot = cf
	local s0 = model(m, "Shell")
	part(s0, V(R * 2 + 4, 2, R * 2 + 4), cf * C(0, -1, 0), DARK)
	for x = -5, 5 do
		local z = -R
		while z < R - 0.1 do
			local long = math.min(rng:NextNumber(10, 22), R - z)
			if R - z - long < 4 then long = R - z end
			part(s0, V(4.42, 0.06, long - 0.14), cf * C(x * 4.545, 0.02, z + long / 2), OAK:Lerp(WOOD, rng:NextNumber(0, 0.7)), nil, Build.SOFT)
			z += long
		end
	end
	local function wall(at, w, gap) -- +Z looks into the room
		wallpaper(s0, at, -w / 2, w / 2, 0, 16, 1.8)
		panels(s0, at, -w / 2, -gap, 4.6, 4)
		panels(s0, at, gap, w / 2, 4.6, 4)
		part(s0, V(w, 1.2, 1.4), at * C(0, 15.6, 0.3), OAK, nil, QUIET)
		part(s0, V(w, 0.4, 0.4), at * C(0, 0.3, 0.6), room.Color, NEON, Build.SOFT)
		part(s0, V(w, 1.4, 4), at * C(0, 16.8, -1.2), WOOD)
	end
	local back = cf * C(0, 0, -R)
	wall(back, R * 2 + 4, 7)
	for _, s in { -1, 1 } do
		local side = cf * C(s * R, 0, 0) * A(0, rad(-s * 90), 0)
		wall(side, R * 2, 0)
		sconce(s0, side * C(0, 8.4, 0.3), 22)
		for _, x in { -14, 14 } do window(s0, side * C(x, 6, 0.1), 5, 4.4) end
		cobweb(s0, back * C(s * R, 15, 0.9), -s, 6)
		part(s0, V(3.4, 18, 3.4), cf * C(s * (R + 0.8), 9, R + 0.2), WOOD)
	end
	part(s0, V(R * 2 + 4, 40, 1), cf * C(0, 8, R + 0.5), WOOD, nil, { Transparency = 1 }) -- the open side
	part(s0, V(R * 2, 0.4, 0.4), cf * C(0, 0.2, R - 0.2), room.Color, NEON, Build.SOFT)
	part(s0, V(R * 2 + 4, 2, R * 2 + 4), cf * C(0, 19, 0), WOOD, nil, { Transparency = 1, Name = "Ceiling" }) -- nobody jumps out
	Shell.doorway(s0, "Way out", back, RGB(70, 225, 255), true, WOOD)
	surround(s0, back)
	haunt(s0["Way out"], back, RGB(110, 190, 255), 0.85) -- brighter: this is the way out
	dim(s0)
	local help = Shell.wallButton(s0, "Help", back * C(-10.4, 4.6, 0.3), "?", 21, RGB(255, 200, 30), RGB(255, 190, 40))
	local reset = Shell.wallButton(s0, "Reset", back * C(10.4, 4.6, 0.3), nil, nil, RGB(255, 95, 70), RGB(255, 90, 60))
	Build.light(part(s0, V(1, 1, 1), cf * C(0, 17, 0), room.Color, nil, Build.GHOST), RGB(226, 206, 255), 46, 0.6)
	return m, back, help, reset
end

-- flatter: how deep it is compared to the model, for a ghost in a picture
function Mansion.ghost(parent, cf, size, props, flatter)
	local g = Props.face(parent, "Ghost", size, cf, props)
	if flatter then g.Size *= V(flatter, 1, 1) end
	return g
end

Mansion.window, Mansion.candle, Mansion.flame, Mansion.panels = window, candle, flame, panels -- the puzzles use them too

function Mansion.build(lab, at)
	local info = { at = at, portals = hall(lab, at), rooms = {} }
	local i = 0
	for n in info.portals do
		local cf = at * C((i % 3 - 1) * 160, 0, 220 + math.floor(i / 3) * 110)
		local m, door, help, reset = roomShell(lab, n, cf)
		info.rooms[n] = { model = m, cf = cf, door = door, help = help, reset = reset }
		i += 1
	end
	return info
end

-- A little ghost to carry around, tag = its number.
function Mansion.item(parent, name, cf, tag)
	return Build.rigid(parent, name, cf, function(root)
		local ghost = Mansion.ghost(root, cf, 3.8)
		for _, side in { 0, math.pi } do
			text(part(root, V(1.3, 1.3, 0.1), cf * A(0, side, 0) * C(0, -0.45, ghost.Size.X * 0.47), GHOST, nil, { Transparency = 1 }), tag, RGB(30, 92, 72), 60)
		end
		Build.light(root, GHOST, 14, 1.6)
	end)
end

-- The ghost floats up to its frame and slips into the picture.
function Mansion.plug(at, n, glide)
	local frame = at * slot(n)
	glide(0, frame * C(0, 0, 7))
	glide(0.5, frame * C(0, 0.6, 3.5))
	glide(0.35, frame * C(0, 0, 0.4))
end

return Mansion
