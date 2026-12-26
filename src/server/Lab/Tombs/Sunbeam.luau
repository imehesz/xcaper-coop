-- Tomb room 1: turn the mirrors until the sunbeam reaches the sun disc.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Mirrors = require(script.Parent.Parent.Mirrors)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON = Enum.Material.Neon

local DWELL, NEXT = 0.45, 1.2 -- seconds until a mirror turns, and until it turns again
local STEP, MID, HEIGHT = 8, 5, 4.3 -- HEIGHT: how high the light travels
local STONE, GOLD, DULL = RGB(176, 144, 112), RGB(244, 184, 52), RGB(112, 78, 40)
local SUN = RGB(255, 206, 96)

local Sunbeam = {}
Sunbeam.__index = Sunbeam

local function place(c, r) return V((c - 3) * STEP, 0, (r - 3) * STEP + MID) end
local function facing(cell) return A(0, rad(cell == "/" and 45 or -45), 0) end

function Sunbeam.new(room)
	local self = setmetatable({ room = room, puzzle = Mirrors.puzzle(room.rng, 10, 4, 5), mirrors = {}, on = {}, beam = {}, rays = {} }, Sunbeam)
	local puzzle, m = self.puzzle, room.model
	for i, cell in puzzle.cells do
		local pos = place((i - 1) % Mirrors.SIZE + 1, (i - 1) // Mirrors.SIZE + 1)
		local cf = room.cf * C(pos)
		if cell == "#" then
			local twist = cf * A(0, room.rng:NextNumber(-0.1, 0.1), 0)
			part(m, V(5.4, 5.6, 5.4), twist * C(0, 2.8, 0), STONE, nil, { Name = "Stone" .. i })
			part(m, V(5.8, 0.8, 5.8), twist * C(0, 0.4, 0), RGB(150, 118, 92))
			part(m, V(5.8, 0.8, 5.8), twist * C(0, 5.6, 0), RGB(198, 166, 128))
			continue
		end
		local ring = Build.disc(m, 6.8, 0.12, cf * C(0, 0.08, 0), RGB(22, 128, 134), nil, Build.SOFT)
		Build.disc(m, 6, 0.16, cf * C(0, 0.08, 0), RGB(150, 118, 92), nil, Build.SOFT)
		local home = cf * C(0, 3.6, 0)
		local root = Build.rigid(m, "Mirror" .. i, home * facing(cell), function(parent)
			Props.face(parent, "Mirror", 7.2, parent.CFrame)
		end)
		part(m, V(2, 6, 2), cf * C(0, 3, 0), STONE, nil, { Transparency = 1 }) -- something to bump into
		self.mirrors[i] = { pos = pos, home = home, root = root, ring = ring }
	end

	-- a hole in the left wall where the sun comes in, a sun disc on the right wall
	local from, to = place(0, puzzle.from).Z, place(0, puzzle.to).Z
	local hole = room.cf * C(-24.2, HEIGHT, from) * A(0, rad(90), 0)
	Build.wheel(m, 5.4, 0.8, hole, STONE, nil, Build.SOFT)
	Build.wheel(m, 4, 1, hole, RGB(255, 240, 196), NEON, Build.SOFT)
	Build.light(part(m, V(1, 1, 1), hole * C(0, 0, 3), SUN, nil, Build.GHOST), SUN, 14, 0.8)

	local disc = room.cf * C(24.2, HEIGHT + 0.4, to) * A(0, rad(-90), 0)
	for k = 0, 11 do
		local ray = disc * A(0, 0, k * math.pi / 6) * C(0, 3.5, 0)
		Build.triangle(m, 1.4, 1.5, 0.6, ray, DULL, nil, { CanCollide = false, Name = "Ray" })
	end
	for _, p in m:GetChildren() do if p.Name == "Ray" then table.insert(self.rays, p) end end
	Build.wheel(m, 6.4, 0.9, disc, RGB(150, 106, 48), nil, Build.SOFT)
	table.insert(self.rays, Build.wheel(m, 5, 1.2, disc, DULL, nil, Build.SOFT))
	self.goal = V(20, 0, to)
	self:shine()
	return self
end

-- Draw the light again and see where it ends.
function Sunbeam:shine()
	for _, p in self.beam do p:Destroy() end
	table.clear(self.beam)
	local room, points = self.room, (Mirrors.trace(self.puzzle.cells, self.puzzle.from))
	for i = 2, #points do
		local a, b = place(points[i - 1][1], points[i - 1][2]), place(points[i][1], points[i][2])
		local way = (b - a).Unit
		if i == 2 then a = V(-24, 0, a.Z) end
		if i == #points then
			local last = points[i]
			if self.puzzle.cells[Mirrors.index(last[1], last[2])] == "#" and last[1] >= 1 and last[1] <= Mirrors.SIZE then
				b -= way * 2.7
			else
				b = V(math.clamp(b.X, -24, 23.6), 0, math.clamp(b.Z, -24, 24.6))
			end
		end
		local mid, long = (a + b) / 2 + V(0, HEIGHT, 0), (b - a).Magnitude
		local cf = room.cf * CFrame.lookAlong(mid, way) * A(0, math.pi / 2, 0) -- a cylinder lies along X
		for k = 1, 2 do
			table.insert(self.beam, part(room.model, V(long, k == 1 and 0.5 or 1.3, k == 1 and 0.5 or 1.3), cf, k == 1 and RGB(255, 236, 170) or SUN, NEON, { Shape = Enum.PartType.Cylinder, Transparency = k == 1 and 0 or 0.72, CanCollide = false, CastShadow = false, Name = "Beam" }))
		end
		table.insert(self.beam, Build.blob(room.model, V(1.5, 1.5, 1.5), room.cf * C(b + V(0, HEIGHT, 0)), RGB(255, 236, 170), NEON, { Transparency = 0.2, CanCollide = false, CastShadow = false, Name = "Beam" }))
	end
	if not Mirrors.reaches(self.puzzle.cells, self.puzzle.from, self.puzzle.to) then return end
	self.solved = true
	for _, p in self.rays do p.Color, p.Material = SUN, NEON end
	for _, mirror in self.mirrors do mirror.ring.Color = GOLD end
	Build.light(part(room.model, V(1, 1, 1), room.cf * C(self.goal + V(-2, 7, 0)), SUN, nil, Build.GHOST), SUN, 30, 1)
	room.say("The sun disc shines! Your ankh is by the door")
	-- not at the disc: too bright there to see it. The dark stone makes the ankh stand out
	Build.disc(room.model, 9, 0.12, room.cf * C(6, 0.1, -19), Color3.fromRGB(14, 40, 62), nil, Build.SOFT)
	room.solve(V(6, 0, -17.5))
end

function Sunbeam:turn(i)
	Mirrors.turn(self.puzzle.cells, i)
	local mirror = self.mirrors[i]
	TweenService:Create(mirror.root, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { CFrame = mirror.home * facing(self.puzzle.cells[i]) }):Play()
	self:shine()
end

function Sunbeam:step(now, players)
	if self.solved then return end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local near
		for i, mirror in self.mirrors do
			if (p.pos - mirror.pos).Magnitude < 3.5 then near = i end
		end
		local on = self.on[p.player]
		if not on or on.mirror ~= near then
			on = { mirror = near, at = now + DWELL }
			self.on[p.player] = on
		end
		if near and now >= on.at then
			on.at = now + NEXT
			self:turn(near)
			if self.solved then return end
		end
	end
	for player in self.on do
		if not seen[player] then self.on[player] = nil end
	end
end

return Sunbeam
