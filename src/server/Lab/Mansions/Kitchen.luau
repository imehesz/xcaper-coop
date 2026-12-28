-- Mansion room 2: find the four ingredients of the secret potion. The recipe book remembers every try.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON = Enum.Material.Neon
local QUIET = { CanCollide = false, CastShadow = false }

local MANY, NEED = 8, 4 -- ingredients, and how many of them are in the potion
local POT = V(0, 0, -5)
local REACH = 6.6 -- how close you throw from
local BREW = 1.1 -- seconds of bubbling before the answer
local LINES = 8 -- tries that fit in the book
local WOOD, OAK, DARK, IRON = RGB(76, 54, 62), RGB(122, 84, 76), RGB(42, 28, 44), RGB(62, 58, 78)
local PAGE, INK, GREEN, GOLD = RGB(200, 160, 112), RGB(150, 112, 80), RGB(70, 210, 90), RGB(226, 168, 64)

local Kitchen = {}
Kitchen.__index = Kitchen

-- Something to draw with: everything is measured from cf and grows with s.
local function pen(p, cf, s)
	return {
		ball = function(size, at, color) return Build.blob(p, size * s, cf * C(at * s), color, nil, QUIET) end,
		box = function(size, at, color, turn) return part(p, size * s, cf * C(at * s) * (turn or C()), color, nil, QUIET) end,
		disc = function(dia, h, at, color, turn) return Build.disc(p, dia * s, h * s, cf * C(at * s) * (turn or C()), color, nil, QUIET) end,
	}
end

-- The eight ingredients, each about 3 studs high at size 1. cf: the middle.
local DRAW = {
	function(p, cf, s) -- toadstool
		local d = pen(p, cf, s)
		d.disc(1.2, 1.8, V(0, -0.6, 0), RGB(250, 238, 214))
		d.ball(V(3.2, 2, 3.2), V(0, 0.5, 0), RGB(226, 44, 52))
		for _, at in { V(0, 1.4, 0.4), V(1, 1, 0.7), V(-1, 1, 0.6), V(0.1, 0.8, 1.35), V(0.6, 1.2, -0.8), V(-0.7, 1.2, -0.7) } do d.ball(V(0.6, 0.4, 0.6), at, RGB(255, 250, 240)) end
	end,
	function(p, cf, s) -- eyeball, looking up at the camera
		local d = pen(p, cf, s)
		d.ball(V(2.8, 2.8, 2.8), V(0, 0, 0), RGB(250, 246, 240))
		d.ball(V(1.7, 1.7, 1.7), V(0, 0.52, 0.42), RGB(60, 170, 220))
		d.ball(V(1, 1, 1), V(0, 0.86, 0.68), RGB(18, 14, 26))
		d.ball(V(0.36, 0.36, 0.36), V(-0.3, 1.32, 0.86), RGB(255, 255, 255))
	end,
	function(p, cf, s) -- pumpkin
		local d = pen(p, cf, s)
		for i = 0, 5 do
			local a = i * math.pi / 3
			d.ball(V(1.7, 2.3, 1.7), V(math.sin(a) * 0.8, -0.2, math.cos(a) * 0.8), i % 2 == 0 and RGB(255, 134, 34) or RGB(232, 108, 22))
		end
		d.disc(0.5, 1.1, V(0.1, 1.2, 0), RGB(74, 128, 52), A(0, 0, rad(-14)))
	end,
	function(p, cf, s) -- bone
		local d, turn = pen(p, cf, s), A(0, 0, rad(38))
		d.box(V(2.5, 0.75, 0.75), V(0, 0, 0), RGB(255, 250, 234), turn)
		for _, e in { V(1.35, 0.42, 0), V(1.35, -0.42, 0), V(-1.35, 0.42, 0), V(-1.35, -0.42, 0) } do d.ball(V(1.1, 1.1, 1.1), turn * e, RGB(255, 250, 234)) end
	end,
	function(p, cf, s) -- a bottle of something purple
		local d = pen(p, cf, s)
		d.ball(V(2.5, 2.3, 2.5), V(0, -0.4, 0), RGB(160, 70, 230))
		d.disc(0.95, 1.2, V(0, 0.9, 0), RGB(196, 130, 246))
		d.disc(1.2, 0.3, V(0, 1.3, 0), RGB(222, 180, 255))
		d.disc(0.75, 0.6, V(0, 1.6, 0), RGB(168, 112, 66))
		d.ball(V(0.6, 0.8, 0.4), V(-0.55, 0.1, 0.95), RGB(236, 214, 255))
	end,
	function(p, cf, s) -- frog
		local d, skin = pen(p, cf, s), RGB(92, 200, 60)
		d.ball(V(2.7, 1.9, 2.6), V(0, -0.4, 0), skin)
		for _, x in { -1, 1 } do
			d.ball(V(1.1, 1.1, 1.1), V(x * 0.7, 0.6, 0.5), skin)
			d.ball(V(0.75, 0.75, 0.5), V(x * 0.7, 0.78, 0.85), RGB(255, 252, 230))
			d.ball(V(0.36, 0.42, 0.3), V(x * 0.7, 0.86, 1.06), RGB(18, 20, 18))
			d.ball(V(0.9, 0.7, 1.7), V(x * 1.35, -0.8, 0.2), RGB(70, 166, 46))
		end
	end,
	function(p, cf, s) -- spider
		local d, fur = pen(p, cf, s), RGB(54, 40, 72)
		d.ball(V(1.9, 1.6, 1.9), V(0, 0, -0.4), fur)
		d.ball(V(1.3, 1.2, 1.2), V(0, 0, 0.8), fur)
		for _, x in { -1, 1 } do
			d.ball(V(0.42, 0.42, 0.42), V(x * 0.3, 0.36, 1.26), RGB(255, 70, 70))
			for i = 0, 3 do
				local turn = A(0, x * rad(-42 + i * 28), 0)
				d.box(V(1.5, 0.24, 0.24), turn * V(x * 1.3, 0.3, 0), fur, turn * A(0, 0, x * rad(24)))
				d.box(V(0.24, 1.4, 0.24), turn * V(x * 2, -0.1, 0), fur, turn * A(0, 0, x * rad(14)))
			end
		end
	end,
	function(p, cf, s) Props.face(p, "Cheese", 1.9 * s, cf * C(0, -0.2 * s, 0) * A(0, rad(20), 0), { CastShadow = false }) end,
}

