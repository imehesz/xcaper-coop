-- Builds one team's pyramid: the hall with the cat pharaoh's door, the desert outside, and the room shells.
local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Build = require(Shared.Build)
local Shell = require(script.Parent.Shell)
local Props = require(script.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part, text, model = Build.part, Build.text, Build.model
local NEON = Enum.Material.Neon
local ROOMS = Config.Escapes.PharaohTomb.Rooms
local SAND, SHADE, GAP = RGB(216, 180, 134), RGB(186, 146, 106), RGB(104, 74, 58)
local STONE, DARK = RGB(166, 146, 128), RGB(74, 52, 44)
local GOLD, TEAL, BLUE = RGB(244, 184, 52), RGB(22, 128, 134), RGB(44, 74, 176)
local FIRE = RGB(255, 176, 92)
local QUIET = { CanCollide = false, CastShadow = false }

local Tomb = {}
Tomb.HALL = V(110, 40, 112)
Tomb.KEYHOLE = V(27, 10, -54.6) -- the middle of the ankh panel, seen from the middle of the hall
Tomb.ROOM = 50
local HW, HH, HD = Tomb.HALL.X / 2, Tomb.HALL.Y, Tomb.HALL.Z / 2
local ARCH, SPRING = 9, 11 -- the big door: half as wide as this, straight up to SPRING, then round

local function slot(n) -- where ankh n goes, looking out of the panel
	return C(Tomb.KEYHOLE + V(((n - 1) % 3 - 1) * 4.8, (1 - math.floor((n - 1) / 3)) * 5.5, 0))
end

local function portal(n, at) -- doorway n: 1-4 on the left wall, 5-9 on the right
	return n <= 4 and at * C(-HW, 0, 36 - (n - 1) * 24) * A(0, rad(90), 0) or at * C(HW, 0, -42 + (n - 5) * 21) * A(0, rad(-90), 0)
end

-- A wall of big uneven sandstone blocks from x0,y0 to x1,y1. +Z of cf looks at the players.
local function blocks(m, cf, x0, x1, y0, y1, row, rng)
	part(m, V(x1 - x0, y1 - y0, 3), cf * C((x0 + x1) / 2, (y0 + y1) / 2, -1.6), GAP)
	local rows = math.max(1, math.round((y1 - y0) / row))
	local h = (y1 - y0) / rows
	for r = 1, rows do
		local x = x0
		while x < x1 - 0.1 do
			local w = rng:NextNumber(1.1, 1.8) * row
			if x + w > x1 - row * 0.7 then w = x1 - x end
			local out = rng:NextNumber(0, 0.22)
			part(m, V(w - 0.22, h - 0.22, 0.6), cf * C(x + w / 2, y0 + (r - 0.5) * h, out - 0.15), SAND:Lerp(SHADE, rng:NextNumber(0, 0.75)), nil, QUIET)
			x += w
		end
	end
end

local function fire(m, cf, size) -- cf: on the coals. The client makes it flicker
	for _, f in { { 1.05, 0.9, 0.2, RGB(255, 110, 24), 0.25 }, { 0.68, 1.1, 0.62, RGB(255, 142, 36), 0.25 }, { 0.32, 1, 1.12, RGB(255, 180, 60), 0.3 }, { 0.5, 0.9, 0.35, RGB(255, 226, 120), 0 } } do -- width, height, middle, color, transparency
		Build.blob(m, V(f[1], f[2], f[1]) * size, cf * C(0, f[3] * size, f[5] == 0 and size * 0.3 or 0), f[4], NEON, { Transparency = f[5], CanCollide = false, CastShadow = false, Name = "Flame" })
	end
	local source = part(m, V(size * 0.6, 0.2, size * 0.6), cf, FIRE, nil, Build.GHOST)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightEmission, e.Rate = "rbxasset://textures/particles/fire_main.dds", 0.8, 14
	e.Color = ColorSequence.new(RGB(255, 210, 110), RGB(255, 100, 30))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.8), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime, e.Speed, e.SpreadAngle, e.RotSpeed = NumberRange.new(0.5, 0.9), NumberRange.new(size * 1.6, size * 2.4), Vector2.new(8, 8), NumberRange.new(-60, 60)
	e.Parent = source
	return source
end

local function torch(m, cf, range) -- cf: on the wall, +Z away from it
	Props.face(m, "Torch", 6, cf * C(0, 0, 1.5))
	Build.light(fire(m, cf * C(0, 2.8, 1.9), 1.9), FIRE, range or 26, 0.42)
