-- Tomb room 3: red light, green light. Fetch the ankh from the mummy's feet; do not move while its eyes are open.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Props = require(script.Parent.Parent.Props)
local Tomb = require(script.Parent.Parent.Tomb)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON = Enum.Material.Neon

local SLEEP, PEEK, LOOK = { 2.4, 4.4 }, 0.8, { 1.7, 2.7 } -- seconds
local GRACE = 0.45 -- time to come to a stop after the eyes open
local WIGGLE = 1.4 -- studs you may still slide
local SEAT, GOAL = V(-16, 0, -14), V(-16, 0, -4.5)
local TALL = 10
local WALLS = { -- x, z from, x, z to
	{ -7, -21, -7, 13 },
	{ -7, -6, 14, -6 },
}
local STONE, GREEN, AMBER = RGB(176, 144, 112), RGB(90, 255, 80), RGB(255, 190, 60)
local RED = RGB(255, 60, 50) -- danger; the safe floor is green

local Mummy = {}
Mummy.__index = Mummy

local function between(rng, range) return rng:NextNumber(range[1], range[2]) end
local function safe(pos) return pos.X > -7 and pos.Z < -6 end -- in front of the door

local function stump(m, cf, h) -- a broken column
	Build.disc(m, 5, 0.8, cf * C(0, 0.4, 0), RGB(150, 128, 110))
	Build.disc(m, 3.9, h, cf * C(0, h / 2, 0), RGB(224, 200, 164))
	Build.disc(m, 4.2, 0.6, cf * C(0, 1.3, 0), RGB(244, 184, 52))
	Build.disc(m, 3.7, 0.9, cf * C(0.2, h, 0) * A(0.16, 0, 0.12), RGB(206, 178, 140))
end

function Mummy.new(room)
	local self = setmetatable({ room = room, frozen = {}, state = "sleep", till = 0 }, Mummy)
	local m, rng = room.model, room.rng

	for _, w in WALLS do -- low walls with something invisible on top: no jumping over
		local a, b = V(w[1], 0, w[2]), V(w[3], 0, w[4])
		local long, along = (b - a).Magnitude, CFrame.lookAt(a, b)
		local n = math.round(long / 4.2)
		for i = 1, n do
			local block = room.cf * along * C(0, 0, -(i - 0.5) * long / n)
			part(m, V(1.8, rng:NextNumber(3.4, 4.2), long / n - 0.15), block * C(0, 1.8, 0), STONE:Lerp(RGB(206, 170, 128), rng:NextNumber()))
		end
		part(m, V(1.6, 18, long), room.cf * along * C(0, 9, -long / 2), STONE, nil, { Transparency = 1 })
	end
	part(m, V(1.6, 18, 4), room.cf * C(-7, 9, -23), STONE, nil, { Transparency = 1 }) -- beside the help button
	part(m, V(31, 0.1, 18.4), room.cf * C(9.1, 0.06, -15.8), RGB(96, 170, 120), nil, Build.SOFT) -- safe here

	stump(m, room.cf * C(17, 0, 3), 5.4)
	stump(m, room.cf * C(1, 0, 13), 3.6)
	Tomb.pot(m, room.cf * C(8, 0, 6.5), 4.6, RGB(190, 98, 62))
	Tomb.pot(m, room.cf * C(11, 0, 19), 5, RGB(214, 130, 74))
	Tomb.pot(m, room.cf * C(-21.5, 0, 9), 4.4, RGB(166, 82, 58))
	Tomb.heap(m, room.cf * C(21, 0, 21), 10, 9, 3)
	Tomb.heap(m, room.cf * C(-22, 0, 22), 9, 9, 3)

	-- the mummy
	local seat = room.cf * C(SEAT)
	part(m, V(10, 0.8, 11), seat * C(0, 0.4, 0.6), RGB(150, 128, 110))
	self.home = seat * C(0, 0.8, 0)
	self.body = Build.rigid(m, "Mummy", self.home, function(p)
		Props.face(p, "Mummy", TALL, p.CFrame * C(0, TALL / 2, 0))
		for _, s in { -1, 1 } do
			local eye = Build.blob(p, V(1, 1, 0.6), p.CFrame * C(s * 0.8, TALL * 0.875, 2.1), GREEN, NEON, { Name = "Eye", Transparency = 1, CastShadow = false })
			Build.blob(p, V(0.4, 0.5, 0.3), eye.CFrame * C(0, 0, 0.3), RGB(10, 40, 10), nil, { Name = "Pupil", Transparency = 1, CastShadow = false })
		end
	end)
	part(m, V(8, 14, 8), seat * C(0, 7, -0.5), STONE, nil, { Transparency = 1 })
	self.light = Build.light(part(m, V(1, 1, 1), seat * C(0, 9, 8), RED, nil, Build.GHOST), RED, 0, 1.2)
	-- the floor it watches glows while it looks
	self.floor = {
		part(m, V(18, 0.1, 50), room.cf * C(-16, 0.1, 0), GREEN, NEON, { Transparency = 1, CanCollide = false, CastShadow = false }),
		part(m, V(32, 0.1, 31), room.cf * C(9, 0.1, 9.5), GREEN, NEON, { Transparency = 1, CanCollide = false, CastShadow = false }),
	}
	local sign = Instance.new("BillboardGui")
	sign.Size, sign.StudsOffsetWorldSpace, sign.LightInfluence, sign.MaxDistance = UDim2.fromScale(9, 4), V(6.5, 1, 2), 0, 300
	local words = Instance.new("TextLabel")
	words.Size, words.BackgroundTransparency, words.TextScaled = UDim2.fromScale(1, 1), 1, true
	words.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	local line = Instance.new("UIStroke")
	line.Thickness, line.Color, line.Parent = 3, RGB(40, 24, 30), words
	words.Parent = sign
	sign.Parent = part(m, V(1, 1, 1), seat * C(0, TALL - 1, 3), GREEN, nil, Build.GHOST)
	self.words = words

	Build.disc(m, 5, 0.7, room.cf * C(GOAL + V(0, 0.35, 0)), RGB(22, 128, 134), nil, Build.SOFT)
	Build.disc(m, 4.4, 0.8, room.cf * C(GOAL + V(0, 0.4, 0)), RGB(214, 178, 132), nil, Build.SOFT)
	self.key = room.solve(GOAL)
	self:show("sleep")
	return self
