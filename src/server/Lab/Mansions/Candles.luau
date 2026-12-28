-- Mansion room 9: carry a flame to every candle. When the wind blows, only the floor behind the furniture is safe.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Mansion = require(script.Parent.Parent.Mansion)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local CALM, WARN, BLOW = { 2.6, 3.8 }, 1.3, 1.5 -- seconds without wind, with fluttering curtains, and with wind
local TABLE = V(0, 0, -10.5) -- the flames to take
local THICK, DEEP, SAFE = 1.7, 3.2, 6 -- furniture: half as wide and half as deep, and how far its shelter reaches
local BLOCKS = { V(-11.5, 0, -3), V(11.5, 0, -3), V(0, 0, 3), V(-13, 0, 9), V(13, 0, 9), V(0, 0, 16) }
local CANDLES = { V(-21, 0, -9), V(21, 0, -9), V(-21, 0, 3), V(21, 0, 3), V(-6.5, 0, 9.5), V(6.5, 0, 9.5), V(-21, 0, 17), V(21, 0, 17) }
local FLAMES = 4 -- one per player
local WOOD, OAK, GOLD, WINE, CREAM, FIRE, AIR = RGB(76, 54, 62), RGB(122, 84, 76), RGB(226, 168, 64), RGB(122, 34, 64), RGB(250, 232, 200), RGB(255, 186, 110), RGB(120, 170, 220)

local Candles = {}
Candles.__index = Candles

-- wind: 1 = it blows to the right, -1 = to the left. Furniture keeps the wind off the floor on its other side.
function Candles.sheltered(pos, wind)
	for _, block in BLOCKS do
		local d = (pos.X - block.X) * wind
		if d > -THICK and d < THICK + SAFE and math.abs(pos.Z - block.Z) < DEEP + 0.4 then return true end
	end
	return false
end

local DRAW = { -- big things to hide behind, long along Z. cf: on the floor
	function(m, cf) -- bookcase
		part(m, V(THICK * 2, 5, DEEP * 2), cf * C(0, 2.5, 0), WOOD)
		part(m, V(THICK * 2 + 0.5, 0.5, DEEP * 2 + 0.5), cf * C(0, 5, 0), OAK)
		for i = 0, 8 do part(m, V(2.2, 0.8 + i % 3 * 0.25, 0.55), cf * C(0, 5.6 + i % 3 * 0.1, -2.6 + i * 0.64), ({ RGB(170, 52, 62), RGB(52, 120, 128), RGB(196, 128, 56), RGB(94, 74, 150) })[i % 4 + 1], nil, QUIET) end
	end,
	function(m, cf) -- sofa
		part(m, V(THICK * 2, 2, DEEP * 2), cf * C(0, 1, 0), WINE)
		part(m, V(1.2, 4.4, DEEP * 2), cf * C(-1.1, 2.2, 0), RGB(150, 44, 76))
		for _, z in { -1, 1 } do
			part(m, V(THICK * 2, 3, 1), cf * C(0, 1.6, z * (DEEP - 0.5)), RGB(150, 44, 76))
			part(m, V(1.9, 0.6, 2), cf * C(0.5, 2.3, z * 1.15), RGB(176, 62, 92), nil, QUIET)
		end
	end,
	function(m, cf) -- piano
		part(m, V(THICK * 2, 4.6, DEEP * 2), cf * C(0, 2.3, 0), RGB(44, 36, 52))
		part(m, V(2, 0.5, DEEP * 2 - 0.4), cf * C(1.6, 2.6, 0), RGB(248, 244, 236), nil, QUIET)
		for i = 0, 8 do part(m, V(1.1, 0.3, 0.3), cf * C(1.3, 2.95, -2.6 + i * 0.65), RGB(24, 20, 30), nil, QUIET) end
		part(m, V(THICK * 2 + 0.4, 0.3, DEEP * 2 + 0.4), cf * C(0, 4.7, 0), GOLD, nil, QUIET)
	end,
}

