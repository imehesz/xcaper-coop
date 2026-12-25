-- Room 1: eight boxes, one holds the key. Bump into a box to open it.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB

local SPOTS = { V(-19, 0, -9), V(-19, 0, 4), V(-18, 0, 18), V(-6, 0, 18), V(6, 0, 18), V(18, 0, 18), V(19, 0, 4), V(19, 0, -9) }
local CAT = V(-5, 0, 3)

-- the blocky cat from the original game
local function kitty(parent, cf)
	local FUR, DARK, INK = RGB(215, 178, 130), RGB(159, 123, 85), RGB(13, 17, 26)
	local u = 3.8
	local function box(w, h, d, x, y, z, color) Build.part(parent, V(w, h, d) * u, cf * C(x * u, y * u, z * u), color) end
	box(0.95, 0.62, 0.62, 0, 0.31, 0, FUR)
	box(0.56, 0.46, 0.5, 0, 0.75, 0.2, FUR)
	box(0.16, 0.24, 0.2, -0.18, 0.12, 0.34, FUR)
	box(0.16, 0.24, 0.2, 0.18, 0.12, 0.34, FUR)
	box(0.08, 0.05, 0.06, 0, 0.73, 0.47, RGB(226, 143, 143))
	box(0.2, 0.16, 0.04, -0.14, 0.82, 0.48, INK)
	box(0.2, 0.16, 0.04, 0.14, 0.82, 0.48, INK)
	box(0.5, 0.03, 0.04, 0, 0.89, 0.48, INK)
	for _, s in { -1, 1 } do Build.triangle(parent, 0.22 * u, 0.26 * u, 0.14 * u, cf * C(s * 0.17 * u, 1.1 * u, 0.18 * u), DARK) end
	Build.part(parent, V(0.14, 0.65, 0.14) * u, cf * C(-0.4 * u, 0.75 * u, -0.2 * u) * A(0.6, 0, 0.5), DARK)
end

local Arrival = {}
Arrival.__index = Arrival

function Arrival.new(room)
	local self = setmetatable({ room = room, boxes = {}, touchingCat = false }, Arrival)
	local winner = room.rng:NextInteger(1, #SPOTS)
	for i, spot in SPOTS do
		local cf = room.cf * C(spot) * A(0, room.rng:NextNumber(-0.25, 0.25), 0)
		local m = Build.model(room.model, "Box")
		Build.part(m, V(4.6, 3.6, 4.6), cf * C(0, 1.8, 0), RGB(92, 112, 150))
		for _, s in { -1, 1 } do Build.part(m, V(4.8, 0.5, 0.5), cf * C(0, 0.8, s * 2.2), RGB(66, 82, 116)) end
		local glow = Build.part(m, V(3.9, 0.3, 3.9), cf * C(0, 3.6, 0), RGB(24, 30, 48))
		local lid = Build.part(m, V(5, 0.9, 5), cf * C(0, 4, 0), RGB(255, 130, 100))
		self.boxes[i] = { pos = spot, lid = lid, glow = glow, cf = cf, hasKey = i == winner, open = false }
	end
	kitty(Build.model(room.model, "Kitty"), room.cf * C(CAT) * A(0, 0.35, 0))
	return self
end

function Arrival:step(_, players)
	local nearCat = false
	for _, p in players do
		if (p.pos - CAT).Magnitude < 4.2 then nearCat = true end
		for _, box in self.boxes do
			if not box.open and (p.pos - box.pos).Magnitude < 4.6 then
				box.open = true
				TweenService:Create(box.lid, TweenInfo.new(0.35, Enum.EasingStyle.Back), { CFrame = box.cf * C(-2.9, 4.6, 0) * A(0, 0, 1.25) }):Play()
				if box.hasKey then
					box.glow.Color, box.glow.Material = RGB(255, 220, 110), Enum.Material.Neon
					self.room.say("You found the key! Take it to the keyhole")
					self.room.solve(box.pos * 0.62)
				else
					self.room.say("Empty! Try another box")
				end
			end
		end
	end
	if nearCat and not self.touchingCat then self.room.say("Meow! (That means: not me)") end
	self.touchingCat = nearCat
end

return Arrival