end

function Mummy:show(state)
	self.state = state
	local peek, look = state == "peek", state == "look"
	for _, p in self.body:GetChildren() do
		if p.Name == "Eye" then
			p.Transparency = (look or peek) and 0 or 1
			p.Color = look and GREEN or AMBER
			p.Mesh.Scale = V(1, look and 1 or 0.35, 1)
		elseif p.Name == "Pupil" then
			p.Transparency = look and 0 or 1
		end
	end
	for _, p in self.floor do
		p.Color = look and RED or AMBER
		p.Transparency = look and 0.72 or peek and 0.88 or 1
	end
	self.light.Range = look and 40 or 0
	self.words.Text = look and "!" or peek and "Hmm?" or "Z z z"
	self.words.TextColor3 = look and RED or peek and AMBER or RGB(235, 240, 255)
	TweenService:Create(self.body, TweenInfo.new(look and 0.2 or 0.6, Enum.EasingStyle.Quad), { CFrame = self.home * A(rad(look and -13 or peek and -4 or 0), 0, 0) }):Play() -- leans back to look up at the camera
end

function Mummy:step(now, players)
	-- once the ankh is out of the room it sleeps for good
	local out = not self.key.root:IsDescendantOf(workspace) or self.key.root.Name ~= "Key"
	if self.key.holder then
		out = true
		for _, p in players do if p.player == self.key.holder then out = false end end
	end
	if #players == 0 or out then
		if self.state ~= "sleep" then self:show("sleep") end
		self.till = now + SLEEP[1]
		return
	end
	if now >= self.till then
		table.clear(self.frozen)
		if self.state == "sleep" then
			self.till = now + PEEK
			self:show("peek")
		elseif self.state == "peek" then
			self.till, self.since = now + between(self.room.rng, LOOK), now
			self:show("look")
		else
			self.till = now + between(self.room.rng, SLEEP)
			self:show("sleep")
		end
	end
	if self.state ~= "look" or now < self.since + GRACE then return end
	for _, p in players do
		local at = self.frozen[p.player]
		if not at then
			self.frozen[p.player] = p.pos
		elseif (p.pos - at).Magnitude > WIGGLE and not safe(p.pos) then
			self.frozen[p.player] = nil
			self.room.say(self.room.items:release(p.player) and `It saw {p.player.DisplayName} move! The ankh went back` or `It saw {p.player.DisplayName} move!`, "bad")
			self.room.back(p.player)
		end
	end
end

return Mummy