function Candles.new(room)
	local self = setmetatable({ room = room, flames = {}, candles = {}, lit = 0, state = "calm", wind = 1, safe = { [1] = {}, [-1] = {} }, curtains = {}, gusts = {} }, Candles)
	local m, rng = room.model, room.rng

	for i, at in BLOCKS do
		local cf = room.cf * C(at)
		DRAW[(i - 1) % #DRAW + 1](m, cf)
		part(m, V(THICK * 2, 18, DEEP * 2), cf * C(0, 9, 0), WOOD, nil, { Transparency = 1 })
		for _, wind in { -1, 1 } do -- shows up when the wind is coming
			table.insert(self.safe[wind], part(m, V(SAFE, 0.08, DEEP * 2), cf * C(wind * (THICK + SAFE / 2), 0.12, 0), AIR, nil, { CanCollide = false, CastShadow = false, Transparency = 1 }))
		end
	end

	-- the table with the burning candles
	local stand = room.cf * C(TABLE)
	Build.disc(m, 1.4, 1.8, stand * C(0, 0.9, 0), WOOD)
	Build.disc(m, 5, 0.5, stand * C(0, 2, 0), OAK)
	Build.disc(m, 4.2, 0.1, stand * C(0, 2.3, 0), WINE, nil, QUIET)
	Build.light(part(m, V(1, 1, 1), stand * C(0, 5, 0), FIRE, nil, Build.GHOST), FIRE, 16, 0.9)
	for i = 1, FLAMES do
		local home = stand * A(0, i * math.pi / 2, 0) * C(1.2, 3.1, 0)
		local root = Build.rigid(m, "Fire" .. i, home, function(p)
			Build.disc(p, 1.7, 0.3, home * C(0, -0.7, 0), GOLD)
			Mansion.candle(p, home * C(0, -0.6, 0), 1.5, 0.85)
			Build.light(p, FIRE, 12, 0.7)
		end)
		self.flames[i] = { root = root, home = home, kind = "Flame" }
	end

	for i, at in CANDLES do
		local cf = room.cf * C(at)
		Build.disc(m, 3, 0.4, cf * C(0, 0.2, 0), GOLD, nil, Build.SOFT)
		Build.disc(m, 0.6, 3, cf * C(0, 1.8, 0), GOLD, nil, Build.SOFT)
		Build.disc(m, 2.4, 0.4, cf * C(0, 3.2, 0), GOLD, nil, Build.SOFT)
		Build.disc(m, 1.5, 2.2, cf * C(0, 4.4, 0), CREAM, nil, QUIET)
		part(m, V(0.14, 0.5, 0.14), cf * C(0, 5.7, 0), RGB(40, 30, 40), nil, QUIET)
		self.candles[i] = { pos = at, top = cf * C(0, 5.5, 0) }
	end

	for _, s in { -1, 1 } do -- curtains beside the windows, and the wind itself
		local side = room.cf * C(s * Mansion.ROOM / 2, 0, 0) * A(0, rad(-s * 90), 0) -- +Z into the room
		self.curtains[s] = {}
		for _, x in { -14, 14 } do
			part(m, V(9.5, 0.3, 0.3), side * C(x, 13.6, 1), GOLD, nil, QUIET)
			for _, e in { -1, 1 } do
				local hook = side * C(x + e * 3.4, 13.5, 0.9)
				local cloth = Build.rigid(m, "Curtain", hook, function(p)
					for k = 0, 2 do part(p, V(0.85, 8.4, 0.4), hook * C((k - 1) * 0.8, -4.2, k % 2 * 0.2), k % 2 == 0 and WINE or RGB(150, 48, 80)) end
				end)
				table.insert(self.curtains[s], { root = cloth, home = hook })
			end
		end
		local mouth = part(m, V(46, 5, 0.4), side * C(0, 4, 1), AIR, nil, Build.GHOST)
		local gust = Instance.new("ParticleEmitter")
		gust.Texture, gust.Color, gust.LightInfluence, gust.LightEmission = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(RGB(200, 220, 255)), 0, 0.3
		gust.EmissionDirection, gust.Rate, gust.Speed, gust.Lifetime = Enum.NormalId.Back, 70, NumberRange.new(44, 58), NumberRange.new(0.8, 1)
		gust.SpreadAngle, gust.Rotation, gust.Enabled = Vector2.new(3, 3), NumberRange.new(0, 360), false
		gust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3) })
		gust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.62), NumberSequenceKeypoint.new(1, 1) })
		gust.Parent = mouth
		self.gusts[-s] = gust -- from the left wall it blows to the right
	end
	self.calm = function() return rng:NextNumber(CALM[1], CALM[2]) end
	m:SetAttribute("State", "calm")
	return self