end

local function heap(m, cf, w, d, h) -- a pile of sand
	for i = 0, 2 do
		local k = 1 - i * 0.26
		Build.blob(m, V(w * k, h * (1 + i * 0.35), d * k), cf * C(i * w * 0.05, 0, 0), RGB(236, 192, 124):Lerp(RGB(250, 212, 146), i / 2), nil, QUIET)
	end
end

local function pot(m, cf, h, color)
	Build.disc(m, h * 0.46, 0.3, cf * C(0, 0.15, 0), color)
	Build.blob(m, V(0.9, 0.86, 0.9) * h, cf * C(0, h * 0.45, 0), color)
	Build.disc(m, h * 0.4, h * 0.3, cf * C(0, h * 0.88, 0), color)
	Build.disc(m, h * 0.56, h * 0.1, cf * C(0, h * 1.02, 0), GOLD)
	Build.disc(m, h * 0.42, 0.06, cf * C(0, h * 1.08, 0), DARK)
	Build.disc(m, h * 0.91, h * 0.1, cf * C(0, h * 0.5, 0), TEAL)
end

-- Simple pictures carved into the wall, about 5 studs high. cf: middle, +Z away from the wall.
local CARVED = {
	ankh = { { 0, -1, 0.7, 3, 0 }, { 0, 0.5, 2.8, 0.6, 0 }, { -0.75, 1.6, 0.5, 1.7, 0 }, { 0.75, 1.6, 0.5, 1.7, 0 }, { 0, 2.5, 1.9, 0.5, 0 } },
	water = { { -1.5, 0.9, 1.3, 0.4, 40 }, { -0.5, 0.9, 1.3, 0.4, -40 }, { 0.5, 0.9, 1.3, 0.4, 40 }, { 1.5, 0.9, 1.3, 0.4, -40 }, { -1.5, -0.6, 1.3, 0.4, 40 }, { -0.5, -0.6, 1.3, 0.4, -40 }, { 0.5, -0.6, 1.3, 0.4, 40 }, { 1.5, -0.6, 1.3, 0.4, -40 } },
	cat = { { -0.2, -0.6, 2.6, 1.3, 0 }, { 1.4, 0.9, 1.4, 1.3, 0 }, { 0.95, 1.8, 0.4, 0.8, 0 }, { 1.85, 1.8, 0.4, 0.8, 0 }, { -1.2, -1.9, 0.5, 1.5, 0 }, { 0.8, -1.9, 0.5, 1.5, 0 }, { -1.9, 0.7, 0.4, 2.2, 14 } },
	fish = { { 0.2, 0, 2.4, 1.3, 0 }, { 1.5, 0, 0.9, 0.9, 45 }, { -1.5, 0.45, 1.3, 0.5, -40 }, { -1.5, -0.45, 1.3, 0.5, 40 } },
	eye = { { 0, 0.8, 3.4, 0.4, 0 }, { 0, -0.6, 3, 0.4, 0 }, { 0, 0.1, 1.1, 1.1, 45 }, { 0.3, -1.4, 0.4, 1.4, 0 }, { 1.4, -1.3, 1.8, 0.4, -35 }, { 0, 1.8, 3.8, 0.4, 0 } },
	pyramid = { { -0.95, 0, 3.2, 0.45, 56 }, { 0.95, 0, 3.2, 0.45, -56 }, { 0, -1.3, 4.2, 0.45, 0 }, { 0, 2.6, 0.9, 0.9, 45 } },
}
local function carve(m, name, cf, size)
	for i, b in CARVED[name] do
		part(m, V(b[3] * size, b[4] * size, 0.1), cf * C(b[1] * size, b[2] * size, i * 0.006) * A(0, 0, rad(b[5])), RGB(134, 86, 50), nil, QUIET)
	end
end

-- The band along the top of a wall: turquoise between two gold lines.
local function cornice(m, cf, w, y, h)
	part(m, V(w, h, 1.6), cf * C(0, y, 0.3), TEAL, nil, QUIET)
	for _, s in { -1, 1 } do part(m, V(w, h * 0.17, 2.1), cf * C(0, y + s * h * 0.5, 0.45), GOLD, nil, QUIET) end
end

