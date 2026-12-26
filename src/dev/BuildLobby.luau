-- Run in EDIT mode only: require(game.ServerStorage.Dev.BuildLobby:Clone())()
-- Rebuilds workspace.Lobby and the lighting from scratch.
return function()
	local Config = require(game.ReplicatedStorage.Shared.Config:Clone())
	local M = Enum.Material
	local rng = Random.new(7)
	local V, C, RGB, A, rad = Vector3.new, CFrame.new, Color3.fromRGB, CFrame.Angles, math.rad
	local PLASTIC, NEON = M.SmoothPlastic, M.Neon
	local INK, LIME = RGB(8, 26, 32), RGB(96, 232, 70)
	local WALL_R, DOOR_R, PAD_R = 88, 74, 53

	for _, name in { "Lobby", "Baseplate", "SpawnLocation" } do
		local old = workspace:FindFirstChild(name)
		if old then old:Destroy() end
	end
	local lobby = Instance.new("Model")
	lobby.Name = "Lobby"
	lobby.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	---------------------------------------------------------------- small builders
	local function model(parent, name)
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = parent
		return m
	end
	local function part(parent, size, cf, color, mat, props)
		local p = Instance.new("Part")
		p.Anchored = true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat or PLASTIC
		for k, v in props or {} do p[k] = v end
		p.Parent = parent
		return p
	end
	local function blob(parent, size, cf, color, mat, props) -- stretched ball
		local p = part(parent, size, cf, color, mat, props)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end
	local function disc(parent, dia, height, cf, color, mat, props) -- upright cylinder
		local p = part(parent, V(height, dia, dia), cf * A(0, 0, math.pi / 2), color, mat, props)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local function wheel(parent, dia, depth, cf, color, mat, props) -- cylinder facing the player (+Z)
		return disc(parent, dia, depth, cf * A(math.pi / 2, 0, 0), color, mat, props)
	end
	local function rod(parent, dia, from, to, color, mat, props) -- cylinder between two points
		return disc(parent, dia, (to - from).Magnitude, CFrame.lookAt((from + to) / 2, to) * A(math.pi / 2, 0, 0), color, mat, props)
	end
	-- upright triangle seen from the front, made of two wedges
	local function triangle(parent, w, h, depth, cf, color, mat)
		for _, side in { -1, 1 } do
			local p = Instance.new("WedgePart")
			p.Anchored, p.Color, p.Material = true, color, mat or PLASTIC
			p.Size = V(depth, h, w / 2)
			p.CFrame = cf * C(side * w / 4, 0, 0) * A(0, side * -math.pi / 2, 0)
			p.Parent = parent
		end
	end
	local function light(p, color, range, brightness)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = color, range, brightness or 1
		l.Parent = p
	end
	local GHOST = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }
	local SOFT = { CanCollide = false } -- decoration nobody should trip over
	local function textOn(p, face, text, color, font, ppu)
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, ppu or 30, 0
		local t = Instance.new("TextLabel")
		t.Name = "Text"
		t.Size, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, 1), 1, true
		t.FontFace, t.Text, t.TextColor3 = Font.fromEnum(font or Enum.Font.FredokaOne), text, color
		t.Parent = g
		g.Parent = p
		return t
	end
	local function sign(parent, position, size, rows)
		local anchor = part(parent, V(1, 1, 1), C(position), INK, nil, GHOST)
		anchor.Name = "SignAnchor"
		local bb = Instance.new("BillboardGui")
		bb.Name, bb.Size, bb.LightInfluence, bb.MaxDistance = "Sign", size, 0, 260
		local y = 0
		for _, row in rows do
			local t = Instance.new("TextLabel")
			t.Name, t.Position, t.Size = row.Name, UDim2.fromScale(0, y), UDim2.fromScale(1, row.Share)
			t.BackgroundTransparency, t.TextScaled = 1, true
			t.FontFace, t.Text, t.TextColor3 = Font.fromEnum(Enum.Font.FredokaOne), row.Text, row.Color
			local s = Instance.new("UIStroke")
			s.Color, s.Thickness = INK, 2
			s.Parent = t
			t.Parent = bb
			y += row.Share
		end
		bb.Parent = anchor
	end

	---------------------------------------------------------------- floor, wall, lines
	local shell = model(lobby, "Shell")
	disc(shell, WALL_R * 2 + 6, 4, C(0, -2, 0), RGB(30, 104, 110))
	disc(shell, 38, 0.3, C(0, 0.1, 0), LIME, NEON)
	disc(shell, 35, 0.4, C(0, 0.1, 0), RGB(36, 118, 122))
	local step = 2 * math.pi / 36
	for i = 0, 35 do
		local cf = A(0, i * step, 0) * C(0, 0, -WALL_R)
		local w = 2 * (WALL_R + 1.5) * math.tan(step / 2) + 0.1
		part(shell, V(w, 34, 3), cf * C(0, 17, 0), i % 2 == 0 and RGB(30, 98, 108) or RGB(35, 108, 118))
		part(shell, V(w, 2.4, 4.4), cf * C(0, 1.2, 0), RGB(20, 70, 78))
		part(shell, V(w, 1.6, 4.4), cf * C(0, 34.4, 0), RGB(28, 88, 96))
		part(shell, V(w, 0.4, 0.3), cf * C(0, 31.5, 1.7), LIME, NEON)
		part(shell, V(w, 26, 1), cf * C(0, 48, 0), INK, nil, { Transparency = 1 }) -- nobody climbs out
	end
	for _, angle in { 110, 140, 165, -110, -140, -165 } do -- lines into the free half
		part(shell, V(0.9, 0.2, WALL_R - 20), A(0, rad(-angle), 0) * C(0, 0.05, -(WALL_R + 17) / 2), LIME, NEON)
	end

	local title = part(shell, V(64, 15, 1), C(0, 75, -WALL_R + 2.4), INK, nil, { Name = "Title" })
	part(shell, V(66, 17, 0.8), C(0, 75, -WALL_R + 2), LIME, NEON)
	for _, x in { -24, 24 } do part(shell, V(2, 34, 1.4), C(x, 51, -WALL_R + 1), RGB(28, 88, 96)) end
	textOn(title, Enum.NormalId.Back, "XcapeR", RGB(170, 255, 120), nil, 7) -- text tops out at 100 px, so big letters need few px per stud
	-- crooked gold plate over the sign's lower right corner
	local plate = C(19, 65.4, -WALL_R + 3.4) * A(0, 0, rad(4))
	part(shell, V(37, 8, 0.8), plate, INK, nil, { Name = "EditionEdge" })
	local edition = part(shell, V(35.6, 6.6, 0.8), plate * C(0, 0, 0.2), RGB(255, 196, 40), nil, { Name = "Edition" })
	local words = textOn(edition, Enum.NormalId.Back, "CO-OP EDITION", INK, nil, 15)
	words.BackgroundTransparency, words.BackgroundColor3 = 0, RGB(255, 196, 40) -- the label ignores the dim light, the part does not

	-- planters and lamps, so the front half is not empty
	for _, angle in { 100, 125, 152, -100, -125, -152 } do
		local cf = A(0, rad(-angle), 0) * C(0, 0, -(WALL_R - 8))
		disc(shell, 8, 2.6, cf * C(0, 1.3, 0), RGB(30, 92, 100))
		disc(shell, 8.4, 0.4, cf * C(0, 2.5, 0), LIME, NEON)
		disc(shell, 7, 0.5, cf * C(0, 2.7, 0), RGB(62, 44, 36))
		for k = 1, 7 do
			local green = RGB(48, 150, 92):Lerp(RGB(120, 220, 110), rng:NextNumber())
			blob(shell, V(1.6, rng:NextNumber(6, 10), 0.6), cf * C(0, 3, 0) * A(0, k * math.pi * 2 / 7, 0) * A(rng:NextNumber(0.25, 0.6), 0, 0) * C(0, 3, 0), green, nil, SOFT)
		end
	end

	-- how to play, left of where you start
	local board = A(0, rad(138), 0) * C(0, 0, -(WALL_R - 7))
	for _, x in { -8.5, 8.5 } do part(shell, V(1, 12, 1), board * C(x, 6, 0), RGB(28, 88, 96)) end
	part(shell, V(20, 13, 1), board * C(0, 11, 0), RGB(28, 88, 96))
	local face = part(shell, V(19, 12, 0.4), board * C(0, 11, 0.5), INK, nil, { Name = "HowTo" })
	textOn(face, Enum.NormalId.Back, "HOW TO ESCAPE\n1. Pick a door\n2. Step on its pad, alone or with up to 3 friends\n3. Solve the room, grab the key, get out!\nPsst... find the hidden cat", RGB(233, 247, 245), nil, 24).LineHeight = 1.15

	local spawn = Instance.new("SpawnLocation")
	spawn.Name, spawn.Anchored, spawn.Neutral, spawn.Duration = "Spawn", true, true, 0
	spawn.Size, spawn.CFrame = V(22, 0.4, 12), C(0, 0.1, 64)
	spawn.Color, spawn.Material = RGB(28, 96, 102), PLASTIC
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = shell

	---------------------------------------------------------------- the cat with the golden key (faces +Z)
	local cat = model(lobby, "Cat")
	local FUR, DARK, GOLD = RGB(224, 178, 122), RGB(196, 146, 92), RGB(255, 196, 40)
	disc(cat, 21, 1.6, C(0, 0.8, 0), RGB(120, 134, 140))
	disc(cat, 17, 1.6, C(0, 2.2, 0), RGB(150, 164, 168))
	disc(cat, 17.3, 0.35, C(0, 2.75, 0), LIME, NEON)
	-- The 3D statue lives in the place (ServerStorage.Art.Cat, a MeshPart), not on disk. Turn = degrees to face +Z.
	local art = game.ServerStorage:FindFirstChild("Art")
	local statue = art and art:FindFirstChild("Cat")
	if statue then
		statue = statue:Clone()
		statue.Size *= 16 / statue.Size.Y
		statue.Anchored, statue.CanCollide = true, true
		statue.CFrame = C(0, 3 + statue.Size.Y / 2, 0) * A(0, rad(statue:GetAttribute("Turn") or 0), 0)
		statue.Parent = cat
		light(statue, RGB(255, 220, 150), 18, 0.6)
	else
	local b = C(0, 3, 0) -- stand-in made of simple parts
	for _, s in { -1, 1 } do
		blob(cat, V(3.6, 2.6, 5), b * C(s * 2.1, 1.2, 0.9), DARK)
		blob(cat, V(2.6, 5.6, 2.8), b * C(s * 3.7, 5.4, 1.6) * A(rad(-48), 0, rad(s * 14)), FUR)
		blob(cat, V(2.3, 2.3, 2.3), b * C(s * 2.9, 4.1 + s * 0.9, 3.9), DARK)
		-- ears
		triangle(cat, 3.4, 3.6, 1.5, b * C(s * 2.8, 15.3, 0) * A(0, 0, rad(-s * 14)), FUR)
		triangle(cat, 1.9, 2.1, 0.3, b * C(s * 2.75, 15, 0.75) * A(0, 0, rad(-s * 14)), RGB(236, 150, 140))
		-- sunglasses
		part(cat, V(3.4, 2.2, 0.6), b * C(s * 1.95, 11.6, 3.75) * A(0, rad(s * 14), 0), RGB(10, 12, 16), nil, { Reflectance = 0.12 })
		part(cat, V(1.1, 0.3, 0.1), b * C(s * 1.95 - 0.7, 12.2, 4.1) * A(0, rad(s * 14), rad(20)), RGB(255, 255, 255), NEON, { Transparency = 0.35 })
		part(cat, V(0.35, 0.5, 4), b * C(s * 4.1, 12.1, 1.9) * A(0, rad(s * 6), 0), RGB(10, 12, 16))
		-- whiskers
		for k = -1, 1, 2 do
			part(cat, V(2.8, 0.14, 0.14), b * C(s * 3.9, 9.5 + k * 0.35, 3) * A(0, rad(-s * 18), rad(s * k * 9)), RGB(250, 240, 225))
		end
	end
	blob(cat, V(7.4, 8.4, 6.2), b * C(0, 4.6, 0), FUR)
	blob(cat, V(5, 5.8, 2), b * C(0, 4.4, 2.35), RGB(246, 220, 180))
	blob(cat, V(9, 7.4, 7.6), b * C(0, 11, 0), FUR)
	blob(cat, V(3.9, 2.4, 2.4), b * C(0, 9.6, 3.1), RGB(246, 220, 180))
	blob(cat, V(1.1, 0.8, 0.8), b * C(0, 10.4, 4.25), RGB(226, 120, 120))
	part(cat, V(1.2, 0.5, 0.6), b * C(0, 12.2, 4.05), RGB(10, 12, 16))
	rod(cat, 1.5, V(2, 4.6, -2.6), V(4.6, 6.4, -4.6), DARK)
	rod(cat, 1.4, V(4.6, 6.4, -4.6), V(5, 11.5, -4.4), DARK)
	blob(cat, V(1.7, 1.7, 1.7), C(4.6, 6.4, -4.6), DARK)
	blob(cat, V(1.7, 2.2, 1.7), C(5, 11.8, -4.4), RGB(246, 220, 180))

	local key = model(cat, "Key")
	local k = C(0, 7.2, 5.1) * A(0, 0, rad(24)) -- shaft along X, ring on the right
	rod(key, 1, (k * C(-6, 0, 0)).Position, (k * C(4.4, 0, 0)).Position, GOLD, PLASTIC, { Reflectance = 0.1 })
	for i = 1, 14 do
		local r = i * math.pi * 2 / 14
		part(key, V(1.42, 1, 1.05), k * C(6.8, 0, 0) * A(0, 0, r) * C(0, 2.7, 0), GOLD, nil, { Reflectance = 0.1 })
	end
	for _, tooth in { { -5.4, 2 }, { -3.9, 1.5 } } do
		part(key, V(0.9, tooth[2], 0.9), k * C(tooth[1], -tooth[2] / 2 - 0.3, 0), GOLD, nil, { Reflectance = 0.1 })
	end
	light(key:GetChildren()[1], RGB(255, 210, 110), 18, 1.2)
	end

	---------------------------------------------------------------- the six doors
	-- d = door space: origin on the floor, +X right and +Z toward the player looking at it.
	local W, H = 11, 15 -- the opening
	local function pillars(m, d, w, h, depth, color, mat)
		for _, s in { -1, 1 } do part(m, V(w, h, depth), d * C(s * (W + w) / 2, h / 2, 0), color, mat) end
	end
	local function gear(parent, d, dia, teeth, color, speed)
		local g = model(parent, "Gear")
		wheel(g, dia, 0.9, d, color, nil, SOFT)
		wheel(g, dia * 0.42, 1.2, d, color:Lerp(Color3.new(1, 1, 1), 0.35), nil, SOFT)
		for i = 1, teeth do
			part(g, V(dia * 0.2, dia * 0.2, 0.9), d * A(0, 0, i * math.pi * 2 / teeth) * C(0, dia * 0.54, 0), color, nil, SOFT)
		end
		g.WorldPivot = d
		g:SetAttribute("Speed", speed)
		g:AddTag("Gear")
	end
	local function flame(parent, at, size)
		local f = blob(parent, V(0.6, 1.3, 0.6) * size, at, RGB(255, 190, 70), NEON, SOFT)
		f:AddTag("Flame")
		light(f, RGB(255, 160, 60), 11, 1)
	end
	local function candle(parent, at, height)
		disc(parent, 0.9, height, at * C(0, height / 2, 0), RGB(246, 234, 205), nil, SOFT)
		flame(parent, at * C(0, height + 0.6, 0), 1)
	end

	local build = {}

	function build.NeonLab(m, d, panel, color)
		pillars(m, d, 3, 17.5, 4, RGB(108, 122, 134))
		part(m, V(W + 6, 3, 4), d * C(0, H + 1.5, 0), RGB(122, 136, 148))
		for _, s in { -1, 1 } do
			part(m, V(0.5, H, 0.3), d * C(s * (W / 2 + 0.6), H / 2, 2.1), color, NEON)
			part(m, V(0.7, 0.7, 0.3), d * C(s * (W / 2 + 2), 5, 2.1), s < 0 and RGB(255, 90, 220) or LIME, NEON)
		end
		part(m, V(W + 1.7, 0.5, 0.3), d * C(0, H + 0.4, 2.1), color, NEON)
		part(panel, V(W, H, 1), d * C(0, H / 2, 0), RGB(44, 58, 70))
		local seed = 0
		for x = -1, 1 do
			for y = 0, 3 do
				seed += 1
				local tile = part(panel, V(2.8, 2.8, 0.3), d * C(x * 3.3, 2.6 + y * 3.3, 0.6), color, NEON)
				tile:SetAttribute("Seed", seed)
				tile:AddTag("LabTile")
			end
		end
		panel:SetAttribute("Sink", H + 0.6)
	end

	function build.PharaohTomb(m, d, panel, color)
		local SAND = RGB(222, 180, 118)
		for _, s in { -1, 1 } do
			for i = 0, 3 do
				local w = 5 - i * 0.35
				part(m, V(w, 4.1, 5 - i * 0.2), d * C(s * (W / 2 + w / 2), 2.05 + i * 4.1, 0) * A(0, rad(rng:NextNumber(-2, 2)), 0), SAND:Lerp(RGB(190, 146, 92), rng:NextNumber(0, 0.5)), M.Sandstone)
			end
			local at = d * C(s * (W / 2 + 4.2), 0, 4.6)
			disc(m, 0.8, 5, at * C(0, 2.5, 0), RGB(120, 78, 44), M.Wood)
			disc(m, 2, 0.8, at * C(0, 5.2, 0), RGB(235, 180, 60), PLASTIC)
			flame(m, at * C(0, 6.6, 0), 1.7)
		end
		part(m, V(W + 11.5, 4, 5.4), d * C(0, 18.4, 0), SAND, M.Sandstone)
		part(m, V(W + 13, 1.4, 6.2), d * C(0, 21, 0), RGB(204, 160, 100), M.Sandstone)
		wheel(m, 2.8, 0.8, d * C(0, 18.4, 2.8), RGB(255, 205, 70), PLASTIC, { Reflectance = 0.15 })
		for _, s in { -1, 1 } do -- winged sun
			for i = 1, 4 do
				part(m, V(1.7, 2.2 - i * 0.36, 0.5), d * C(s * (0.7 + i * 1.5), 18.5 + i * 0.12, 2.8), i % 2 == 0 and RGB(60, 150, 190) or RGB(245, 190, 60))
			end
		end
		for _, s in { -1, 1 } do
			part(panel, V(W / 2 - 0.5, H + 1.4, 1.4), d * C(s * (W / 4 + 0.25), (H + 1.4) / 2, 0), RGB(206, 162, 102), M.Sandstone)
			for i = 1, 3 do part(panel, V(2.6, 0.5, 0.2), d * C(s * 3, 3 + i * 2.8, 0.75) * A(0, 0, rad(s * i * 12)), RGB(150, 108, 62)) end
		end
		part(panel, V(1, H + 1.4, 0.9), d * C(0, (H + 1.4) / 2, 0), RGB(255, 236, 160), NEON)
		local lamp = part(m, V(1, 1, 1), CFrame.lookAt((d * C(0, 13, 1.5)).Position, (d * C(0, 0, 13)).Position), color, nil, GHOST)
		local s = Instance.new("SpotLight")
		s.Color, s.Range, s.Brightness, s.Angle, s.Face = RGB(255, 226, 140), 34, 5, 55, Enum.NormalId.Front
		s.Parent = lamp
		panel:SetAttribute("Sink", H + 2)
	end

	function build.HauntedMansion(m, d, panel, color)
		local WOOD, PALE = RGB(98, 58, 140), RGB(138, 90, 184)
		for _, s in { -1, 1 } do
			part(m, V(3.2, 17, 3.6), d * C(s * (W / 2 + 1.7), 8.4, 0) * A(0, 0, rad(-s * 2.5)), WOOD, M.WoodPlanks)
			part(m, V(4.2, 1.2, 4.4), d * C(s * (W / 2 + 1.6), 0.6, 0), RGB(70, 42, 102))
			part(m, V(15.5, 1.3, 5.4), d * C(s * 5.6, 21.9, 0) * A(0, 0, rad(-s * 42)), RGB(66, 38, 98), M.WoodPlanks) -- roof
			part(m, V(1.4, 0.5, 1.6), d * C(s * 7.4, 8.6, 2.6), RGB(214, 164, 70))
			candle(m, d * C(s * 7.4, 8.8, 2.6), 1.7)
			candle(m, d * C(s * 8.6, 0, 5), 2.6)
			candle(m, d * C(s * 10.2, 0, 4), 1.5)
		end
		part(m, V(W + 7, 1.6, 4), d * C(0, H + 1.4, 0) * A(0, 0, rad(-1.5)), PALE, M.WoodPlanks)
		triangle(m, 18, 8.8, 3, d * C(0, 21.2, 0), WOOD, M.WoodPlanks)
		wheel(m, 4, 0.4, d * C(0, 20.4, 1.6), RGB(255, 214, 110), NEON) -- attic window
		part(m, V(4, 0.4, 0.3), d * C(0, 20.4, 1.9), RGB(56, 32, 84))
		part(m, V(0.4, 4, 0.3), d * C(0, 20.4, 1.9), RGB(56, 32, 84))
		part(m, V(W + 5, 0.5, 5), d * C(0, 0.25, 3.6), RGB(84, 70, 104), M.Slate) -- doorstep
		part(panel, V(W, H + 0.8, 0.9), d * C(0, (H + 0.8) / 2, 0), RGB(124, 74, 172), M.WoodPlanks)
		for _, s in { -1, 1 } do
			part(panel, V(3.7, 5.4, 0.3), d * C(s * 2.4, 11, 0.5), RGB(54, 32, 84))
			part(panel, V(3.1, 4.8, 0.3), d * C(s * 2.4, 11, 0.6), RGB(120, 240, 190), NEON, { Transparency = 0.25 })
			part(panel, V(0.3, 4.8, 0.3), d * C(s * 2.4, 11, 0.75), RGB(54, 32, 84))
			part(panel, V(3.7, 5.2, 0.3), d * C(s * 2.4, 4.2, 0.5), RGB(98, 56, 142))
		end
		blob(panel, V(1, 1, 1), d * C(4.6, 7.4, 1), RGB(255, 200, 70))
		panel.WorldPivot = d * C(-W / 2, 0, 0)
		panel:SetAttribute("Swing", -105)
	end

	function build.Submarine(m, d, panel, color)
		local RUST, STEEL = RGB(150, 84, 54), RGB(118, 124, 126)
		local c = d * C(0, 10, 0)
		wheel(m, 21, 2.4, c, STEEL, M.CorrodedMetal)
		wheel(m, 19, 0.5, c * C(0, 0, 1.2), RUST, M.CorrodedMetal)
		for i = 1, 14 do blob(m, V(1.2, 1.2, 1.2), c * A(0, 0, i * math.pi * 2 / 14) * C(0, 8.6, 1.5), RGB(176, 180, 178), M.Metal) end
		for _, s in { -1, 1 } do part(m, V(4, 3.6, 4), d * C(s * 6.4, 1.8, 0), RUST, M.CorrodedMetal) end
		local pipe = d * C(11.6, 0, 0)
		disc(m, 1.6, 15, pipe * C(0, 7.5, 0), RGB(196, 110, 60), M.Metal)
		disc(m, 2.2, 1, pipe * C(0, 12, 0), RGB(230, 190, 80), M.Metal)
		rod(m, 1.6, (pipe * C(0, 14.6, 0)).Position, (pipe * C(-5, 17, 0)).Position, RGB(196, 110, 60), M.Metal)
		wheel(panel, 15.6, 1.4, c * C(0, 0, 1.6), RGB(136, 120, 108), M.CorrodedMetal)
		wheel(panel, 12, 0.5, c * C(0, 0, 2.4), RGB(116, 96, 82), M.CorrodedMetal)
		wheel(panel, 3, 0.4, c * C(0, 4, 2.6), RGB(110, 220, 255), NEON) -- porthole
		local hub = c * C(0, -1, 3.4)
		wheel(panel, 1.6, 1.6, hub, RGB(210, 50, 44))
		for i = 1, 12 do part(panel, V(1.6, 0.7, 0.7), hub * A(0, 0, i * math.pi / 6) * C(0, 2.9, 0), RGB(210, 50, 44)) end
		for i = 0, 2 do part(panel, V(0.6, 5.6, 0.5), hub * A(0, 0, i * math.pi / 3), RGB(188, 42, 38)) end
		panel.WorldPivot = c * C(-8.2, 0, 1.2)
		panel:SetAttribute("Swing", -110)
		for _, at in { V(3, 6, 2.6), V(-5, 3.5, 2.6), V(11.6, 11.4, 1) } do
			local drip = part(m, V(1, 0.2, 0.2), d * C(at), color, nil, GHOST)
			local e = Instance.new("ParticleEmitter")
			e.Color, e.Size, e.Transparency = ColorSequence.new(RGB(130, 220, 255)), NumberSequence.new(0.35), NumberSequence.new(0.2)
			e.Rate, e.Lifetime, e.Speed, e.Acceleration = 7, NumberRange.new(0.65), NumberRange.new(0), V(0, -28, 0)
			e.LightEmission = 0.4
			e.Parent = drip
		end
		for _, puddle in { { 3, 5, 9 }, { -5, 4, 6 }, { 9, 3.5, 5 } } do
			disc(m, puddle[3], 0.12, d * C(puddle[1], 0.06, puddle[2]), RGB(70, 180, 230), M.Glass, { Transparency = 0.35, CanCollide = false })
		end
	end

	function build.ToyFactory(m, d, panel, color)
		local ORANGE = RGB(255, 132, 44)
		pillars(m, d, 3.4, 18.5, 4.4, ORANGE)
		part(m, V(W + 6.8, 4.4, 4.4), d * C(0, H + 2.2, 0), RGB(255, 146, 56))
		disc(m, 5, 2.6, d * C(-3, H + 5.6, 0), RGB(255, 210, 50))
		disc(m, 3.6, 4, d * C(-3, H + 7.6, 0), RGB(180, 192, 204))
		disc(m, 4.4, 0.8, d * C(-3, H + 9.6, 0), RGB(150, 162, 176))
		gear(m, d * C(-4.6, H + 2, 2.7), 5.4, 10, RGB(60, 180, 215), 0.9)
		gear(m, d * C(1, H + 3, 2.7), 4.4, 8, RGB(255, 210, 50), -1.12)
		gear(m, d * C(-7.4, 9, 2.7), 4.6, 9, RGB(235, 70, 70), 0.7)
		for i, lamp in { RGB(255, 80, 70), RGB(255, 220, 70), LIME } do
			wheel(m, 1.4, 0.5, d * C(7.2, 6 + i * 2.1, 2.3), lamp, NEON)
		end
		part(panel, V(W, H, 1), d * C(0, H / 2, 0), RGB(64, 168, 186))
		for i = -1, 1 do part(panel, V(W, 1.5, 0.2), d * C(0, H / 2 + i * 4.6, 0.55), i == 0 and RGB(255, 210, 50) or RGB(46, 138, 156)) end
		part(panel, V(5.2, 5.2, 0.5), d * C(0, H / 2, 0.7) * A(0, 0, rad(45)), RGB(255, 246, 225))
		blob(panel, V(3, 3, 1), d * C(0, H / 2, 0.9), RGB(235, 70, 70))
		-- conveyor out of the right side
		local belt = d * C(8.7, 3.4, 0.4)
		part(m, V(9, 0.9, 3.4), belt * C(4.5, 0, 0), RGB(48, 54, 62))
		for _, z in { -1.8, 1.8 } do part(m, V(9, 1.3, 0.4), belt * C(4.5, 0, z), RGB(255, 210, 50)) end
		for _, x in { 1.5, 7.5 } do part(m, V(1, 3, 2.6), belt * C(x, -1.9, 0), RGB(150, 162, 176)) end
		for i = 0, 2 do
			local box = part(m, V(1.8, 1.8, 1.8), belt * C(0, 1.4, 0), i % 2 == 0 and RGB(235, 70, 70) or RGB(80, 210, 90), nil, SOFT)
			box:SetAttribute("Length", 9)
			box:SetAttribute("Offset", i * 3)
			box:AddTag("Belt")
		end
		panel:SetAttribute("Sink", H + 1)
	end

	function build.SpaceStation(m, d, panel, color)
		local WHITE, GREY = RGB(232, 238, 246), RGB(168, 180, 196)
		pillars(m, d, 3.4, 17, 4.6, WHITE)
		part(m, V(W + 2, 3.4, 4.6), d * C(0, H + 2.7, 0), WHITE)
		for _, s in { -1, 1 } do
			part(m, V(5.4, 3.4, 4.6), d * C(s * (W / 2 + 1.5), H + 1.5, 0) * A(0, 0, rad(-s * 45)), WHITE)
			part(m, V(4.2, 1.4, 5.4), d * C(s * (W / 2 + 1.7), 0.7, 0), GREY)
			part(m, V(0.4, H - 3, 0.3), d * C(s * (W / 2 + 0.7), H / 2, 2.35), color, NEON)
			part(m, V(1.2, 4, 0.5), d * C(s * (W / 2 + 2.2), 11.5, 2.4), GREY)
		end
		part(m, V(7, 1.2, 0.4), d * C(0, H + 2.7, 2.4), RGB(26, 32, 46))
		for i = -2, 2 do part(m, V(0.8, 0.5, 0.2), d * C(i * 1.25, H + 2.7, 2.65), i % 2 == 0 and LIME or RGB(255, 170, 50), NEON) end
		part(m, V(2.2, 3.6, 0.8), d * C(7.2, 6.2, 2.5), RGB(64, 74, 94))
		part(m, V(1.5, 1.2, 0.2), d * C(7.2, 7.1, 2.95), RGB(110, 220, 255), NEON)
		wheel(m, 1, 0.5, d * C(7.2, 5.4, 2.95), RGB(240, 60, 50), NEON)
		part(panel, V(W, H + 1, 1), d * C(0, (H + 1) / 2, 0), RGB(200, 210, 224))
		part(panel, V(W - 2.4, H - 2.6, 0.3), d * C(0, H / 2 + 0.3, 0.5), RGB(16, 18, 52))
		for _ = 1, 34 do
			local size = rng:NextNumber(0.1, 0.3)
			part(panel, V(size, size, 0.1), d * C(rng:NextNumber(-3.9, 3.9), rng:NextNumber(2, 13.4), 0.68) * A(0, 0, 0.8), RGB(255, 255, 255):Lerp(color, rng:NextNumber()), NEON)
		end
		blob(panel, V(3.4, 3.4, 0.4), d * C(1.6, 10, 0.72), RGB(255, 150, 96))
		part(panel, V(5.4, 0.35, 0.2), d * C(1.6, 10, 0.95) * A(0, 0, rad(18)), RGB(255, 220, 160))
		panel:SetAttribute("Sink", H + 1.5)
	end

	local SIGN_Y = { NeonLab = 22, PharaohTomb = 25.5, HauntedMansion = 29.5, Submarine = 24.5, ToyFactory = 29.5, SpaceStation = 23.3 } -- just above each door, clear of the screens
	local rooms = model(lobby, "Rooms")
	for _, room in Config.Rooms do
		local m = model(rooms, room.Id)
		local out = A(0, rad(-room.Angle), 0) -- turns the back wall direction (-Z) to this door
		local d = out * C(0, 0, -DOOR_R)
		local door, panel = model(m, "Door"), model(m, "Panel")
		build[room.Id](door, d, panel, room.Color)
		for _, o in panel:GetDescendants() do
			if o:IsA("BasePart") then o.CanCollide, o.CanTouch = false, false end
		end

		-- what you see when the door opens
		local round = room.Id == "Submarine"
		if round then
			wheel(door, 14.6, 0.3, d * C(0, 10, 1.4), room.Color:Lerp(INK, 0.55), NEON)
		else
			part(door, V(W, H + 1, 0.4), d * C(0, (H + 1) / 2, -1.6), room.Color:Lerp(INK, 0.55), NEON)
		end
		local soon = part(door, V(W - 1, 6, 0.1), d * C(0, round and 10 or 8.5, round and 1.65 or -1.3), INK, nil, GHOST)
		textOn(soon, Enum.NormalId.Back, room.Ready and "GO!" or "COMING\nSOON", RGB(255, 255, 255), nil, 20)
		part(door, V(W + 1, H + 2, 1.4), d * C(0, (H + 2) / 2, 0), INK, nil, { Name = "Blocker", Transparency = 1 })
		light(part(door, V(1, 1, 1), d * C(0, 9, 6), INK, nil, GHOST), room.Color, 24, 1.1)
		sign(door, (d * C(0, SIGN_Y[room.Id], 2)).Position, UDim2.fromScale(24, 5.6), {
			{ Name = "Title", Text = room.Name, Color = room.Color:Lerp(Color3.new(1, 1, 1), 0.25), Share = 0.62 },
			{ Name = "Tagline", Text = room.Tagline, Color = RGB(233, 247, 245), Share = 0.38 },
		})

		-- two record screens hanging over the door, tipped toward the players (RecordScreens draws on them)
		local boards = model(m, "Boards")
		for _, b in { { "Solo", -9.6 }, { "Team", 9.6 } } do
			local at = out * C(b[2], 45.3, -75) * A(rad(20), 0, 0)
			part(boards, V(18.6, 23, 0.8), at, room.Color, NEON, { Name = "Edge" })
			part(boards, V(17.9, 22.3, 0.8), at * C(0, 0, 0.2), INK, nil, { Name = b[1] })
			part(boards, V(1.6, 10, 1.6), out * C(b[2], 40, -87), RGB(28, 88, 96), nil, { Name = "Post" })
			part(boards, V(1.6, 1.6, 12), out * C(b[2], 44.2, -81.5), RGB(28, 88, 96), nil, { Name = "Arm" })
		end

		-- team pad, one lamp per player
		local p = out * C(0, 0, -PAD_R)
		local pad = model(m, "Pad")
		disc(pad, 15.4, 0.5, p * C(0, 0.25, 0), RGB(92, 108, 118))
		disc(pad, 13.6, 0.6, p * C(0, 0.3, 0), room.Color, NEON).Name = "Ring"
		disc(pad, 12.4, 0.7, p * C(0, 0.35, 0), RGB(40, 62, 70))
		for i = 1, Config.Team.Max do
			local lamp = disc(pad, 1.9, 0.8, p * C((i - (Config.Team.Max + 1) / 2) * 2.4, 0.4, 0), RGB(38, 56, 62), NEON)
			lamp.Name = "Lamp" .. i
		end
		sign(pad, (p * C(0, 7.5, 0)).Position, UDim2.fromScale(8, 1.8), { { Name = "Text", Text = "Step here", Color = RGB(255, 255, 255), Share = 1 } })
		m:SetAttribute("PadCenter", (p * C(0, 3, 0)).Position)

		local from, to = 18.5, PAD_R - 7.7
		local line = part(m, V(0.9, 0.2, to - from), out * C(0, 0.05, -(from + to) / 2), LIME, NEON)
		line.Name = "Line"
	end
	lobby.Parent = workspace

	---------------------------------------------------------------- light
	local L = game:GetService("Lighting")
	for _, o in L:GetChildren() do
		if o:IsA("PostEffect") or o:IsA("Atmosphere") then o:Destroy() end
	end
	L.ClockTime, L.Brightness, L.GlobalShadows = 0, 2.5, true
	L.Ambient, L.OutdoorAmbient = RGB(186, 200, 206), RGB(186, 200, 206)
	L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale = 0.35, 0.4
	L.ExposureCompensation = 0.2
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.35, 20, 1.6
	bloom.Parent = L
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Contrast, grade.Saturation = 0, 0.08
	grade.Parent = L

	return `Lobby built: {#lobby:GetDescendants()} objects`
end
