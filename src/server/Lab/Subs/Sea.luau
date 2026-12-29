-- Small things the submarine's puzzle rooms share: paints, flat shapes, fish, signs.
local Build = require(game.ReplicatedStorage.Shared.Build)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local Sea = {}
Sea.QUIET = { CanCollide = false, CastShadow = false }
Sea.C = {
	CREAM = RGB(236, 220, 188), GREEN = RGB(92, 146, 128), CORAL = RGB(206, 110, 86), COPPER = RGB(146, 94, 72), BRASS = RGB(204, 154, 76),
	DARK = RGB(40, 34, 44), STEEL = RGB(112, 124, 130), WOOD = RGB(112, 70, 48), SAND = RGB(232, 208, 156), WATER = RGB(70, 150, 176), DEEP = RGB(28, 72, 100),
	RED = RGB(218, 78, 62), YELLOW = RGB(240, 190, 70), BLUE = RGB(76, 134, 206), LIME = RGB(110, 186, 96), PURPLE = RGB(156, 104, 196), PINK = RGB(236, 138, 168),
}
local K, QUIET = Sea.C, Sea.QUIET

function Sea.movers(m) -- what is in here moves by itself, see Motion
	local f = Instance.new("Folder")
	f.Name = "Movers"
	f.Parent = m
	return f
end

-- Words lying on the floor, or on anything else that looks up.
function Sea.floorText(m, w, h, cf, words, color, ppu)
	return Build.text(Build.part(m, V(w, h, 0.1), cf * A(rad(-90), 0, 0), K.CREAM, nil, { Transparency = 1, CanCollide = false }), words, color, ppu or 30)
end

-- A low sign that leans back, so the room camera can read it.
function Sea.sign(m, w, h, cf, words, color, back)
	local at = cf * A(rad(-48), 0, 0)
	Build.part(m, V(w + 0.5, h + 0.5, 0.4), at, K.COPPER, nil, QUIET)
	Build.part(m, V(w, h, 0.4), at * C(0, 0, 0.08), back or K.CREAM, nil, QUIET)
	return Build.text(Build.part(m, V(w * 0.94, h * 0.9, 0.1), at * C(0, 0, 0.32), K.CREAM, nil, { Transparency = 1, CanCollide = false }), words, color or K.DARK, 30)
end

-- A flat shape on top of cf, about s wide. back: the color it lies on (the moon needs it).
Sea.SHAPES = { "star", "heart", "drop", "moon", "plus", "flower" }
function Sea.shape(p, kind, cf, s, color, back)
	local h = 0.14
	if kind == "star" then
		for i = 0, 4 do Build.triangle(p, s * 0.4, s * 0.38, h, cf * A(0, i * math.pi * 0.4, 0) * C(0, 0, -s * 0.33) * A(rad(-90), 0, 0), color, nil, QUIET) end
		Build.disc(p, s * 0.42, h * 1.1, cf, color, nil, QUIET)
	elseif kind == "heart" then
		for _, x in { -1, 1 } do Build.disc(p, s * 0.5, h, cf * C(x * s * 0.2, 0, -s * 0.14), color, nil, QUIET) end
		Build.triangle(p, s * 0.86, s * 0.54, h * 0.96, cf * C(0, 0, s * 0.24) * A(rad(90), 0, 0) * A(0, rad(180), 0), color, nil, QUIET)
	elseif kind == "drop" then
		Build.disc(p, s * 0.62, h, cf * C(0, 0, s * 0.16), color, nil, QUIET)
		Build.triangle(p, s * 0.56, s * 0.56, h * 0.96, cf * C(0, 0, -s * 0.2) * A(rad(-90), 0, 0), color, nil, QUIET)
	elseif kind == "moon" then
		Build.disc(p, s * 0.86, h, cf, color, nil, QUIET)
		Build.disc(p, s * 0.7, h * 1.3, cf * C(s * 0.2, 0, -s * 0.06), back or K.STEEL, nil, QUIET)
	elseif kind == "plus" then
		Build.part(p, V(s * 0.86, h, s * 0.3), cf, color, nil, QUIET)
		Build.part(p, V(s * 0.3, h * 0.98, s * 0.86), cf, color, nil, QUIET)
	else
		for i = 0, 5 do Build.disc(p, s * 0.32, h, cf * A(0, i * math.pi / 3, 0) * C(0, 0, -s * 0.28), color, nil, QUIET) end
		Build.disc(p, s * 0.5, h * 0.9, cf, color, nil, QUIET)
	end
end

-- A chubby fish that looks at +X, about 2.4 s long.
function Sea.fish(p, cf, s, color)
	local d = Build.pen(p, cf, s)
	d.ball(V(2, 1.4, 1), V(0, 0, 0), color)
	d.ball(V(0.36, 1.26, 1.06), V(0.2, 0, 0), K.CREAM)
	d.ball(V(0.3, 0.9, 0.8), V(-0.6, 0, 0), K.CREAM)
	d.ball(V(0.9, 0.3, 1.2), V(-1.2, 0, 0), color:Lerp(K.DARK, 0.14))
	d.ball(V(0.7, 0.9, 0.2), V(-0.1, 0.7, 0), color:Lerp(K.DARK, 0.14))
	for _, z in { -1, 1 } do
		d.ball(V(0.6, 0.16, 0.5), V(0, -0.1, z * 0.6), color:Lerp(K.DARK, 0.14))
		d.ball(V(0.44, 0.5, 0.4), V(0.58, 0.36, z * 0.32), RGB(255, 252, 244))
		d.ball(V(0.26, 0.3, 0.26), V(0.7, 0.46, z * 0.34), K.DARK)
	end
end

function Sea.spray(p, rate, high) -- water shooting up from a part
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(RGB(196, 232, 240), RGB(120, 190, 212))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1.7) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0.9) })
	e.Lifetime, e.Speed, e.Rate = NumberRange.new(0.6, 0.8), NumberRange.new(high * 0.9, high), rate
	e.Acceleration, e.SpreadAngle, e.EmissionDirection = V(0, -high * 2, 0), Vector2.new(10, 10), Enum.NormalId.Top
	e.Parent = p
	return e
end

return Sea
