-- Room 7: the glowing line is a mirror. Every shape on a stand has a loose twin; carry it to the mirrored spot.
local Build = require(game.ReplicatedStorage.Shared.Build)
local FIGURES = require(script.Parent.Parent.Figures)
local V, C, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local NEON = Enum.Material.Neon

local SNAP, GRAB = 3.4, 3.6
local Reflection = {}
Reflection.__index = Reflection

local function stand(room, pos, color)
	local cf = room.cf * C(pos)
	Build.disc(room.model, 6.6, 0.3, cf * C(0, 0.15, 0), color, NEON, Build.SOFT)
	Build.disc(room.model, 6, 0.4, cf * C(0, 0.2, 0), RGB(28, 38, 60), nil, Build.SOFT)
end

function Reflection.new(room)
	local self = setmetatable({ room = room, pieces = {}, left = #FIGURES }, Reflection)
	Build.part(room.model, V(0.6, 0.2, 50), room.cf * C(0, 0.12, 0), RGB(120, 190, 255), NEON, Build.SOFT)
	Build.part(room.model, V(0.2, 5, 50), room.cf * C(0, 2.5, 0), RGB(150, 205, 255), Enum.Material.Glass, { Transparency = 0.8, CanCollide = false })

	local spots = {}
	for _, x in { -20, -13.5, -7 } do
		for _, z in { -9, 0, 9, 18 } do
			table.insert(spots, V(x + room.rng:NextNumber(-0.5, 0.5), 0, z + room.rng:NextNumber(-1.5, 1.5)))
		end
	end
	room.rng:Shuffle(spots)
	for i, figure in FIGURES do
		stand(room, spots[i], RGB(255, 170, 80))
		Build.token(room.model, figure.kind, room.cf * C(spots[i] + V(0, 1.3, 0)), 3.9, 1.8, figure.color, nil, Build.SOFT)
		local home = room.cf * C(spots[i + #FIGURES] + V(0, 1.2, 0))
		local root = Build.rigid(room.model, "Twin", home, function(parent)
			Build.token(parent, figure.kind, home, 3.9, 1.8, figure.color)
		end)
		self.pieces[i] = { target = spots[i] * V(-1, 1, 1), item = { root = root, home = home, kind = "Shape" } }
	end
	return self
end

function Reflection:step(_, players)
	local items = self.room.items
	for _, p in players do
		local held = items:holding(p.player)
		for _, piece in self.pieces do
			if piece.done then continue end
			if held == piece.item then
				if (p.pos - piece.target).Magnitude < SNAP then
					items:release(p.player, self.room.cf * C(piece.target + V(0, 1.3, 0)))
					stand(self.room, piece.target, RGB(90, 255, 140))
					piece.done, held = true, nil
					self.left -= 1
					self.room.say(self.left > 0 and `Click! {self.left} to go` or "A perfect mirror! Here is the key")
					if self.left == 0 then self.room.solve(V(0, 0, 4)) end
				end
			elseif not held and not piece.item.holder then
				local at = self.room.cf:PointToObjectSpace(piece.item.root.Position)
				if (p.pos - V(at.X, 0, at.Z)).Magnitude < GRAB and items:take(p.player, piece.item) then held = piece.item end
			end
		end
	end
end

return Reflection
