-- Space room 1: low gravity. Jump over open space to the power cell, and back again with it.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON = Enum.Material.Neon

local HOLD, GONE = 1.6, 2.4 -- seconds a disc carries you, and until it is back
local BACK, DEEP = -13, 13 -- z where the floor by the door ends; how deep the hole is
local GOAL = V(17, 8, 17) -- x is mirrored in half of the runs. Too high to reach from the lower discs
local CRATES = { V(-6, 1, -5), V(-17, 4, 15) }
local DISCS = { V(9, 0.5, 0), V(-15, 2, 3), V(-4, 3.5, 9), V(4, 5.5, 18) }

local Airlock = {}
Airlock.__index = Airlock

local function slab(room, pos, size) -- a piece of real floor
	local cf = room.cf * C(pos)
	part(room.model, V(size.X, 3, size.Z), cf * C(0, -1.5, 0), RGB(150, 162, 186))
	part(room.model, V(size.X - 1.4, 0.1, size.Z - 1.4), cf * C(0, 0.03, 0), RGB(172, 183, 204), nil, Build.SOFT)
	part(room.model, V(size.X + 0.3, 0.5, size.Z + 0.3), cf * C(0, -0.6, 0), RGB(240, 140, 50))
end

function Airlock.new(room)
	local self = setmetatable({ room = room, discs = {} }, Airlock)
	local side = room.rng:NextInteger(0, 1) * 2 - 1
	local function flip(p) return V(p.X * side, p.Y, p.Z) end

	-- the hole: dark walls, space at the bottom
	Props.sky(room.model, 50, 50, room.cf * C(0, -DEEP, 0) * A(-math.pi / 2, 0, 0), 21, V(0.75 - side * 0.05, 0.45, 0.35), 12)
	part(room.model, V(54, 2, 54), room.cf * C(0, -DEEP - 1.2, 0), RGB(10, 10, 30))
	for i = 0, 3 do
		local wall = room.cf * A(0, i * math.pi / 2, 0) * C(0, 0, -25)
		part(room.model, V(54, DEEP, 2), wall * C(0, -DEEP / 2, -1), RGB(44, 40, 92))
		part(room.model, V(50, 0.4, 0.3), wall * C(0, -4, 0.2), RGB(150, 90, 255), NEON, Build.SOFT)
	end
	Build.light(part(room.model, V(1, 1, 1), room.cf * C(0, -6, 4), RGB(150, 90, 255), nil, Build.GHOST), RGB(150, 100, 255), 34, 1.6)

	slab(room, V(0, 0, (BACK - 25) / 2), V(50, 0, 25 + BACK))
	slab(room, flip(GOAL), V(12, 0, 12))
	Build.disc(room.model, 7, 0.2, room.cf * C(flip(GOAL)) * C(0, 0.12, 0), RGB(70, 230, 255), NEON, Build.SOFT)
	Build.disc(room.model, 6.2, 0.24, room.cf * C(flip(GOAL)) * C(0, 0.12, 0), RGB(60, 72, 104), nil, Build.SOFT)

	for i, spot in CRATES do
		local cf = room.cf * C(flip(spot)) * A(0, rad(room.rng:NextInteger(-12, 12)), 0)
		part(room.model, V(7, 6, 7), cf * C(0, -3, 0), RGB(230, 236, 245), nil, { Transparency = 1, Name = "Crate" .. i })
		Props.add(room.model, "Crate", V(7.4, 6.4, 7.4), cf * C(0, -3.1, 0))
	end
	for i, spot in DISCS do
		local pos = flip(spot)
		local cf = room.cf * C(pos)
		local top = Build.disc(room.model, 8.4, 0.8, cf * C(0, -0.4, 0), RGB(230, 236, 245), nil, { Transparency = 1, Name = "Disc" .. i })
		local body = Props.add(room.model, "Hover", V(9, 2.8, 9), cf * C(0, -1.36, 0))
		local ring = Build.disc(room.model, 6, 0.1, cf * C(0, 0.06, 0), RGB(70, 230, 255), NEON, { CanCollide = false, Transparency = 0.45, Name = "Ring" .. i })
		self.discs[i] = { pos = pos, parts = { top, body, ring }, home = { top.CFrame, body.CFrame, ring.CFrame }, top = top, ring = ring }
	end
	for i = 1, 3 do -- a few rocks drifting below
		Props.add(room.model, "Asteroid", 2 + i, room.cf * C(room.rng:NextNumber(-20, 20), -9, room.rng:NextNumber(-6, 20)) * A(i, i * 2, 0))
	end
	room.solve(flip(GOAL)) -- in plain sight; getting there and back is the puzzle
	return self
end

local function move(disc, seconds, down)
	for i, p in disc.parts do
		TweenService:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad, down > 0 and Enum.EasingDirection.In or Enum.EasingDirection.Out), { CFrame = disc.home[i] - V(0, down, 0) }):Play()
	end
end

function Airlock:step(now, players)
	for _, p in players do
		if p.y < -5 then
			self.room.items:release(p.player) -- a lost power cell is back on its spot
			self.room.say("Oops! Try again", "bad")
			self.room.back(p.player)
		end
	end
	for _, disc in self.discs do
		if disc.backAt then
			if now >= disc.backAt then
				disc.backAt, disc.since = nil, nil
				disc.top.CanCollide = true
				disc.ring.Color = RGB(70, 230, 255)
				move(disc, 0.4, 0)
			end
			continue
		end
		local stood = false
		for _, p in players do
			local d = p.pos - V(disc.pos.X, 0, disc.pos.Z)
			if d.Magnitude < 5 and math.abs(p.y - disc.pos.Y - 3) < 1.4 then stood = true end
		end
		if stood and not disc.since then
			disc.since = now
			disc.ring.Color = RGB(255, 120, 50)
		end
		if disc.since and now - disc.since > HOLD then
			disc.backAt = now + GONE
			disc.top.CanCollide = false
			move(disc, 0.8, 11)
		end
	end
end

return Airlock
