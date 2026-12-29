-- Submarine room 8: octopus arms reach through the hatches for your gold. Run there and tickle them. The one with a flower only says hello.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Props = require(script.Parent.Parent.Props)
local Sea = require(script.Parent.Sea)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local part, QUIET, K = Build.part, Sea.QUIET, Sea.C

local GOAL, MORE = 14, 5 -- arms to tickle; and for every extra player
local GOLD = 5 -- coins you can lose
local HOLD_FROM, HOLD_TO = 4.4, 3 -- seconds an arm waits before it grabs: at the start, at the end
local PAUSE_FROM, PAUSE_TO = 2, 1.15 -- seconds between two arms, alone
local HELLO = 0.25 -- how many of them only say hello
local TICKLE, POLITE = 4, 0.8 -- how close; seconds next to a friendly one before it minds
local RISE, LONG = 0.4, 10.5
local MID = V(0, 0, 3)
local HATCHES = {}
for i = 0, 7 do
	local a = (i + 0.5) * math.pi / 4
	HATCHES[i + 1] = MID + V(math.cos(a) * 17.5, 0, math.sin(a) * 13)
end

local Cheeky = {}
Cheeky.__index = Cheeky

function Cheeky.new(room)
	local self = setmetatable({ room = room, arms = {}, coins = {}, got = 0, goal = GOAL, due = 0, lids = {}, sinceHello = 0 }, Cheeky)
	local m, cf = room.model, room.cf
	self.movers = Sea.movers(m)
	for i, at in HATCHES do
		local here = cf * C(at)
		Build.disc(m, 6.6, 0.3, here * C(0, 0.1, 0), K.COPPER, nil, Build.SOFT)
		for k = 1, 10 do Build.blob(m, V(0.6, 0.4, 0.6), here * A(0, k * math.pi / 5, 0) * C(0, 0.3, 2.9), K.BRASS, nil, QUIET) end
		Build.disc(m, 5, 0.34, here * C(0, 0.12, 0), RGB(22, 48, 66), nil, Build.SOFT)
		self.lids[i] = Build.disc(m, 5.05, 0.38, here * C(0, 0.12, 0), K.GREEN, nil, Build.SOFT)
	end
	-- the treasure
	local mid = cf * C(MID)
	Build.disc(m, 11, 0.16, mid * C(0, 0.1, 0), K.CORAL, nil, Build.SOFT)
	Build.disc(m, 9.8, 0.2, mid * C(0, 0.1, 0), K.CREAM, nil, Build.SOFT)
	part(m, V(3.4, 1.3, 2.2), mid * C(0, 0.65, 0), K.WOOD)
	for _, x in { -1.2, 0, 1.2 } do part(m, V(0.4, 1.36, 2.3), mid * C(x, 0.67, 0), K.BRASS, nil, QUIET) end
	self:pile()
	return self
end

function Cheeky:pile() -- all the gold back on the carpet
	for _, c in self.coins do c.root:Destroy() end
	self.coins = {}
	for i = 1, GOLD do
		local a = i * math.pi * 2 / GOLD
		local at = self.room.cf * C(MID + V(math.cos(a) * 3.5, 0.5, math.sin(a) * 3.1))
		self.coins[i] = { at = at, root = Build.rigid(self.movers, "Coin", at, function(p)
			Build.disc(p, 2.3, 0.5, at, RGB(226, 170, 56), nil, QUIET)
			Build.disc(p, 1.8, 0.56, at, RGB(248, 204, 84), nil, QUIET)
			Sea.shape(p, "star", at * C(0, 0.26, 0), 1.3, RGB(226, 170, 56))
		end) }
	end
end

function Cheeky:pose(i, up) -- the arm stands on its thick end, the tip curls towards the gold
	local at = HATCHES[i]
	return self.room.cf * C(at + V(0, up and LONG * 0.42 or -LONG * 0.62, 0)) * A(0, at.X > 0 and math.pi / 2 or -math.pi / 2, 0) * A(0, 0, math.pi)
end

