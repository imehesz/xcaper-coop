-- The ghost lantern on its post: somebody carries it, everybody sees what its circle of light shows.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Props = require(script.Parent.Parent.Props)
local V, C, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local part = Build.part
local NEON = Enum.Material.Neon
local HANG = 7.4 -- as high as a carried lantern, so its circle lies on the floor either way
local WOOD, OAK, GHOST = RGB(76, 54, 62), RGB(122, 84, 76), RGB(130, 255, 180)

local Lantern = {}
Lantern.__index = Lantern

-- at: where it hangs. reach: studs of light around it
function Lantern.new(room, at, reach)
	local m, post = room.model, room.cf * C(at)
	Build.disc(m, 3, 0.5, post * C(-1.9, 0.25, 0), WOOD, nil, Build.SOFT)
	Build.disc(m, 0.7, 10.2, post * C(-1.9, 5.1, 0), OAK, nil, Build.SOFT)
	part(m, V(2.6, 0.5, 0.5), post * C(-0.8, 9.9, 0), OAK, nil, Build.SOFT)
	part(m, V(0.2, 0.9, 0.2), post * C(0, 9.4, 0), WOOD, nil, Build.SOFT)
	local home = post * C(0, HANG, 0)
	local root = Build.rigid(m, "Lantern", home, function(p)
		Props.face(p, "Lantern", 3.6, home)
		part(p, V(1.3, 1.5, 1.3), home * C(0, -0.35, 0), GHOST, NEON, { Transparency = 0.3 })
		Build.disc(p, reach * 2, 0.06, home * C(0, 0.22 - HANG, 0), GHOST, NEON, { Transparency = 0.8, CastShadow = false })
		Build.light(p, GHOST, 17, 2.2)
	end)
	return setmetatable({ room = room, root = root, home = home, kind = "Lantern", reach = reach }, Lantern) -- also an item to carry
end

function Lantern:where() -- the middle of its light on the floor
	local here = self.room.cf:PointToObjectSpace(self.root.Position)
	return V(here.X, 0, here.Z)
end

function Lantern:lights(pos) -- is this spot on the floor in its light?
	return (self:where() - pos).Magnitude < self.reach
end

function Lantern:offer(players, words) -- whoever walks up to it gets it
	if self.holder then return end
	local here = self:where()
	for _, p in players do
		if (p.pos - here).Magnitude < 3.4 and self.room.items:take(p.player, self) then
			if words then self.room.say(words) end
			return
		end
	end
end

function Lantern:putBack() if self.holder then self.room.items:release(self.holder) end end

return Lantern
