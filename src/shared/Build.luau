-- Small helpers for building things out of parts.
local M, V, C, A = Enum.Material, Vector3.new, CFrame.new, CFrame.Angles
local Build = {}

Build.GHOST = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }
Build.SOFT = { CanCollide = false }

function Build.model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

function Build.part(parent, size, cf, color, mat, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat or M.SmoothPlastic
	for k, v in props or {} do p[k] = v end
	p.Parent = parent
	return p
end

function Build.blob(parent, size, cf, color, mat, props) -- stretched ball
	local p = Build.part(parent, size, cf, color, mat, props)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

function Build.disc(parent, dia, height, cf, color, mat, props) -- upright cylinder
	local p = Build.part(parent, V(height, dia, dia), cf * A(0, 0, math.pi / 2), color, mat, props)
	p.Shape = Enum.PartType.Cylinder
	return p
end

function Build.wheel(parent, dia, depth, cf, color, mat, props) -- cylinder facing +Z
	return Build.disc(parent, dia, depth, cf * A(math.pi / 2, 0, 0), color, mat, props)
end

function Build.triangle(parent, w, h, depth, cf, color, mat, props) -- upright, facing +Z
	for _, side in { -1, 1 } do
		local p = Instance.new("WedgePart")
		p.Anchored, p.Color, p.Material = true, color, mat or M.SmoothPlastic
		p.Size = V(depth, h, w / 2)
		p.CFrame = cf * C(side * w / 4, 0, 0) * A(0, side * -math.pi / 2, 0)
		for k, v in props or {} do p[k] = v end
		p.Parent = parent
	end
end

function Build.light(p, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, range, brightness or 1
	l.Parent = p
	return l
end

-- Text on a part's +Z side. TextScaled stops at 100 px, so big letters need few pixels per stud.
function Build.text(p, text, color, ppu)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, ppu or 14, 0
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.Size, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, 1), 1, true
	t.FontFace, t.Text, t.TextColor3 = Font.fromEnum(Enum.Font.FredokaOne), text, color
	t.Parent = g
	g.Parent = p
	return t
end

-- Something to draw small things with: everything is measured from cf and grows with s. Nothing collides.
function Build.pen(p, cf, s)
	local QUIET = { CanCollide = false, CastShadow = false }
	return {
		ball = function(size, at, color, turn) return Build.blob(p, size * s, cf * C(at * s) * (turn or C()), color, nil, QUIET) end,
		box = function(size, at, color, turn) return Build.part(p, size * s, cf * C(at * s) * (turn or C()), color, nil, QUIET) end,
		disc = function(dia, h, at, color, turn) return Build.disc(p, dia * s, h * s, cf * C(at * s) * (turn or C()), color, nil, QUIET) end,
	}
end

-- Something that can be carried: one invisible root with every visible part welded to it.
function Build.rigid(parent, name, cf, draw)
	local root = Build.part(parent, V(1, 1, 1), cf, Color3.new(1, 1, 1), nil, Build.GHOST)
	root.Name = name
	draw(root)
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = root, p
			w.Parent = p
			p.Anchored = false
		end
	end
	root.Massless = true
	return root
end

-- Flat tokens that read well from above. cf = middle of the token.
function Build.token(parent, kind, cf, size, height, color, mat, props)
	if kind == "square" then
		Build.part(parent, V(size, height, size), cf, color, mat, props)
	elseif kind == "circle" then
		Build.disc(parent, size * 1.1, height, cf, color, mat, props)
	elseif kind == "triangle" then
		Build.triangle(parent, size * 1.25, size * 1.1, height, cf * A(-math.pi / 2, 0, 0), color, mat, props)
	elseif kind == "cross" then
		Build.part(parent, V(size * 1.15, height, size * 0.42), cf, color, mat, props)
		Build.part(parent, V(size * 0.42, height * 0.99, size * 1.15), cf, color, mat, props)
	end
end

function Build.key(parent, name, cf, tag) -- golden key lying along X, tag = the lock number
	local GOLD = Color3.fromRGB(255, 196, 40)
	local K = 0.75 -- size
	return Build.rigid(parent, name, cf, function(root)
		Build.part(root, V(4.4, 0.55, 0.55) * K, cf * C(-0.6 * K, 0, 0), GOLD)
		for i = 1, 12 do
			Build.part(root, V(0.72, 0.6, 0.55) * K, cf * C(2.7 * K, 0, 0) * A(0, 0, i * math.pi / 6) * C(0, 1.15 * K, 0), GOLD)
		end
		Build.part(root, V(0.5, 1.1, 0.5) * K, cf * C(-2.4 * K, -0.7 * K, 0), GOLD)
		Build.part(root, V(0.5, 0.8, 0.5) * K, cf * C(-1.5 * K, -0.55 * K, 0), GOLD)
		for _, side in { 0, math.pi } do
			Build.text(Build.part(root, V(1.7, 1.7, 0.1) * K, cf * C(2.7 * K, 0, 0) * A(0, side, 0), GOLD, nil, { Transparency = 1 }), tag, Color3.new(1, 1, 1), 66)
		end
		Build.light(root, Color3.fromRGB(255, 215, 110), 12, 1.5)
	end)
end

return Build
