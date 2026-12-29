-- The 3D models (ServerStorage.Art.Space, .Tomb, .Mansion, .Toys and .Sub, in the place, not on disk) and the painted sky.
-- They carry only a TextureID: with a SurfaceAppearance they sometimes stayed gray for a whole game.
local Build = require(game.ReplicatedStorage.Shared.Build)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local NEON = Enum.Material.Neon
local CYAN = RGB(70, 230, 255)
local Props = { LOADER = 40 } -- LOADER: degrees that turn the loader robot towards the board
local INSTEAD = { Crystal = "Asteroid", Projector = "Dish", Loader = "Barrel", GravBlock = "Crate" } -- until a model is in the place
local FRONT = { Pharaoh = 90, Ankh = 90, MummyCat = 0, Column = 13, Torch = 90, Brazier = 0, Mummy = 90, FatCat = 90, Mirror = 90, Scarab = 180, Croc = 180, Mouse = 90, Cheese = 180, VampireCat = 90, Ghost = 90, Frame = 90, Chandelier = 90, Sconce = 90, Knocker = 90, Lantern = 90, RobotHead = 90, RobotArm = 90, WindKey = 90, SoldierCat = 90, Teddy = 90, Train = 90, OctoHead = 90, OctoArm = 180, SeaShell = 90, CaptainCat = 90 } -- degrees that turn a model's front to +Z

-- size: height in studs, or a Vector3 to stretch it. cf = the middle of the model.
function Props.add(parent, name, size, cf, props)
	local art = game.ServerStorage:FindFirstChild("Art")
	local source
	for _, set in art and { art:FindFirstChild("Space"), art:FindFirstChild("Tomb"), art:FindFirstChild("Mansion"), art:FindFirstChild("Toys"), art:FindFirstChild("Sub") } or {} do
		source = source or set:FindFirstChild(name) or set:FindFirstChild(INSTEAD[name] or name)
	end
	local p
	if source then
		p = source:Clone()
		p.Size = typeof(size) == "Vector3" and size or p.Size * (size / p.Size.Y)
	else -- the model is missing: a plain block keeps the game playable
		p = Instance.new("Part")
		p.Size = typeof(size) == "Vector3" and size or V(size, size, size)
		p.Color = RGB(230, 236, 245)
	end
	p.Anchored, p.CFrame, p.CanCollide = true, cf, false
	for k, v in props or {} do p[k] = v end
	p.Parent = parent
	return p
end

-- The same for a model with a front: it looks at cf's +Z.
function Props.face(parent, name, size, cf, props)
	return Props.add(parent, name, size, cf * A(0, rad(FRONT[name] or 0), 0), props)
end

-- A power cell to carry around, tag = its number.
function Props.cell(parent, name, cf, tag)
	return Build.rigid(parent, name, cf, function(root)
		Props.add(root, "Cell", 4, cf)
		Build.disc(root, 2.08, 2.2, cf, CYAN, NEON, { Transparency = 0.25 })
		for _, side in { 0, math.pi } do
			Build.text(Build.part(root, V(2, 2, 0.1), cf * A(0, side, 0) * C(0, 0, 1.55), CYAN, nil, { Transparency = 1 }), tag, Color3.new(1, 1, 1), 50)
		end
		Build.light(root, CYAN, 14, 2)
	end)
end

-- Cat astronaut, looking at +Z, as one model to move around.
function Props.cat(parent, size, cf)
	local m = Build.model(parent, "SpaceCat")
	local cat = Props.add(m, "Cat", size, cf * A(0, rad(90), 0))
	local u = cat.Size.X
	local h = cat.CFrame * C(-u * 0.27, u * 0.17, 0)
	Build.part(m, V(1, 1, 1) * u * 0.64, h, RGB(200, 238, 255), nil, { Transparency = 0.74, CanCollide = false, Reflectance = 0.12, CastShadow = false, Shape = Enum.PartType.Ball })
	Build.blob(m, V(0.02, 0.17, 0.06) * u, h * A(0, rad(35), rad(-38)) * C(-u * 0.3, 0, 0), RGB(255, 255, 255), NEON, { Transparency = 0.5, CanCollide = false })
	m.WorldPivot = cf
	return m
end

-- A painted piece of space (nebula, stars, maybe a planet) on the +Z side of a flat panel.
function Props.sky(parent, w, h, cf, seed, planet, ppu)
	local rng = Random.new(seed)
	local p = Build.part(parent, V(w, h, 0.2), cf, RGB(16, 10, 44), nil, { CanCollide = false, CastShadow = false, Name = "Sky" })
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, ppu or 24
	g.LightInfluence, g.ClipsDescendants, g.MaxDistance = 0, true, 2000
	local function dot(x, y, size, color, alpha)
		local f = Instance.new("Frame")
		f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(x, y), UDim2.fromOffset(size, size)
		f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = color, alpha, 0
		local round = Instance.new("UICorner")
		round.CornerRadius, round.Parent = UDim.new(0.5, 0), f
		f.Parent = g
		return f
	end
	local function shade(f, a, b, angle)
		local s = Instance.new("UIGradient")
		s.Color, s.Rotation, s.Parent = ColorSequence.new(a, b), angle, f
	end
	local back = Instance.new("Frame")
	back.Size, back.BorderSizePixel, back.BackgroundColor3 = UDim2.fromScale(1, 1), 0, Color3.new(1, 1, 1)
	back.Parent = g
	shade(back, RGB(58, 24, 104), RGB(12, 14, 48), rng:NextNumber(20, 70))
	local px = math.min(w, h) * (ppu or 24)
	local cx, cy = rng:NextNumber(0.2, 0.5), rng:NextNumber(0.3, 0.7)
	for i = 1, 26 do -- the nebula: many faint clouds along a slanted band
		local t = rng:NextNumber(-0.5, 0.5)
		local color = ({ RGB(170, 70, 230), RGB(230, 90, 200), RGB(110, 70, 230), RGB(70, 110, 240) })[i % 4 + 1]
		dot(cx + t * 0.9 + rng:NextNumber(-0.06, 0.06), cy - t * 0.5 + rng:NextNumber(-0.12, 0.12), px * rng:NextNumber(0.2, 0.7), color, rng:NextNumber(0.86, 0.94))
	end
	for _ = 1, math.clamp(math.floor(w * h / 3), 30, 110) do
		dot(rng:NextNumber(), rng:NextNumber(), px * rng:NextNumber(0.006, 0.02), rng:NextNumber() < 0.3 and RGB(255, 225, 170) or RGB(235, 240, 255), rng:NextNumber(0, 0.4))
	end
	if planet then
		local x, y, size = planet.X, planet.Y, px * planet.Z
		for k = 3, 1, -1 do dot(x, y, size * (1 + k * 0.05), RGB(90, 190, 255), 0.75 + k * 0.05) end
		shade(dot(x, y, size, Color3.new(1, 1, 1), 0), RGB(110, 205, 255), RGB(14, 40, 100), 35)
	end
	g.Parent = p
	return p
end

return Props
