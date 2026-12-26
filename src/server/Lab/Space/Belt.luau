-- Space room 4: lanes of flying rocks. Get to the other side and back without being hit.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Belt = require(game.ReplicatedStorage.Shared.Belt)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local part = Build.part
local NEON = Enum.Material.Neon

local LANES = { -9.6, -4.2, 6.2, 11.6 } -- z of each lane
local SAFE = { { -25, -12.6 }, { -1.2, 3.2 }, { 14.6, 25 } } -- z from, to: solid floor
local GOAL = V(0, 0, 20)
local HEIGHT, DEEP = 3.3, 9

local Room = {}
Room.__index = Room

function Room.new(room)
	local self = setmetatable({ room = room, rocks = {} }, Room)
	local rng, m = room.rng, room.model
	-- glass floor with space below
	Props.sky(m, 50, 50, room.cf * C(0, -DEEP, 0) * A(-math.pi / 2, 0, 0), 41, V(0.2, 0.6, 0.4), 12)
	part(m, V(54, 2, 54), room.cf * C(0, -DEEP - 1.2, 0), RGB(10, 10, 30))
	part(m, V(50, 2, 50), room.cf * C(0, -1, 0), RGB(130, 170, 255), nil, { Transparency = 0.9, CastShadow = false })
	for i = 0, 3 do
		part(m, V(54, DEEP, 2), room.cf * A(0, i * math.pi / 2, 0) * C(0, -DEEP / 2, -26), RGB(44, 40, 92))
	end
	for _, s in SAFE do
		local mid, deep = (s[1] + s[2]) / 2, s[2] - s[1]
		part(m, V(50, 0.5, deep), room.cf * C(0, -0.2, mid), RGB(150, 162, 186))
		for i = -4, 4 do part(m, V(5.1, 0.1, deep - 0.8), room.cf * C(i * 5.5, 0.06, mid), RGB(172, 183, 204), nil, Build.SOFT) end
		for _, z in { s[1], s[2] } do
			if math.abs(z) < 25 then part(m, V(50, 0.16, 0.4), room.cf * C(0, 0.04, z), RGB(200, 140, 255), NEON, Build.SOFT) end
		end
	end
	Build.light(part(m, V(1, 1, 1), room.cf * C(0, 7, 4), RGB(190, 130, 255), nil, Build.GHOST), RGB(190, 130, 255), 36, 0.9)

	local way = rng:NextInteger(0, 1) * 2 - 1
	for i, z in LANES do
		way = -way
		local many = i % 2 == 0 and 4 or 3
		local speed = way * (many == 4 and rng:NextNumber(7, 9) or rng:NextNumber(10, 12.5))
		local start = rng:NextNumber(0, Belt.SPAN)
		for k = 1, many do
			local size = rng:NextNumber(4.6, 5.8)
			local kind = (i + k) % 2 == 0 and "Crystal" or "Asteroid"
			local rock = Props.add(m, kind, size, room.cf * C(0, HEIGHT, z), { Name = "Rock" })
			local offset = start + k * Belt.SPAN / many
			rock:SetAttribute("Speed", speed)
			rock:SetAttribute("Offset", offset)
			rock:SetAttribute("Full", rock.Size)
			rock:SetAttribute("At", V(0, HEIGHT, z))
			table.insert(self.rocks, { speed = speed, offset = offset, z = z, reach = size / 2 + 0.3 })
		end
		for _, s in { -1, 1 } do -- the holes they come out of
			local hole = room.cf * C(s * 24.95, HEIGHT, z) * A(0, -s * math.pi / 2, 0)
			Build.wheel(m, 6.6, 0.5, hole, RGB(240, 140, 50), nil, Build.SOFT)
			Build.wheel(m, 6, 0.6, hole, RGB(200, 140, 255), NEON, Build.SOFT)
			Build.wheel(m, 5.4, 0.7, hole, RGB(14, 12, 34), nil, Build.SOFT)
		end
	end
	Build.disc(m, 6.4, 0.2, room.cf * C(GOAL) * C(0, 0.1, 0), RGB(70, 230, 255), NEON, Build.SOFT)
	Build.disc(m, 5.6, 0.24, room.cf * C(GOAL) * C(0, 0.1, 0), RGB(60, 72, 104), nil, Build.SOFT)
	room.solve(GOAL)
	return self
end

function Room:step(now, players)
	for _, p in players do
		if p.y - 3 > HEIGHT + 2.4 then continue end -- jumped right over it
		for _, rock in self.rocks do
			local x = Belt.x(rock.speed, rock.offset, now)
			if Belt.scale(x) > 0.6 and Vector2.new(p.pos.X - x, p.pos.Z - rock.z).Magnitude < rock.reach then
				self.room.say(self.room.items:release(p.player) and "BONK! The power cell flew back" or "BONK! Try again", "bonk")
				self.room.back(p.player)
				break
			end
		end
	end
end

return Room
