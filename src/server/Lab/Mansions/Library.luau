-- Mansion room 6: bookcases on rails. Slide them out of the way until the golden one rolls out on the right.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Mansion = require(script.Parent.Parent.Mansion)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local QUIET = { CanCollide = false, CastShadow = false }

local N, CELL, MID = 6, 5.2, V(-2.5, 0, 5) -- squares per side, their size, the middle of the shelves
local DWELL = 0.35 -- seconds on an arrow until it moves, so you can walk across
local AGAIN = 1.6 -- studs to walk before the next push
-- From requirements/art/library-puzzles.py: every board can be solved in 6 to 8 slides. A is the golden one, always in row 3.
local BOARDS = {
	".G.F...G.F..AA.FB.....BEHCCC.EHDD...", "....C..FF.CDEAA.CDE....DEGH....GHBBB", "...GGG..DH..AADHIB....IB.C.EEE.CFFF.", "...HF.CCGHFEAAGBFE..GB.E.DDB........",
	"..GGGH..DC.HAADCF..IIIF..BBEE.......", "........G...AAG..C..GDDCEEBBHF....HF", "IF..G.IF..GHAA..GH.E.BBH.ECCC.DD....", ".........E.CAAGE.CHHGBDC...BD....BFF",
	".I.H...I.HBEAA..BE.C..B..CGFFF..G.DD", "...EC.DFFEC.DAA.C.D.H.GG..H.BB.II...", "....G...IEG.AAIEC.H..EC.H.BBBF..DDDF", "......GGG.FDAABEFD.IBE.DCIB...C..HHH",
}
local WOOD, OAK, DARK, GOLD, CREAM = RGB(76, 54, 62), RGB(150, 100, 74), RGB(34, 22, 38), RGB(240, 184, 60), RGB(250, 232, 200)
local BOOKS = { RGB(170, 52, 62), RGB(52, 120, 128), RGB(94, 74, 150), RGB(70, 122, 72), RGB(196, 128, 56), RGB(58, 84, 146) }

local Library = {}
Library.__index = Library

---------------------------------------------------------------- the puzzle, without anything you can see

-- { [letter] = { c, r, len, dc, dr } }: its first square, how long it is and which way it slides
function Library.read(board, flip)
	local cases = {}
	for i = 1, N * N do
		local id = board:sub(i, i)
		local c, r = (i - 1) % N + 1, (i - 1) // N + 1
		if flip then r = N + 1 - r end
		if id ~= "." then
			local case = cases[id]
			if not case then
				cases[id] = { id = id, c = c, r = r, len = 1 }
			else
				case.len += 1
				case.dc, case.dr = c ~= case.c and 1 or 0, r ~= case.r and 1 or 0
				case.c, case.r = math.min(case.c, c), math.min(case.r, r)
			end
		end
	end
	return cases
end

function Library.at(cases, c, r) -- which case is on this square? Second value: its how manyth square it is
	for _, case in cases do
		for k = 0, case.len - 1 do
			if case.c + k * case.dc == c and case.r + k * case.dr == r then return case, k + 1 end
		end
	end
	return nil
end

function Library.free(cases, case, way) -- way 1 or -1: is there room for one more square?
	local k = way == 1 and case.len or -1
	local c, r = case.c + k * case.dc, case.r + k * case.dr
	return c >= 1 and c <= N and r >= 1 and r <= N and not Library.at(cases, c, r)
end

---------------------------------------------------------------- the room

local function spot(c, r) return MID + V((c - (N + 1) / 2) * CELL, 0, (r - (N + 1) / 2) * CELL) end

function Library:pose(case) -- the middle of a case. Its long side is X, +X is the way it slides
	local half = (case.len - 1) / 2
	return self.room.cf * C(spot(case.c + half * case.dc, case.r + half * case.dr) + V(0, 0.45, 0)) * A(0, case.dr == 1 and rad(-90) or 0, 0)
end

