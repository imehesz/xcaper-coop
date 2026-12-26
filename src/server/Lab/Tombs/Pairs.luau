-- Tomb room 4: memory. Stand on a stone to turn it over; two of the same stay open.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON = Enum.Material.Neon

local SHEET, CELL = "rbxassetid://128137649065688", 340 -- the 3x3 picture sheet and one picture in pixels. The ninth is the back of every stone
local BACK, PAIRS = 9, 8
local DWELL = 0.45 -- seconds on a stone until it turns
local STARE = 1.5 -- seconds two different ones stay open
local STEP, MID, SIZE = 10.2, 4.6, 8.8
local EDGE, GOLD, STONE = RGB(112, 78, 40), RGB(255, 206, 96), RGB(206, 170, 128)
local TURN = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)

local Pairs = {}
Pairs.__index = Pairs

local function picture(p, face, n)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 24, 0
	local i = Instance.new("ImageLabel")
	i.Size, i.BorderSizePixel, i.Image = UDim2.fromScale(1, 1), 0, SHEET
	i.ImageRectSize, i.ImageRectOffset = Vector2.new(CELL, CELL), Vector2.new((n - 1) % 3, (n - 1) // 3) * CELL
	i.Parent = g
	g.Parent = p
end

function Pairs.new(room)
	local self = setmetatable({ room = room, tiles = {}, on = {}, open = {}, found = 0 }, Pairs)
	local deck = {}
	for n = 1, PAIRS do
		table.insert(deck, n)
		table.insert(deck, n)
	end
	room.rng:Shuffle(deck)
	part(room.model, V(STEP * 4 + 1, 0.12, STEP * 4 + 1), room.cf * C(0, 0.07, MID), RGB(150, 116, 84), nil, Build.SOFT)
	for i, n in deck do
		local pos = V(((i - 1) % 4 - 1.5) * STEP, 0, ((i - 1) // 4 - 1.5) * STEP + MID)
		local home = room.cf * C(pos + V(0, 0.4, 0)) * A(rad(-90), 0, 0)
		local edge = part(room.model, V(SIZE + 0.8, 0.2, SIZE + 0.8), room.cf * C(pos + V(0, 0.12, 0)), EDGE, nil, Build.SOFT)
		local stone = part(room.model, V(SIZE, SIZE, 0.35), home, STONE, nil, { CanCollide = false, CastShadow = false, Name = "Stone" .. i })
		stone:SetAttribute("Picture", n)
		picture(stone, Enum.NormalId.Back, BACK)
		picture(stone, Enum.NormalId.Front, n)
		self.tiles[i] = { pos = pos, home = home, edge = edge, stone = stone, picture = n }
	end
	return self
end

function Pairs:turn(tile, open)
	tile.open = open
	-- lifted halfway, so that it does not cut through the floor
	local lift = TweenService:Create(tile.stone, TweenInfo.new(TURN.Time / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = tile.home * C(0, 0, SIZE * 0.45) * A(0, rad(90), 0) })
	lift:Play()
	lift.Completed:Once(function()
		if not tile.stone.Parent then return end
		TweenService:Create(tile.stone, TweenInfo.new(TURN.Time / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { CFrame = tile.home * A(0, rad(tile.open and 180 or 0), 0) }):Play()
	end)
end

function Pairs:show(tile)
	self:turn(tile, true)
	table.insert(self.open, tile)
	if #self.open < 2 then return end
	local a, b = self.open[1], self.open[2]
	if a.picture ~= b.picture then
		self.closeAt = workspace:GetServerTimeNow() + TURN.Time + STARE
		return
	end
	table.clear(self.open)
	self.found += 1
	for _, t in { a, b } do t.edge.Color, t.edge.Material = GOLD, NEON end
	if self.found == PAIRS then
		self.solved = true
		self.room.say("All pairs found! Your ankh is by the door")
		Build.disc(self.room.model, 7, 0.12, self.room.cf * C(0, 0.12, -19.5), RGB(14, 40, 62), nil, Build.SOFT)
		self.room.solve(V(0, 0, -18.2))
	else
		self.room.say(`{self.found} of {PAIRS} pairs`)
	end
end

function Pairs:step(now, players)
	if self.solved then return end
	if self.closeAt and now >= self.closeAt then
		for _, tile in self.open do self:turn(tile, false) end
		table.clear(self.open)
		self.closeAt = nil
	end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local cell
		for i, tile in self.tiles do
			local d = p.pos - tile.pos
			if math.abs(d.X) < 4.2 and math.abs(d.Z) < 4.2 then cell = i end
		end
		local on = self.on[p.player]
		if not on or on.cell ~= cell then
			on = { cell = cell, at = now + DWELL }
			self.on[p.player] = on
		end
		-- one turn per visit: step off before the same stone turns again
		if cell and not on.done and now >= on.at and not self.closeAt then
			on.done = true
			if not self.tiles[cell].open then
				self:show(self.tiles[cell])
				if self.solved then return end
			end
		end
	end
	for player in self.on do
		if not seen[player] then self.on[player] = nil end
	end
end

return Pairs
