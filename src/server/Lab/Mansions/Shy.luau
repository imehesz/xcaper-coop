-- Mansion room 3: the shy ghost sneaks after the nearest player, but only while that player looks away. Lure three of them into the traps.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Mansion = require(script.Parent.Parent.Mansion)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON = Enum.Material.Neon
local QUIET = { CanCollide = false, CastShadow = false }

local HOME = V(0, 0, 18)
local EDGE = -11 -- no ghosts in front of the door
local TRAPS, TRAP = { V(-17, 0, -3), V(17, 0, -3), V(0, 0, -5) }, 2.7 -- middles and radius
local LAMPS = { { V(0, 0, 5), 6 }, { V(-14, 0, 10), 5 }, { V(14, 0, 10), 5 } } -- middle and how far the light reaches: ghosts stay out
local SPEED = { 8.5, 10.5, 12.5 } -- first, second and third ghost. You walk 16
local SEEN = 0.35 -- how straight you have to look at it: 1 = exactly, 0 = sideways
local BOO = 3 -- studs: got you
local REST = 1.6 -- seconds before a new ghost (or one that said boo) starts sneaking
local WOOD, OAK, GHOST, GOLD, WARM = RGB(76, 54, 62), RGB(122, 84, 76), RGB(130, 255, 180), RGB(226, 168, 64), RGB(255, 214, 140)

local Shy = {}
Shy.__index = Shy

-- One tick for the ghost: where it goes from pos when it wants to be at target. The second value is true when a lamp stops it.
function Shy.sneak(pos, target, reach)
	local d = target - pos
	if d.Magnitude < 0.01 then return pos, false end
	local want = pos + d.Unit * math.min(reach, d.Magnitude)
	if want.Z < EDGE then return pos, true end
	for _, lamp in LAMPS do
		if (want - lamp[1]).Magnitude < lamp[2] + 0.8 then return pos, true end
	end
	return want, false
end

function Shy.watched(from, look, pos) -- does somebody at from, facing look, see pos?
	local d = (pos - from) * V(1, 0, 1)
	return d.Magnitude < 0.01 or d.Unit:Dot(look) > SEEN
end

function Shy.new(room)
	local self = setmetatable({ room = room, traps = {}, caught = 0, pos = HOME, way = math.pi, restTill = 0 }, Shy)
	local m = room.model

	part(m, V(13, 0.08, 10), room.cf * C(HOME + V(0, 0.07, 0.5)), RGB(122, 34, 64), nil, Build.SOFT) -- its rug
	part(m, V(12, 0.1, 9), room.cf * C(HOME + V(0, 0.08, 0.5)), GOLD, nil, Build.SOFT)
	part(m, V(11.4, 0.12, 8.4), room.cf * C(HOME + V(0, 0.09, 0.5)), RGB(122, 34, 64), nil, Build.SOFT)

	for _, lamp in LAMPS do
		local foot = room.cf * C(lamp[1])
		Build.disc(m, lamp[2] * 2, 0.1, foot * C(0, 0.1, 0), WARM, NEON, { CanCollide = false, CastShadow = false, Transparency = 0.72 })
		Build.disc(m, 2.4, 0.5, foot * C(0, 0.25, 0), WOOD)
		Build.disc(m, 0.6, 8, foot * C(0, 4, 0), GOLD)
		Build.disc(m, 3.6, 0.5, foot * C(0, 7.2, 0), RGB(196, 120, 60), nil, QUIET)
		Build.disc(m, 3.2, 2, foot * C(0, 8.2, 0), RGB(230, 176, 104), nil, QUIET)
		Build.disc(m, 2.4, 0.4, foot * C(0, 9.3, 0), RGB(196, 120, 60), nil, QUIET)
		Build.light(part(m, V(1, 1, 1), foot * C(0, 6, 0), WARM, nil, Build.GHOST), WARM, lamp[2] + 8, 1.1)
	end

	for i, at in TRAPS do
		local foot = room.cf * C(at)
		local ring = Build.disc(m, TRAP * 2 + 1.4, 0.3, foot * C(0, 0.16, 0), RGB(150, 160, 190), nil, Build.SOFT)
		Build.disc(m, TRAP * 2, 0.34, foot * C(0, 0.17, 0), RGB(30, 44, 74), nil, Build.SOFT)
		for k = 0, 11 do -- a swirl
			Build.disc(m, 0.9 - k * 0.05, 0.02 + k * 0.001, foot * A(0, k * 0.62, 0) * C(0, 0.36, TRAP - 0.6 - k * 0.17), RGB(90, 190, 200):Lerp(RGB(190, 240, 240), k / 11), nil, Build.SOFT)
		end
		for k = 1, 8 do Build.blob(m, V(0.7, 0.4, 0.7), foot * A(0, k * math.pi / 4, 0) * C(0, 0.32, TRAP + 0.35), GOLD, nil, QUIET) end
		self.traps[i] = { pos = at, ring = ring }
	end
	self:appear()
	return self
