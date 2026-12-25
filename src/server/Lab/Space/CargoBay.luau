-- Space room 6: push the crates onto the marks to open the hatch.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Cargo = require(script.Parent.Parent.Cargo)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON = Enum.Material.Neon

local CELL, EDGE = 5.7, -11.2 -- size of a cell, z where the board starts
local PUSH, MOVE = 0.18, 0.28 -- seconds you lean on a crate before it goes, and that it takes
local HATCH = V(18, 0, -17)
local ORANGE, GREEN = RGB(255, 150, 50), RGB(80, 255, 120)

local CargoBay = {}
CargoBay.__index = CargoBay

local function place(i)
	local c, r = Cargo.spot(i)
	return V((c - (Cargo.COLS + 1) / 2) * CELL, 0, EDGE + (r - 0.5) * CELL)
end

function CargoBay.new(room)
	local self = setmetatable({ room = room, crates = {}, marks = {}, lean = {}, busy = 0 }, CargoBay)
	local rng, m = room.rng, room.model
	local puzzle = Cargo.puzzle(rng, 3, 8, 11)
	self.walls = puzzle.walls
	local wide, deep = Cargo.COLS * CELL, Cargo.ROWS * CELL
	local mid = room.cf * C(0, 0, EDGE + deep / 2)
	part(m, V(wide, 0.1, deep), mid * C(0, 0.06, 0), RGB(62, 72, 104), nil, Build.SOFT)
	for i = 1, Cargo.COLS * Cargo.ROWS do
		part(m, V(CELL - 0.3, 0.1, CELL - 0.3), room.cf * C(place(i)) * C(0, 0.1, 0), RGB(122, 134, 162), nil, Build.SOFT)
	end
	for i in puzzle.walls do
		local cf = room.cf * C(place(i))
		part(m, V(CELL, 5, CELL), cf * C(0, 2.5, 0), ORANGE, nil, { Transparency = 1 })
		part(m, V(CELL - 0.3, 0.7, CELL - 0.3), cf * C(0, 0.35, 0), RGB(44, 54, 88), nil, Build.SOFT)
		for _, at in { V(-1.2, 0, -1.2), V(1.3, 0, -0.9), V(-0.1, 0, 1.3) } do
			Props.add(m, "Barrel", 3.7, cf * C(at) * C(0, 2.5, 0) * A(0, rng:NextNumber(0, 6), 0))
		end
	end
	for _, i in puzzle.goals do
		local cf, frame = room.cf * C(place(i)), {}
		for k = 0, 3 do table.insert(frame, part(m, V(CELL - 0.6, 0.16, 0.6), cf * A(0, k * math.pi / 2, 0) * C(0, 0.14, CELL / 2 - 0.6), ORANGE, NEON, Build.SOFT)) end
		for k = 0, 1 do table.insert(frame, part(m, V(2.6, 0.16, 0.6), cf * A(0, math.pi / 4 + k * math.pi / 2, 0) * C(0, 0.14, 0), ORANGE, NEON, Build.SOFT)) end
		self.marks[i] = frame
	end
	for _, i in puzzle.crates do
		local cf = room.cf * C(place(i)) * C(0, 2.6, 0)
		local solid = part(m, V(5, 5, 5), cf, RGB(230, 236, 245), nil, { Transparency = 1, Name = "Cargo" })
		self.crates[i] = { solid, Props.add(m, "Crate", V(5.2, 5.2, 5.2), cf) }
	end

	-- ledges with cargo left and right: the board ends here
	for _, s in { -1, 1 } do
		local w = 25 - wide / 2
		local cf = mid * C(s * (wide / 2 + w / 2), 0, 0)
		part(m, V(w, 2.4, deep), cf * C(0, 1.2, 0), RGB(150, 160, 184))
		part(m, V(0.4, 0.5, deep), cf * C(-s * w / 2, 2.4, 0), ORANGE, NEON, Build.SOFT)
		part(m, V(w, 16, deep), cf * C(0, 9, 0), ORANGE, nil, { Transparency = 1 })
		for k, it in s == 1 and { { "Loader", 6.6, -8 }, { "Barrel", 4.2, 2 }, { "Crate", 3.8, 11 } } or { { "Crate", 3.8, -12 }, { "Crate", 3.8, -7 }, { "Barrel", 4.2, 1 }, { "Barrel", 4.2, 5.4 }, { "Dish", 4.6, 12 } } do
			Props.add(m, it[1], it[2], cf * C(0, 2.4 + it[2] / 2, it[3]) * A(0, rad(it[1] == "Loader" and Props.LOADER or k * 7 - 14), 0))
		end
	end
	part(m, V(wide, 1.4, 25 - EDGE - deep), mid * C(0, 0.7, deep / 2 + (25 - EDGE - deep) / 2), RGB(150, 160, 184))

	-- the hatch: two halves that slide apart
	local h = room.cf * C(HATCH)
	Build.disc(m, 7.4, 0.24, h * C(0, 0.12, 0), ORANGE, nil, Build.SOFT)
	Build.disc(m, 6.6, 0.28, h * C(0, 0.12, 0), RGB(18, 22, 44), nil, Build.SOFT)
	self.lids = {}
	for _, s in { -1, 1 } do
		table.insert(self.lids, part(m, V(2.3, 0.2, 4.4), h * C(s * 1.15, 0.32, 0), RGB(196, 202, 216), nil, Build.SOFT))
	end
	self:count()
	return self