local function drawCase(p, cf, len, gold, rng) -- a bookcase lying on its back
	local long, wide = len * CELL - 0.5, CELL - 0.5
	local wood = gold and GOLD or OAK
	part(p, V(long, 0.5, wide), cf, wood)
	part(p, V(long - 0.7, 0.1, wide - 0.7), cf * C(0, 0.24, 0), gold and RGB(150, 92, 40) or DARK, nil, QUIET)
	local from, to = -long / 2 + 2.1, long / 2 - 2.1 -- between the two arrows
	if gold then
		Mansion.ghost(p, cf * C(0, 1.6, 0), 3)
	else
		for _, z in { -1, 1 } do
			local x = from
			while x < to - 0.3 do
				local thick = math.min(rng:NextNumber(0.5, 0.95), to - x)
				local tall = rng:NextNumber(1.5, 1.95)
				part(p, V(thick - 0.08, 0.3, tall), cf * C(x + thick / 2, 0.36, z * 1.08 + (1.95 - tall) / 2), BOOKS[rng:NextInteger(1, #BOOKS)], nil, QUIET)
				x += thick
			end
		end
		part(p, V(to - from, 0.36, 0.22), cf * C((from + to) / 2, 0.34, 0), wood, nil, QUIET)
	end
	for _, s in { -1, 1 } do -- stand here to push it this way
		Build.triangle(p, 2.5, 1.3, 0.1, cf * C(s * (long / 2 - 1.15), 0.34, 0) * A(0, s == 1 and rad(-90) or rad(90), 0) * A(rad(-90), 0, 0), gold and WOOD or CREAM, nil, QUIET)
	end
end

function Library.new(room)
	local self = setmetatable({ room = room, on = {} }, Library)
	local m, rng = room.model, room.rng
	local pick, flip = rng:NextInteger(1, #BOARDS), rng:NextInteger(0, 1) == 1
	self.cases = Library.read(BOARDS[pick], flip)
	self.row = self.cases.A.r

	-- the shelves' floor, with a way out on the right
	local wide = N * CELL
	part(m, V(wide + 2.4, 0.1, wide + 2.4), room.cf * C(MID + V(0, 0.07, 0)), OAK, nil, Build.SOFT)
	part(m, V(wide + 0.6, 0.12, wide + 0.6), room.cf * C(MID + V(0, 0.07, 0)), DARK, nil, Build.SOFT)
	for i = 0, N do -- rails
		local at = (i - N / 2) * CELL
		part(m, V(wide, 0.05, 0.12), room.cf * C(MID + V(0, 0.13, at)), WOOD, nil, Build.SOFT)
		part(m, V(0.12, 0.05, wide), room.cf * C(MID + V(at, 0.13, 0)), WOOD, nil, Build.SOFT)
	end
	local out = room.cf * C(spot(N + 1, self.row) + V(1.8, 0, 0))
	part(m, V(9, 0.14, CELL + 0.8), out * C(0, 0.08, 0), GOLD, nil, Build.SOFT)
	part(m, V(9.1, 0.16, CELL - 0.2), out * C(0, 0.08, 0), RGB(122, 34, 64), nil, Build.SOFT)
	for i = 0, 2 do Build.triangle(m, 2.6, 1.4, 0.06, out * C(-2.6 + i * 2.6, 0.18, 0) * A(0, rad(-90), 0) * A(rad(-90), 0, 0), GOLD, nil, QUIET) end
	Build.light(part(m, V(1, 1, 1), out * C(1, 5, 0), GOLD, nil, Build.GHOST), GOLD, 14, 0.9)

	-- tall bookcases along the back wall
	for _, x in { -19.4, 19.4 } do
		local shelf = room.cf * C(x, 0, -22.6)
		part(m, V(8.6, 13, 2.6), shelf * C(0, 6.5, -0.4), WOOD)
		for y = 0, 3 do
			part(m, V(7.8, 2.6, 0.4), shelf * C(0, 1.9 + y * 3, 0.8), DARK, nil, QUIET)
			local at = -3.8
			while at < 3.5 do
				local w = rng:NextNumber(0.4, 0.85)
				local h = rng:NextNumber(1.7, 2.4)
				part(m, V(w - 0.05, h, 0.5), shelf * C(at + w / 2, 0.65 + y * 3 + h / 2, 1), BOOKS[rng:NextInteger(1, #BOOKS)], nil, QUIET)
				at += w
			end
		end
	end

	for id, case in self.cases do
		local cf = self:pose(case)
		case.root = Build.rigid(m, "Case" .. id, cf, function(p) drawCase(p, cf, case.len, id == "A", rng) end)
	end
	self:tell()
	return self
end

function Library:tell() -- the board as text, for the test bot
	local text = {}
	for i = 1, N * N do
		local case = Library.at(self.cases, (i - 1) % N + 1, (i - 1) // N + 1)
		text[i] = case and case.id or "."
	end
	self.room.model:SetAttribute("Board", table.concat(text))
end

function Library:slide(case, seconds, style)
	local t = TweenService:Create(case.root, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), { CFrame = self:pose(case) })
	t:Play()
	return t
end

function Library:push(case, way)
	if not Library.free(self.cases, case, way) then
		self.room.say("Something is in the way", "bonk")
		return
	end
	case.c += way * case.dc
	case.r += way * case.dr
	self:slide(case, 0.28)
	self.room.say(nil, "creak")
	self:tell()
	if case.id ~= "A" or case.c < N - 1 then return end
	self.solved = true
	task.delay(0.3, function()
		case.c = N + 1 -- all the way out
		self:slide(case, 0.6).Completed:Wait()
		if not case.root:IsDescendantOf(workspace) then return end -- started over
		for _, o in case.root:GetChildren() do if o.Name == "Ghost" then o:Destroy() end end
		self.room.say("The golden bookcase is out! Take your ghost")
		self.room.solve(spot(N + 1.5, self.row))
	end)
end

function Library:step(now, players)
	if self.solved then return end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local at = p.pos - MID
		local c, r = math.floor(at.X / CELL + N / 2) + 1, math.floor(at.Z / CELL + N / 2) + 1
		local case, k = Library.at(self.cases, c, r)
		local way = case and (k == 1 and -1 or k == case.len and 1) or nil
		local on = self.on[p.player] or {}
		self.on[p.player] = on
		if on.rest and (p.pos - on.rest).Magnitude < AGAIN then continue end -- just pushed: take a step first
		on.rest = nil
		if not way or on.case ~= case or on.way ~= way then
			on.case, on.way, on.since = way and case, way, now
		elseif now - on.since >= DWELL then
			on.case, on.rest = nil, p.pos
			self:push(case, way)
			if self.solved then return end
		end
	end
	for player in self.on do if not seen[player] then self.on[player] = nil end end
end

return Library
