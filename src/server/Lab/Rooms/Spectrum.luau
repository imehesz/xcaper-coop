-- Room 4: the screen flashes nine colors; paint the nine tiles in the same order.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Palette = require(script.Parent.Parent.Palette)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local NEON = Enum.Material.Neon

local PLAY = V(-15, 0, -17)
local POTS = { V(-20, 0, -5), V(-20, 0, 6), V(-20, 0, 17), V(20, 0, -5), V(20, 0, 6), V(20, 0, 17) }
local STEP, DWELL = 8, 0.5
local SHOW, GAP = 0.8, 0.25 -- seconds per color, and the dark moment between two
local TILE, EDGE, INK, PALE = RGB(46, 62, 94), RGB(122, 167, 255), RGB(12, 18, 36), RGB(200, 215, 245)

local Spectrum = {}
Spectrum.__index = Spectrum

function Spectrum.new(room)
	local self = setmetatable({ room = room, tiles = {}, sequence = {}, brushes = {}, on = {}, onPlay = {} }, Spectrum)
	for i = 1, 9 do self.sequence[i] = room.rng:NextInteger(1, #Palette) end

	-- the screen leans back, so it reads from above; it leaves room for the reset button
	local screen = room.cf * C(19.2, 4.6, -18.5) * A(math.rad(-50), 0, 0)
	Build.part(room.model, V(9.4, 9.6, 0.6), screen * C(0, 0, -0.4), RGB(104, 116, 142))
	self.screen = Build.part(room.model, V(8.4, 8.6, 0.3), screen, INK, nil, { Name = "Screen" })
	self.screenText = Build.text(self.screen, "?", PALE, 14)

	Build.disc(room.model, 7.6, 0.4, room.cf * C(PLAY + V(0, 0.2, 0)), RGB(90, 235, 130), NEON)
	Build.disc(room.model, 6.8, 0.5, room.cf * C(PLAY + V(0, 0.25, 0)), RGB(28, 38, 60))
	Build.text(Build.part(room.model, V(5.6, 2.6, 0.1), room.cf * C(PLAY + V(0, 0.55, 0)) * A(-math.pi / 2, 0, 0), INK, nil, { Transparency = 1, CanCollide = false }), "PLAY", RGB(120, 255, 150), 36)

	for i, pos in POTS do
		local cf = room.cf * C(pos)
		Build.disc(room.model, 7, 0.4, cf * C(0, 0.2, 0), RGB(104, 116, 142))
		Build.disc(room.model, 6, 0.5, cf * C(0, 0.25, 0), Palette[i].color, nil, { Name = "Pot" .. i })
	end
	for i = 1, 9 do
		local pos = V(((i - 1) % 3 - 1) * STEP, 0, (math.floor((i - 1) / 3) - 1) * STEP + 6)
		local cf = room.cf * C(pos)
		Build.part(room.model, V(7.4, 0.2, 7.4), cf * C(0, 0.1, 0), EDGE, NEON, Build.SOFT)
		local base = Build.part(room.model, V(7, 0.3, 7), cf * C(0, 0.15, 0), TILE, nil, { Name = "Tile" .. i })
		local number = Build.text(Build.part(room.model, V(4, 4, 0.1), cf * C(0, 0.32, 0) * A(-math.pi / 2, 0, 0), TILE, nil, { Transparency = 1, CanCollide = false }), tostring(i), PALE, 24)
		self.tiles[i] = { pos = pos, base = base, number = number }
	end
	return self
end

function Spectrum:dropBrush(player)
	local brush = self.brushes[player]
	if not brush then return end
	self.brushes[player] = nil
	if brush.holder then self.room.items:release(brush.holder) end
	brush.root:Destroy()
end

function Spectrum:dip(player, i) -- walk around with a cube of this color
	local brush = self.brushes[player]
	if brush and brush.index == i then return end
	self:dropBrush(player)
	if self.room.items:holding(player) then return end
	local home = self.room.cf * C(0, -12, 0)
	local root = Build.rigid(self.room.model, "Brush", home, function(parent)
		Build.part(parent, V(2.2, 2.2, 2.2), home, Palette[i].color)
	end)
	brush = { root = root, home = home, kind = "Paint", index = i }
	if self.room.items:take(player, brush) then self.brushes[player] = brush else root:Destroy() end
end

function Spectrum:paint(tile, index)
	tile.index = index
	tile.base.Color = Palette[index].color
	tile.number.TextColor3 = INK
	local painted, right = 0, 0
	for i, t in self.tiles do
		if t.index then painted += 1 end
		if t.index == self.sequence[i] then right += 1 end
	end
	if right == 9 then
		self.solved = true
		for player in table.clone(self.brushes) do self:dropBrush(player) end
		self:show(nil)
		self.room.say("Perfect copy! Here is the key")
		self.room.solve(V(0, 0, -11))
	elseif painted == 9 then
		self.room.say(`{right} of 9 are right`)
	else
		self.room.say(`{painted} of 9 painted`)
	end
end

function Spectrum:show(i) -- i = place in the sequence, nil = dark
	if self.showing == i then return end
	self.showing = i
	self.screen.Color = i and Palette[self.sequence[i]].color or INK
	self.screenText.Text = i and tostring(i) or self.solved and "OK!" or self.playAt and "" or "?"
	self.screenText.TextColor3 = i and INK or PALE
end

function Spectrum:step(now, players)
	if self.solved then return end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local onPlay = (p.pos - PLAY).Magnitude < 3.6
		if onPlay and not self.onPlay[p.player] then
			self.playAt = now + 0.4
			self.room.say("Watch the screen!")
		end
		self.onPlay[p.player] = onPlay
		for i, pos in POTS do
			if (p.pos - pos).Magnitude < 3.4 then self:dip(p.player, i) end
		end
		-- stand still for a moment, so running across paints nothing
		local cell
		for i, tile in self.tiles do
			local d = p.pos - tile.pos
			if math.abs(d.X) < 3.2 and math.abs(d.Z) < 3.2 then cell = i end
		end
		local on = self.on[p.player]
		if not on or on.cell ~= cell then
			on = { cell = cell, since = now }
			self.on[p.player] = on
		end
		local brush = self.brushes[p.player]
		if cell and brush and now - on.since >= DWELL and self.tiles[cell].index ~= brush.index then
			self:paint(self.tiles[cell], brush.index)
			if self.solved then return end
		end
	end
	for player in self.on do
		if not seen[player] then self.on[player], self.onPlay[player] = nil, nil end
	end
	for player, brush in table.clone(self.brushes) do
		if not brush.holder then self:dropBrush(player) end -- left the room, or died
	end

	if self.playAt and now >= self.playAt then
		local t = now - self.playAt
		local i = math.floor(t / (SHOW + GAP)) + 1
		if i > 9 then
			self.playAt = nil
			self.showing = 0 -- redraw the "?"
			self:show(nil)
			self.room.say("Your turn!")
		else
			self:show(t % (SHOW + GAP) < SHOW and i or nil)
		end
	end
end

return Spectrum
