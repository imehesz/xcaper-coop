-- Room 1: eight boxes, one holds the key. Bump into a box to open it.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local kitty = require(script.Parent.Parent.Kitty)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB

local SPOTS = { V(-19, 0, -9), V(-19, 0, 4), V(-18, 0, 18), V(-6, 0, 18), V(6, 0, 18), V(18, 0, 18), V(19, 0, 4), V(19, 0, -9) }
local CAT = V(-5, 0, 3)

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
	kitty(room.model, room.cf * C(CAT) * A(0, 0.35, 0))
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
	if nearCat and not self.touchingCat then self.room.say("Meow! (That means: not me)", "meow") end
	self.touchingCat = nearCat
end

return Arrival
