-- Room 2: carry four shapes from the corners to their outlines.
local Build = require(game.ReplicatedStorage.Shared.Build)
local V, C, RGB = Vector3.new, CFrame.new, Color3.fromRGB

local SHAPES = {
	{ kind = "square", name = "square", color = RGB(235, 76, 76) },
	{ kind = "circle", name = "circle", color = RGB(80, 140, 245) },
	{ kind = "triangle", name = "triangle", color = RGB(240, 210, 70) },
	{ kind = "cross", name = "cross", color = RGB(90, 215, 130) },
}
local CORNERS = { V(-19, 0, -16), V(19, 0, -16), V(-19, 0, 19), V(19, 0, 19) }
local TARGETS = { V(-16.5, 0, 2), V(-5.5, 0, 2), V(5.5, 0, 2), V(16.5, 0, 2) }

local Shapes = {}
Shapes.__index = Shapes

local function shuffled(list, rng)
	local copy = table.clone(list)
	rng:Shuffle(copy)
	return copy
end

function Shapes.new(room)
	local self = setmetatable({ room = room, pieces = {}, left = #SHAPES }, Shapes)
	local corners, targets = shuffled(CORNERS, room.rng), shuffled(TARGETS, room.rng)
	for i, shape in SHAPES do
		local target = room.cf * C(targets[i])
		Build.disc(room.model, 9.4, 0.12, target * C(0, 0.06, 0), RGB(28, 38, 60), nil, Build.SOFT)
		Build.token(room.model, shape.kind, target * C(0, 0.14, 0), 5.2, 0.16, shape.color, Enum.Material.Neon, Build.SOFT)
		Build.token(room.model, shape.kind, target * C(0, 0.2, 0), 4.1, 0.16, RGB(28, 38, 60), nil, Build.SOFT)
		local home = room.cf * C(corners[i] + V(0, 1.2, 0))
		Build.disc(room.model, 6.4, 0.12, home * C(0, -1.14, 0), RGB(66, 82, 116), nil, Build.SOFT)
		local root = Build.rigid(room.model, "Shape", home, function(parent)
			Build.token(parent, shape.kind, home, 3.9, 1.8, shape.color)
		end)
		self.pieces[i] = { shape = shape, target = targets[i], item = { root = root, home = home, kind = "Shape" } }
	end
	return self
end

function Shapes:step(_, players)
	local items = self.room.items
	for _, p in players do
		local held = items:holding(p.player)
		for _, piece in self.pieces do
			if piece.done then continue end
			if held == piece.item then
				if (p.pos - piece.target).Magnitude < 4.2 then
					items:release(p.player, self.room.cf * C(piece.target + V(0, 1.1, 0)))
					piece.done, held = true, nil
					self.left -= 1
					self.room.say(self.left > 0 and `{self.left} to go!` or "All shapes match! Here is the key")
					if self.left == 0 then self.room.solve(V(0, 0, 14)) end
				end
			elseif not held and not piece.item.holder then
				local at = self.room.cf:PointToObjectSpace(piece.item.root.Position)
				if (p.pos - V(at.X, 0, at.Z)).Magnitude < 3.8 then
					items:take(p.player, piece.item)
					held = piece.item
				end
			end
		end
	end
end

return Shapes
