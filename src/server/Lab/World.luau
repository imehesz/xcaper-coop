-- Builds one team's private lab: the hall with the big door, and an empty shell for each ready room.
local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Build = require(Shared.Build)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part, text, model = Build.part, Build.text, Build.model
local NEON, PLASTIC = Enum.Material.Neon, Enum.Material.SmoothPlastic
local CYAN, NAVY, SLATE, STEEL = RGB(70, 225, 255), RGB(34, 44, 74), RGB(58, 70, 104), RGB(104, 116, 142)

local World = {}
World.HALL = V(110, 40, 100)
World.KEYHOLE = V(22, 7, -48.2) -- where keys go in, seen from the middle of the hall
World.ROOM = 50 -- rooms are 50 x 50, five studs per unit of the original game
local HW, HH, HD = World.HALL.X / 2, World.HALL.Y, World.HALL.Z / 2

-- A doorway. cf: on the floor against the wall, +Z pointing at the player.
local function doorway(parent, name, cf, color, open)
	local m = model(parent, name)
	for _, s in { -1, 1 } do
		part(m, V(1.6, 13, 2), cf * C(s * 5.3, 6.5, 0.6), STEEL)
		part(m, V(0.4, 12, 0.3), cf * C(s * 4.7, 6, 1.7), color, NEON, { Name = "Edge" })
	end
	part(m, V(12.2, 1.6, 2), cf * C(0, 13, 0.6), STEEL)
	part(m, V(9.8, 0.4, 0.3), cf * C(0, 12, 1.7), color, NEON, { Name = "Edge" })
	if open then
		part(m, V(9, 12, 0.3), cf * C(0, 6, 0.4), color, NEON, { Transparency = 0.35, CanCollide = false, Name = "Sheet" })
		Build.light(part(m, V(1, 1, 1), cf * C(0, 7, 6), color, nil, Build.GHOST), color, 20, 1.4)
	else
		for i = 0, 5 do part(m, V(9, 1.9, 0.8), cf * C(0, 1 + i * 2, 0.4), i % 2 == 0 and RGB(66, 78, 106) or RGB(56, 66, 92)) end
		text(part(m, V(7, 3, 0.1), cf * C(0, 6, 0.95), NAVY), "SOON", RGB(150, 165, 200), 24)
	end
	return m
end

