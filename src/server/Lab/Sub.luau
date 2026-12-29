-- Builds one team's submarine: the hall with the octopus asleep on the hatch, the sunny deck outside, and the room shells.
local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Build = require(Shared.Build)
local Shell = require(script.Parent.Shell)
local Props = require(script.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part, text, model = Build.part, Build.text, Build.model
local NEON = Enum.Material.Neon
local ROOMS = Config.Escapes.Submarine.Rooms
local CREAM, GREEN, CORAL = RGB(236, 220, 188), RGB(92, 146, 128), RGB(206, 110, 86)
local COPPER, BRASS, DARK, STEEL = RGB(146, 94, 72), RGB(204, 154, 76), RGB(40, 34, 44), RGB(112, 124, 130)
local PLANK, WOOD = RGB(158, 104, 70), RGB(112, 70, 48)
local WARM = RGB(255, 220, 168)
local QUIET = { CanCollide = false, CastShadow = false }
local PAINTS = { CORAL, RGB(74, 150, 140), RGB(226, 178, 74), RGB(96, 158, 96), RGB(84, 122, 180), RGB(168, 92, 130) }
local FISH = { RGB(240, 140, 60), RGB(244, 200, 80), RGB(110, 180, 120), RGB(150, 120, 210), RGB(236, 120, 140) }

local Sub = {}
Sub.HALL = V(110, 40, 112)
Sub.KEYHOLE = V(28, 11, -54.6) -- the middle of the nine shells, seen from the middle of the hall
Sub.ROOM = 50
local HW, HH, HD = Sub.HALL.X / 2, Sub.HALL.Y, Sub.HALL.Z / 2
local SIDE, IN = 24, 14 -- the walls go straight up to here, then lean in this far
local HOLE = { Y = 7, R = 10 } -- the round way out
Sub.OCTO = { Size = 21, Y = 27.4, Z = 5, EyeX = 3.7, EyeY = -0.6, Face = 8.5, Arm = 17 } -- Face: from the middle of the head to its front

local function slot(n) -- shell n, looking out of the wall
	return C(Sub.KEYHOLE + V(((n - 1) % 3 - 1) * 5.4, (1 - math.floor((n - 1) / 3)) * 5.7, 0))
end
local function portal(n, at) -- doorway n: 1-4 on the left wall, 5-9 on the right
	return n <= 4 and at * C(-HW, 0, 44 - (n - 1) * 22) * A(0, rad(90), 0) or at * C(HW, 0, -44 + (n - 5) * 22) * A(0, rad(-90), 0)
end

local function soft(color) return color:Lerp(CREAM, 0.18) end -- pearls: matte, a little pale

local function rivets(m, cf, from, to, many) -- a row of them
	for i = 0, many do Build.blob(m, V(0.6, 0.6, 0.4), cf * C(from:Lerp(to, i / many)), BRASS, nil, QUIET) end
end

-- A painted wall from x0,y0 to x1,y1. +Z of cf looks at the players.
local function wall(m, cf, x0, x1, y0, y1, color)
	part(m, V(x1 - x0, y1 - y0, 3), cf * C((x0 + x1) / 2, (y0 + y1) / 2, -1.6), color or CREAM)
end

-- Riveted plates along the foot of a wall.
local function plates(m, cf, x0, x1, h, color)
	if x1 - x0 < 1 then return end
	local count = math.max(1, math.round((x1 - x0) / 7))
	local step = (x1 - x0) / count
	for i = 1, count do
		local x = x0 + (i - 0.5) * step
		part(m, V(step - 0.16, h, 0.4), cf * C(x, h / 2, 0), i % 2 == 0 and color or color:Lerp(DARK, 0.07), nil, QUIET)
		if step > 3 then for _, s in { -1, 1 } do Build.blob(m, V(0.5, 0.5, 0.35), cf * C(x + s * (step / 2 - 0.7), h - 0.9, 0.25), BRASS, nil, QUIET) end end
	end
	part(m, V(x1 - x0, 0.8, 1), cf * C((x0 + x1) / 2, h, 0.2), COPPER, nil, QUIET)
	part(m, V(x1 - x0, 0.9, 0.8), cf * C((x0 + x1) / 2, 0.45, 0.15), COPPER, nil, QUIET)
end

-- A fish that looks at +X, flat enough to swim behind a window. The client moves it.
local function fish(parent, cf, s, color, range, speed)
	local f = Build.rigid(parent, "Swim", cf, function(p)
		local d = Build.pen(p, cf, s)
		d.ball(V(2, 1.4, 0.5), V(0, 0, 0), color)
		d.ball(V(0.36, 1.2, 0.54), V(0.25, 0, 0), CREAM)
		d.ball(V(0.9, 1.2, 0.3), V(-1.2, 0, 0), color:Lerp(CREAM, 0.25))
		d.ball(V(0.7, 0.5, 0.3), V(0, 0.75, 0), color:Lerp(CREAM, 0.25))
		for _, z in { -1, 1 } do
			d.ball(V(0.36, 0.36, 0.2), V(0.62, 0.18, z * 0.2), RGB(255, 252, 244))
			d.ball(V(0.2, 0.2, 0.16), V(0.68, 0.18, z * 0.26), DARK)
		end
	end)
	f:SetAttribute("Home", cf)
	f:SetAttribute("Range", range)
	f:SetAttribute("Speed", speed)
end

-- A round window with the sea behind it. cf: its middle, +Z into the room.
local function porthole(m, cf, dia, seed)
	local rng = Random.new(seed)
	Build.wheel(m, dia + 2.2, 0.9, cf * C(0, 0, 0.1), COPPER, nil, QUIET)
	Build.wheel(m, dia + 0.9, 1.1, cf * C(0, 0, 0.12), BRASS, nil, QUIET)
	Build.wheel(m, dia, 0.5, cf * C(0, 0, 0.46), RGB(30, 104, 124), NEON, QUIET)
	Build.wheel(m, dia * 0.66, 0.5, cf * C(0, dia * 0.12, 0.48), RGB(40, 122, 140), NEON, QUIET)
	for i = 1, 10 do Build.blob(m, V(0.7, 0.7, 0.5), cf * A(0, 0, i * math.pi / 5) * C(0, dia / 2 + 0.75, 0.6), BRASS, nil, QUIET) end
	for i = 1, 3 do -- seaweed
		local x, h = rng:NextNumber(-0.26, 0.26) * dia, dia * rng:NextNumber(0.26, 0.42)
		Build.blob(m, V(0.5, h, 0.2), cf * C(x, h / 2 - dia * 0.42, 0.74) * A(0, 0, rad(rng:NextNumber(-14, 14))), RGB(52, 140, 104), nil, QUIET)
	end
	fish(m, cf * C(0, dia * rng:NextNumber(0, 0.18), 0.86), dia * 0.15, FISH[seed % #FISH + 1], dia * 0.27, rng:NextNumber(0.35, 0.7))
end

local function gauge(m, cf, dia, turn)
	Build.wheel(m, dia, 0.6, cf, BRASS, nil, QUIET)
	Build.wheel(m, dia * 0.8, 0.7, cf, RGB(250, 244, 226), nil, QUIET)
	for i = -2, 2 do part(m, V(dia * 0.05, dia * 0.12, 0.1), cf * A(0, 0, rad(i * 45)) * C(0, dia * 0.31, 0.38), DARK, nil, QUIET) end
	part(m, V(dia * 0.07, dia * 0.36, 0.1), cf * A(0, 0, rad(turn)) * C(0, dia * 0.13, 0.42), CORAL, nil, QUIET)
end

local function valve(m, cf, dia, color) -- a little hand wheel
	for i = 1, 10 do part(m, V(dia * 0.32, dia * 0.12, dia * 0.12), cf * A(0, 0, i * math.pi / 5) * C(0, dia * 0.44, 0), color, nil, QUIET) end
	for i = 0, 2 do part(m, V(dia * 0.86, dia * 0.1, dia * 0.1), cf * A(0, 0, i * math.pi / 3), color, nil, QUIET) end
	Build.wheel(m, dia * 0.24, dia * 0.24, cf, BRASS, nil, QUIET)
end

local function pipe(m, cf, points, color, w) -- through the points, measured from cf
	w = w or 1.4
	for i, a in points do
		Build.blob(m, V(1, 1, 1) * w * 1.16, cf * C(a), color, nil, QUIET)
		local b = points[i + 1]
		if b then
			local aim = CFrame.lookAt((cf * C((a + b) / 2)).Position, (cf * C(b)).Position, (b - a).Unit:Cross(V(0.3, 0.2, 1)))
			Build.wheel(m, w, (b - a).Magnitude, aim, color, nil, QUIET)
			for _, k in { -0.32, 0.32 } do Build.wheel(m, w * 1.36, 0.7, aim * C(0, 0, k * (b - a).Magnitude), BRASS, nil, QUIET) end
		end
	end
end

local function puddle(m, cf, dia)
	for i, b in { V(0, 1, 0), V(0.42, 0.55, 0.16), V(-0.4, 0.5, -0.12) } do
		Build.disc(m, dia * b.Y, 0.05 + i * 0.012, cf * C(b.X * dia, 0.08, b.Z * dia), RGB(122, 142, 142), nil, QUIET)
	end
end

local function drip(m, cf, fall) -- cf: where the drops come from
	local e = Instance.new("ParticleEmitter")
	e.Color, e.Size, e.Transparency = ColorSequence.new(RGB(150, 214, 230)), NumberSequence.new(0.3), NumberSequence.new(0.25)
	e.Rate, e.Speed, e.Acceleration = 1.6, NumberRange.new(0), V(0, -30, 0)
	e.Lifetime = NumberRange.new(math.sqrt(2 * fall / 30))
	e.Parent = part(m, V(0.4, 0.2, 0.4), cf, CREAM, nil, Build.GHOST)
end

local function barrel(m, cf, h)
	Build.disc(m, h * 0.7, h, cf * C(0, h / 2, 0), PLANK)
	Build.disc(m, h * 0.82, h * 0.56, cf * C(0, h / 2, 0), PLANK, nil, QUIET)
	for _, y in { 0.2, 0.8 } do Build.disc(m, h * 0.84, h * 0.09, cf * C(0, h * y, 0), STEEL, nil, QUIET) end
	Build.disc(m, h * 0.6, 0.1, cf * C(0, h + 0.02, 0), WOOD, nil, QUIET)
end

local function chest(m, cf, w) -- open and full of gold
	part(m, V(w, w * 0.45, w * 0.62), cf * C(0, w * 0.22, 0), WOOD)
	for _, x in { -0.42, 0, 0.42 } do part(m, V(w * 0.09, w * 0.47, w * 0.65), cf * C(x * w, w * 0.23, 0), BRASS, nil, QUIET) end
	for i = 1, 14 do Build.disc(m, w * 0.15, w * 0.04, cf * C(math.sin(i * 7) * w * 0.38, w * 0.46 + (i % 3) * w * 0.03, math.cos(i * 5) * w * 0.22) * A(math.sin(i) * 0.6, 0, math.cos(i * 3) * 0.6), RGB(236, 188, 70), nil, QUIET) end
	local lid = cf * C(0, w * 0.45, -w * 0.31) * A(rad(-65), 0, 0)
	part(m, V(w, w * 0.16, w * 0.62), lid * C(0, 0, w * 0.31), WOOD, nil, QUIET)
	for _, x in { -0.42, 0, 0.42 } do part(m, V(w * 0.09, w * 0.18, w * 0.65), lid * C(x * w, 0, w * 0.31), BRASS, nil, QUIET) end
end

local function anchor(m, cf, h, color) -- leaning on something, +Z to the front
	part(m, V(h * 0.1, h * 0.8, h * 0.1), cf * C(0, h * 0.48, 0), color, nil, QUIET)
	part(m, V(h * 0.42, h * 0.09, h * 0.1), cf * C(0, h * 0.74, 0), color, nil, QUIET)
	for i = 0, 7 do part(m, V(h * 0.09, h * 0.07, h * 0.08), cf * C(0, h * 0.96, 0) * A(0, 0, i * math.pi / 4) * C(0, h * 0.08, 0), color, nil, QUIET) end
	for i = -5, 5 do part(m, V(h * 0.1, h * 0.11, h * 0.1), cf * C(0, h * 0.42, 0) * A(0, 0, rad(i * 13)) * C(0, -h * 0.36, 0), color, nil, QUIET) end
	for _, s in { -1, 1 } do Build.triangle(m, h * 0.2, h * 0.18, h * 0.1, cf * C(s * h * 0.34, h * 0.32, 0) * A(0, 0, rad(-s * 16)), color, nil, QUIET) end
end

-- A glass tube full of rising bubbles. The client moves them.
local function tube(m, cf, dia, h)
	for _, y in { 0.6, h - 0.6 } do Build.disc(m, dia + 1.2, 1.2, cf * C(0, y, 0), COPPER) end
	Build.disc(m, dia, h - 2, cf * C(0, h / 2, 0), RGB(96, 186, 196), nil, { Transparency = 0.6, CastShadow = false })
	for i = 1, 6 do
		local size = 0.5 + i % 3 * 0.3
		local b = Build.blob(m, V(size, size, size), cf * C(0, 2, 0), RGB(226, 248, 250), nil, { Transparency = 0.25, CanCollide = false, CastShadow = false, Name = "Bubble" })
		b:SetAttribute("Foot", cf * C(math.sin(i * 2.4) * dia * 0.28, 1.6, math.cos(i * 2.4) * dia * 0.28))
		b:SetAttribute("High", h - 3.2)
		b:SetAttribute("Phase", i / 6)
	end
end

-- The frame of a ship's door: painted metal with rivets, a dark hole, and a thick door that stands open. The client shuts it.
local function shipDoor(d, cf, color, glow, leaf)
	for _, p in d:GetChildren() do if p.Name == "Edge" or p.Name == "Sheet" then p:Destroy() end end
	local paint = color:Lerp(DARK, 0.18)
	for _, s in { -1, 1 } do
		part(d, V(2.2, 13.8, 2.8), cf * C(s * 5.8, 6.9, 0.4), paint)
		rivets(d, cf, V(s * 5.8, 1.4, 1.9), V(s * 5.8, 12.4, 1.9), 5)
	end
	part(d, V(13.8, 2.2, 2.8), cf * C(0, 13.7, 0.4), paint)
	rivets(d, cf, V(-3.4, 13.7, 1.9), V(3.4, 13.7, 1.9), 3)
	for i = 0, 9 do part(d, V(1.9, 1.95, 2.7), cf * C(0, 7.9, 0.4) * A(0, 0, rad(9 + i * 18)) * C(5.6, 0, 0), paint, nil, QUIET) end -- a round top
	part(d, V(9.6, 0.5, 2.6), cf * C(0, 0.25, 0.5), paint, nil, QUIET)
	local night = RGB(20, 26, 38)
	Shell.gradient(d, 9.4, 12.6, cf * C(0, 6.3, 0.3), { night, night, night:Lerp(color, glow * 0.4), night:Lerp(color, glow) })
	if not leaf then return end
	local m, shut = model(d, "Leaf"), cf * C(0, 6.4, 1.5)
	part(m, V(9.2, 7.5, 0.9), shut * C(0, -2.25, 0), color, nil, QUIET)
	Build.wheel(m, 9.2, 0.9, shut * C(0, 1.5, 0), color, nil, QUIET)
	for _, z in { -0.5, 0.5 } do
		Build.wheel(m, 3.6, 0.3, shut * C(0, 2.2, z), COPPER, nil, QUIET)
		Build.wheel(m, 2.7, 0.4, shut * C(0, 2.2, z), RGB(44, 116, 132), nil, QUIET)
	end
	valve(m, shut * C(0, -1.8, 0.9), 2.8, BRASS)
	m.WorldPivot = cf * C(-4.6, 6.4, 1.5)
	m:PivotTo(m.WorldPivot * A(0, rad(-112), 0))
end

local function dim(d) -- the doorways light up less than in the lab
	for _, l in d:GetDescendants() do if l:IsA("PointLight") then l.Brightness = 0.2 end end
end

local function planks(m, cf, w, long, rng)
	local wide = 4.6
	local half = math.floor(w / wide / 2)
	wide = w / (half * 2 + 1)
	for x = -half, half do
		local z = -long / 2
		while z < long / 2 - 0.1 do
			local l = math.min(rng:NextNumber(12, 30), long / 2 - z)
			if long / 2 - z - l < 5 then l = long / 2 - z end
			part(m, V(wide - 0.12, 0.06, l - 0.12), cf * C(x * wide, 0.02, z + l / 2), PLANK:Lerp(WOOD, rng:NextNumber(0, 0.45)), nil, Build.SOFT)
			z += l
		end
	end
end

---------------------------------------------------------------- the octopus

local function octopus(m, d) -- d: on the floor in the middle of the back wall, +Z into the hall
	local O = Sub.OCTO
	local mid = d * C(0, HOLE.Y, 0)
	part(m, V(HOLE.R * 2 + 1, 20, 2), d * C(0, 10, -1), COPPER, nil, { Transparency = 1, Name = "VaultBlocker" }) -- the only solid bit of the hatch
	for i = 0, 27 do -- the ring around the way out
		local a = i * math.pi * 2 / 28
		if HOLE.Y + math.sin(a) * HOLE.R > -1.5 then
			part(m, V(2.4, HOLE.R * 0.25, 2.4), mid * A(0, 0, a) * C(HOLE.R + 0.9, 0, 0.4), i % 2 == 0 and COPPER or COPPER:Lerp(DARK, 0.1), nil, QUIET)
			Build.blob(m, V(0.9, 0.9, 0.6), mid * A(0, 0, a) * C(HOLE.R + 0.9, 0, 1.7), BRASS, nil, QUIET)
		end
	end

	local vault = model(m, "Vault")
	local hatch = model(vault, "Hatch")
	Build.wheel(hatch, HOLE.R * 2 - 0.1, 1.2, mid * C(0, 0, 0.3), GREEN)
	Build.wheel(hatch, HOLE.R * 1.6, 0.5, mid * C(0, 0, 1), GREEN:Lerp(DARK, 0.18))
	Build.wheel(hatch, HOLE.R * 1.45, 0.6, mid * C(0, 0, 1.05), GREEN:Lerp(CREAM, 0.08))
	for i = 1, 16 do Build.blob(hatch, V(0.9, 0.9, 0.6), mid * A(0, 0, i * math.pi / 8) * C(0, HOLE.R * 0.9, 1), BRASS) end
	valve(hatch, mid * C(0, -0.6, 2), 7, BRASS)
	hatch.WorldPivot = mid * C(-HOLE.R, 0, 0)

	-- the head: asleep. The client opens the eyes
	local head, at = model(vault, "Head"), d * C(0, O.Y, O.Z)
	Props.face(head, "OctoHead", O.Size, at)
	for _, s in { -1, 1 } do
		local eye = at * C(s * O.EyeX, O.EyeY, O.Face) * A(rad(-6), rad(s * 22), 0)
		for _, e in {
			Build.blob(head, V(3.8, 4.4, 1.6), eye, RGB(255, 252, 244)),
			Build.blob(head, V(2.2, 2.8, 0.9), eye * C(-s * 0.3, -0.1, 0.55), RGB(46, 30, 60)),
			Build.blob(head, V(0.9, 0.9, 0.4), eye * C(-s * 0.3 + 0.4, 0.7, 1), RGB(255, 255, 255)),
		} do e.Name, e.Transparency = "Open", 1 end
		for i = -4, 4 do -- a closed eye: a dark smile
			local lid = part(head, V(0.62, 0.42, 0.5), eye * C(i * 0.46, -0.7 + i * i * 0.07, 0.95 - i * i * 0.025) * A(0, 0, rad(i * 9)), RGB(58, 34, 84))
			lid.Name = "Shut"
		end
	end
	head.WorldPivot = d * C(0, O.Y - O.Size / 2, O.Z)

	-- six arms around the hatch. x, y of the shoulder, how it hangs, and how far it swings away when it wakes up
	for i, a in { { -8.6, 18.4, -26, -98, 3.4 }, { 8.6, 18.4, 26, 98, 3.4 }, { -5.4, 17.6, -4, -62, 4.8 }, { 5.4, 17.6, 4, 62, 4.8 }, { -2.2, 17.2, 14, -34, 3.6 }, { 2.2, 17.2, -14, 34, 3.6 } } do
		local shoulder = d * C(a[1], a[2], a[5])
		local flip = rad(a[1] < 0 and 90 or -90) -- the suckers hold the hatch, the tips curl outwards
		local arm = Props.face(vault, "OctoArm", O.Arm - (i > 4 and 3 or 0), shoulder * A(0, 0, rad(a[3])) * C(0, -(O.Arm - (i > 4 and 3 or 0)) * 0.46, 0) * A(0, flip, 0))
		arm.Name = "Arm" .. i
		arm:SetAttribute("Shoulder", shoulder)
		arm:SetAttribute("Swing", a[4])
	end
	for i = 1, 3 do
		local z = text(part(vault, V(4, 4, 0.1), at * C(11 + i * 0.2, 3, 4), CREAM, nil, { Transparency = 1 }), "Z", RGB(98, 66, 136), 24)
		z.Parent.Parent.Name = "Snore" .. i
	end
	for _, p in vault:GetDescendants() do if p:IsA("BasePart") then p.CanCollide = false end end
	vault.WorldPivot = d
end

---------------------------------------------------------------- outside

local function flat(r, g, b) return RGB(r * 0.66, g * 0.66, b * 0.66) end

local function outside(m, at) -- a calm sea, an island with palms and a big sun. Partly neon, so it looks sunny from inside
	local out, rng = model(m, "Outside"), Random.new(8)
	local sky = { RGB(84, 172, 232), RGB(126, 202, 242), RGB(190, 230, 242), RGB(252, 232, 196) }
	Shell.gradient(out, 520, 220, at * C(0, 85, -HD - 230), sky)
	for _, s in { -1, 1 } do Shell.gradient(out, 260, 220, at * C(s * 200, 85, -HD - 110) * A(0, rad(-s * 90), 0), sky) end
	Shell.gradient(out, 520, 260, at * C(0, 190, -HD - 110) * A(math.pi / 2, 0, 0), { sky[1], sky[1] })
	part(out, V(400, 2, 230), at * C(0, -5, -HD - 117), flat(64, 176, 204), NEON, QUIET)
	for i = 1, 40 do -- little waves
		part(out, V(rng:NextNumber(4, 12), 0.1, 0.7), at * C(rng:NextNumber(-150, 150), -3.95, -HD - rng:NextNumber(40, 215)), flat(170, 226, 236), NEON, QUIET)
	end
	Build.wheel(out, 44, 1, at * C(56, 62, -HD - 224), flat(255, 236, 170), NEON, QUIET)
	-- the island
	Build.blob(out, V(130, 20, 60), at * C(-22, -6, -HD - 160), flat(246, 222, 164), NEON, QUIET)
	Build.blob(out, V(84, 40, 44), at * C(-34, -4, -HD - 170), flat(104, 184, 98), NEON, QUIET)
	Build.blob(out, V(50, 64, 34), at * C(-46, -4, -HD - 178), flat(84, 164, 92), NEON, QUIET)
	for _, p in { V(6, 0, -142), V(-14, 0, -136), V(22, 0, -156), V(-62, 0, -146) } do -- palms
		local foot, lean = at * C(p.X, 1, -HD + p.Z), rng:NextNumber(-12, 12)
		for i = 0, 6 do part(out, V(2.4 - i * 0.14, 4.4, 2), foot * A(0, 0, rad(lean)) * C(math.sin(i / 3) * 1.6, 2 + i * 4, 0) * A(0, 0, rad(-i * 2)), flat(168, 118, 76), NEON, QUIET) end
		local top = foot * A(0, 0, rad(lean)) * C(2, 29, 0)
		for i = 0, 6 do Build.blob(out, V(17, 2.4, 1.4), top * A(0, 0, rad(i * 180 / 6)) * C(8, -1 + math.sin(i * math.pi / 6) * -2, i % 2) * A(0, 0, rad(i < 3 and -24 or 24)), flat(80 + i * 6, 172, 88), NEON, QUIET) end
		for _, s in { -1, 1 } do Build.blob(out, V(2.6, 2.6, 2.6), top * C(s * 1.6, -2, 1.6), flat(140, 88, 56), NEON, QUIET) end
	end
	for _, s in { V(70, 0, -120), V(-100, 0, -110) } do -- two little sailing boats
		local cf = at * C(s.X, -4, -HD + s.Z)
		part(out, V(16, 3.4, 4), cf * C(0, 1.6, 0), flat(222, 96, 74), NEON, QUIET)
		part(out, V(0.7, 18, 0.7), cf * C(0, 11, 0), flat(150, 104, 70), NEON, QUIET)
		Build.triangle(out, 12, 14, 0.4, cf * C(4, 12, 0), flat(255, 248, 232), NEON, QUIET)
	end
	for i = 1, 7 do
		local cf = at * C(rng:NextNumber(-150, 150), rng:NextNumber(62, 110), -HD - 218)
		for k = -1, 1 do Build.blob(out, V(26, 14 - math.abs(k) * 4, 4), cf * C(k * 12, -math.abs(k) * 2, i * 0.3), flat(255, 252, 244), NEON, QUIET) end
	end
end

---------------------------------------------------------------- the hall

local function hall(lab, at)
	local m, rng = model(lab, "Hall"), Random.new(6)
	part(m, V(HW * 2 + 6, 2, HD * 2 + 6), at * C(0, -1, 0), WOOD)
	planks(m, at, HW * 2, HD * 2, rng)

	local left, right = at * C(-HW, 0, 0) * A(0, rad(90), 0), at * C(HW, 0, 0) * A(0, rad(-90), 0)
	local back, front = at * C(0, 0, -HD), at * C(0, 0, HD) * A(0, math.pi, 0)
	-- the hull: straight walls that lean in at the top
	local slope = math.atan2(IN, HH - SIDE)
	local long = math.sqrt(IN * IN + (HH - SIDE) ^ 2)
	for k, s in { left, right } do
		wall(m, s, -HD - 3, HD + 3, 0, SIDE + 1)
		local lean = s * C(0, (SIDE + HH) / 2, IN / 2) * A(slope, 0, 0)
		part(m, V(HD * 2 + 6, long + 2, 1), lean * C(0, 0, -0.5), GREEN)
		part(m, V(HD * 2, 1.8, 1.6), s * C(0, SIDE, 0.4), COPPER, nil, QUIET)
		rivets(m, s, V(-HD + 2, SIDE, 1.3), V(HD - 2, SIDE, 1.3), 26)
		for i, z in { -44, -22, 0, 22, 44 } do porthole(m, lean * C(z, -0.5, 0.2), 9.4, k * 10 + i) end
	end
	part(m, V((HW - IN) * 2 + 4, 2, HD * 2 + 6), at * C(0, HH + 1, 0), GREEN:Lerp(DARK, 0.12), nil, { Name = "Ceiling" })
	for _, z in { -HD + 0.8, -33, -11, 11, 33, HD - 0.8 } do -- ribs
		for _, s in { -1, 1 } do
			part(m, V(1.8, SIDE, 2), at * C(s * (HW - 0.6), SIDE / 2, z), COPPER, nil, QUIET)
			part(m, V(1.8, long + 1, 2), at * C(s * (HW - IN / 2 - 0.5), (SIDE + HH) / 2 - 0.4, z) * A(0, 0, s * slope), COPPER, nil, QUIET)
			local side = s == -1 and left or right
			rivets(m, side * C(s * -z, 0, 0), V(0, 3, 1.7), V(0, SIDE - 3, 1.7), 6)
		end
		part(m, V((HW - IN) * 2, 1.6, 2), at * C(0, HH - 0.8, z), COPPER, nil, QUIET)
	end

	-- front and back: painted plates, and a round hole in the back
	wall(m, front, -HW, HW, 0, HH)
	wall(m, back, -HW, -HOLE.R - 1, 0, HH)
	wall(m, back, HOLE.R + 1, HW, 0, HH)
	wall(m, back, -HOLE.R - 1, HOLE.R + 1, HOLE.Y + HOLE.R + 0.5, HH, CORAL)
	for i = 0, 21 do -- the corners around the hole
		local x = -HOLE.R - 1 + i + 0.5
		local h = math.sqrt(math.max(0, HOLE.R ^ 2 - x * x))
		local up, down = HOLE.Y + h, HOLE.Y - h
		part(m, V(1, HOLE.Y + HOLE.R + 0.5 - up, 3), back * C(x, (HOLE.Y + HOLE.R + 0.5 + up) / 2, -1.6), CORAL, nil, { CanCollide = false })
		if down > 0.05 then part(m, V(1, down, 3), back * C(x, down / 2, -1.6), CORAL, nil, { CanCollide = false }) end
	end
	for _, w in { back, front } do
		for _, s in { -1, 1 } do
			part(m, V(14, 13, 0.5), w * C(s * 47, 30, 0.1), CORAL, nil, QUIET)
			part(m, V(1.6, HH, 1.2), w * C(s * 39.4, HH / 2, 0.3), COPPER, nil, QUIET)
			part(m, V(1.6, HH, 1.2), w * C(s * 14.6, HH / 2, 0.3), COPPER, nil, QUIET)
			rivets(m, w, V(s * 39.4, 2, 1), V(s * 39.4, HH - 3, 1), 9)
			rivets(m, w, V(s * 14.6, 2, 1), V(s * 14.6, HH - 3, 1), 9)
		end
		part(m, V(HW * 2, 1.6, 1.2), w * C(0, HH - 0.9, 0.35), COPPER, nil, QUIET)
	end
	part(m, V(27.6, HH - 18, 0.5), back * C(0, 18 + (HH - 18) / 2, 0.02), CORAL, nil, QUIET) -- behind the head

	for k, side in { { left, { -44, -22, 0, 22 } }, { right, { -44, -22, 0, 22, 44 } } } do -- along the left wall x is -z, along the right wall it is z
		local x = -HD
		for _, door in side[2] do
			plates(m, side[1], x, door - 7, 7, CORAL)
			x = door + 7
		end
		plates(m, side[1], x, HD, 7, CORAL)
		for i, z in { -33, -11, 11, 33 } do -- pipes and gauges next to the ribs
			gauge(m, side[1] * C(z + 2.6, 11.5, 0.5), 3, (i * 67 + k * 40) % 180 - 90)
			gauge(m, side[1] * C(z + 2.6, 15, 0.5), 2.4, (i * 31 + k * 90) % 180 - 90)
			pipe(m, side[1], { V(z - 2.6, 7.4, 1), V(z - 2.6, 21.6, 1), V(z - 2.6, 21.6, 0) }, PAINTS[(i + k * 2) % #PAINTS + 1])
			valve(m, side[1] * C(z - 2.6, 13, 2.2), 2.6, PAINTS[(i + k * 2 + 2) % #PAINTS + 1])
		end
	end
	plates(m, front, -HW, HW, 7, CORAL)
	plates(m, back, -HW, -15.6, 7, CORAL)
	plates(m, back, 15.6, HW, 7, CORAL)

	-- lanterns
	for _, z in { -28, 0, 28 } do
		for _, x in { -18, 18 } do
			local lamp = at * C(x, 27, z)
			part(m, V(0.3, HH - 30, 0.3), lamp * C(0, (HH - 24) / 2, 0), DARK, nil, QUIET)
			Build.disc(m, 1.4, 0.8, lamp * C(0, 3, 0), COPPER, nil, QUIET)
			Build.disc(m, 3.4, 0.6, lamp * C(0, 2.3, 0), COPPER, nil, QUIET)
			Build.disc(m, 2.2, 3.6, lamp * C(0, 0.3, 0), RGB(200, 164, 100), NEON, QUIET)
			for i = 0, 5 do part(m, V(0.26, 3.8, 0.26), lamp * A(0, i * math.pi / 3, 0) * C(1.35, 0.3, 0), COPPER, nil, QUIET) end
			Build.disc(m, 3.2, 0.6, lamp * C(0, -1.7, 0), COPPER, nil, QUIET)
			Build.light(part(m, V(1, 1, 1), lamp * C(0, -3, 0), WARM, nil, Build.GHOST), WARM, 40, 0.42)
		end
	end

	-- doorways, their numbers and the painted lines to the shells
	local portals = {}
	for n, room in ROOMS do
		local cf = portal(n, at)
		local d = Shell.doorway(m, "Door" .. n, cf, room.Color, room.Ready, room.Color:Lerp(DARK, 0.18))
		shipDoor(d, cf, room.Color, 0.5, room.Ready)
		part(d, V(13, 5.6, 0.8), cf * C(0, 18, 0.4), COPPER)
		part(d, V(12.4, 5, 0.8), cf * C(0, 18, 0.5), CREAM)
		text(part(d, V(6, 3.2, 0.1), cf * C(0, 18.9, 0.95), CREAM, nil, { Transparency = 1, Name = "Number" }), tostring(n), room.Color:Lerp(DARK, 0.4), 28)
		text(part(d, V(11.6, 1.8, 0.1), cf * C(0, 16.6, 0.95), CREAM, nil, { Transparency = 1 }), room.Name, DARK, 40)
		if room.Ready then
			portals[n] = cf
			Build.light(part(d, V(1, 1, 1), cf * C(0, 5, 9), room.Color, nil, Build.GHOST), room.Color, 16, 0.25)
			local line = model(m, "Line" .. n)
			Shell.line(line, n, at, cf, Sub.HALL, Sub.KEYHOLE, room.Color)
			for _, p in line:GetChildren() do p.Material = Enum.Material.SmoothPlastic end -- painted, not glowing
		end
		dim(d)
	end

	octopus(m, back)

	---------------------------------------------------------------- one shell per pearl
	local k = at * C(Sub.KEYHOLE)
	part(m, V(19, 19.4, 1), k * C(0, 0, -1.2), COPPER)
	part(m, V(18, 18.4, 1), k * C(0, 0, -1), GREEN:Lerp(DARK, 0.12))
	for _, x in { -1, 1 } do for _, y in { -1, 1 } do Build.blob(m, V(0.9, 0.9, 0.6), k * C(x * 8.4, y * 8.6, -0.45), BRASS, nil, QUIET) end end
	local locks = model(m, "Locks")
	for n, room in ROOMS do
		local cf = at * slot(n) * C(0, 0, -0.5)
		local lock = model(locks, "Lock" .. n)
		Props.face(lock, "SeaShell", 4.4, cf * C(0, 0.3, 2.2), { CastShadow = false })
		if room.Ready then
			local pearl = Build.blob(lock, V(2.3, 2.3, 2.3), cf * C(0, -0.2, 2.9), soft(room.Color), nil, { Transparency = 1, CanCollide = false, CastShadow = false, Name = "Pearl" })
			pearl:SetAttribute("Home", pearl.CFrame)
			Build.wheel(lock, 1.6, 0.3, cf * C(0, -1.6, 4.35), room.Color, nil, QUIET)
			text(part(lock, V(1.5, 1.5, 0.1), cf * C(0, -1.6, 4.57), DARK, nil, { Transparency = 1, CanCollide = false, Name = "Number" }), tostring(n), RGB(255, 250, 236), 50)
		end
	end
	local mat = at * C(Sub.KEYHOLE.X, 0, -HD + 7)
	Build.disc(m, 10, 0.14, mat * C(0, 0.09, 0), CORAL, nil, Build.SOFT)
	Build.disc(m, 9, 0.16, mat * C(0, 0.1, 0), CREAM, nil, Build.SOFT)
	Build.light(part(m, V(1, 1, 1), k * C(0, 1, 8), WARM, nil, Build.GHOST), WARM, 22, 0.5)

	-- signs: what to do, and the clock
	part(m, V(23, 8, 1), k * C(-0.4, 15.2, -0.7), COPPER)
	part(m, V(22, 7, 1), k * C(-0.4, 15.2, -0.6), CREAM)
	text(part(m, V(20.8, 6.4, 0.1), k * C(-0.4, 15.2, 0), CREAM, nil, { Transparency = 1 }), "Find the nine pearls.\nWake up the octopus.\nGET OUT!", DARK, 24)
	part(m, V(21, 9.4, 1.2), back * C(-27, 26, 0.5), COPPER)
	text(part(m, V(19.4, 7.8, 0.4), back * C(-27, 26, 1.1), RGB(34, 40, 46), nil, { Name = "Clock" }), "00:00", RGB(244, 196, 90), 14)

	-- pipes, bubbles, things to look at
	pipe(m, back, { V(-54, 19, 1), V(-36, 19, 1), V(-36, 10, 1), V(-17, 10, 1), V(-17, 10, 0) }, PAINTS[2])
	pipe(m, back, { V(-17.6, 14.4, 1), V(-30, 14.4, 1), V(-30, 0, 1) }, PAINTS[3])
	valve(m, back * C(-24, 10, 2.4), 4, CORAL)
	gauge(m, back * C(-44, 13, 0.7), 5, 40)
	gauge(m, back * C(-23.4, 17.4, 0.7), 3.4, -30)
	for i, w in { { 0, 17, 15 }, { -27, 19, 10 }, { 27, 19, 10 } } do porthole(m, front * C(w[1], w[2], 0.2), w[3], 30 + i) end
	tube(m, at * C(-49, 0, HD - 6), 4.6, 24)
	tube(m, at * C(49, 0, HD - 6), 4.6, 24)
	Props.face(m, "CaptainCat", 13, at * C(-45, 6.5, -44) * A(0, rad(50), 0), { CanCollide = true })
	Build.light(part(m, V(1, 1, 1), at * C(-35, 12, -36), WARM, nil, Build.GHOST), WARM, 20, 0.5)
	chest(m, at * C(-23, 0, -HD + 6), 7)
	barrel(m, at * C(44, 0, -HD + 5), 6)
	barrel(m, at * C(18, 0, HD - 6), 6.4)
	barrel(m, at * C(24.6, 0, HD - 5.4), 5)
	chest(m, at * C(-20, 0, HD - 6) * A(0, math.pi, 0), 6.6)
	anchor(m, at * C(36, 0, HD - 4) * A(rad(10), math.pi, 0), 13, STEEL)
	for _, p in { { V(-14, 0, 16), 11 }, { V(12, 0, -8), 8 }, { V(-26, 0, -30), 9 }, { V(28, 0, 34), 10 }, { V(4, 0, 42), 7 } } do puddle(m, at * C(p[1]), p[2]) end
	for _, p in { { V(-14, 38, 11), 38 }, { V(12, 38, -11), 38 }, { V(28, 38, 33), 38 } } do drip(m, at * C(p[1]), p[2]) end
	Build.light(part(m, V(1, 1, 1), back * C(0, 27, 19), WARM, nil, Build.GHOST), WARM, 34, 0.25) -- on the octopus
	Build.light(part(m, V(1, 1, 1), front * C(0, 16, 10), WARM, nil, Build.GHOST), RGB(150, 220, 226), 44, 0.4)

	---------------------------------------------------------------- the way out: the deck
	local exit = model(m, "Exit")
	local pad = at * C(0, 0, -HD - 26)
	part(exit, V(46, 3, 50), pad * C(0, -1.5, 0), GREEN)
	planks(exit, pad, 40, 48, rng)
	for _, s in { -1, 1 } do
		part(exit, V(1, 60, 50), pad * C(s * 22.6, 30, 0), DARK, nil, { Transparency = 1 })
		for i = 0, 6 do
			Build.disc(exit, 0.8, 5, pad * C(s * 21.4, 2.5, -23 + i * 7.6), CREAM, nil, QUIET)
			Build.blob(exit, V(1.3, 1.3, 1.3), pad * C(s * 21.4, 5.2, -23 + i * 7.6), CORAL, nil, QUIET)
		end
		for _, y in { 2.6, 4.6 } do part(exit, V(0.4, 0.4, 47), pad * C(s * 21.4, y, 0), CREAM, nil, QUIET) end
		for i = 0, 11 do part(exit, V(1.1 + i % 2 * 0.06, 0.9 + i % 2 * 0.06, 1.24), pad * C(s * 20.9, 3.4, -8) * A(rad(i * 30), 0, 0) * C(0, 1.9, 0), i % 3 == 0 and CREAM or CORAL, nil, QUIET) end -- a life ring
		part(exit, V(HW - HOLE.R, HH + 14, 3), at * C(s * (HW + HOLE.R + 1) / 2, HH / 2 + 7, -HD - 4.6), GREEN) -- the outer wall
	end
	part(exit, V(HW, HH - 3, 3), at * C(0, HOLE.Y + HOLE.R + 1 + (HH - 3) / 2, -HD - 4.7), GREEN)
	part(exit, V(46, 60, 1), pad * C(0, 30, -25), DARK, nil, { Transparency = 1 })
	Build.light(part(exit, V(1, 1, 1), pad * C(0, 14, 0), WARM, nil, Build.GHOST), RGB(255, 244, 214), 50, 1)
	outside(m, at)
	return portals
end

---------------------------------------------------------------- the rooms

-- An empty room. Its pivot is the middle of the floor; the way back is in the -Z wall.
local function roomShell(lab, n, cf)
	local m, room = model(lab, "Room" .. n), ROOMS[n]
	local R, rng = Sub.ROOM / 2, Random.new(n)
	m.WorldPivot = cf
	local s0 = model(m, "Shell")
	part(s0, V(R * 2 + 4, 2, R * 2 + 4), cf * C(0, -1, 0), WOOD)
	planks(s0, cf, R * 2, R * 2, rng)
	local paint = n % 2 == 0 and CORAL or GREEN
	local function side(at, w, gap) -- +Z looks into the room
		wall(s0, at, -w / 2, w / 2, 0, 16)
		plates(s0, at, -w / 2, -gap, 5, paint)
		plates(s0, at, gap, w / 2, 5, paint)
		part(s0, V(w, 0.5, 0.5), at * C(0, 0.25, 0.7), room.Color, nil, QUIET)
		part(s0, V(w, 1.4, 4), at * C(0, 16.8, -1.2), COPPER)
		part(s0, V(w, 0.9, 1.2), at * C(0, 15.7, 0.2), room.Color:Lerp(COPPER, 0.3), nil, QUIET)
		rivets(s0, at, V(-w / 2 + 2, 16.9, 0.9), V(w / 2 - 2, 16.9, 0.9), 12)
	end
	local back = cf * C(0, 0, -R)
	side(back, R * 2 + 4, 7)
	for _, s in { -1, 1 } do
		local at = cf * C(s * R, 0, 0) * A(0, rad(-s * 90), 0)
		side(at, R * 2, 0)
		for i, x in { -14, 14 } do porthole(s0, at * C(x, 10, 0.1), 5.6, n * 4 + i + s) end
		pipe(s0, at, { V(-5.4, 5.4, 1), V(-5.4, 12.6, 1), V(5.4, 12.6, 1), V(5.4, 5.4, 1) }, PAINTS[(n + s) % #PAINTS + 1], 1.2)
		valve(s0, at * C(0, 12.6, 2.1), 3, PAINTS[(n + s + 2) % #PAINTS + 1])
		gauge(s0, at * C(0, 8.4, 0.6), 3, (n * 53 * s) % 160 - 80)
		part(s0, V(3.4, 18, 3.4), cf * C(s * (R + 0.8), 9, R + 0.2), COPPER)
	end
	part(s0, V(R * 2 + 4, 40, 1), cf * C(0, 8, R + 0.5), WOOD, nil, { Transparency = 1 }) -- the open side
	part(s0, V(R * 2, 0.4, 0.4), cf * C(0, 0.2, R - 0.2), room.Color, nil, Build.SOFT)
	part(s0, V(R * 2 + 4, 2, R * 2 + 4), cf * C(0, 19, 0), WOOD, nil, { Transparency = 1, Name = "Ceiling" }) -- nobody jumps out
	Shell.doorway(s0, "Way out", back, RGB(70, 225, 255), true, STEEL)
	shipDoor(s0["Way out"], back, RGB(90, 180, 240), 0.9) -- brighter: this is the way out
	dim(s0)
	local help = Shell.wallButton(s0, "Help", back * C(-10.4, 4.6, 0.3), "?", 21, RGB(255, 200, 30), RGB(255, 190, 40))
	local reset = Shell.wallButton(s0, "Reset", back * C(10.4, 4.6, 0.3), nil, nil, RGB(255, 95, 70), RGB(255, 90, 60))
	Build.light(part(s0, V(1, 1, 1), cf * C(0, 17, 0), room.Color, nil, Build.GHOST), RGB(255, 236, 206), 46, 0.6)
	return m, back, help, reset
end

Sub.fish, Sub.valve, Sub.puddle, Sub.barrel, Sub.porthole = fish, valve, puddle, barrel, porthole -- for the puzzles

function Sub.build(lab, at)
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

-- A big pearl to carry around in the color of its room, tag = its number. Matte: they did not want it white and shiny.
function Sub.item(parent, name, cf, tag)
	local color = soft(ROOMS[tonumber(tag)].Color)
	return Build.rigid(parent, name, cf, function(root)
		Build.blob(root, V(3.6, 3.6, 3.6), cf, color)
		Build.blob(root, V(1.1, 0.5, 0.8), cf * A(rad(18), 0, rad(26)) * C(0, 1.62, 0), color:Lerp(RGB(255, 252, 244), 0.55), nil, QUIET)
		for _, side in { 0, math.pi } do
			text(part(root, V(2, 2, 0.1), cf * A(0, side, 0) * C(0, 0, 1.86), color, nil, { Transparency = 1 }), tag, color:Lerp(DARK, 0.65), 50)
		end
		Build.light(root, color, 10, 0.6)
	end)
end

-- The pearl flies to its shell and settles in.
function Sub.plug(at, n, glide)
	local hole = at * slot(n) * C(0, 0, -0.5)
	glide(0, hole * C(0, 0, 10))
	glide(0.5, hole * C(0, 2.4, 5))
	glide(0.35, hole * C(0, 0.6, 3.2))
end

return Sub
