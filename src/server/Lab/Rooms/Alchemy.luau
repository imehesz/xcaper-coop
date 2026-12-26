-- Room 9: make four green blocks out of one red block, a cat and four machines.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local kitty = require(script.Parent.Parent.Kitty)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local NEON = Enum.Material.Neon

local RED, GREEN, DARK, STEEL = RGB(235, 45, 50), RGB(50, 200, 75), RGB(38, 46, 70), RGB(150, 162, 188)
local GOAL, MOST = 4, 4 -- green blocks needed; most things of one kind on the floor
local GRAB, REACH, REST = 3.6, 5.8, 1.6
local SPOTS = { V(-11, 0, 13), V(12, 0, 16), V(12, 0, 4), V(9, 0, -4), V(-3, 0, 6), V(3, 0, 19), V(-9, 0, -8), V(4, 0, 11), V(17, 0, -13), V(-12, 0, 21) }

-- takes: what goes in. gives + count: what falls from the ceiling (gives nil = the same thing).
local MACHINES = {
	{ name = "Tank", pos = V(20.5, 0, 0), takes = { green = true } },
	{ name = "Copier", pos = V(-20.5, 0, -9), takes = { red = true, cat = true }, count = 2, color = RGB(255, 170, 60), sign = "x2" },
	{ name = "Changer", pos = V(-20.5, 0, 4), takes = { red = true }, gives = "green", count = 1, color = RED, foot = GREEN, sign = ">" },
	{ name = "CatDoor", pos = V(-20.5, 0, 17), takes = { cat = true }, gives = "red", count = 1, color = RGB(190, 140, 255), sign = "???" },
}
local WORDS = { red = "red block", green = "green block", cat = "cat" }

local Alchemy = {}
Alchemy.__index = Alchemy

local function machine(room, m)
	local cf = room.cf * C(m.pos)
	Build.disc(room.model, REACH * 2, 0.12, cf * C(0, 0.08, 0), m.color or GREEN, NEON, Build.SOFT)
	Build.disc(room.model, REACH * 2 - 0.7, 0.14, cf * C(0, 0.09, 0), RGB(34, 46, 72), nil, Build.SOFT)
	if m.name == "Tank" then
		m = table.clone(m)
		m.color, m.sign = DARK, ""
	end
	Build.disc(room.model, 6.4, 2.6, cf * C(0, 1.3, 0), m.foot or m.color)
	Build.disc(room.model, 6, 2.4, cf * C(0, 3.8, 0), m.color)
	Build.disc(room.model, 6.8, 0.6, cf * C(0, 5.2, 0), STEEL)
	Build.disc(room.model, 5.4, 0.3, cf * C(0, 5.5, 0), DARK)
	if m.name == "Changer" then -- red > green
		Build.part(room.model, V(1.4, 0.3, 1.4), cf * C(-1.6, 5.75, 0), RED, nil, Build.SOFT)
		Build.part(room.model, V(1.4, 0.3, 1.4), cf * C(1.6, 5.75, 0), GREEN, nil, Build.SOFT)
	end
	Build.text(Build.part(room.model, V(4.6, m.name == "Changer" and 2 or 3, 0.1), cf * C(0, 5.72, 0) * A(-math.pi / 2, 0, 0), DARK, nil, { Transparency = 1, CanCollide = false }), m.sign, RGB(233, 247, 255), 32)
end

function Alchemy.new(room)
	local self = setmetatable({ room = room, things = {}, filled = 0, lights = {}, near = {}, swapAt = {} }, Alchemy)
	for _, m in MACHINES do machine(room, m) end
	for i = 1, GOAL do -- the tank's four windows on top, one lights up per green block
		local at = MACHINES[1].pos + V((i % 2 - 0.5) * -2.3, 5.75, (i > 2 and 1 or -1) * 1.15)
		self.lights[i] = Build.part(room.model, V(1.9, 0.3, 1.9), room.cf * C(at), RGB(30, 74, 52), nil, { CanCollide = false, Name = "Light" .. i })
	end
	self:spawn("red", 0)
	self:spawn("cat", 0)
	return self
end

function Alchemy:count(kind)
	local n = 0
	for _, thing in self.things do
		if thing.type == kind and not thing.holder then n += 1 end
	end
	return n
end

local function spotOf(self, thing)
	local at = self.room.cf:PointToObjectSpace(thing.holder and thing.root.Position or thing.home.Position)
	return V(at.X, 0, at.Z)