end

function Shy:appear()
	self.pos = HOME
	local cf = self:pose()
	self.root = Build.rigid(self.room.model, "Shy", cf, function(p)
		self.body = Mansion.ghost(p, cf, 5)
		Build.light(p, GHOST, 11, 0.9)
	end)
	self.root:SetAttribute("Goal", cf)
end

function Shy:pose() return self.room.cf * C(self.pos + V(0, 3.4, 0)) * A(0, self.way, 0) end

function Shy:trap(trap, now)
	trap.used = true
	trap.ring.Color = GHOST
	local at = self.room.cf * C(trap.pos)
	local cage = Build.model(self.room.model, "Caught")
	Mansion.ghost(cage, at * C(0, 1.9, 0), 3)
	for k = 1, 10 do Build.disc(cage, 0.22, 4.4, at * A(0, k * math.pi / 5, 0) * C(0, 2.2, TRAP - 0.2), GOLD, nil, QUIET) end
	Build.disc(cage, TRAP * 2, 0.3, at * C(0, 4.5, 0), GOLD, nil, { CanCollide = false, CastShadow = false, Transparency = 0.5 })
	self.root:Destroy()
	self.caught += 1
	if self.caught < #TRAPS then
		self:appear()
		self.restTill = now + REST
		self.room.say(`Got it! {self.caught} of {#TRAPS}. The next one is faster`)
		return
	end
	self.solved = true
	self.room.say("You caught them all! Your ghost is by the door")
	self.room.solve(V(0, 0, -16.6))
end

function Shy:step(now, players)
	if self.solved then return end
	local dt = math.min(now - (self.last or now), 0.3)
	self.last = now
	local near, look
	for _, p in players do
		if not near or (p.pos - self.pos).Magnitude < (near.pos - self.pos).Magnitude then near = p end
	end
	if not near then -- nobody here: back to its rug
		self.pos, self.restTill = HOME, now + REST
	else
		local root = near.player.Character and near.player.Character:FindFirstChild("HumanoidRootPart")
		look = root and self.room.cf:VectorToObjectSpace(root.CFrame.LookVector) * V(1, 0, 1) or V(0, 0, -1)
		local seen = Shy.watched(near.pos, look, self.pos)
		local d = near.pos - self.pos
		if d.Magnitude > 0.1 then self.way = math.atan2(d.X, d.Z) + (seen and math.pi or 0) end -- seen: it hides its face
		if self.hidden ~= seen then
			self.hidden = seen
			self.body.Transparency = seen and 0.5 or 0
		end
		if not seen and now >= self.restTill then
			self.pos = Shy.sneak(self.pos, near.pos, SPEED[self.caught + 1] * dt)
			for _, trap in self.traps do
				if not trap.used and (trap.pos - self.pos).Magnitude < TRAP then return self:trap(trap, now) end
			end
			if (near.pos - self.pos).Magnitude < BOO then
				self.pos, self.restTill = HOME, now + REST
				self.room.say(`BOO! It got {near.player.DisplayName}`, "giggle")
				self.room.back(near.player)
			end
		end
	end
	self.root:SetAttribute("Goal", self:pose()) -- the client floats it there
end

return Shy
