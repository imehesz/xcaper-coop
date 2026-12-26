-- Tomb room 5: move the pyramid to the golden plate, slab by slab. Never a big slab on a smaller one.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Tomb = require(script.Parent.Parent.Tomb)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local part = Build.part
local NEON = Enum.Material.Neon

local PLATES = { V(-15.5, 0, 9), V(0, 0, -4), V(15.5, 0, 9) }
local START, GOAL = 1, 3
local REACH = 7.4 -- this close to the middle of a plate you take or put
local FOOT, TALL = 0.7, 2.1 -- height of a plate and of a slab
local SLABS = { -- smallest first: width, color of the band
	{ 4, RGB(222, 60, 70) },
	{ 5.9, RGB(250, 170, 40) },
	{ 7.8, RGB(30, 160, 160) },
	{ 9.7, RGB(70, 96, 210) },
}
local GOLD, DEEP, STONE = RGB(244, 184, 52), RGB(204, 138, 34), RGB(166, 146, 128)
local DROP = TweenInfo.new(0.35, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)

local Pyramid = {}
Pyramid.__index = Pyramid

local function zone(pos)
	for i, plate in PLATES do
		local d = pos - plate
		if math.abs(d.X) < REACH and math.abs(d.Z) < REACH then return i end
	end
	return nil
end

function Pyramid.new(room)
	local self = setmetatable({ room = room, piles = { {}, {}, {} }, guard = {}, away = {} }, Pyramid)
	local m = room.model
	for i, at in PLATES do
		local cf, goal = room.cf * C(at), i == GOAL
		part(m, V(13, FOOT - 0.3, 13), cf * C(0, (FOOT - 0.3) / 2, 0), goal and DEEP or STONE, nil, Build.SOFT)
		part(m, V(11.8, FOOT, 11.8), cf * C(0, FOOT / 2, 0), goal and GOLD or RGB(196, 142, 86), nil, Build.SOFT)
		if goal then -- a bright frame: this is where it has to go
			for k = 0, 3 do
				part(m, V(13.6, 0.3, 0.4), cf * A(0, k * math.pi / 2, 0) * C(0, 0.3, 6.8), RGB(255, 206, 96), NEON, Build.SOFT)
			end
		end
		part(m, V(10, 18, 10), cf * C(0, 9, 0), STONE, nil, { Transparency = 1 }) -- nobody walks through a pile
	end
	for size = #SLABS, 1, -1 do
		local wide, color = SLABS[size][1], SLABS[size][2]
		local slab = { size = size, kind = "Slab", plate = START }
		table.insert(self.piles[START], slab)
		slab.home = self:spot(START, #self.piles[START])
		slab.root = Build.rigid(m, "Slab" .. size, slab.home, function(p)
			part(p, V(wide, TALL - 0.1, wide), slab.home, RGB(226, 190, 138))
			part(p, V(wide + 0.25, 0.8, wide + 0.25), slab.home, color)
			part(p, V(wide - 0.5, 0.1, wide - 0.5), slab.home * C(0, TALL / 2 - 0.04, 0), RGB(240, 210, 160))
		end)
	end
	return self
end

function Pyramid:spot(plate, level)
	return self.room.cf * C(PLATES[plate] + V(0, FOOT + (level - 0.5) * TALL, 0))
end

-- Put a slab into a pile, biggest at the bottom. It can only be out of order when somebody left with a slab
-- in hand and it went back to where it came from.
function Pyramid:stack(slab, plate)
	local pile, at = self.piles[plate], 1
	while pile[at] and pile[at].size > slab.size do at += 1 end
	table.insert(pile, at, slab)
	slab.plate = plate
	for level, s in pile do
		s.home = self:spot(plate, level)
		if s ~= slab then s.root.CFrame = s.home end
	end
	slab.root.CFrame = slab.home * C(0, 2.5, 0)
	slab.fall = TweenService:Create(slab.root, DROP, { CFrame = slab.home })
	slab.fall:Play()
end

function Pyramid:finish()
	self.solved = true
	local m, top = self.room.model, self:spot(GOAL, #SLABS) * C(0, TALL / 2, 0)
	Tomb.pyramid(m, top, 3, 2.6, RGB(255, 206, 96))
	Build.light(part(m, V(1, 1, 1), top * C(0, 5, 0), GOLD, nil, Build.GHOST), RGB(255, 214, 120), 24, 0.8)
	self.room.say("What a pyramid! Here is your ankh")
	Build.disc(m, 7, 0.12, self.room.cf * C(0, 0.12, 12.8), RGB(14, 40, 62), nil, Build.SOFT)
	self.room.solve(V(0, 0, 14))
end

function Pyramid:step(_, players)
	if self.solved then return end
	local items, seen = self.room.items, {}
	-- a slab whose carrier has left the room goes back
	for slab in self.away do
		if not slab.holder then
			self.away[slab] = nil
			self:stack(slab, slab.plate)
		end
	end
	for _, p in players do
		seen[p.player] = true
		local at = zone(p.pos)
		if self.guard[p.player] ~= at then self.guard[p.player] = nil end
		if not at or self.guard[p.player] then continue end -- step away before the same plate does something again
		self.guard[p.player] = at
		local pile, held = self.piles[at], items:holding(p.player)
		local top = pile[#pile]
		if held and held.kind == "Slab" then
			if top and top.size < held.size then
				self.room.say("Too big! It would crush the small one", "bad")
				continue
			end
			items:release(p.player)
			self.away[held] = nil
			self:stack(held, at)
			if #self.piles[GOAL] == #SLABS then return self:finish() end
		elseif not held and top and items:take(p.player, top) then
			if top.fall then top.fall:Cancel() end
			table.remove(pile)
			self.away[top] = true
		end
	end
	for player in self.guard do
		if not seen[player] then self.guard[player] = nil end
	end
end

return Pyramid
