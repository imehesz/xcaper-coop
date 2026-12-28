-- Builds one team's toy factory: the hall with the sleeping robot, the sunny world outside, and the room shells.
local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Build = require(Shared.Build)
local Shell = require(script.Parent.Shell)
local Props = require(script.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part, text, model = Build.part, Build.text, Build.model
local NEON = Enum.Material.Neon
local ROOMS = Config.Escapes.ToyFactory.Rooms
local CREAM, HONEY, OAK, WOOD = RGB(246, 226, 188), RGB(214, 168, 116), RGB(170, 114, 72), RGB(122, 74, 46)
local TEAL, RED, YELLOW, SAGE = RGB(62, 142, 136), RGB(214, 80, 58), RGB(244, 190, 66), RGB(138, 180, 156)
local BRASS, STEEL, DARK = RGB(218, 164, 74), RGB(136, 144, 150), RGB(52, 36, 34)
local WARM = RGB(255, 220, 168)
local QUIET = { CanCollide = false, CastShadow = false }
local PAINTS = { RED, TEAL, YELLOW, RGB(96, 160, 84), RGB(84, 128, 190), RGB(158, 104, 170) }

local Factory = {}
Factory.HALL = V(110, 40, 112)
Factory.KEYHOLE = V(28, 11, -54.6) -- the middle of the nine keyholes, seen from the middle of the hall
Factory.ROOM = 50
local HW, HH, HD = Factory.HALL.X / 2, Factory.HALL.Y, Factory.HALL.Z / 2
local DOOR, GATE = 8, 18.5 -- half as wide as the doors in the robot's belly, and how high they are
Factory.HEAD = { Size = 16, Y = 31, Z = 1.5, EyeX = 3.2, EyeY = 1, Face = 3.9 } -- Face: from the middle of the head to its front

local function slot(n) -- keyhole n, looking out of the wall
	return C(Factory.KEYHOLE + V(((n - 1) % 3 - 1) * 5.2, (1 - math.floor((n - 1) / 3)) * 5.6, 0))
end

local function portal(n, at) -- doorway n: 1-4 on the left wall, 5-9 on the right
	return n <= 4 and at * C(-HW, 0, 36 - (n - 1) * 24) * A(0, rad(90), 0) or at * C(HW, 0, -42 + (n - 5) * 21) * A(0, rad(-90), 0)
end

-- A painted wall from x0,y0 to x1,y1. +Z of cf looks at the players.
local function wall(m, cf, x0, x1, y0, y1)
	part(m, V(x1 - x0, y1 - y0, 3), cf * C((x0 + x1) / 2, (y0 + y1) / 2, -1.6), CREAM)
end

-- Painted boards along the foot of a wall.
local function boards(m, cf, x0, x1, h, color)
	if x1 - x0 < 1 then return end
	local mid, count = (x0 + x1) / 2, math.max(1, math.round((x1 - x0) / 1.6))
	local step = (x1 - x0) / count
	for i = 1, count do part(m, V(step - 0.12, h, 0.4), cf * C(x0 + (i - 0.5) * step, h / 2, 0), i % 2 == 0 and color or color:Lerp(DARK, 0.08), nil, QUIET) end
	part(m, V(x1 - x0, 0.7, 1), cf * C(mid, h, 0.2), OAK, nil, QUIET)
	part(m, V(x1 - x0, 1, 0.8), cf * C(mid, 0.5, 0.15), OAK, nil, QUIET)
end

-- cf: middle of the foot, +Z into the room. Daylight behind it.
local function window(m, cf, w, h)
	local sun = RGB(196, 170, 118) -- neon comes out brighter than its color
	part(m, V(w + 1.4, h, 0.7), cf * C(0, h / 2, 0), OAK, nil, QUIET)
	Build.wheel(m, w + 1.4, 0.7, cf * C(0, h, 0), OAK, nil, QUIET)
	part(m, V(w, h, 0.5), cf * C(0, h / 2, 0.2), sun, NEON, QUIET)
	Build.wheel(m, w, 0.5, cf * C(0, h, 0.2), sun, NEON, QUIET)
	part(m, V(0.4, h + w / 2, 0.3), cf * C(0, (h + w / 2) / 2, 0.55), OAK, nil, QUIET)
	for i = 1, 2 do part(m, V(w, 0.4, 0.3), cf * C(0, h * i / 2, 0.56), OAK, nil, QUIET) end
	part(m, V(w + 2.6, 0.7, 1.7), cf * C(0, 0, 0.5), OAK, nil, QUIET)
end

-- A gear, facing +Z. The client turns it: speed in radians a second.
local function gear(m, cf, dia, teeth, color, speed)
	local g = Build.rigid(m, "Gear", cf, function(root)
		Build.wheel(root, dia, 0.8, cf, color, nil, QUIET)
		Build.wheel(root, dia * 0.62, 1, cf, color:Lerp(CREAM, 0.45), nil, QUIET)
		for i = 0, 2 do part(root, V(dia * 0.66, dia * 0.13, 1.1), cf * A(0, 0, i * math.pi / 3), color, nil, QUIET) end
		Build.wheel(root, dia * 0.24, 1.4, cf, BRASS, nil, QUIET)
		for i = 1, teeth do part(root, V(dia * 0.15, dia * 0.16, 0.8), cf * A(0, 0, i * math.pi * 2 / teeth) * C(0, dia * 0.53, 0), color, nil, QUIET) end
	end)
	g:SetAttribute("Speed", speed)
end

local function present(parent, cf, size, color, ribbon) -- cf: middle of the foot
	part(parent, V(size, size * 0.85, size), cf * C(0, size * 0.42, 0), color, nil, QUIET)
	part(parent, V(size * 1.08, size * 0.2, size * 1.08), cf * C(0, size * 0.85, 0), color:Lerp(CREAM, 0.15), nil, QUIET)
	part(parent, V(size * 0.2, size * 0.97, size * 1.12), cf * C(0, size * 0.48, 0), ribbon, nil, QUIET)
	part(parent, V(size * 1.12, size * 0.97, size * 0.2), cf * C(0, size * 0.48, 0), ribbon, nil, QUIET)
	for _, s in { -1, 1 } do Build.blob(parent, V(size * 0.42, size * 0.26, size * 0.2), cf * C(s * size * 0.2, size * 1.06, 0) * A(0, 0, rad(s * 24)), ribbon, nil, QUIET) end
end

local function top(parent, cf, size, color) -- a spinning top, standing on its tip
	for i, d in { 0.25, 0.7, 1, 0.8, 0.4 } do Build.disc(parent, size * d, size * 0.17, cf * C(0, size * (i * 0.16 - 0.06), 0), ({ BRASS, color, YELLOW, color, RED })[i], nil, QUIET) end
	Build.disc(parent, size * 0.12, size * 0.36, cf * C(0, size * 0.98, 0), OAK, nil, QUIET)
	Build.blob(parent, V(1, 1, 1) * size * 0.24, cf * C(0, size * 1.2, 0), RED, nil, QUIET)
end

local function blocks(parent, cf, size, first) -- a little pile of building blocks
	for i, b in { V(-0.55, 0.5, 0), V(0.55, 0.5, 0.1), V(0, 1.5, 0) } do
		local at = cf * C(b * size) * A(0, rad(i * 23 - 40), 0)
		local color = PAINTS[(first + i * 2) % #PAINTS + 1]
		part(parent, V(size, size, size), at, color, nil, { CastShadow = false })
		for k = 0, 3 do part(parent, V(size * 0.66, size * 0.66, 0.06), at * A(0, k * math.pi / 2, 0) * C(0, 0, size / 2), color:Lerp(CREAM, 0.55), nil, QUIET) end
	end
end

local function drum(parent, cf, size)
	Build.disc(parent, size, size * 0.66, cf * C(0, size * 0.33, 0), RED)
	for _, y in { 0.05, 0.62 } do Build.disc(parent, size * 1.08, size * 0.1, cf * C(0, size * y, 0), YELLOW, nil, QUIET) end
	Build.disc(parent, size * 0.98, size * 0.04, cf * C(0, size * 0.68, 0), CREAM, nil, QUIET)
end

local function shelf(m, cf, w, toys) -- cf: on the wall, +Z away from it. toys: names, left to right
	part(m, V(w, 0.6, 3.6), cf * C(0, 0, 1.8), OAK)
	for _, s in { -1, 1 } do part(m, V(0.6, 2, 2.4), cf * C(s * (w / 2 - 1), -1.1, 1.3), WOOD, nil, QUIET) end
	for i, toy in toys do
		local at = cf * C((i - (#toys + 1) / 2) * w / #toys, 0.3, 1.9)
		if toy == "teddy" then Props.face(m, "Teddy", 3.9, at * C(0, 1.95, 0))
		elseif toy == "train" then Props.add(m, "Train", 3.3, at * C(0, 1.65, 0) * A(0, rad(20), 0))
		elseif toy == "top" then top(m, at, 2.3, PAINTS[i % 3 + 4])
		elseif toy == "blocks" then blocks(m, at, 1.4, i)
		elseif toy == "drum" then drum(m, at, 2.8)
		else present(m, at, 2.2, PAINTS[i % #PAINTS + 1], CREAM) end
	end
end

local function pipe(m, cf, points, color) -- through the points, measured from cf
	for i, a in points do
		Build.blob(m, V(1.6, 1.6, 1.6), cf * C(a), color, nil, QUIET)
		local b = points[i + 1]
		if b then
			local mid = cf * C((a + b) / 2)
			local aim = CFrame.lookAt(mid.Position, (cf * C(b)).Position, (b - a).Unit:Cross(V(0.3, 0.2, 1)))
			Build.wheel(m, 1.3, (b - a).Magnitude, aim, color, nil, QUIET)
			for _, k in { -0.3, 0.3 } do Build.wheel(m, 1.8, 0.7, aim * C(0, 0, k * (b - a).Magnitude), color:Lerp(BRASS, 0.6), nil, QUIET) end
		end
	end
end

-- The frame of a workshop door: painted wood, a dark warm hole, a striped shutter on a roll. The client lets it down.
local function workshop(d, cf, color, glow)
	for _, p in d:GetChildren() do if p.Name == "Edge" or p.Name == "Sheet" then p:Destroy() end end
	local paint = color:Lerp(OAK, 0.3)
	for _, s in { -1, 1 } do
		part(d, V(2.4, 13.8, 2.8), cf * C(s * 5.9, 6.9, 0.4), paint)
		part(d, V(3, 1.4, 3.4), cf * C(s * 5.9, 0.7, 0.5), WOOD)
	end
	part(d, V(15, 2.2, 3.4), cf * C(0, 14, 0.5), paint)
	for _, s in { -1, 1 } do Build.blob(d, V(1, 1, 0.6), cf * C(s * 6, 14, 2.2), BRASS, nil, QUIET) end
	local night = RGB(34, 20, 22)
	Shell.gradient(d, 9.2, 12.4, cf * C(0, 6.2, 0.3), { night, night, night:Lerp(color, glow * 0.4), night:Lerp(color, glow) })
	for k = 0, 5 do Build.disc(d, 1.5, 1.56, cf * C((k - 2.5) * 1.56, 11.9, 1.1) * A(0, 0, rad(90)), k % 2 == 0 and color or CREAM, nil, QUIET) end
	local shutter = model(d, "Shutter")
	for i = 1, 8 do
		local slat = part(shutter, V(9.3, 1.5, 0.3), cf * C(0, 11.6, 0.9), i % 2 == 0 and color or CREAM, nil, QUIET)
		slat.Name, slat.Transparency = "Slat", 1
		slat:SetAttribute("Down", 12.1 - i * 1.44)
	end
	shutter.WorldPivot = cf
end

local function dim(d) -- the doorways light up less than in the lab
	for _, l in d:GetDescendants() do if l:IsA("PointLight") then l.Brightness = 0.2 end end
end

---------------------------------------------------------------- the robot

local function robot(m, d) -- d: on the floor in the middle of the back wall, +Z into the hall
	local front = 4
	part(m, V(DOOR * 2 + 1, GATE + 3, 2), d * C(0, GATE / 2, -1), WOOD, nil, { Transparency = 1, Name = "VaultBlocker" }) -- the only solid bit of the doors
	-- the belly: two sides, the arch between them and the shoulders
	for _, s in { -1, 1 } do
		part(m, V(5, 23.5, front + 1), d * C(s * (DOOR + 2.5), 11.75, front / 2 - 0.5), SAGE)
		part(m, V(6, 1.6, front + 2), d * C(s * (DOOR + 2.5), 0.8, front / 2 - 0.3), STEEL)
		Build.disc(m, 5, 24, d * C(s * (DOOR + 3), 12, front - 2), SAGE)
		Build.wheel(m, 3, 0.7, d * C(s * (DOOR + 2.4), 20.4, front + 0.6), BRASS, nil, QUIET)
		part(m, V(2.4, 0.5, 0.3), d * C(s * (DOOR + 2.4), 20.4, front + 1) * A(0, 0, rad(s * 35)), WOOD, nil, QUIET)
		for i = 0, 5 do Build.blob(m, V(0.8, 0.8, 0.6), d * C(s * (DOOR + 4.2), 3 + i * 2.7, front + 0.45), STEEL, nil, QUIET) end
	end
	part(m, V(DOOR * 2, 23.5 - GATE, front + 1), d * C(0, (23.5 + GATE) / 2, front / 2 - 0.5), SAGE)
	for i = -3, 3 do Build.blob(m, V(0.8, 0.8, 0.6), d * C(i * 2, 22.4, front + 0.05), STEEL, nil, QUIET) end
	local rise = GATE - DOOR -- where the round part of the arch starts
	for i = 0, 15 do -- the corners above the arch
		local x = -DOOR + i + 0.5
		local low = rise + math.sqrt(DOOR * DOOR - x * x)
		if GATE - low > 0.05 then part(m, V(1, GATE - low, front + 0.9), d * C(x, (GATE + low) / 2, front / 2 - 0.5), SAGE, nil, { CanCollide = false }) end
	end
	for i = 0, 14 do -- its red edge
		local a = rad(i * 180 / 14)
		part(m, V(1, 2.1, 0.8), d * C(math.cos(a) * (DOOR + 0.1), rise + math.sin(a) * (DOOR + 0.1), front + 0.15) * A(0, 0, a), RED, nil, QUIET)
	end
	for _, s in { -1, 1 } do part(m, V(1, rise + 0.2, 0.8), d * C(s * (DOOR + 0.1), rise / 2, front + 0.15), RED, nil, QUIET) end

	local vault = model(m, "Vault")
	for _, s in { -1, 1 } do
		local leaf = model(vault, s == -1 and "Left" or "Right")
		local mid = d * C(s * DOOR / 2, 0, 0.6)
		part(leaf, V(DOOR - 0.06, GATE, 1), mid * C(0, GATE / 2, 0), RED)
		for _, box in { { 1.2, 6.2 }, { 8, 16.6 } } do
			local h = box[2] - box[1]
			part(leaf, V(5.8, h, 0.3), mid * C(0, (box[1] + box[2]) / 2, 0.5), TEAL)
			for x = -1, 1 do part(leaf, V(0.14, h, 0.1), mid * C(x * 1.45, (box[1] + box[2]) / 2, 0.66), TEAL:Lerp(DARK, 0.4)) end
		end
		for _, y in { 0.6, 7.1, 9.5 } do for _, x in { -3.3, 3.3 } do Build.blob(leaf, V(0.6, 0.6, 0.5), mid * C(x, y, 0.6), BRASS) end end
		part(leaf, V(0.7, 3, 0.7), d * C(s * 0.9, 8, 1.7), BRASS)
		leaf.WorldPivot = d * C(s * DOOR, 0, 0.6)
	end

	-- the head: asleep. The client opens the eyes
	local H = Factory.HEAD
	Build.disc(m, 7, 3, d * C(0, 24, 1), STEEL, nil, QUIET)
	local head, at = model(vault, "Head"), d * C(0, H.Y, H.Z)
	Props.face(head, "RobotHead", H.Size, at)
	for _, s in { -1, 1 } do
		local eye = at * C(s * H.EyeX, H.EyeY, H.Face)
		Build.wheel(head, 4.3, 0.5, eye * C(0, 0, 0.05), STEEL)
		for _, e in {
			Build.blob(head, V(3.7, 3.7, 1.3), eye * C(0, 0, 0.2), RGB(255, 250, 236)),
			Build.blob(head, V(1.9, 2.1, 0.7), eye * C(-s * 0.3, 0, 0.75), RGB(46, 34, 40)),
			Build.blob(head, V(0.7, 0.7, 0.3), eye * C(-s * 0.3 + 0.4, 0.5, 1.05), RGB(255, 255, 255)),
		} do e.Name, e.Transparency = "Open", 1 end
		local lid = { Build.blob(head, V(3.8, 3.8, 1.5), eye * C(0, 0, 0.2), SAGE:Lerp(STEEL, 0.25)) }
		for i = -3, 3 do table.insert(lid, part(head, V(0.62, 0.3, 0.3), eye * C(i * 0.48, -0.75 + i * i * 0.075, 0.92 - i * i * 0.035) * A(0, 0, rad(i * 9)), DARK)) end
		for _, p in lid do p.Name = "Shut" end
	end
	head.WorldPivot = d * C(0, 24.5, H.Z)
	for _, s in { -1, 1 } do
		local arm = Props.face(vault, "RobotArm", 16, d * C(s * (DOOR + 7.1), 13.4, front - 1.4))
		arm.Name = s == -1 and "ArmL" or "ArmR"
		arm:SetAttribute("Shoulder", d * C(s * (DOOR + 7.1), 19.6, front - 1.4))
	end
	for i = 1, 3 do
		local z = text(part(vault, V(4, 4, 0.1), at * C(9 + i * 0.2, 2, 5), CREAM, nil, { Transparency = 1 }), "Z", RGB(74, 104, 120), 24)
		z.Parent.Parent.Name = "Snore" .. i
	end
	for _, p in vault:GetDescendants() do if p:IsA("BasePart") then p.CanCollide = false end end
	vault.WorldPivot = d
end

---------------------------------------------------------------- outside

local function flat(r, g, b) return RGB(r * 0.66, g * 0.66, b * 0.66) end

local function outside(m, at) -- hills, toy houses and a rainbow. Partly neon, so it looks sunny from inside
	local out, rng = model(m, "Outside"), Random.new(5)
	local sky = { RGB(92, 176, 236), RGB(128, 200, 244), RGB(188, 228, 246), RGB(250, 238, 206) }
	Shell.gradient(out, 520, 220, at * C(0, 85, -HD - 230), sky)
	for _, s in { -1, 1 } do Shell.gradient(out, 260, 220, at * C(s * 200, 85, -HD - 110) * A(0, rad(-s * 90), 0), sky) end
	Shell.gradient(out, 520, 260, at * C(0, 190, -HD - 110) * A(math.pi / 2, 0, 0), { sky[1], sky[1] })
	part(out, V(400, 2, 230), at * C(0, -4, -HD - 117), flat(120, 196, 92), NEON, QUIET)
	for i, d in { V(-90, 0, -150), V(80, 0, -160), V(0, 0, -194), V(150, 0, -110), V(-160, 0, -110) } do
		Build.blob(out, V(150, 44 + i % 3 * 14, 60), at * C(d.X, -8, -HD + d.Z), flat(104, 184, 88):Lerp(flat(140, 208, 104), i % 3 / 2), NEON, QUIET)
	end
	for k, color in { flat(236, 92, 84), flat(250, 160, 70), flat(250, 214, 90), flat(120, 200, 110), flat(96, 160, 230) } do -- the rainbow
		local r = 92 - k * 5
		for i = 0, 23 do
			local a = rad(4 + i * 7.5)
			part(out, V(5.2, r * 0.136, 1), at * C(math.cos(a) * r - 10, math.sin(a) * r - 4, -HD - 205 - k * 0.1) * A(0, 0, a), color, NEON, QUIET)
		end
	end
	for i, d in { V(-34, 10, -52), V(36, 13, -60), V(-56, 14, -84), V(62, 11, -90), V(8, 12, -104), V(-22, 9, -96) } do -- houses made of building blocks
		local color, cf = PAINTS[i], at * C(d.X, -3, -HD + d.Z) * A(0, rad(i * 47 % 50 - 25), 0)
		part(out, V(11, d.Y, 10), cf * C(0, d.Y / 2, 0), flat(color.R * 255, color.G * 255, color.B * 255), NEON, QUIET)
		local roof = PAINTS[(i + 2) % #PAINTS + 1]
		Build.triangle(out, 14, 7, 11, cf * C(0, d.Y + 3.5, 0), flat(roof.R * 255, roof.G * 255, roof.B * 255), NEON, QUIET)
		part(out, V(3, 5, 0.4), cf * C(0, 2.5, 5.1), flat(250, 236, 200), NEON, QUIET)
		for _, s in { -1, 1 } do part(out, V(2.2, 2.2, 0.4), cf * C(s * 3.2, d.Y - 2.6, 5.1), flat(250, 236, 200), NEON, QUIET) end
	end
	for i = 1, 10 do -- lollipop trees
		local cf = at * C((i % 2 == 0 and 1 or -1) * rng:NextNumber(26, 80), -3, -HD - rng:NextNumber(34, 120))
		Build.disc(out, 1.2, 9, cf * C(0, 4.5, 0), flat(250, 240, 224), NEON, QUIET)
		Build.blob(out, V(8, 8, 8), cf * C(0, 11, 0), i % 3 == 0 and flat(244, 150, 170) or flat(88, 176, 96), NEON, QUIET)
	end
	for i = 1, 7 do
		local cf = at * C(rng:NextNumber(-150, 150), rng:NextNumber(62, 110), -HD - 214)
		for k = -1, 1 do Build.blob(out, V(26, 14 - math.abs(k) * 4, 4), cf * C(k * 12, -math.abs(k) * 2, i * 0.3), flat(255, 252, 244), NEON, QUIET) end
	end
end

---------------------------------------------------------------- the hall

local function hall(lab, at)
	local m, rng = model(lab, "Hall"), Random.new(4)
	part(m, V(HW * 2 + 6, 2, HD * 2 + 6), at * C(0, -1, 0), WOOD)
	for x = -11, 11 do -- floor boards
		local z = -HD
		while z < HD - 0.1 do
			local long = math.min(rng:NextNumber(16, 34), HD - z)
			if HD - z - long < 6 then long = HD - z end
			part(m, V(4.66, 0.06, long - 0.12), at * C(x * 4.78, 0.02, z + long / 2), HONEY:Lerp(OAK, rng:NextNumber(0, 0.4)), nil, Build.SOFT)
			z += long
		end
	end

	local left, right = at * C(-HW, 0, 0) * A(0, rad(90), 0), at * C(HW, 0, 0) * A(0, rad(-90), 0)
	local back, front = at * C(0, 0, -HD), at * C(0, 0, HD) * A(0, math.pi, 0)
	wall(m, left, -HD - 3, HD + 3, 0, HH)
	wall(m, right, -HD - 3, HD + 3, 0, HH)
	wall(m, front, -HW, HW, 0, HH)
	wall(m, back, -HW, -DOOR - 0.5, 0, GATE + 1)
	wall(m, back, DOOR + 0.5, HW, 0, GATE + 1)
	wall(m, back, -HW, HW, GATE + 1, HH)
	part(m, V(24, HH - 23, 0.4), back * C(0, 23 + (HH - 23) / 2, 0.1), TEAL, nil, QUIET) -- behind the head
	for _, s in { -1, 1 } do part(m, V(1.6, HH, 1.4), back * C(s * 12.6, HH / 2, 0.4), RED, nil, QUIET) end
	-- boards, shelves and gears between the doorways. Along the left wall x is -z, along the right wall it is z
	local TOYS = { { "teddy", "top" }, { "train", "blocks" }, { "drum", "teddy" }, { "present", "top" }, { "blocks", "train" } }
	for k, side in { { left, { -36, -12, 12, 36 } }, { right, { -42, -21, 0, 21, 42 } } } do
		local x = -HD
		for i, door in side[2] do
			boards(m, side[1], x, door - 7.2, 7, (i + k) % 2 == 0 and TEAL or RED)
			local wide, mid = door - 7.2 - x, (door - 7.2 + x) / 2
			if i > 1 then
				shelf(m, side[1] * C(mid, 9.4, 0), math.min(wide - 0.4, 9), TOYS[(i + k * 2) % #TOYS + 1])
				local dia = math.min(wide - 0.6, 7)
				gear(m, side[1] * C(mid, 21.5, 0.8), dia, 10, PAINTS[(i + k) % 3 + 1], 0.5)
				gear(m, side[1] * C(mid + (i % 2 == 0 and 1 or -1) * dia * 0.38, 21.5 + dia * 0.82, 0.8), dia * 0.62, 7, BRASS, -0.78)
			end
			x = door + 7.2
		end
		boards(m, side[1], x, HD, 7, k == 1 and TEAL or RED)
	end
	boards(m, front, -HW, HW, 7, TEAL)
	boards(m, back, -HW, -DOOR - 5.4, 7, RED)
	boards(m, back, DOOR + 5.4, HW, 7, RED)
	for _, w in { { left, HD * 2 }, { right, HD * 2 }, { front, HW * 2 } } do part(m, V(w[2], 2, 1.6), w[1] * C(0, HH - 1, 0.4), OAK, nil, QUIET) end

	part(m, V(HW * 2 + 6, 2, HD * 2 + 6), at * C(0, HH + 1, 0), CREAM:Lerp(OAK, 0.25), nil, { Name = "Ceiling" })
	for _, z in { -34, -12, 12, 34 } do part(m, V(HW * 2, 1.6, 2.6), at * C(0, HH - 0.8, z), OAK, nil, QUIET) end

	-- conveyor belts under the ceiling, full of presents. They come out of one wall and go into the other
	for _, s in { -1, 1 } do
		local x, y = s * (HW - 6.4), 32
		part(m, V(4.2, 0.6, HD * 2), at * C(x, y, 0), RGB(66, 60, 62), nil, QUIET)
		for _, e in { -1, 1 } do
			part(m, V(0.5, 1.5, HD * 2), at * C(x + e * 2.2, y + 0.1, 0), YELLOW, nil, QUIET)
			part(m, V(6, 6.4, 1.4), at * C(x, y + 2, e * (HD - 0.4)), TEAL, nil, QUIET)
			part(m, V(4.4, 4.6, 1.5), at * C(x, y + 2, e * (HD - 0.5)), DARK, nil, QUIET)
		end
		for i = -3, 3 do part(m, V(0.5, HH - y, 0.5), at * C(x + s * 2.2, (HH + y) / 2, i * 15.5), STEEL, nil, QUIET) end
		local start = at * C(x, y + 0.3, -s * HD) * A(0, s == -1 and math.pi or 0, 0)
		for i = 0, 6 do
			local ride = Build.rigid(m, "Present", start * C(0, 0, i * 16), function(root)
				present(root, start * C(0, 0, i * 16) * A(0, rad(i * 31 % 30 - 15), 0), 2.4 + i % 3 * 0.4, PAINTS[(i + s) % #PAINTS + 1], i % 2 == 0 and CREAM or YELLOW)
			end)
			ride:SetAttribute("Start", start)
			ride:SetAttribute("Offset", i * 16)
			ride:SetAttribute("Length", HD * 2)
		end
	end

	-- lamps
	for _, z in { -28, 0, 28 } do
		for _, x in { -17, 17 } do
			local lamp = at * C(x, 28, z)
			part(m, V(0.3, HH - 29, 0.3), lamp * C(0, (HH - 28) / 2, 0), DARK, nil, QUIET)
			for i, w in { 1.4, 2.6, 4, 5.4 } do Build.disc(m, w, 0.6, lamp * C(0, 1.9 - i * 0.5, 0), i == 4 and BRASS or RED, nil, QUIET) end
			Build.blob(m, V(2, 2, 2), lamp * C(0, -0.7, 0), RGB(200, 170, 110), NEON, QUIET)
			Build.light(part(m, V(1, 1, 1), lamp * C(0, -3, 0), WARM, nil, Build.GHOST), WARM, 40, 0.42)
		end
	end

	-- doorways, their numbers and the painted lines to the keyholes
	local portals = {}
	for n, room in ROOMS do
		local cf = portal(n, at)
		local d = Shell.doorway(m, "Door" .. n, cf, room.Color, room.Ready, WOOD)
		workshop(d, cf, room.Color, 0.5)
		part(d, V(13, 5.8, 0.8), cf * C(0, 18.4, 0.4), WOOD)
		part(d, V(12.4, 5.2, 0.8), cf * C(0, 18.4, 0.5), CREAM)
		text(part(d, V(6, 3.2, 0.1), cf * C(0, 19.3, 0.95), CREAM, nil, { Transparency = 1, Name = "Number" }), tostring(n), room.Color:Lerp(DARK, 0.4), 28)
		text(part(d, V(11.6, 1.8, 0.1), cf * C(0, 16.9, 0.95), CREAM, nil, { Transparency = 1 }), room.Name, DARK, 40)
		window(m, cf * C(0, 23.4, 0.1), 5, 3)
		if room.Ready then
			portals[n] = cf
			Build.light(part(d, V(1, 1, 1), cf * C(0, 5, 9), room.Color, nil, Build.GHOST), room.Color, 16, 0.25)
			local line = model(m, "Line" .. n)
			Shell.line(line, n, at, cf, Factory.HALL, Factory.KEYHOLE, room.Color)
			for _, p in line:GetChildren() do p.Material = Enum.Material.SmoothPlastic end -- painted, not glowing
		end
		dim(d)
	end

	robot(m, back)

	---------------------------------------------------------------- one keyhole per key
	local k = at * C(Factory.KEYHOLE)
	part(m, V(17.6, 18.8, 1), k * C(0, 0, -1.2), OAK)
	part(m, V(16.6, 17.8, 1), k * C(0, 0, -1), TEAL)
	for _, x in { -1, 1 } do for _, y in { -1, 1 } do Build.blob(m, V(0.9, 0.9, 0.6), k * C(x * 7.7, y * 8.3, -0.45), BRASS, nil, QUIET) end end
	local locks = model(m, "Locks")
	for n, room in ROOMS do
		local cf = at * slot(n) * C(0, 0, -0.5)
		local lock = model(locks, "Lock" .. n)
		Build.wheel(lock, 4.6, 0.5, cf * C(0, 0, 0.1), WOOD, nil, QUIET)
		Build.wheel(lock, 4.2, 0.6, cf * C(0, 0, 0.2), BRASS, nil, { Name = "Plate", CanCollide = false, CastShadow = false })
		Build.wheel(lock, 1.7, 0.1, cf * C(0, 0.5, 0.52), DARK, nil, QUIET)
		part(lock, V(0.8, 1.9, 0.1), cf * C(0, -0.6, 0.52), DARK, nil, QUIET)
		if room.Ready then
			local turn = Props.face(lock, "WindKey", 4, cf * C(0, 0, 2) * A(rad(90), 0, 0), { Transparency = 1, CastShadow = false })
			turn.Name = "Turn"
			turn:SetAttribute("Axis", cf * C(0, 0, 2))
			text(part(lock, V(1.7, 1.7, 0.1), cf * C(-1.9, 1.9, 0.6), DARK, nil, { Transparency = 1, CanCollide = false, Name = "Number" }), tostring(n), CREAM, 50)
		end
	end
	local mat = at * C(Factory.KEYHOLE.X, 0, -HD + 7)
	Build.disc(m, 10, 0.14, mat * C(0, 0.09, 0), YELLOW, nil, Build.SOFT)
	Build.disc(m, 9, 0.16, mat * C(0, 0.1, 0), RED, nil, Build.SOFT)
	Build.light(part(m, V(1, 1, 1), k * C(0, 1, 8), WARM, nil, Build.GHOST), WARM, 22, 0.5)

	-- signs: what to do, and the clock
	part(m, V(24, 8, 1), k * C(1.4, 14.6, -0.7), WOOD)
	part(m, V(23, 7, 1), k * C(1.4, 14.6, -0.6), CREAM)
	text(part(m, V(21.6, 6.4, 0.1), k * C(1.4, 14.6, 0), CREAM, nil, { Transparency = 1 }), "Find the nine keys.\nWind up the robot.\nGET OUT!", DARK, 24)
	part(m, V(21, 9.4, 1.2), back * C(-31, 26, 0.5), RED)
	text(part(m, V(19.4, 7.8, 0.4), back * C(-31, 26, 1.1), RGB(44, 36, 34), nil, { Name = "Clock" }), "00:00", YELLOW, 14)

	-- pipes, windows, gears and big toys
	pipe(m, back, { V(-54, 18.6, 1), V(-40, 18.6, 1), V(-40, 9, 1), V(-24, 9, 1) }, YELLOW)
	pipe(m, back, { V(-19.4, 0, 1), V(-19.4, 36.4, 1), V(-13.6, 36.4, 1) }, RED)
	pipe(m, back, { V(46, 0, 1), V(46, 36.6, 1), V(13.6, 36.6, 1) }, TEAL)
	gear(m, back * C(-47, 13, 0.9), 8, 11, TEAL, 0.4)
	gear(m, back * C(-30.4, 14, 0.9), 7, 10, YELLOW, 0.5)
	for _, w in { { 0, 11, 11, 12 }, { -30, 11, 9, 11 }, { 30, 11, 9, 11 } } do window(m, front * C(w[1], w[2], 0.1), w[3], w[4]) end
	shelf(m, front * C(-15, 9.4, 0), 14, { "blocks", "teddy", "drum" })
	shelf(m, front * C(15, 9.4, 0), 14, { "top", "train", "present" })
	Props.face(m, "Teddy", 15, at * C(-41, 7.5, HD - 9) * A(0, rad(142), 0), { CanCollide = true })
	Props.face(m, "Train", 11, at * C(41, 5.5, HD - 10) * A(0, rad(-140), 0), { CanCollide = true })
	Props.face(m, "SoldierCat", 12.5, at * C(-34, 6.25, -HD + 9) * A(0, rad(32), 0), { CanCollide = true })
	Build.light(part(m, V(1, 1, 1), at * C(-31, 11, -HD + 18), WARM, nil, Build.GHOST), WARM, 18, 0.5)
	blocks(m, at * C(-46, 0, -HD + 7), 3, 1)
	drum(m, at * C(-23, 0, -HD + 6), 4)
	top(m, at * C(43, 0, -HD + 7), 5, PAINTS[5])
	blocks(m, at * C(20, 0, HD - 7), 3.2, 3)
	drum(m, at * C(-22, 0, HD - 6), 5)
	Build.light(part(m, V(1, 1, 1), back * C(0, 27, 17), WARM, nil, Build.GHOST), WARM, 32, 0.6) -- on the robot's face
	Build.light(part(m, V(1, 1, 1), front * C(0, 16, 10), WARM, nil, Build.GHOST), RGB(255, 236, 200), 44, 0.4)

	---------------------------------------------------------------- the way out
	local exit = model(m, "Exit")
	local pad = at * C(0, 0, -HD - 26)
	part(exit, V(46, 3, 50), pad * C(0, -1.5, 0), RGB(108, 172, 84))
	for i = 0, 9 do part(exit, V(14, 0.1, 4.6), pad * C(0, 0.04, 22.6 - i * 5), PAINTS[i % #PAINTS + 1]:Lerp(CREAM, 0.25), nil, Build.SOFT) end
	for _, s in { -1, 1 } do
		part(exit, V(1, 60, 50), pad * C(s * 22.6, 30, 0), DARK, nil, { Transparency = 1 })
		for i = 0, 15 do -- a fence of crayons
			local cf, color = pad * C(s * 21.4, 0, -23.4 + i * 3.1), PAINTS[i % #PAINTS + 1]
			Build.disc(exit, 2, 5, cf * C(0, 2.5, 0), color, nil, QUIET)
			Build.disc(exit, 1.5, 0.9, cf * C(0, 5.4, 0), CREAM, nil, QUIET)
			Build.disc(exit, 0.8, 0.9, cf * C(0, 6.2, 0), color, nil, QUIET)
		end
		part(exit, V(HW, HH + 14, 3), at * C(s * (HW / 2 + DOOR + 0.5), HH / 2 + 7, -HD - 4.6), RED:Lerp(CREAM, 0.3)) -- the outer wall
	end
	part(exit, V(HW, HH - 5, 3), at * C(0, GATE + 1 + (HH - 5) / 2, -HD - 4.7), RED:Lerp(CREAM, 0.3))
	part(exit, V(46, 60, 1), pad * C(0, 30, -25), DARK, nil, { Transparency = 1 })
	Build.light(part(exit, V(1, 1, 1), pad * C(0, 14, 0), WARM, nil, Build.GHOST), RGB(255, 244, 214), 50, 1)
	outside(m, at)
	return portals
end

---------------------------------------------------------------- the rooms

-- An empty room. Its pivot is the middle of the floor; the way back is in the -Z wall.
local function roomShell(lab, n, cf)
	local m, room = model(lab, "Room" .. n), ROOMS[n]
	local R, rng = Factory.ROOM / 2, Random.new(n)
	m.WorldPivot = cf
	local s0 = model(m, "Shell")
	part(s0, V(R * 2 + 4, 2, R * 2 + 4), cf * C(0, -1, 0), WOOD)
	for x = -5, 5 do
		local z = -R
		while z < R - 0.1 do
			local long = math.min(rng:NextNumber(10, 22), R - z)
			if R - z - long < 4 then long = R - z end
			part(s0, V(4.45, 0.06, long - 0.1), cf * C(x * 4.545, 0.02, z + long / 2), HONEY:Lerp(OAK, rng:NextNumber(0.1, 0.45)), nil, Build.SOFT)
			z += long
		end
	end
	local paint = n % 2 == 0 and RED or TEAL
	local function side(at, w, gap) -- +Z looks into the room
		wall(s0, at, -w / 2, w / 2, 0, 16)
		boards(s0, at, -w / 2, -gap, 5, paint)
		boards(s0, at, gap, w / 2, 5, paint)
		part(s0, V(w, 0.5, 0.5), at * C(0, 0.25, 0.7), room.Color, nil, QUIET)
		part(s0, V(w, 1.4, 4), at * C(0, 16.8, -1.2), OAK)
		part(s0, V(w, 0.9, 1.2), at * C(0, 15.7, 0.2), room.Color:Lerp(OAK, 0.3), nil, QUIET)
	end
	local back = cf * C(0, 0, -R)
	side(back, R * 2 + 4, 7)
	for _, s in { -1, 1 } do
		local at = cf * C(s * R, 0, 0) * A(0, rad(-s * 90), 0)
		side(at, R * 2, 0)
		for _, x in { -14, 14 } do window(s0, at * C(x, 7, 0.1), 5, 3.6) end
		gear(s0, at * C(-2.2, 10, 0.8), 6, 9, YELLOW, 0.5)
		gear(s0, at * C(2.5, 11.6, 0.8), 3.8, 6, n % 2 == 0 and TEAL or RED, -0.75)
		part(s0, V(3.4, 18, 3.4), cf * C(s * (R + 0.8), 9, R + 0.2), OAK)
	end
	part(s0, V(R * 2 + 4, 40, 1), cf * C(0, 8, R + 0.5), WOOD, nil, { Transparency = 1 }) -- the open side
	part(s0, V(R * 2, 0.4, 0.4), cf * C(0, 0.2, R - 0.2), room.Color, nil, Build.SOFT)
	part(s0, V(R * 2 + 4, 2, R * 2 + 4), cf * C(0, 19, 0), WOOD, nil, { Transparency = 1, Name = "Ceiling" }) -- nobody jumps out
	Shell.doorway(s0, "Way out", back, RGB(70, 225, 255), true, WOOD)
	workshop(s0["Way out"], back, RGB(90, 180, 240), 0.9) -- brighter: this is the way out
	dim(s0)
	local help = Shell.wallButton(s0, "Help", back * C(-10.4, 4.6, 0.3), "?", 21, RGB(255, 200, 30), RGB(255, 190, 40))
	local reset = Shell.wallButton(s0, "Reset", back * C(10.4, 4.6, 0.3), nil, nil, RGB(255, 95, 70), RGB(255, 90, 60))
	Build.light(part(s0, V(1, 1, 1), cf * C(0, 17, 0), room.Color, nil, Build.GHOST), RGB(255, 236, 206), 46, 0.6)
	return m, back, help, reset
end

Factory.gear, Factory.present, Factory.blocks, Factory.window = gear, present, blocks, window -- the puzzles use them too

function Factory.build(lab, at)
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

-- A wind-up key to carry around, tag = its number.
function Factory.item(parent, name, cf, tag)
	return Build.rigid(parent, name, cf, function(root)
		local key = Props.face(root, "WindKey", 4.4, cf)
		for _, side in { 0, math.pi } do
			text(part(root, V(1.5, 1.5, 0.1), cf * A(0, side, 0) * C(0, 0.75, math.min(key.Size.X, key.Size.Z) * 0.5 + 0.06), BRASS, nil, { Transparency = 1 }), tag, RGB(110, 62, 24), 60)
		end
		Build.light(root, YELLOW, 12, 1)
	end)
end

-- The key flies to its hole, slides in and turns.
function Factory.plug(at, n, glide)
	local hole, lie = at * slot(n) * C(0, 0, -0.5), A(rad(90), 0, 0)
	glide(0, hole * C(0, 0, 8) * lie)
	glide(0.5, hole * C(0, 0, 4.6) * lie)
	glide(0.3, hole * C(0, 0, 2) * lie)
	glide(0.4, hole * C(0, 0, 2) * A(0, 0, rad(-120)) * lie)
end

return Factory