end

-- now = 0: it is simply there. Otherwise it falls from the ceiling.
function Alchemy:spawn(kind, now)
	local spots, best, bestGap = table.clone(SPOTS), nil, -1
	self.room.rng:Shuffle(spots)
	for _, spot in spots do
		local gap = 100
		for _, thing in self.things do gap = math.min(gap, (spotOf(self, thing) - spot).Magnitude) end
		if gap > bestGap then best, bestGap = spot, gap end
		if gap > 7 then break end
	end
	local home = self.room.cf * C(best + V(0, 1.5, 0))
	local start = now > 0 and home * C(0, 13, 0) or home
	local root = Build.rigid(self.room.model, "Thing_" .. kind, start, function(parent)
		if kind == "cat" then
			kitty(parent, start * C(0, -1.4, 0), 2.7)
		else
			Build.part(parent, V(2.8, 2.8, 2.8), start, kind == "red" and RED or GREEN)
			Build.part(parent, V(1.8, 0.2, 1.8), start * C(0, 1.41, 0), kind == "red" and RGB(255, 120, 120) or RGB(130, 250, 150))
		end
	end)
	if now > 0 then TweenService:Create(root, TweenInfo.new(0.7, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = home }):Play() end
	table.insert(self.things, { root = root, home = home, kind = "Thing", type = kind, readyAt = now + 0.8, avoid = {} })
end

function Alchemy:remove(thing)
	if thing.holder then self.room.items:release(thing.holder) end
	table.remove(self.things, table.find(self.things, thing))
	thing.root:Destroy()
end

function Alchemy:feed(m, thing, now)
	if not m.takes[thing.type] then
		self.room.say(`This machine does not want a {WORDS[thing.type]}`, "bad")
		return
	end
	if m.name == "Tank" then
		self:remove(thing)
		self.filled += 1
		local light = self.lights[self.filled]
		light.Color, light.Material = RGB(90, 255, 130), NEON
		if self.filled < GOAL then
			self.room.say(`{self.filled} of {GOAL}`)
			return
		end
		self.solved = true
		while self.things[1] do self:remove(self.things[1]) end
		self.room.say("The tank is full! Here is the key")
		self.room.solve(V(0, 0, 2))
		return
	end
	local out = m.gives or thing.type
	local count = math.min(m.count, MOST - self:count(out))
	if count <= 0 then
		self.room.say("The machine is stuck. Too many on the floor!", "bad")
		return
	end
	self:remove(thing)
	for _ = 1, count do self:spawn(out, now) end
	self.room.say(m.name == "CatDoor" and "Meow! A red block?!" or m.name == "Copier" and "Ping! Ping!" or "Bubble... bubble... pop!", m.name == "CatDoor" and "meow" or nil)
end

function Alchemy:step(now, players)
	if self.solved then return end
	local items, seen = self.room.items, {}
	for _, p in players do
		local player = p.player
		seen[player] = true
		-- machines: act once each time somebody walks up
		local near
		for _, m in MACHINES do
			if (p.pos - m.pos).Magnitude < REACH then near = m end
		end
		local held = items:holding(player)
		if near and self.near[player] ~= near and held then
			self:feed(near, held, now)
			if self.solved then return end
			held = items:holding(player)
		end
		self.near[player] = near

		-- pick up, or swap for what you are holding
		for _, thing in table.clone(self.things) do
			if thing.holder or now < thing.readyAt then continue end
			local distance = (p.pos - spotOf(self, thing)).Magnitude
			if distance > GRAB + 1.5 then thing.avoid[player] = nil end
			if distance > GRAB or thing.avoid[player] then continue end
			if held and (held.type == thing.type or now < (self.swapAt[player] or 0)) then continue end
			if held then
				local down = thing.home -- trade places
				held.home = down
				held.avoid[player] = true
				items:release(player, down)
			end
			if items:take(player, thing) then
				held = thing
				self.swapAt[player] = now + REST
			end
		end
	end
	for player in self.near do
		if not seen[player] then self.near[player] = nil end
	end

	-- nothing left to work with: start again with a red block
	if #self.things == 0 then
		self.emptyAt = self.emptyAt or now + 3
		if now >= self.emptyAt then
			self.emptyAt = nil
			self:spawn("red", now)
		end
	else
		self.emptyAt = nil
	end
end

return Alchemy