-- Doorway surround of rough gray blocks on top of the plain one.
local function surround(d, cf, rng)
	for _, s in { -1, 1 } do
		for i = 0, 2 do part(d, V(2.5, 4.4, 3 + rng:NextNumber(0, 0.4)), cf * C(s * 5.95, 2.3 + i * 4.5, 0.4), STONE:Lerp(SHADE, rng:NextNumber(0, 0.4))) end
	end
	for i = -1, 1 do part(d, V(4.7, 2.7, 3.3 + rng:NextNumber(0, 0.4)), cf * C(i * 4.8, 14.1, 0.4), STONE:Lerp(SHADE, rng:NextNumber(0, 0.4))) end
end

local function dim(d) -- the doorways light up less than in the lab: there is fire everywhere already
	for _, l in d:GetDescendants() do if l:IsA("PointLight") then l.Brightness = 0.4 end end
end

local function gradient(m, w, h, cf, colors, turn) -- a painted sky, on the +Z side
	local p = part(m, V(w, h, 0.4), cf, colors[1], nil, QUIET)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 1, 0, 2000
	local f = Instance.new("Frame")
	f.Size, f.BorderSizePixel, f.BackgroundColor3 = UDim2.fromScale(1, 1), 0, Color3.new(1, 1, 1)
	local s, keys = Instance.new("UIGradient"), {}
	for i, c in colors do keys[i] = ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c) end
	s.Color, s.Rotation, s.Parent = ColorSequence.new(keys), turn or 90, f
	f.Parent, g.Parent = g, p
end

local function flat(r, g, b) return RGB(r * 0.64, g * 0.6, b * 0.6) end -- neon comes out much brighter than its color

local function pyramid(m, cf, w, h, color, mat)
	for i = 0, 3 do
		local p = Instance.new("CornerWedgePart")
		p.Anchored, p.CanCollide, p.CastShadow, p.Size = true, false, false, V(w / 2, h, w / 2)
		p.Material, p.Color = mat or NEON, color:Lerp(flat(150, 84, 96), (i == 1 or i == 2) and 0.45 or 0)
		p.CFrame = cf * A(0, i * math.pi / 2, 0) * C(-w / 4, h / 2, w / 4) -- the tall corner is +X -Z: the middle
		p.Parent = m
	end
end

local function palm(m, cf, h)
	for i = 0, 5 do Build.disc(m, 1.5 - i * 0.13, h / 6 + 0.2, cf * C(i * i * 0.09, (i + 0.5) * h / 6, 0), i % 2 == 0 and RGB(150, 98, 60) or RGB(132, 84, 52), nil, QUIET) end
	local top = cf * C(2.3, h, 0)
	for i = 1, 7 do
		local leaf = top * A(0, i * math.pi * 2 / 7, 0)
		Build.blob(m, V(1.6, 0.5, 5), leaf * A(rad(-12), 0, 0) * C(0, 0.4, 2.2), RGB(70, 160, 84), nil, QUIET)
		Build.blob(m, V(1.3, 0.4, 4), leaf * A(rad(34), 0, 0) * C(0, 2.4, 4.6), RGB(56, 140, 78), nil, QUIET)
	end
end

local function outside(m, at) -- early morning in the desert. Neon, so the dark light of the hall does not reach it
	local out = model(m, "Outside")
	local sky = { RGB(74, 104, 190), RGB(150, 150, 210), RGB(255, 178, 130), RGB(255, 222, 150) }
	gradient(out, 520, 220, at * C(0, 85, -HD - 230), sky)
	for _, s in { -1, 1 } do gradient(out, 260, 220, at * C(s * 200, 85, -HD - 110) * A(0, rad(-s * 90), 0), sky) end
	gradient(out, 520, 260, at * C(0, 190, -HD - 110) * A(math.pi / 2, 0, 0), { sky[1], sky[1] })
	for k = 0, 3 do Build.blob(out, V(38 + k * 13, 38 + k * 13, 1), at * C(-34, 40, -HD - 222 - k), RGB(255, 236, 176), NEON, { Transparency = k == 0 and 0 or 0.6 + k * 0.1, CanCollide = false, CastShadow = false }) end
	part(out, V(400, 2, 230), at * C(0, -4, -HD - 117), flat(222, 160, 104), NEON, QUIET)
	pyramid(out, at * C(52, -3, -HD - 170), 100, 66, flat(226, 164, 102))
	pyramid(out, at * C(118, -3, -HD - 196), 70, 46, flat(220, 158, 106))
	pyramid(out, at * C(-108, -3, -HD - 190), 84, 54, flat(224, 162, 106))
	for i, d in { V(-60, 0, -80), V(64, 0, -86), V(-24, 0, -122), V(110, 0, -110), V(-126, 0, -120), V(20, 0, -150) } do
		Build.blob(out, V(90, 14 + i % 3 * 5, 44), at * C(d.X, -5, -HD + d.Z) * A(0, i * 0.7, 0), flat(238, 182, 118):Lerp(flat(204, 140, 94), i % 3 / 2), NEON, QUIET)
	end
	for i, d in { V(-31, 13, -34), V(33, 11, -40), V(39, 15, -29), V(-40, 10, -48) } do palm(out, at * C(d.X, -3, -HD + d.Z) * A(0, i * 2, 0), d.Y + 4) end