-- The recipe: true for the ingredients that belong in the potion.
function Kitchen.recipe(rng)
	local order, set = {}, {}
	for i = 1, MANY do order[i] = i end
	rng:Shuffle(order)
	for i = 1, NEED do set[order[i]] = true end
	return set
end

function Kitchen.count(recipe, load)
	local right = 0
	for _, thing in load do if recipe[thing.n] then right += 1 end end
	return right
end

local function shelf(m, cf, rng) -- jars on the wall. +Z into the room
	part(m, V(9, 0.4, 1.8), cf, OAK, nil, QUIET)
	for i = 0, 4 do
		local h, color = rng:NextNumber(1, 1.7), Color3.fromHSV(rng:NextNumber(), 0.55, 0.75)
		Build.disc(m, 1.2, h, cf * C(-3.4 + i * 1.7, 0.2 + h / 2, 0.1), color, nil, QUIET)
		Build.disc(m, 0.9, 0.35, cf * C(-3.4 + i * 1.7, 0.35 + h, 0.1), RGB(168, 112, 66), nil, QUIET)
	end
end

function Kitchen.new(room)
	local self = setmetatable({ room = room, things = {}, load = {}, guard = {}, lines = {} }, Kitchen)
	local m, rng = room.model, room.rng
	self.recipe = Kitchen.recipe(rng)
	local list = {}
	for n in self.recipe do table.insert(list, n) end
	m:SetAttribute("Recipe", table.concat(list, ",")) -- for the test bot

	-- stone floor, fire and the cauldron
	local pot = room.cf * C(POT)
	Build.disc(m, 17, 0.1, pot * C(0, 0.07, 0), RGB(66, 58, 78), nil, Build.SOFT)
	for i = 1, 12 do part(m, V(3, 0.12, 2.4), pot * A(0, i * math.pi / 6, 0) * C(0, 0.09, 6.6), RGB(104, 94, 116):Lerp(RGB(84, 76, 98), i % 3 / 2), nil, Build.SOFT) end
	for i = 1, 7 do
		local at = pot * A(0, i * math.pi * 2 / 7, 0)
		Build.disc(m, 0.8, 3.4, at * C(0, 0.5, 3.2) * A(rad(80), 0, 0), RGB(96, 62, 46), nil, QUIET)
		Build.blob(m, V(1.1, 1.9, 1.1), at * C(0, 0.9, 3.7), RGB(255, 130, 40), NEON, { Name = "Flame", Transparency = 0.25, CanCollide = false, CastShadow = false })
	end
	Build.blob(m, V(8.6, 6.4, 8.6), pot * C(0, 3.5, 0), IRON, nil, QUIET)
	Build.disc(m, 8.2, 1, pot * C(0, 5.4, 0), RGB(84, 78, 104), nil, QUIET)
	self.soup = Build.disc(m, 7.1, 1.04, pot * C(0, 5.45, 0), RGB(66, 176, 84), nil, QUIET)
	for i, at in { V(-1.6, 6, 1), V(1.7, 6, 0.6), V(0.2, 6, -1.7), V(0.5, 6, 2.1), V(-2.2, 6, -0.9) } do Build.blob(m, V(1, 0.7, 1) * (0.7 + i % 3 * 0.35), pot * C(at), RGB(130, 226, 130), nil, QUIET) end
	for _, s in { -1, 1 } do Build.blob(m, V(0.9, 1.8, 1.8), pot * C(s * 4.4, 4.2, 0), RGB(84, 78, 104), nil, QUIET) end
	Build.disc(m, 8.4, 16, pot * C(0, 8, 0), IRON, nil, { Transparency = 1 }) -- people stay out
	local glow = part(m, V(5, 0.4, 5), pot * C(0, 6, 0), GREEN, nil, Build.GHOST)
	Build.light(glow, RGB(110, 255, 130), 22, 0.9)
	Build.light(part(m, V(1, 1, 1), pot * C(0, 1.4, 5), GOLD, nil, Build.GHOST), RGB(255, 150, 70), 12, 0.8)
	local steam = Instance.new("ParticleEmitter")
	steam.Texture, steam.Color, steam.LightInfluence = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(RGB(130, 230, 140)), 0.4
	steam.Rate, steam.Lifetime, steam.Speed, steam.SpreadAngle = 6, NumberRange.new(1.6, 2.6), NumberRange.new(1.5, 3), Vector2.new(14, 14)
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.6) })
	steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
	steam.Parent = glow
	self.steam = steam

	for _, x in { -18.5, 18.5 } do
		for _, y in { 7, 10.6 } do shelf(m, room.cf * C(x, y, -23.8), rng) end
	end

	-- the ingredients on their little tables, four on each side
	local places = {}
	for i = 1, MANY do places[i] = i end
	rng:Shuffle(places)
	for n, place in places do
		local spot = V(place <= 4 and -21 or 21, 0, -11 + (place - 1) % 4 * 7.6)
		local foot = room.cf * C(spot)
		Build.disc(m, 1.4, 1.4, foot * C(0, 0.7, 0), WOOD)
		Build.disc(m, 4.6, 0.5, foot * C(0, 1.6, 0), OAK)
		Build.disc(m, 3.9, 0.1, foot * C(0, 1.88, 0), PAGE, nil, QUIET)
		local home = foot * C(0, 3.5, 0)
		local root = Build.rigid(m, "Ingredient" .. n, home, function(p) DRAW[n](p, home, 1.15) end)
		self.things[n] = { root = root, home = home, kind = "Ingredient", spot = spot, n = n }
	end

	-- the recipe book on the floor
	local book = room.cf * C(0, 0, 13)
	part(m, V(34, 0.3, 15), book * C(0, 0.16, 0), RGB(120, 40, 62), nil, Build.SOFT)
	for _, s in { -1, 1 } do
		part(m, V(16, 0.3, 14), book * C(s * 8.15, 0.24, 0), PAGE, nil, Build.SOFT)
		for i = 1, 3 do part(m, V(14.6, 0.04, 0.12), book * C(s * 8.15, 0.41, -6.6 + i * 3.3), INK, nil, Build.SOFT) end
		for i = 0, 3 do for k = 0, 3 do Build.disc(m, 1.25, 0.04, book * self:cell(s, i, 5 + k) * C(0, 0.41, 0), INK, nil, Build.SOFT) end end
	end
	part(m, V(0.5, 0.36, 14.4), book * C(0, 0.26, 0), RGB(96, 30, 50), nil, Build.SOFT)
	self.book = book
	return self
