-- Tomb room 6: light all nine fires. Each one you touch also changes its neighbors.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Props = require(script.Parent.Parent.Props)
local Tomb = require(script.Parent.Parent.Tomb)
local V, C, RGB = Vector3.new, CFrame.new, Color3.fromRGB
local part = Build.part
local NEON = Enum.Material.Neon

local X, Z = { -14.5, 0, 14.5 }, { -6.5, 5, 16.5 }
local NEAR, DWELL = 4.6, 0.4 -- studs from a bowl, seconds
local TALL = 3.8
local PRESSES = { 3, 4 } -- how many bowls it takes at least
local GOLD, DULL, FIRE = RGB(255, 196, 80), RGB(112, 78, 40), RGB(255, 176, 92)

local Torches = {}
Torches.__index = Torches

-- Bowl i and the ones beside, above and below it change.
function Torches.hit(lit, i)
	local r, c = (i - 1) // 3, (i - 1) % 3
	for k = 1, 9 do
		if math.abs((k - 1) // 3 - r) + math.abs((k - 1) % 3 - c) <= 1 then lit[k] = not lit[k] end
	end
end

function Torches.new(room)
	local self = setmetatable({ room = room, bowls = {}, lit = {}, on = {} }, Torches)
	local m, rng = room.model, room.rng
	-- from all lit backwards. On 3x3 every pattern has exactly one answer, so these presses are the shortest way
	for i = 1, 9 do self.lit[i] = true end
	local order = { 1, 2, 3, 4, 5, 6, 7, 8, 9 }
	rng:Shuffle(order)
	for k = 1, rng:NextInteger(PRESSES[1], PRESSES[2]) do Torches.hit(self.lit, order[k]) end

	-- grooves in the floor show which bowls belong together
	self.lines = {}
	for i = 1, 3 do
		table.insert(self.lines, part(m, V(29, 0.12, 0.9), room.cf * C(0, 0.08, Z[i]), DULL, nil, Build.SOFT))
		table.insert(self.lines, part(m, V(0.9, 0.12, 23), room.cf * C(X[i], 0.08, 5), DULL, nil, Build.SOFT))
	end
	for i = 1, 9 do
		local pos = V(X[(i - 1) % 3 + 1], 0, Z[(i - 1) // 3 + 1])
		local cf = room.cf * C(pos)
		local ring = Build.disc(m, 8, 0.2, cf * C(0, 0.12, 0), DULL, nil, Build.SOFT)
		Build.disc(m, 7, 0.26, cf * C(0, 0.14, 0), RGB(176, 134, 98), nil, Build.SOFT)
		Props.face(m, "Brazier", TALL, cf * C(0, TALL / 2 + 0.2, 0))
		Build.disc(m, 3.8, 12, cf * C(0, 6, 0), DULL, nil, { Transparency = 1 })
		local flames = Build.model(m, "Fire" .. i)
		local source = Tomb.fire(flames, cf * C(0, TALL * 0.88, 0), 2.7)
		local light = Build.light(source, FIRE, 17, 0.45)
		local parts = {}
		for _, f in flames:GetChildren() do
			if f.Name == "Flame" then parts[f] = f.Transparency end
		end
		self.bowls[i] = { pos = pos, ring = ring, parts = parts, light = light, sparks = source.ParticleEmitter, model = flames }
	end
	self:show()
	return self
end

function Torches:show()
	local burning = 0
	for i, bowl in self.bowls do
		local lit = self.lit[i]
		if lit then burning += 1 end
		for f, clear in bowl.parts do f.Transparency = lit and clear or 1 end
		bowl.light.Enabled, bowl.sparks.Enabled = lit, lit
		bowl.ring.Color, bowl.ring.Material = lit and GOLD or DULL, lit and NEON or Enum.Material.SmoothPlastic
		bowl.model:SetAttribute("Lit", lit)
	end
	return burning
end

function Torches:touch(i)
	Torches.hit(self.lit, i)
	local burning = self:show()
	if burning < 9 then
		self.room.say(`{burning} of 9 fires are burning`)
		return
	end
	self.solved = true
	for _, line in self.lines do line.Color, line.Material = GOLD, NEON end
	self.room.say("All fires are burning! Your ankh is by the door")
	Build.disc(self.room.model, 7, 0.12, self.room.cf * C(0, 0.12, -18.5), RGB(14, 40, 62), nil, Build.SOFT)
	self.room.solve(V(0, 0, -17.2))
end

function Torches:step(now, players)
	if self.solved then return end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local near
		for i, bowl in self.bowls do
			if (p.pos - bowl.pos).Magnitude < NEAR then near = i end
		end
		local on = self.on[p.player]
		if not on or on.near ~= near then
			on = { near = near, at = now + DWELL }
			self.on[p.player] = on
		end
		if near and not on.done and now >= on.at then -- once per visit
			on.done = true
			self:touch(near)
			if self.solved then return end
		end
	end
	for player in self.on do
		if not seen[player] then self.on[player] = nil end
	end
end

return Torches