end

function CargoBay:count()
	local n, total = 0, 0
	for i, frame in self.marks do
		total += 1
		local on = self.crates[i] ~= nil
		if on then n += 1 end
		for _, p in frame do p.Color = on and GREEN or ORANGE end
	end
	return n, total
end

function CargoBay:push(i, c, r)
	local to = Cargo.index(c, r)
	local crate = self.crates[i]
	self.crates[i], self.crates[to] = nil, crate
	for _, p in crate do
		TweenService:Create(p, TweenInfo.new(MOVE, Enum.EasingStyle.Sine), { CFrame = p.CFrame + place(to) - place(i) }):Play()
	end
	local before = self.done or 0
	local n, total = self:count()
	self.done = n
	if n == total then
		self.solved = true
		self.room.say("The hatch is open!")
		for k, lid in self.lids do
			TweenService:Create(lid, TweenInfo.new(0.6), { CFrame = lid.CFrame * C(k == 1 and -1.9 or 1.9, 0, 0), Size = V(0.8, 0.2, 4.4) }):Play()
		end
		self.room.solve(HATCH)
	elseif n ~= before then
		self.room.say(`{n} of {total} crates in place`)
	end
end

function CargoBay:step(now, players)
	if self.solved or now < self.busy then return end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local humanoid = p.player.Character and p.player.Character:FindFirstChildOfClass("Humanoid")
		local want = humanoid and self.room.cf:VectorToObjectSpace(humanoid.MoveDirection) or Vector3.zero
		local hit
		if p.y < 5 and want.Magnitude > 0.3 then
			local dc, dr = 0, 0
			if math.abs(want.X) > math.abs(want.Z) then dc = math.sign(want.X) else dr = math.sign(want.Z) end
			for i in self.crates do
				local d = place(i) - p.pos
				local ahead, aside = d.X * dc + d.Z * dr, math.abs(d.X * dr) + math.abs(d.Z * dc)
				if ahead > 2 and ahead < 4.3 and aside < 2.2 then hit = { i = i, dc = dc, dr = dr } end
			end
		end
		local lean = self.lean[p.player]
		if not hit then
			self.lean[p.player] = nil
		elseif not lean or lean.i ~= hit.i or lean.dc ~= hit.dc or lean.dr ~= hit.dr then
			hit.since = now
			self.lean[p.player] = hit
		elseif now - lean.since >= PUSH then
			local c, r = Cargo.spot(hit.i)
			c, r = c + hit.dc, r + hit.dr
			if Cargo.free(self.walls, self.crates, c, r) then
				local clear, spot = true, place(Cargo.index(c, r))
				for _, other in players do -- never onto somebody's feet
					local d = other.pos - spot
					if other ~= p and math.abs(d.X) < 3.6 and math.abs(d.Z) < 3.6 then clear = false end
				end
				if clear then
					self.lean[p.player] = nil
					self.busy = now + MOVE
					self:push(hit.i, c, r)
					return
				end
			end
		end
	end
	for player in self.lean do if not seen[player] then self.lean[player] = nil end end
end

return CargoBay