end

-- Where things go in the book: cells 1 to 4 are ingredients, 5 to 8 the bubbles.
function Kitchen:cell(side, line, k)
	local x = k <= 4 and -5.9 + (k - 1) * 2.9 or 5.4 + (k - 5) % 2 * 1.45
	local z = k <= 4 and 0 or ((k - 5) // 2 - 0.5) * 1.45
	return C(side * 8.15 + x, 0, -4.95 + line * 3.3 + z)
end

function Kitchen:place(i) -- line i of the book
	return i <= LINES / 2 and -1 or 1, (i - 1) % (LINES / 2)
end

function Kitchen:write(k, draw) -- draw into cell k of the line of this try
	local i = #self.lines
	local side, line = self:place(i)
	draw(self.lines[i], self.book * self:cell(side, line, k))
end

function Kitchen:newLine()
	if #self.lines == LINES then -- the book is full: the oldest try goes, the rest move up
		table.remove(self.lines, 1):Destroy()
		for i, line in self.lines do
			local was, wasLine = self:place(i + 1)
			local side, at = self:place(i)
			local move = self:cell(side, at, 1).Position - self:cell(was, wasLine, 1).Position
			line:PivotTo(line:GetPivot() * C(move))
		end
	end
	local line = Build.model(self.room.model, "Try")
	line.WorldPivot = self.book
	table.insert(self.lines, line)
end

function Kitchen:throw(player, thing, now)
	self.room.items:release(player, thing.root.CFrame)
	if #self.load == 0 then self:newLine() end
	table.insert(self.load, thing)
	local pot = self.room.cf * C(POT)
	local up = TweenService:Create(thing.root, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { CFrame = pot * C(0, 9, 0) })
	up:Play()
	up.Completed:Once(function()
		if table.find(self.load, thing) then TweenService:Create(thing.root, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = pot * C(0, 3.2, 0) }):Play() end
	end)
	self:write(#self.load, function(m, cf) DRAW[thing.n](m, cf * C(0, 1.1, 0) * A(rad(-42), 0, 0), 0.8) end)
	if #self.load < NEED then
		self.room.say(`{#self.load} of {NEED} are in the pot`, "splash")
	else
		self.room.say("Bubble, bubble...", "splash")
		self.answerAt, self.steam.Rate = now + BREW, 40
	end
end

function Kitchen:answer()
	local right = Kitchen.count(self.recipe, self.load)
	for k = 1, NEED do
		if k <= right then
			self:write(NEED + k, function(m, cf)
				Build.blob(m, V(1.35, 1.1, 1.35), cf * C(0, 0.6, 0), GREEN, nil, QUIET)
				Build.blob(m, V(0.4, 0.3, 0.4), cf * C(-0.25, 1.1, 0.1), RGB(220, 255, 220), nil, QUIET)
			end)
		end
	end
	self.answerAt, self.steam.Rate = nil, 6
	if right == NEED then
		self.solved = true
		self.soup.Color = GOLD
		for _, thing in self.things do if thing.holder then self.room.items:release(thing.holder) end end -- you need your hands for the ghost
		self.room.say("The potion is perfect! A ghost jumped out")
		self.room.solve(V(0, 0, -14.5))
		return
	end
	for _, thing in self.load do thing.root.CFrame = thing.home end
	table.clear(self.load)
	self.room.say(right == 0 and "None of those belong in the potion!" or `{right} of those {right == 1 and "is" or "are"} right. Try others!`, right == 0 and "bonk" or nil)
end

function Kitchen:step(now, players)
	if self.solved then return end
	if self.answerAt then
		if now >= self.answerAt then self:answer() end
		return
	end
	local items, seen = self.room.items, {}
	for _, p in players do
		seen[p.player] = true
		-- after picking up or putting back you have to step away first, or it would jump back and forth
		local guard = self.guard[p.player]
		if guard then
			if (p.pos - guard).Magnitude < 5 then continue end
			self.guard[p.player] = nil
		end
		local held = items:holding(p.player)
		if held and held.kind == "Ingredient" then
			if (p.pos - POT).Magnitude < REACH then
				self:throw(p.player, held, now)
				if self.answerAt then return end
			elseif (p.pos - held.spot).Magnitude < 3.6 then -- changed your mind
				items:release(p.player)
				self.guard[p.player] = held.spot
			end
		elseif not held then
			for _, thing in self.things do
				if not thing.holder and not table.find(self.load, thing) and (p.pos - thing.spot).Magnitude < 3.6 and items:take(p.player, thing) then
					self.guard[p.player] = thing.spot
					break
				end
			end
		end
	end
	for player in self.guard do
		if not seen[player] then self.guard[player] = nil end
	end
end

return Kitchen