local function hall(lab, at)
	local m = model(lab, "Hall")
	part(m, V(HW * 2 + 6, 2, HD * 2 + 6), at * C(0, -1, 0), NAVY)
	for _, x in { -36, -18, 0, 18, 36 } do -- floor plates
		for _, z in { -34, -11, 12, 35 } do part(m, V(17, 0.1, 22), at * C(x, 0.02, z), (x + z) % 2 == 0 and RGB(42, 53, 86) or RGB(48, 60, 95), nil, Build.SOFT) end
	end
	for _, s in { -1, 1 } do
		part(m, V(3, HH, HD * 2 + 6), at * C(s * (HW + 1.5), HH / 2, 0), RGB(44, 55, 88))
		part(m, V(0.5, 0.5, HD * 2), at * C(s * (HW - 0.2), 24, 0), CYAN, NEON)
		part(m, V(1, 3, HD * 2), at * C(s * (HW - 0.4), 1.5, 0), RGB(26, 34, 58))
	end
	part(m, V(HW * 2, HH, 3), at * C(0, HH / 2, HD + 1.5), RGB(44, 55, 88))
	part(m, V(HW * 2 + 6, 2, HD * 2 + 6), at * C(0, HH + 1, 0), NAVY, nil, { Transparency = 1, Name = "Ceiling" }) -- nobody jumps out
	-- back wall with the hole for the big door (22 wide, 24 high)
	for _, s in { -1, 1 } do part(m, V(HW - 11, HH, 3), at * C(s * (HW + 11) / 2, HH / 2, -HD - 1.5), RGB(50, 62, 98)) end
	part(m, V(22, HH - 24, 3), at * C(0, 24 + (HH - 24) / 2, -HD - 1.5), RGB(50, 62, 98))

	-- doorways: 1-4 on the left, 5-9 on the right
	local portals = {}
	for n, room in Config.Lab.Rooms do
		local cf = n <= 4 and at * C(-HW, 0, 32 - (n - 1) * 20) * A(0, rad(90), 0) or at * C(HW, 0, -38 + (n - 5) * 19) * A(0, rad(-90), 0)
		local d = doorway(m, "Door" .. n, cf, room.Color, room.Ready)
		text(part(d, V(6, 6, 0.2), cf * C(0, 17.4, 0.5), NAVY, nil, { Transparency = 1, Name = "Number" }), tostring(n), room.Ready and room.Color or RGB(90, 102, 134), 16)
		if room.Ready then
			portals[n] = cf
			text(part(d, V(13, 2, 0.2), cf * C(0, 21.6, 0.5), NAVY, nil, { Transparency = 1 }), room.Name, RGB(233, 247, 255), 30)
			local side = n <= 4 and 1 or -1
			local x, z = side * -(HW - 9), cf.Z - at.Z
			part(m, V(9, 0.12, 0.5), at * C(side * -(HW - 4.5), 0.08, z), room.Color, NEON, Build.SOFT)
			part(m, V(0.5, 0.12, math.abs(z + 30 + n * 1.6)), at * C(x + n * 2 * side, 0.08, (z - 30 - n * 1.6) / 2), room.Color, NEON, Build.SOFT)
			part(m, V(n * 2, 0.12, 0.5), at * C(x + n * side, 0.08, z), room.Color, NEON, Build.SOFT)
			-- the right side runs straight into the ring; the left side passes in front of it, so it turns in
			local from, to, lane = x + n * 2 * side, World.KEYHOLE.X, -30 - n * 1.6
			if side == 1 then
				to += 0.4 - n * 1.2
				local stop = -HD + 8 -- under the ring
				part(m, V(0.5, 0.12, lane - stop + 0.25), at * C(to, 0.08, (lane + 0.25 + stop) / 2), room.Color, NEON, Build.SOFT)
			end
			part(m, V(math.abs(to - from), 0.12, 0.5), at * C((from + to) / 2, 0.08, lane), room.Color, NEON, Build.SOFT)
		end
	end

	---------------------------------------------------------------- the big door
	local frame = model(m, "VaultFrame")
	for _, s in { -1, 1 } do
		part(frame, V(3.4, 26, 4), at * C(s * 12.4, 13, -HD + 0.4), STEEL)
		part(frame, V(0.6, 24, 0.4), at * C(s * 11.2, 12, -HD + 2.6), CYAN, NEON)
	end
	part(frame, V(28.2, 3.4, 4), at * C(0, 25.6, -HD + 0.4), STEEL)
	part(frame, V(23, 0.6, 0.4), at * C(0, 24.2, -HD + 2.6), CYAN, NEON)
	part(m, V(24, 26, 4), at * C(0, 13, -HD + 1), NAVY, nil, { Transparency = 1, Name = "VaultBlocker" }) -- the only solid bit of the door
	local vault = model(m, "Vault")
	local d = at * C(0, 12, -HD + 0.6)
	part(vault, V(22, 24, 2.4), d, RGB(74, 86, 116))
	part(vault, V(18.6, 20.6, 0.5), d * C(0, 0, 1.4), RGB(58, 68, 96))
	Build.wheel(vault, 15.4, 0.5, d * C(0, 0, 1.8), CYAN, NEON)
	Build.wheel(vault, 14.4, 0.7, d * C(0, 0, 1.8), RGB(66, 78, 108))
	for i = 1, 8 do Build.blob(vault, V(1.5, 1.5, 1.2), d * A(0, 0, i * math.pi / 4) * C(0, 8.6, 1.7), STEEL) end
	for _, y in { -8, 8 } do part(vault, V(3, 3.6, 3.4), d * C(-10.4, y, 0.6), STEEL) end
	local wheel = model(vault, "Wheel")
	local w = d * C(0, 0, 3.2)
	for i = 1, 16 do part(wheel, V(2.2, 0.9, 0.9), w * A(0, 0, i * math.pi / 8) * C(0, 4.8, 0), RGB(190, 202, 224)) end
	for i = 0, 2 do part(wheel, V(0.8, 9.4, 0.7), w * A(0, 0, i * math.pi / 3), RGB(160, 174, 200)) end
	Build.wheel(wheel, 2.6, 1.6, w, RGB(210, 220, 238))
	wheel.WorldPivot = w
	for _, p in vault:GetDescendants() do if p:IsA("BasePart") then p.CanCollide = false end end
	vault.WorldPivot = d * C(-11, 0, 0) -- the hinge

	-- the keyhole beside it
	local GOLD, BLACK = RGB(255, 196, 40), RGB(8, 10, 18)
	local hole = model(m, "Keyhole")
	local k = at * C(World.KEYHOLE)
	part(hole, V(11, 14, 1.4), k * C(0, 0, -1.1), STEEL)
	part(hole, V(10, 13, 0.3), k * C(0, 0, -0.4), CYAN, NEON)
	part(hole, V(9.4, 12.4, 0.4), k * C(0, 0, -0.3), RGB(58, 68, 96))
	Build.wheel(hole, 7, 0.4, k * C(0, 0, 0), GOLD)
	Build.wheel(hole, 2.6, 0.4, k * C(0, 0.7, 0.1), BLACK)
	Build.triangle(hole, 2.8, 3.6, 0.4, k * C(0, -0.9, 0.1), BLACK)
	text(part(hole, V(9, 2, 0.1), k * C(0, 4.8, 0), NAVY, nil, { Transparency = 1 }), "KEYS HERE", RGB(255, 225, 110), 40)
	local mat = C(World.KEYHOLE.X, 0, -HD + 7)
	Build.disc(hole, 10, 0.14, at * mat * C(0, 0.09, 0), GOLD, NEON, Build.SOFT)
	Build.disc(hole, 9, 0.16, at * mat * C(0, 0.1, 0), RGB(42, 53, 86), nil, Build.SOFT)
	Build.light(part(hole, V(1, 1, 1), k * C(0, 1, 5), GOLD, nil, Build.GHOST), RGB(255, 220, 130), 14, 1)

	-- one padlock per ready room
	local locks, ready = model(m, "Locks"), {}
	for n, room in Config.Lab.Rooms do if room.Ready then table.insert(ready, n) end end
	for i, n in ready do
		local cf = at * C((i - (#ready + 1) / 2) * 9, 30.8, -HD + 1.2)
		local lock = model(locks, "Lock" .. n)
		local body = part(lock, V(5.6, 5, 2), cf, RGB(62, 70, 94), nil, { Name = "Body" })
		part(lock, V(6.1, 5.5, 1.4), cf, RGB(255, 60, 60), NEON, { Name = "Glow" })
		text(body, tostring(n), RGB(255, 90, 90), 24)
		local shackle = model(lock, "Shackle")
		for _, s in { -1, 1 } do part(shackle, V(0.8, 2.6, 0.8), cf * C(s * 1.6, 3.4, 0), RGB(170, 180, 200)) end
		for k = 0, 6 do part(shackle, V(0.95, 0.8, 0.8), cf * C(0, 4.6, 0) * A(0, 0, rad(-90 + k * 30)) * C(0, 1.6, 0), RGB(170, 180, 200)) end
		shackle.WorldPivot = cf * C(-1.6, 2.4, 0)
	end

	part(m, V(20, 9, 0.8), at * C(-32, 19, -HD + 0.4), STEEL) -- below the locks: nine of them fill the wall
	text(part(m, V(18.6, 7.6, 0.4), at * C(-32, 19, -HD + 0.8), RGB(10, 16, 30), nil, { Name = "Clock" }), "00:00", CYAN, 14)
	text(part(m, V(26, 9, 0.4), at * C(33, 20.5, -HD + 0.3), NAVY, nil, { Transparency = 1 }), "Find the keys.\nOpen the locks.\nGET OUT!", RGB(200, 240, 255), 22)

	-- the way out: a starry night
	local out = model(m, "Exit")
	local NIGHT, sky = RGB(5, 7, 18), Random.new(7)
	part(out, V(26, 2, 40), at * C(0, -1, -HD - 23), RGB(16, 20, 38))
	for _, s in { -1, 1 } do part(out, V(2, 26, 40), at * C(s * 13, 13, -HD - 23), NIGHT) end
	part(out, V(26, 2, 40), at * C(0, 26, -HD - 23), NIGHT)
	part(out, V(24, 26, 1), at * C(0, 13, -HD - 42), NIGHT)
	local function star(x, y, z)
		local size = sky:NextNumber(0.12, 0.34)
		Build.blob(out, V(size, size, size), at * C(x, y, z), sky:NextNumber() < 0.25 and RGB(255, 225, 160) or RGB(225, 238, 255), NEON, Build.SOFT)
	end
	for _ = 1, 60 do star(sky:NextNumber(-11.5, 11.5), sky:NextNumber(1, 24.5), -HD - 41.4) end
	for _ = 1, 25 do
		star(-11.9, sky:NextNumber(2, 24), -HD - sky:NextNumber(5, 40))
		star(11.9, sky:NextNumber(2, 24), -HD - sky:NextNumber(5, 40))
		star(sky:NextNumber(-11.5, 11.5), 24.9, -HD - sky:NextNumber(5, 40))
	end
	Build.wheel(out, 3.6, 0.3, at * C(7.5, 21, -HD - 41.3), RGB(255, 236, 170), NEON, Build.SOFT) -- the moon
	Build.wheel(out, 3.2, 0.3, at * C(6.6, 21.6, -HD - 41.1), NIGHT, nil, Build.SOFT)
	text(part(out, V(21, 11, 0.1), at * C(0, 12, -HD - 40.8), NIGHT, nil, { Transparency = 1, CanCollide = false }), "YOU\nESCAPED!", RGB(110, 255, 150), 9)
	Build.light(part(out, V(1, 1, 1), at * C(0, 14, -HD - 18), NIGHT, nil, Build.GHOST), RGB(190, 210, 255), 34, 0.8)

	-- computers, run by the cat
	local desk = at * C(-22, 0, 41) * A(0, rad(165), 0)
	for i = -1, 1 do
		local c = desk * C(i * 7, 0, -math.abs(i) * -1.6) * A(0, rad(-i * 24), 0)
		part(m, V(6.6, 4, 4), c * C(0, 2, 0), STEEL)
		part(m, V(6.6, 4.6, 1), c * C(0, 6.2, -1.4), RGB(84, 96, 124))
		part(m, V(5.6, 3.6, 0.2), c * C(0, 6.3, -0.85), i == 0 and CYAN or RGB(120, 255, 200), NEON)
		for k = -1, 1 do part(m, V(1.1, 0.3, 1.1), c * C(k * 1.7, 4.1, 0.9), ({ RGB(255, 90, 90), RGB(255, 215, 80), RGB(110, 240, 120) })[k + 2], NEON) end
	end
	local art = game.ServerStorage:FindFirstChild("Art")
	local cat = art and art:FindFirstChild("Cat")
	if cat then
		cat = cat:Clone()
		cat.Size *= 6 / cat.Size.Y
		cat.Anchored = true
		cat.CFrame = desk * C(0, 3, 7) * A(0, rad(cat:GetAttribute("Turn") or 0), 0)
		cat.Parent = m
	end
	return portals
end

-- A button on a room wall: a shiny dome, leaning back so it reads from above. Returns its prompt.
local function wallButton(shell, name, wall, sign, ppu, color, glow)
	local b = Build.model(shell, name)
	local h = wall * C(0, 0, 2) * A(rad(-38), 0, 0)
	part(b, V(3.4, 3.4, 3), wall * C(0, -0.4, 0.9), RGB(58, 70, 104))
	Build.wheel(b, 6.8, 0.9, h, STEEL)
	Build.wheel(b, 6.2, 0.4, h * C(0, 0, 0.4), glow, NEON, { Name = "Ring" })
	Build.wheel(b, 5.4, 0.5, h * C(0, 0, 0.45), RGB(26, 34, 58))
	for i = 1, 6 do Build.blob(b, V(0.5, 0.5, 0.4), h * A(0, 0, i * math.pi / 3) * C(0, 3.22, 0.5), RGB(190, 202, 224)) end
	local face = Build.blob(b, V(4.9, 4.9, 2.2), h * C(0, 0, 0.6), color, Enum.Material.Glass, { Name = "Face", Reflectance = 0.05 })
	if sign then
		local mark = text(part(b, V(4.6, 4.6, 0.1), h * C(0, 0, 1.75), NAVY, nil, { Transparency = 1, CanCollide = false }), sign, RGB(255, 255, 255), ppu)
		local outline = Instance.new("UIStroke")
		outline.Thickness, outline.Color, outline.Parent = 7, RGB(70, 40, 5), mark
	else -- a round arrow (the font has none), dark one behind a white one
		for i, tint in { RGB(80, 20, 10), RGB(255, 255, 255) } do
			local fat, z = i == 1 and 0.35 or 0, 1.6 + i * 0.12
			for k = 0, 9 do part(b, V(0.72, 0.5 + fat, 0.1), h * A(0, 0, rad(60 - k * 30)) * C(0, 1.3, z), tint) end
			Build.triangle(b, 1.5 + fat * 1.6, 1.2 + fat * 1.6, 0.1, h * A(0, 0, rad(60)) * C(0.55, 1.3, z) * A(0, 0, rad(-90)), tint)
		end
	end
	for _, p in b:GetChildren() do p.CanCollide = false end -- not a step to jump from
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by the client, see HelpButton
	prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0.8, 9, false -- never both buttons at once
	prompt.Parent = face
	return prompt
end

-- An empty puzzle room. Its pivot is the middle of the floor; the way back is in the -Z wall.
local function roomShell(lab, n, cf)
	local m, color = model(lab, "Room" .. n), Config.Lab.Rooms[n].Color
	local R = World.ROOM / 2
	m.WorldPivot = cf
	local shell = model(m, "Shell")
	part(shell, V(R * 2 + 4, 2, R * 2 + 4), cf * C(0, -1, 0), RGB(40, 52, 78))
	for i = -4, 4 do
		part(shell, V(0.12, 0.06, R * 2), cf * C(i * 5, 0.02, 0), SLATE, nil, Build.SOFT)
		part(shell, V(R * 2, 0.06, 0.12), cf * C(0, 0.02, i * 5), SLATE, nil, Build.SOFT)
	end
	part(shell, V(R * 2 + 4, 17, 2), cf * C(0, 8.5, -R - 1), RGB(80, 104, 140))
	for _, s in { -1, 1 } do
		part(shell, V(2, 17, R * 2), cf * C(s * (R + 1), 8.5, 0), RGB(70, 92, 126))
		part(shell, V(0.3, 0.4, R * 2), cf * C(s * (R - 0.1), 15.6, 0), color, NEON)
		part(shell, V(0.4, 0.4, R * 2), cf * C(s * (R - 0.2), 0.2, 0), color, NEON)
	end
	part(shell, V(R * 2, 0.4, 0.3), cf * C(0, 15.6, -R + 0.1), color, NEON)
	part(shell, V(R * 2 + 4, 24, 1), cf * C(0, 12, R + 0.5), NAVY, nil, { Transparency = 1 }) -- the open side
	part(shell, V(R * 2, 0.4, 0.4), cf * C(0, 0.2, R - 0.2), color, NEON)
	part(shell, V(R * 2 + 4, 2, R * 2 + 4), cf * C(0, 18, 0), NAVY, nil, { Transparency = 1, Name = "Ceiling" }) -- nobody jumps out
	local door = cf * C(0, 0, -R)
	doorway(shell, "Way out", door, CYAN, true)
	local help = wallButton(shell, "Help", cf * C(-9.8, 4.6, -R), "?", 21, RGB(255, 200, 30), RGB(255, 190, 40))
	local reset = wallButton(shell, "Reset", cf * C(9.8, 4.6, -R), nil, nil, RGB(255, 95, 70), RGB(255, 90, 60))
	Build.light(part(shell, V(1, 1, 1), cf * C(0, 18, 0), color, nil, Build.GHOST), RGB(225, 238, 255), 46, 0.9)
	return m, door, help, reset
end

function World.build(lab, at)
	local info = { at = at, portals = hall(lab, at), rooms = {} }
	local i = 0
	for n in info.portals do
		local cf = at * C((i % 3 - 1) * 100, 0, 220 + math.floor(i / 3) * 110)
		local m, door, help, reset = roomShell(lab, n, cf)
		info.rooms[n] = { model = m, cf = cf, door = door, help = help, reset = reset }
		i += 1
	end
	return info
end

return World
