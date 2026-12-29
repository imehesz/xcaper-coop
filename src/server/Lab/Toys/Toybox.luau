-- The small toys of the toy factory, about 3.4 studs high. They look at +Z and stand on y = 0,
-- leaning back a little: the room camera looks down on them.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local CREAM, DARK, BRASS, STEEL, ORANGE = RGB(250, 236, 208), RGB(48, 38, 44), RGB(224, 172, 78), RGB(150, 158, 166), RGB(244, 140, 50)
local FLAT = A(rad(90), 0, 0) -- a disc that looks at +Z

local Toybox = {}
Toybox.COLORS = { Red = RGB(222, 70, 60), Blue = RGB(64, 124, 214), Yellow = RGB(248, 202, 62), Green = RGB(88, 172, 84), Purple = RGB(156, 96, 190), Pink = RGB(244, 140, 176) }

local DRAW = {
	Duck = function(d, color)
		d.ball(V(3, 2.1, 2.6), V(0, 1.1, -0.2), color)
		d.ball(V(1.9, 1.8, 1.8), V(0, 2.6, 0.5), color)
		d.ball(V(1.2, 0.4, 0.9), V(0, 2.4, 1.5), ORANGE)
		for _, s in { -1, 1 } do
			d.ball(V(0.34, 0.42, 0.3), V(s * 0.45, 2.95, 1.25), DARK)
			d.ball(V(0.6, 1.2, 1.8), V(s * 1.4, 1.3, -0.3), color:Lerp(DARK, 0.14), A(rad(-15), 0, rad(-s * 12)))
		end
		d.ball(V(1, 0.9, 1), V(0, 1.8, -1.4), color)
	end,
	Ball = function(d, color)
		d.ball(V(3.2, 3.2, 3.2), V(0, 1.6, 0), color)
		d.disc(3.24, 0.7, V(0, 1.6, 0), CREAM, A(rad(24), 0, rad(18)))
		d.ball(V(1.1, 1.1, 0.4), V(0.35, 2.4, 1.32), CREAM, A(rad(-30), rad(12), 0))
	end,
	Car = function(d, color)
		d.box(V(3.6, 1.1, 2), V(0, 1, 0), color)
		d.box(V(2, 1.1, 1.8), V(-0.2, 2, 0), color:Lerp(CREAM, 0.35))
		d.box(V(1.5, 0.7, 1.9), V(-0.2, 2, 0), RGB(150, 206, 230))
		for _, x in { -1.1, 1.1 } do for _, z in { -1, 1 } do
			d.disc(1.2, 0.45, V(x, 0.6, z), DARK, FLAT)
			d.disc(0.55, 0.5, V(x, 0.6, z * 1.02), BRASS, FLAT)
		end end
		d.ball(V(0.3, 0.5, 0.5), V(1.8, 1.1, 0.6), CREAM)
		d.box(V(3.7, 0.24, 2.06), V(0, 1.15, 0), CREAM)
	end,
	Rocket = function(d, color)
		d.disc(1.9, 2.2, V(0, 1.8, 0), CREAM)
		d.ball(V(1.9, 2.4, 1.9), V(0, 2.9, 0), color)
		d.disc(1.98, 0.4, V(0, 1, 0), color)
		d.disc(1.2, 0.5, V(0, 0.45, 0), STEEL)
		d.disc(1, 0.3, V(0, 2, 0.9), BRASS, FLAT)
		d.disc(0.7, 0.34, V(0, 2, 0.92), RGB(110, 190, 230), FLAT)
		for _, s in { -1, 1 } do d.box(V(0.9, 1.7, 0.4), V(s * 1.15, 0.9, 0), color, A(0, 0, rad(s * 24))) end
	end,
	Robot = function(d, color)
		d.box(V(2.1, 1.6, 1.4), V(0, 1.3, 0), color)
		d.box(V(1.7, 1.2, 1.3), V(0, 2.75, 0), color:Lerp(CREAM, 0.45))
		d.disc(0.24, 0.6, V(0, 3.5, 0), STEEL)
		d.ball(V(0.5, 0.5, 0.5), V(0, 3.9, 0), BRASS)
		d.disc(0.8, 0.2, V(0, 1.4, 0.72), BRASS, FLAT)
		for _, s in { -1, 1 } do
			d.ball(V(0.5, 0.5, 0.3), V(s * 0.42, 2.85, 0.66), DARK)
			d.box(V(0.5, 1.4, 0.6), V(s * 1.35, 1.4, 0), STEEL, A(0, 0, rad(s * 14)))
			d.box(V(0.8, 0.6, 1.2), V(s * 0.55, 0.3, 0.1), STEEL)
		end
	end,
	Top = function(d, color)
		for i, w in { 0.5, 1.6, 3, 2.4, 1.2 } do d.disc(w, 0.5, V(0, i * 0.48 - 0.2, 0), i == 1 and BRASS or i % 2 == 0 and color or CREAM) end
		d.disc(0.4, 1, V(0, 2.8, 0), BRASS)
		d.ball(V(0.8, 0.8, 0.8), V(0, 3.3, 0), color)
	end,
}

local function draw(p, kind, color, cf, s, lean) -- lean: degrees
	cf *= C(0, 0.45 * s, 0) * A(rad(lean or -30), 0, 0)
	if DRAW[kind] then DRAW[kind](Build.pen(p, cf, s), color)
	elseif kind == "Teddy" then Props.face(p, "Teddy", 3.5 * s, cf * C(0, 1.75 * s, 0), { CastShadow = false })
	else Props.add(p, "Train", 3.1 * s, cf * C(0, 1.55 * s, 0), { CastShadow = false }) end
end

-- One that can move around: returns its root, which is at its feet.
function Toybox.toy(parent, name, kind, color, cf, s)
	return Build.rigid(parent, name, cf, function(root) draw(root, kind, color, cf, s or 1) end)
end

-- One that stays where it is.
function Toybox.still(parent, kind, color, cf, s)
	local m = Build.model(parent, "Toy")
	draw(m, kind, color, cf, s or 1)
	return m
end

Toybox.draw = draw

-- The folder for everything that moves by Motion.
function Toybox.movers(m)
	local f = Instance.new("Folder")
	f.Name = "Movers"
	f.Parent = m
	return f
end

return Toybox
