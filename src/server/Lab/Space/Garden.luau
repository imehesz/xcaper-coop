-- Space room 8: every plant asks for a color. Bring the right drink before it wilts; two drinks make it bloom.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local part = Build.part
local NEON, PLASTIC = Enum.Material.Neon, Enum.Material.SmoothPlastic

local PATIENCE = 30 -- seconds a thirsty plant waits; after that a bud is a sprout again
local DRINKS = {
	{ name = "blue", color = RGB(50, 130, 255), pos = V(-20, 0, 2) },
	{ name = "pink", color = RGB(255, 80, 190), pos = V(20, 0, 2) },
	{ name = "yellow", color = RGB(255, 215, 50), pos = V(0, 0, 20.5) },
}
local PLANTS = { V(-10.5, 0, -6), V(0, 0, -6), V(10.5, 0, -6), V(-10.5, 0, 10), V(0, 0, 9), V(10.5, 0, 10) }
local LOOK = { { "Sprout", 5.2, 0 }, { "Bud", 8, 0 }, { "Bloom", 9.5, 90 } } -- model, height, degrees to face the camera

local Garden = {}
Garden.__index = Garden

function Garden.new(room)
	local self = setmetatable({ room = room, plants = {}, cups = {} }, Garden)
	local m = room.model
	for i, drink in DRINKS do
		local cf = room.cf * C(drink.pos)
		Build.disc(m, 8.4, 0.2, cf * C(0, 0.12, 0), drink.color, NEON, Build.SOFT)
		Build.disc(m, 7.6, 0.24, cf * C(0, 0.12, 0), RGB(60, 72, 104), nil, Build.SOFT)
		Build.disc(m, 4.8, 1.2, cf * C(0, 0.6, 0), RGB(214, 208, 204))
		Build.disc(m, 5, 0.4, cf * C(0, 1.2, 0), RGB(240, 140, 50))
		Build.disc(m, 4, 4, cf * C(0, 3.1, 0), drink.color, nil, { Name = "Tank" .. i, Reflectance = 0.08 })
		Build.disc(m, 4.6, 0.7, cf * C(0, 5.3, 0), RGB(214, 208, 204))
		Build.blob(m, V(3, 1.6, 3), cf * C(0, 5.7, 0), drink.color, NEON)
		Build.light(part(m, V(1, 1, 1), cf * C(0, 6, 0), drink.color, nil, Build.GHOST), drink.color, 12, 1.2)
	end
	for i, pos in PLANTS do
		local cf = room.cf * C(pos)
		local plant = { pos = pos, cf = cf, stage = 1 }
		plant.ring = Build.disc(m, 7.4, 0.2, cf * C(0, 0.12, 0), DRINKS[1].color, NEON, Build.SOFT)
		Build.disc(m, 6, 0.24, cf * C(0, 0.12, 0), RGB(38, 82, 74), nil, Build.SOFT)
		part(m, V(3, 8, 3), cf * C(0, 4, 0), DRINKS[1].color, nil, { Transparency = 1 })
		plant.wish = Build.blob(m, V(2.4, 2.4, 2.4), cf, DRINKS[1].color, NEON, { CanCollide = false, Name = "Wish" .. i })
		self.plants[i] = plant
		self:grow(plant, 1, nil)
	end
	return self
end

-- Show a plant at this stage. `last` = the drink it just had, so it asks for another one.
function Garden:grow(plant, stage, last)
	plant.stage, plant.at = stage, nil
	if plant.look then plant.look:Destroy() end
	local name, height = LOOK[stage][1], LOOK[stage][2]
	local p = Props.add(self.room.model, name, height, plant.cf * C(0, height / 2, 0) * A(0, math.rad(LOOK[stage][3]) + self.room.rng:NextNumber(-0.4, 0.4), 0))
	local size, cf = p.Size, p.CFrame
	p.Size, p.CFrame = size * 0.4, cf - V(0, height * 0.3, 0)
	TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Size = size, CFrame = cf }):Play()
	plant.look = p
	local done = stage == #LOOK
	plant.wish.Transparency = done and 1 or 0
	if done then
		plant.want = nil
		plant.ring.Color = RGB(80, 255, 120)
		return
	end
	repeat plant.want = self.room.rng:NextInteger(1, #DRINKS) until plant.want ~= last
	plant.wish.Color, plant.ring.Color = DRINKS[plant.want].color, DRINKS[plant.want].color
	plant.wish.CFrame = plant.cf * C(0, height + 2.6, -1)
end

function Garden:drop(player)
	local cup = self.cups[player]
	if not cup then return end
	self.cups[player] = nil
	if cup.holder then self.room.items:release(cup.holder) end
	cup.root:Destroy()
end

function Garden:fill(player, i)
	local cup = self.cups[player]
	if cup and cup.drink == i then return end
	self:drop(player)
	if self.room.items:holding(player) then return end
	local home = self.room.cf * C(0, -12, 0)
	local root = Build.rigid(self.room.model, "Drink", home, function(parent)
		Build.blob(parent, V(2.6, 2.6, 2.6), home, DRINKS[i].color, NEON)
	end)
	cup = { root = root, home = home, kind = "Drink", drink = i }
	if self.room.items:take(player, cup) then self.cups[player] = cup else root:Destroy() end
end

function Garden:water(player, plant)
	self:drop(player)
	self:grow(plant, plant.stage + 1, plant.want)
	local blooms = 0
	for _, p in self.plants do if p.stage == #LOOK then blooms += 1 end end
	if blooms == #self.plants then
		self.solved = true
		for other in table.clone(self.cups) do self:drop(other) end
		self.room.say("The whole garden is in bloom!")
		self.room.solve(V(0, 0, 1.6))
	else
		self.room.say(plant.stage == #LOOK and `{blooms} of {#self.plants} plants bloom` or "It is growing! One more drink")
	end
end

function Garden:step(now, players)
	if self.solved then return end
	for player, cup in table.clone(self.cups) do
		if not cup.holder then self:drop(player) end -- left the room, or died
	end
	for _, p in players do
		for i, drink in DRINKS do
			if (p.pos - drink.pos).Magnitude < 4.8 then self:fill(p.player, i) end
		end
		local cup = self.cups[p.player]
		for _, plant in cup and self.plants or {} do
			if plant.want == cup.drink and (p.pos - plant.pos).Magnitude < 4.4 then
				self:water(p.player, plant)
				if self.solved then return end
				break
			end
		end
	end
	if #players == 0 and not self.awake then return end -- nobody has been here yet
	self.awake = true
	for _, plant in self.plants do
		if plant.stage ~= 2 then continue end
		plant.at = plant.at or now
		local left = PATIENCE - (now - plant.at)
		plant.wish.Transparency = left < 12 and now % 0.6 < 0.3 and 0.8 or 0 -- hurry up!
		if left <= 0 then
			self:grow(plant, 1, plant.want)
			self.room.say("Oh no, a plant wilted!", "bad")
		end
	end
end

return Garden
