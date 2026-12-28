-- Pieces both escapes are built from.
local Build = require(game.ReplicatedStorage.Shared.Build)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part, text, model = Build.part, Build.text, Build.model
local NEON = Enum.Material.Neon
local NAVY, STEEL = RGB(34, 44, 74), RGB(104, 116, 142)
local Shell = {}

-- A doorway. cf: on the floor against the wall, +Z pointing at the player.
function Shell.doorway(parent, name, cf, color, open, frame)
	frame = frame or STEEL
	local m = model(parent, name)
	for _, s in { -1, 1 } do
		part(m, V(1.6, 13, 2), cf * C(s * 5.3, 6.5, 0.6), frame)
		part(m, V(0.4, 12, 0.3), cf * C(s * 4.7, 6, 1.7), color, NEON, { Name = "Edge" })
	end
	part(m, V(12.2, 1.6, 2), cf * C(0, 13, 0.6), frame)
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

-- Colors from top to bottom, painted on the +Z side of a flat panel: skies and dark doorways.
function Shell.gradient(m, w, h, cf, colors)
	local p = part(m, V(w, h, 0.4), cf, colors[1], nil, { CanCollide = false, CastShadow = false })
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 1, 0, 2000
	local f = Instance.new("Frame")
	f.Size, f.BorderSizePixel, f.BackgroundColor3 = UDim2.fromScale(1, 1), 0, Color3.new(1, 1, 1)
	local s, keys = Instance.new("UIGradient"), {}
	for i, c in colors do keys[i] = ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c) end
	s.Color, s.Rotation, s.Parent = ColorSequence.new(keys), 90, f
	f.Parent, g.Parent = g, p
end

-- A button on a room wall: a shiny dome, leaning back so it reads from above. Returns its prompt.
function Shell.wallButton(shell, name, wall, sign, ppu, color, glow)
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

-- Where doorway n is in a hall: 1-4 on the left wall, 5-9 on the right.
function Shell.portal(n, at, hall)
	return n <= 4 and at * C(-hall.X / 2, 0, 32 - (n - 1) * 20) * A(0, rad(90), 0) or at * C(hall.X / 2, 0, -38 + (n - 5) * 19) * A(0, rad(-90), 0)
end

-- The line on the floor from doorway n to where its key goes.
function Shell.line(m, n, at, cf, hall, goal, color)
	local side = n <= 4 and 1 or -1
	local x, z = side * -((hall.X / 2) - 9), cf.Z - at.Z
	part(m, V(9, 0.12, 0.5), at * C(side * -((hall.X / 2) - 4.5), 0.08, z), color, NEON, Build.SOFT)
	part(m, V(0.5, 0.12, math.abs(z + 30 + n * 1.6)), at * C(x + n * 2 * side, 0.08, (z - 30 - n * 1.6) / 2), color, NEON, Build.SOFT)
	part(m, V(n * 2, 0.12, 0.5), at * C(x + n * side, 0.08, z), color, NEON, Build.SOFT)
	-- the right side runs straight into the ring; the left side passes in front of it, so it turns in
	local from, to, lane = x + n * 2 * side, goal.X, -30 - n * 1.6
	if side == 1 then
		to += 0.4 - n * 1.2
		local stop = -(hall.Z / 2) + 8 -- under the ring
		part(m, V(0.5, 0.12, lane - stop + 0.25), at * C(to, 0.08, (lane + 0.25 + stop) / 2), color, NEON, Build.SOFT)
	end
	part(m, V(math.abs(to - from), 0.12, 0.5), at * C((from + to) / 2, 0.08, lane), color, NEON, Build.SOFT)
end

return Shell