end

local function hall(lab, at)
	local m, rng = model(lab, "Hall"), Random.new(4)
	part(m, V(HW * 2 + 6, 2, HD * 2 + 6), at * C(0, -1, 0), RGB(112, 78, 62))
	for x = -5, 5 do -- floor slabs
		for z = -5, 5 do
			part(m, V(9.85, 0.12, 10.05), at * C(x * 10, 0.02, z * 10.2), RGB(188, 160, 132):Lerp(RGB(158, 130, 114), rng:NextNumber()), nil, Build.SOFT)
		end
	end

	local left, right = at * C(-HW, 0, 0) * A(0, rad(90), 0), at * C(HW, 0, 0) * A(0, rad(-90), 0)
	local back, front = at * C(0, 0, -HD), at * C(0, 0, HD) * A(0, math.pi, 0)
	blocks(m, left, -HD - 3, HD + 3, 0, HH, 6.6, rng)
	blocks(m, right, -HD - 3, HD + 3, 0, HH, 6.6, rng)
	blocks(m, front, -HW, HW, 0, HH, 6.6, rng)
	blocks(m, back, -HW, -ARCH - 0.5, 0, 21, 6.6, rng)
	blocks(m, back, ARCH + 0.5, HW, 0, 21, 6.6, rng)
	blocks(m, back, -HW, HW, 21, HH, 6.6, rng)
	for _, wall in { { left, HD * 2 }, { right, HD * 2 }, { front, HW * 2 }, { back, HW * 2 } } do cornice(m, wall[1], wall[2], HH - 4, 4.6) end

	-- ceiling with a hole for the sun
	local HOLE, HX, HZ = V(0, HH, -8), 12, 9
	local above = RGB(120, 84, 66)
	part(m, V(HW * 2 + 6, 2, HD + HOLE.Z - HZ + 3), at * C(0, HH + 1, (-HD - 3 + HOLE.Z - HZ) / 2), above)
	part(m, V(HW * 2 + 6, 2, HD - HOLE.Z - HZ + 3), at * C(0, HH + 1, (HD + 3 + HOLE.Z + HZ) / 2), above)
	for _, s in { -1, 1 } do
		part(m, V(HW - HX + 3, 2, HZ * 2), at * C(s * (HW + HX + 3) / 2, HH + 1, HOLE.Z), above)
		part(m, V(1.6, 5, HZ * 2 + 3), at * C(s * (HX + 0.6), HH + 1.6, HOLE.Z), SAND)
		part(m, V(HX * 2, 5, 1.6), at * C(0, HH + 1.6, HOLE.Z + s * (HZ + 0.6)), SAND)
	end
	for _, x in { -36, -17, 17, 36 } do part(m, V(3, 1.8, HD * 2), at * C(x, HH - 0.6, 0), RGB(146, 102, 72), nil, QUIET) end
	part(m, V(HX * 2 + 2, 1, HZ * 2 + 2), at * C(0, HH + 4.4, HOLE.Z), RGB(255, 240, 196), NEON, { Name = "Ceiling", CastShadow = false })
	-- the sunbeam: soft shafts that always face you
	local lamp = part(m, V(1, 1, 1), at * C(0, HH + 2, HOLE.Z), GOLD, nil, Build.GHOST)
	for i, x in { -6, 0, 6 } do
		local top, foot = Instance.new("Attachment"), Instance.new("Attachment")
		top.Position, foot.Position = V(x, 1, 0), V(x * 1.7 + 5, -HH - 2, 3)
		top.Parent, foot.Parent = lamp, lamp
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = top, foot, true, 1
		b.Width0, b.Width1, b.Color, b.LightEmission, b.LightInfluence = 9, 15, ColorSequence.new(RGB(255, 226, 158)), 0.7, 0
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, i == 2 and 0.62 or 0.72), NumberSequenceKeypoint.new(0.6, 0.88), NumberSequenceKeypoint.new(1, 1) })
		b.Name, b.Parent = "Sunbeam", lamp
	end
	local spot = Instance.new("SpotLight")
	spot.Face, spot.Angle, spot.Range, spot.Brightness, spot.Color, spot.Shadows, spot.Parent = Enum.NormalId.Bottom, 58, 60, 1.6, RGB(255, 224, 160), true, lamp
	Build.disc(m, 25, 0.05, at * C(5, 0.1, HOLE.Z + 3), RGB(255, 226, 160), NEON, { Transparency = 0.72, CanCollide = false, CastShadow = false })
	local dust = Instance.new("ParticleEmitter")
	dust.Size, dust.Rate, dust.Lifetime, dust.Speed = NumberSequence.new(0.16), 16, NumberRange.new(6, 9), NumberRange.new(0.4, 1.2)
	dust.Color, dust.LightEmission, dust.SpreadAngle = ColorSequence.new(RGB(255, 236, 180)), 1, Vector2.new(180, 180)
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(1, 1) })
	dust.Parent = part(m, V(20, 30, 16), at * C(3, 17, HOLE.Z + 2), GOLD, nil, Build.GHOST)

	-- painted columns between the doors, a torch on each
	local function column(x, z, look, lit)
		local cf = at * C(x, 0, z) * A(0, look, 0)
		Props.face(m, "Column", V(9, HH - 6.4, 9), cf * C(0, (HH - 6.4) / 2, 0))
		part(m, V(6.4, HH, 6.4), cf * C(0, HH / 2, 0), SAND, nil, { Transparency = 1, Name = "ColumnBody" })
		if lit then torch(m, cf * C(0, 12, 2)) end
	end
	for _, z in { 48, 24, 0, -24, -48 } do column(-HW + 3.4, z, rad(90), true) end
	for _, z in { 52, 31.5, 10.5, -10.5, -31.5, -52 } do column(HW - 3.4, z, rad(-90), math.abs(z) < 52) end
	for _, s in { -1, 1 } do column(s * 22, HD - 3.6, math.pi, true) end

	-- doorways, their numbers and the lines to the ankh panel
	local portals = {}
	local pictures = { "cat", "water", "eye", "fish", "ankh", "pyramid" }
	for n, room in ROOMS do
		local cf = portal(n, at)
		local d = Shell.doorway(m, "Door" .. n, cf, room.Color, room.Ready, STONE)
		surround(d, cf, rng)
		part(d, V(12.5, 7, 0.8), cf * C(0, 19.6, 0.4), SAND:Lerp(STONE, 0.3))
		text(part(d, V(6, 4, 0.1), cf * C(0, 21, 0.85), SAND, nil, { Transparency = 1, Name = "Number" }), tostring(n), room.Ready and room.Color:Lerp(DARK, 0.6) or RGB(120, 96, 80), 24)
		text(part(d, V(11.6, 1.9, 0.1), cf * C(0, 17.6, 0.85), SAND, nil, { Transparency = 1 }), room.Name, DARK, 40)
		for i = -1, 1 do carve(m, pictures[(n * 2 + i) % #pictures + 1], cf * C(i * 4.8, 28.4, 0.6), 0.8) end
		if room.Ready then
			portals[n] = cf
			Build.light(part(d, V(1, 1, 1), cf * C(0, 5, 9), room.Color, nil, Build.GHOST), room.Color, 18, 0.35)
			local line = model(m, "Line" .. n)
			Shell.line(line, n, at, cf, Tomb.HALL, Tomb.KEYHOLE, room.Color)
			for _, p in line:GetChildren() do p.Material = Enum.Material.SmoothPlastic end -- painted on the stone, not glowing
		end
		dim(d)
	end

	---------------------------------------------------------------- the cat pharaoh's door
	local d = at * C(0, 0, -HD)
	for i = 0, 8 do -- the arch
		part(m, V(4.6, 4.2, 4), d * C(0, SPRING, 0.6) * A(0, 0, rad(80 - i * 20)) * C(0, ARCH + 2, 0), STONE:Lerp(SAND, 0.4 + rng:NextNumber(0, 0.3)))
	end
	for _, s in { -1, 1 } do
		for i = 0, 1 do part(m, V(4.4, SPRING / 2 - 0.15, 4 + i * 0.5), d * C(s * (ARCH + 2.1), SPRING * (i + 0.5) / 2, 0.6), STONE:Lerp(SAND, 0.4 + rng:NextNumber(0, 0.3))) end
		part(m, V(5.4, 1.4, 5.4), d * C(s * (ARCH + 2.1), 0.7, 0.8), STONE)
	end
	part(m, V(ARCH * 2 + 1, 21, 2), d * C(0, 10.5, 0), SAND, nil, { Transparency = 1, Name = "VaultBlocker" }) -- the only solid bit of the door
	local vault = model(m, "Vault")
	local leaf = RGB(204, 128, 26)
	Build.wheel(vault, ARCH * 2 + 0.6, 1.6, d * C(0, SPRING, -0.6), leaf)
	part(vault, V(ARCH * 2 + 0.6, SPRING, 1.6), d * C(0, SPRING / 2, -0.6), leaf)
	part(vault, V(0.3, SPRING, 0.1), d * C(0, SPRING / 2, 0.24), RGB(120, 76, 30))
	for _, s in { -1, 1 } do
		part(vault, V(7, 5, 0.4), d * C(s * 4.7, 3.2, 0.3), GOLD)
		part(vault, V(6, 4, 0.5), d * C(s * 4.7, 3.2, 0.32), leaf)
		carve(vault, s == 1 and "ankh" or "eye", d * C(s * 4.7, 3.1, 0.62), 0.62)
	end
	Props.face(vault, "Pharaoh", V(5.4, 14.4, 14.3), d * C(0, 12.4, 2.4))
	for _, p in vault:GetDescendants() do if p:IsA("BasePart") then p.CanCollide = false end end
	vault.WorldPivot = d

	---------------------------------------------------------------- the ankh panel: one slot per room
	local k = at * C(Tomb.KEYHOLE)
	part(m, V(17, 19, 1.4), k * C(0, 0, -0.9), RGB(150, 130, 116))
	for _, s in { -1, 1 } do
		for i = -1, 1 do part(m, V(2, 6.4, 2.6), k * C(s * 8.9, i * 6.5, -0.5), STONE:Lerp(SHADE, rng:NextNumber(0, 0.3))) end
		for i = -1, 1 do part(m, V(6.4, 1.8, 2.8), k * C(i * 6.5, s * 9.9, -0.5), STONE:Lerp(SHADE, rng:NextNumber(0, 0.3))) end
	end
	local locks = model(m, "Locks")
	for n, room in ROOMS do
		local cf = at * slot(n)
		local lock = model(locks, "Lock" .. n)
		part(lock, V(4.3, 5, 0.3), cf * C(0, 0, -0.2), RGB(132, 112, 100))
		local hole = Props.face(lock, "Ankh", 4.4, cf * C(0, 0, 0), { Name = "Hole", Color = RGB(62, 46, 42), CastShadow = false })
		if hole:IsA("MeshPart") then hole.TextureID = "" end
		if room.Ready then
			Props.face(lock, "Ankh", 4.5, cf * C(0, 0, 0.35), { Name = "Gold", Transparency = 1, CastShadow = false })
			text(part(lock, V(1.4, 1.4, 0.1), cf * C(-1.5, 1.7, 0.1), SAND, nil, { Transparency = 1, CanCollide = false, Name = "Number" }), tostring(n), RGB(238, 212, 170), 60)
		end
	end
	local mat = at * C(Tomb.KEYHOLE.X, 0, -HD + 7)
	Build.disc(m, 10, 0.14, mat * C(0, 0.09, 0), GOLD, NEON, Build.SOFT)
	Build.disc(m, 9, 0.16, mat * C(0, 0.1, 0), RGB(150, 104, 74), nil, Build.SOFT)
	carve(m, "ankh", mat * C(0, 0.2, 0) * A(-math.pi / 2, 0, 0), 1)
	Build.light(part(m, V(1, 1, 1), k * C(0, 1, 7), GOLD, nil, Build.GHOST), RGB(255, 216, 140), 18, 0.4)

	-- signs above the door side: what to do, and the clock
	part(m, V(27, 8.4, 1), k * C(0, 16.4, -0.7), SAND:Lerp(STONE, 0.3))
	text(part(m, V(25.4, 7.2, 0.1), k * C(0, 16.4, -0.1), SAND, nil, { Transparency = 1 }), "Find the golden ankhs.\nWake the cat.\nGET OUT!", DARK, 24)
	part(m, V(21, 9.4, 1.2), at * C(-29, 26, -HD + 0.5), GOLD)
	text(part(m, V(19.4, 7.8, 0.4), at * C(-29, 26, -HD + 1.1), RGB(46, 30, 34), nil, { Name = "Clock" }), "00:00", RGB(255, 214, 96), 14)

	-- fire bowls beside the door, the mummy cat, sand and pots
	for _, s in { -1, 1 } do
		Props.face(m, "Brazier", 3.6, at * C(s * 15.4, 1.8, -HD + 5.2), { CanCollide = true })
		Build.light(fire(m, at * C(s * 15.4, 3.1, -HD + 5.2), 3), FIRE, 30, 0.5)
	end
	Props.face(m, "MummyCat", 10, at * C(-31, 5, -HD + 8) * A(0, rad(52), 0), { CanCollide = true })
	Build.light(part(m, V(1, 1, 1), at * C(-29, 10, -HD + 16), GOLD, nil, Build.GHOST), RGB(255, 214, 150), 18, 0.35)
	for _, h in { V(-49, 0, -52), V(46, 0, -53), V(-50, 0, 53), V(48, 0, 52), V(36, 0, 53), V(-16, 0, 54) } do heap(m, at * C(h), rng:NextNumber(13, 19), rng:NextNumber(9, 13), rng:NextNumber(3, 5)) end
	for i, p in { V(-38, 5, 49), V(-33, 3.6, 51), V(36, 4.4, 47), V(41.5, 5.4, 49), V(-10, 4.6, 51), V(9, 3.4, 51), V(13.4, 5, 50.6), V(-42, 4, -51) } do
		pot(m, at * C(p.X, 0, p.Z), p.Y, ({ RGB(190, 98, 62), RGB(214, 130, 74), RGB(166, 82, 58) })[i % 3 + 1])
	end
	carve(m, "cat", front * C(0, 20, 0.6), 3) -- the wall behind you
	carve(m, "eye", front * C(-38, 20, 0.6), 2)
	carve(m, "pyramid", front * C(38, 20, 0.6), 2)
	for i, x in { -1, 1 } do carve(m, i == 1 and "fish" or "water", back * C(x * 47, 21, 0.6), 1.3) end
	for _, x in { -30, 30 } do for _, z in { -26, 26 } do Build.light(part(m, V(1, 1, 1), at * C(x, 24, z), GOLD, nil, Build.GHOST), RGB(255, 220, 190), 44, 0.14) end end

	---------------------------------------------------------------- the way out
	local exit = model(m, "Exit")
	local pad = at * C(0, 0, -HD - 26)
	part(exit, V(46, 3, 50), pad * C(0, -1.5, 0), RGB(214, 164, 108))
	for x = -2, 2 do for z = -2, 2 do part(exit, V(8.9, 0.1, 9.7), pad * C(x * 9.1, 0.02, z * 9.9), SAND:Lerp(RGB(250, 214, 150), rng:NextNumber(0, 0.8)), nil, Build.SOFT) end end
	for _, s in { -1, 1 } do
		part(exit, V(1, 60, 50), pad * C(s * 22.6, 30, 0), SAND, nil, { Transparency = 1 })
		for i = -1, 1 do part(exit, V(3, 3.2, 14), pad * C(s * 21.4, 1.6, i * 16), SAND:Lerp(SHADE, 0.3 + i * 0.2)) end
		part(exit, V(HW, HH + 14, 3), at * C(s * (HW / 2 + ARCH + 0.5), HH / 2 + 7, -HD - 3.4), SHADE) -- the pyramid's outer wall
	end
	part(exit, V(HW, HH - 7, 3), at * C(0, 20.4 + (HH - 7) / 2, -HD - 3.5), SHADE)
	part(exit, V(46, 60, 1), pad * C(0, 30, -25), SAND, nil, { Transparency = 1 })
	Build.light(part(exit, V(1, 1, 1), pad * C(0, 14, 0), GOLD, nil, Build.GHOST), RGB(255, 226, 170), 50, 0.7)
	outside(m, at)
	return portals
end

-- An empty room. Its pivot is the middle of the floor; the way back is in the -Z wall.
local function roomShell(lab, n, cf)
	local m, room = model(lab, "Room" .. n), ROOMS[n]
	local R, rng = Tomb.ROOM / 2, Random.new(n)
	m.WorldPivot = cf
	local s0 = model(m, "Shell")
	part(s0, V(R * 2 + 4, 2, R * 2 + 4), cf * C(0, -1, 0), RGB(112, 78, 62))
	for x = -2, 2 do
		for z = -2, 2 do part(s0, V(9.8, 0.06, 9.8), cf * C(x * 10, 0.02, z * 10), RGB(196, 168, 138):Lerp(RGB(172, 142, 120), rng:NextNumber()), nil, Build.SOFT) end
	end
	local function wall(at, w) -- +Z looks into the room
		blocks(s0, at, -w / 2, w / 2, 0, 16, 4, rng)
		cornice(s0, at, w, 15, 1.8)
		part(s0, V(w, 0.4, 0.4), at * C(0, 0.3, 0.5), room.Color, NEON, Build.SOFT)
		part(s0, V(w, 1.4, 4), at * C(0, 16.8, -1.2), SAND)
	end
	local back = cf * C(0, 0, -R)
	wall(back, R * 2 + 4)
	carve(s0, "cat", back * C(-18, 8, 0.6), 1.1)
	carve(s0, "ankh", back * C(18, 8, 0.6), 1.1)
	for _, s in { -1, 1 } do
		local side = cf * C(s * R, 0, 0) * A(0, rad(-s * 90), 0)
		wall(side, R * 2)
		torch(s0, side * C(0, 7.5, 0.3), 22)
		carve(s0, s == 1 and "water" or "fish", side * C(-13, 8, 0.6), 1.1)
		carve(s0, s == 1 and "eye" or "pyramid", side * C(13, 8, 0.6), 1.1)
		part(s0, V(3.4, 18, 3.4), cf * C(s * (R + 0.8), 9, R + 0.2), STONE)
		heap(s0, cf * C(s * (R - 2), 0, -R + 2), 8, 7, 2.6)
	end
	part(s0, V(R * 2 + 4, 40, 1), cf * C(0, 8, R + 0.5), SAND, nil, { Transparency = 1 }) -- the open side
	part(s0, V(R * 2, 0.4, 0.4), cf * C(0, 0.2, R - 0.2), room.Color, NEON, Build.SOFT)
	part(s0, V(R * 2 + 4, 2, R * 2 + 4), cf * C(0, 19, 0), SAND, nil, { Transparency = 1, Name = "Ceiling" }) -- nobody jumps out
	Shell.doorway(s0, "Way out", back, RGB(70, 225, 255), true, STONE)
	surround(s0, back, rng)
	dim(s0)
	local help = Shell.wallButton(s0, "Help", back * C(-10.4, 4.6, 0.3), "?", 21, RGB(255, 200, 30), RGB(255, 190, 40))
	local reset = Shell.wallButton(s0, "Reset", back * C(10.4, 4.6, 0.3), nil, nil, RGB(255, 95, 70), RGB(255, 90, 60))
	Build.light(part(s0, V(1, 1, 1), cf * C(0, 17, 0), room.Color, nil, Build.GHOST), RGB(255, 230, 200), 46, 0.5)
	return m, back, help, reset
end

Tomb.pot, Tomb.heap, Tomb.pyramid, Tomb.fire = pot, heap, pyramid, fire -- the puzzles use them too

function Tomb.build(lab, at)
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

-- A golden ankh to carry around, tag = its number.
function Tomb.item(parent, name, cf, tag)
	return Build.rigid(parent, name, cf, function(root)
		Props.face(root, "Ankh", 4.6, cf)
		for _, side in { 0, math.pi } do
			text(part(root, V(1.5, 1.5, 0.1), cf * A(0, side, 0) * C(0, 0.1, 0.62), GOLD, nil, { Transparency = 1 }), tag, DARK, 60)
		end
		Build.light(root, RGB(255, 210, 100), 14, 2)
	end)
end

-- The ankh floats up to its slot and is pushed into the stone.
function Tomb.plug(at, n, glide)
	local hole = at * slot(n)
	glide(0, hole * C(0, 0, 6) * A(0, math.pi, 0))
	glide(0.45, hole * C(0, 0, 2.6))
	glide(0.3, hole * C(0, 0, 0.35))
end

return Tomb