function Cheeky:pop(now, hold)
	local free = {}
	for i in HATCHES do if not self.arms[i] then table.insert(free, i) end end
	if #free == 0 then return end
	local rng = self.room.rng
	local i = free[rng:NextInteger(1, #free)]
	self.sinceHello += 1
	local hello = self.got >= 3 and self.sinceHello >= 2 and rng:NextNumber() < HELLO + 0.12 * (self.sinceHello - 2)
	if hello then self.sinceHello = 0 end
	local low, high = self:pose(i, false), self:pose(i, true)
	local arm = { i = i, hello = hello, up = now + RISE, grab = now + RISE + hold, near = {} }
	arm.root = Build.rigid(self.movers, "Arm", high, function(p)
		Props.face(p, "OctoArm", LONG, high)
		if hello then
			local top = self.room.cf * C(HATCHES[i] + V(0, LONG * 0.98, 0.6)) * A(math.rad(35), 0, 0)
			Sea.shape(p, "flower", top, 3.6, RGB(255, 250, 240))
			Build.disc(p, 1.3, 0.4, top * C(0, 0.1, 0), K.YELLOW, nil, QUIET)
		end
	end)
	arm.root:SetAttribute("Hello", hello) -- for the test bot
	arm.root:SetAttribute("Spot", HATCHES[i])
	Motion.go(arm.root, low, high, now, RISE)
	self.lids[i].Transparency = 1
	self.lids[i].Color = hello and K.LIME or K.GREEN
	self.arms[i] = arm
end

function Cheeky:leave(arm, now, quick)
	arm.gone = now + (quick and 0.45 or 0.6)
	Motion.go(arm.root, self:pose(arm.i, true), self:pose(arm.i, false), now, quick and 0.4 or 0.55, quick and 1.5 or 0)
end

function Cheeky:lose(arm, now) -- one coin is gone
	for k = #self.coins, 1, -1 do
		local coin = self.coins[k]
		if not coin.gone then
			coin.gone = true
			Motion.go(coin.root, coin.at, self.room.cf * C(HATCHES[arm.i] + V(0, -2.5, 0)), now, 0.6, 5)
			break
		end
	end
	local left = 0
	for _, c in self.coins do if not c.gone then left += 1 end end
	return left
end

function Cheeky:step(now, players)
	if self.solved then return end
	if #players > 0 and not self.told then
		self.told = true
		self.due = now + 2.2
		self.room.say("Octopus arms want your gold! Run over and tickle them")
	end
	self.goal = math.max(self.goal, GOAL + MORE * (math.max(1, #players) - 1))

	for i, arm in self.arms do
		if arm.gone then
			if now >= arm.gone then
				arm.root:Destroy()
				self.arms[i], self.lids[i].Transparency = nil, 0
			end
			continue
		end
		if now < arm.up then continue end
		local touched = false
		for _, p in players do
			if (p.pos - HATCHES[i]).Magnitude < TICKLE then
				arm.near[p.player] = arm.near[p.player] or now
				touched = touched or not arm.hello or now - arm.near[p.player] > POLITE
			else
				arm.near[p.player] = nil
			end
		end
		if touched and not arm.hello then
			self.got += 1
			self:leave(arm, now, true)
			self.room.say(`Hihihi! {self.got} of {self.goal}`, "tickle")
		elseif touched or now >= arm.grab then
			if arm.hello and not touched then -- it was only being nice
				self:leave(arm, now)
				continue
			end
			self:leave(arm, now)
			local left = self:lose(arm, now)
			if left == 0 then
				for _, other in self.arms do if not other.gone then self:leave(other, now) end end
				self.got, self.due, self.again = 0, now + 3.4, now + 1.6
				self.room.say("All the gold is gone! They bring it back, try again", "bonk")
				return
			end
			self.room.say(arm.hello and `That one only said hello! {left} coins left` or `It got a coin! {left} left`, "bonk")
		end
	end
	if self.again and now >= self.again then
		self.again = nil
		self:pile()
	end

	if self.got >= self.goal then
		self.solved = true
		for _, arm in self.arms do if not arm.gone then self:leave(arm, now) end end
		self.room.say("They give up, you win! Your pearl is by the door")
		self.room.solve(V(0, 0, -15.5))
		task.delay(1, function() for _, arm in self.arms do arm.root:Destroy() end for _, lid in self.lids do lid.Transparency = 0 end end)
		return
	end
	if #players > 0 and now >= self.due and not self.again then
		local k = math.clamp(self.got / self.goal, 0, 1)
		self:pop(now, HOLD_FROM + (HOLD_TO - HOLD_FROM) * k)
		self.due = now + (PAUSE_FROM + (PAUSE_TO - PAUSE_FROM) * k) / (0.4 + 0.6 * #players)
	end
end

return Cheeky