end

function Candles:show(state)
	self.state = state
	self.room.model:SetAttribute("State", state) -- for the test bot
	self.room.model:SetAttribute("Wind", self.wind)
	local wind = self.wind
	for _, p in self.safe[wind] do p.Transparency = state == "calm" and 1 or 0.45 end
	self.gusts[wind].Enabled = state == "blow"
	for _, curtain in self.curtains[-wind] do -- they flutter first, then stand straight out
		local out = state == "blow" and 62 or state == "warn" and 24 or 0
		TweenService:Create(curtain.root, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = curtain.home * A(rad(-out), 0, 0) }):Play()
	end
end

function Candles:light(i, player)
	local candle = self.candles[i]
	candle.lit = true
	self.lit += 1
	Mansion.flame(self.room.model, candle.top, 1.9)
	Build.light(part(self.room.model, V(1, 1, 1), candle.top * C(0, 1, 0), FIRE, nil, Build.GHOST), FIRE, 15, 0.8)
	if self.lit < #CANDLES then
		self.room.say(`{self.lit} of {#CANDLES} candles are burning`)
		return
	end
	self.solved = true
	if self.state ~= "calm" then self:show("calm") end
	for _, flame in self.flames do if flame.holder then self.room.items:release(flame.holder) end end -- you need your hands for the ghost
	self.room.say("All candles are burning! Your ghost is by the door")
	self.room.solve(V(0, 0, -17))
end

function Candles:step(now, players)
	if self.solved then return end
	if #players == 0 then -- nobody here, no wind
		if self.state ~= "calm" then self:show("calm") end
		self.till = nil
		return
	end
	self.till = self.till or now + self.calm()
	if now >= self.till then
		if self.state == "calm" then
			self.wind = self.room.rng:NextInteger(0, 1) == 0 and -1 or 1
			self.till = now + WARN
			self:show("warn")
			self.room.say(`Wind from the {self.wind == 1 and "left" or "right"}! Hide on the blue floor!`, "tick")
		elseif self.state == "warn" then
			self.till = now + BLOW
			self:show("blow")
		else
			self.till = now + self.calm()
			self:show("calm")
			self.room.say("Go, go, go!", "tick")
		end
	end

	local items = self.room.items
	for _, p in players do
		local held = items:holding(p.player)
		if not held then
			if (p.pos - TABLE).Magnitude < 4.6 then
				for _, flame in self.flames do if not flame.holder and items:take(p.player, flame) then break end end
			end
		elseif held.kind == "Flame" then
			if self.state == "blow" and not Candles.sheltered(p.pos, self.wind) and (p.pos - TABLE).Magnitude > 5 then
				items:release(p.player)
				self.room.say(`The wind blew out {p.player.DisplayName}'s candle! Get a new flame`, "bad")
				continue
			end
			for i, candle in self.candles do
				if not candle.lit and (p.pos - candle.pos).Magnitude < 4.4 then
					self:light(i, p.player)
					if self.solved then return end
				end
			end
		end
	end
end

return Candles
