-- Tomb room 7: a sliding picture. Stand on a piece beside the gap and it slides over.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Slides = require(script.Parent.Parent.Slides)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON = Enum.Material.Neon

local CELL = 340 -- one of the 3x3 pieces in pixels
local PICTURES = { -- each run gets one of them. Image ids and what to say at the end
	{ 105429878625521, "What a handsome cat!" },
	{ 88719992947700, "Sweet dreams, mummy!" },
	{ 125868941401636, "Ahoy, captain cat!" },
	{ 93363896230445, "What a cool camel!" },
	{ 78584322583477, "What a strong scarab!" },
	{ 127346819688116, "What a smile!" },
	{ 71570935237766, "All hail the crocodile king!" },
	{ 76022233971956, "What a beautiful night!" },
	{ 98083109043865, "What a party!" },
	{ 118244448865238, "What a ride!" },
}
local MOVES = 10 -- slides it takes at least
local STEP, MID, SIZE = 12.2, 5.4, 11.8
local DWELL, INNER = 0.4, 3.7 -- seconds; only the middle of a piece counts, so walking across does nothing
local GOLD, DARK, STONE = RGB(244, 184, 52), RGB(52, 34, 26), RGB(166, 146, 128)
local SLIDE = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local Mural = {}
Mural.__index = Mural

local function picture(p, image, n) -- piece n, or all of it
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 24, 0
	local i = Instance.new("ImageLabel")
	i.Size, i.BorderSizePixel, i.Image = UDim2.fromScale(1, 1), 0, "rbxassetid://" .. image
	if n then i.ImageRectSize, i.ImageRectOffset = Vector2.new(CELL, CELL), Vector2.new((n - 1) % 3, (n - 1) // 3) * CELL end
	i.Parent = g
	g.Parent = p
end

local function place(i) return V(((i - 1) % 3 - 1) * STEP, 0, ((i - 1) // 3 - 1) * STEP + MID) end

function Mural.new(room)
	local self = setmetatable({ room = room, on = {}, pieces = {}, cells = Slides.puzzle(room.rng, MOVES) }, Mural)
	self.image, self.praise = table.unpack(PICTURES[room.rng:NextInteger(1, #PICTURES)])
	local m, wide = room.model, STEP * 3
	self.frame = {}
	part(m, V(wide + 0.4, 0.14, wide + 0.4), room.cf * C(0, 0.08, MID), DARK, nil, Build.SOFT)
	for k = 0, 3 do
		table.insert(self.frame, part(m, V(wide + 1.6, 0.6, 0.8), room.cf * C(0, 0.3, MID) * A(0, k * math.pi / 2, 0) * C(0, 0, wide / 2 + 0.4), GOLD, nil, Build.SOFT))
	end
	for i, n in self.cells do
		if n ~= Slides.GAP then self:piece(i, n) end
	end

	-- the whole picture, small, to look at
	local board = room.cf * C(-18.8, 5, -18.5) * A(rad(-38), 0, 0)
	for _, s in { -1, 1 } do part(m, V(0.8, 6, 0.8), room.cf * C(-18.8 + s * 3.4, 2.6, -20.4), DARK, nil, Build.SOFT) end
	part(m, V(10.4, 10.4, 0.6), board, GOLD, nil, Build.SOFT)
	picture(part(m, V(9.6, 9.6, 0.1), board * C(0, 0, 0.36), STONE, nil, Build.SOFT), self.image)
	return self
end

function Mural:spot(i) return self.room.cf * C(place(i) + V(0, 0.3, 0)) * A(rad(-90), 0, 0) end

function Mural:piece(i, n)
	local p = part(self.room.model, V(SIZE, SIZE, 0.4), self:spot(i), STONE, nil, { CanCollide = false, CastShadow = false, Name = "Piece" .. n })
	p:SetAttribute("Place", i)
	picture(p, self.image, n)
	self.pieces[n] = p
end

function Mural:slide(i)
	local n = self.cells[i]
	local to = Slides.move(self.cells, i)
	if not to then return end
	self.pieces[n]:SetAttribute("Place", to)
	TweenService:Create(self.pieces[n], SLIDE, { CFrame = self:spot(to) }):Play()
	local right = Slides.right(self.cells)
	if right < 8 then
		self.room.say(`{right} of 8 pieces are in the right place`)
		return
	end
	self.solved = true
	self:piece(9, 9) -- the last corner
	for _, p in self.frame do p.Color, p.Material = RGB(255, 206, 96), NEON end
	self.room.say(`{self.praise} Your ankh is by the door`)
	Build.disc(self.room.model, 7, 0.12, self.room.cf * C(0, 0.12, -18.9), RGB(14, 40, 62), nil, Build.SOFT)
	self.room.solve(V(0, 0, -17.6))
end

function Mural:step(now, players)
	if self.solved then return end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local cell
		for i = 1, 9 do
			local d = p.pos - place(i)
			if math.abs(d.X) < INNER and math.abs(d.Z) < INNER then cell = i end
		end
		local on = self.on[p.player]
		if not on or on.cell ~= cell then
			on = { cell = cell, at = now + DWELL }
			self.on[p.player] = on
		end
		if cell and not on.done and now >= on.at and self.cells[cell] ~= Slides.GAP then -- one slide per visit
			on.done = true
			self:slide(cell)
			if self.solved then return end
		end
	end
	for player in self.on do
		if not seen[player] then self.on[player] = nil end
	end
end

return Mural
