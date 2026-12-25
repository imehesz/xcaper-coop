-- Space room 3: turn the tiles until the power runs from the reactor to the machine.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Pipes = require(script.Parent.Parent.Pipes)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON, PLASTIC = Enum.Material.Neon, Enum.Material.SmoothPlastic

local DWELL, NEXT = 0.6, 1.1 -- seconds until a tile turns, and until it turns again
local STEP, MID = 7.3, 4.4
local ON, OFF, METAL = RGB(60, 225, 255), RGB(58, 68, 98), RGB(150, 162, 186)

local PowerLines = {}
PowerLines.__index = PowerLines

local function place(c, r) return V((c - (Pipes.SIZE + 1) / 2) * STEP, 0, (r - (Pipes.SIZE + 1) / 2) * STEP + MID) end

local function pipe(parent, cf, length) -- lying along X
	return part(parent, V(length, 1.7, 1.7), cf, OFF, nil, { Shape = Enum.PartType.Cylinder, CanCollide = false, Name = "Pipe" })
end

local function light(list, on)
	for _, p in list do p.Color, p.Material = on and ON or OFF, on and NEON or PLASTIC end
end

function PowerLines.new(room)
	local self = setmetatable({ room = room, puzzle = Pipes.puzzle(room.rng), tiles = {}, on = {} }, PowerLines)
	local puzzle = self.puzzle
	part(room.model, V(STEP * 5 + 1, 0.2, STEP * 5 + 1), room.cf * C(0, 0.1, MID), RGB(50, 60, 92), nil, Build.SOFT)
	for i, tile in puzzle.tiles do
		local pos = place((i - 1) % Pipes.SIZE + 1, (i - 1) // Pipes.SIZE + 1)
		local cf = room.cf * C(pos)
		part(room.model, V(STEP - 0.35, 0.5, STEP - 0.35), cf * C(0, 0.25, 0), METAL, nil, { Name = "Tile" .. i })
		part(room.model, V(STEP - 1.1, 0.1, STEP - 1.1), cf * C(0, 0.5, 0), RGB(172, 183, 204), nil, Build.SOFT)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do Build.disc(room.model, 0.6, 0.2, cf * C(x * 3, 0.5, z * 3), RGB(104, 116, 142), nil, Build.SOFT) end
		end
		local lit = {}
		-- clockwise from above is a negative turn around Y
		local home = cf * C(0, 1.1, 0)
		local root = Build.rigid(room.model, "Pipe" .. i, home * A(0, -tile.turns * math.pi / 2, 0), function(parent)
			local base = parent.CFrame
			table.insert(lit, Build.blob(parent, V(2, 2, 2), base, OFF, nil, Build.SOFT))
			for _, side in tile.shape == "straight" and { 1, 3 } or { 0, 1 } do
				local arm = base * A(0, math.pi / 2 - side * math.pi / 2, 0) -- +X towards that side
				table.insert(lit, pipe(parent, arm * C(STEP / 4 - 0.1, 0, 0), STEP / 2 - 0.2))
				part(parent, V(0.6, 2.3, 2.3), arm * C(STEP / 2 - 0.5, 0, 0), RGB(214, 221, 232), nil, { Shape = Enum.PartType.Cylinder })
				part(parent, V(0.3, 2.45, 2.45), arm * C(STEP / 2 - 0.95, 0, 0), RGB(240, 140, 50), nil, { Shape = Enum.PartType.Cylinder })
			end
		end)
		self.tiles[i] = { pos = pos, home = home, turns = tile.turns, root = root, lit = lit }
	end

	-- the reactor feeds row `from`, the machine waits behind row `to`
	local left, right = place(1, puzzle.from), place(Pipes.SIZE, puzzle.to)
	local r = room.cf * C(-22, 0, left.Z)
	part(room.model, V(5, 0.6, 7), r * C(0, 0.3, 0), RGB(104, 116, 142))
	Props.add(room.model, "Reactor", 8.4, r * C(-0.2, 4.7, 0), { CanCollide = true })
	Build.blob(room.model, V(4.9, 4.9, 4.9), r * C(-0.2, 4.65, 0), ON, NEON, { Transparency = 0.25, CanCollide = false })
	Build.light(part(room.model, V(1, 1, 1), r * C(1, 5, 0), ON, nil, Build.GHOST), ON, 18, 2)
	light({ pipe(room.model, r * C(3.1, 1.1, 0), 3) }, true)

	local m = room.cf * C(21.6, 0, right.Z)
	self.exit = { pipe(room.model, m * C(-2.6, 1.1, 0), 2.4) }
	part(room.model, V(5, 0.6, 7), m * C(0.4, 0.3, 0), RGB(104, 116, 142))
	part(room.model, V(1.4, 4.6, 6.4), m * C(2.6, 2.3, 0), RGB(214, 208, 204)) -- low back, so the power cell stays in view
	part(room.model, V(1.6, 0.5, 6.6), m * C(2.6, 4.7, 0), RGB(240, 140, 50))
	table.insert(self.exit, Build.disc(room.model, 4, 0.3, m * C(0.2, 0.7, 0), OFF, nil, Build.SOFT))
	self.machine = V(21.6, 0, right.Z)
	self:flow()
	return self
end

function PowerLines:flow()
	local puzzle = self.puzzle
	local lit, done = Pipes.flow(puzzle.tiles, puzzle.from, puzzle.to)
	for i, tile in self.tiles do
		local on = table.find(lit, i) ~= nil
		if on ~= tile.isLit then
			tile.isLit = on
			light(tile.lit, on)
		end
	end
	light(self.exit, done)
	if done then
		self.solved = true
		self.room.say("Power! The machine is running")
		self.room.solve(self.machine)
	end
	return #lit
end

function PowerLines:turn(i)
	local tile = self.tiles[i]
	tile.turns += 1
	self.puzzle.tiles[i].turns = tile.turns % 4
	TweenService:Create(tile.root, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { CFrame = tile.home * A(0, -tile.turns * math.pi / 2, 0) }):Play()
	local lit = self:flow()
	if not self.solved then self.room.say(lit == 1 and "1 pipe has power" or `{lit} pipes have power`) end
end

function PowerLines:step(now, players)
	if self.solved then return end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local cell
		for i, tile in self.tiles do
			local d = p.pos - tile.pos
			if math.abs(d.X) < 3 and math.abs(d.Z) < 3 then cell = i end
		end
		local on = self.on[p.player]
		if not on or on.cell ~= cell then
			on = { cell = cell, at = now + DWELL }
			self.on[p.player] = on
		end
		if cell and now >= on.at then
			on.at = now + NEXT
			self:turn(cell)
			if self.solved then return end
		end
	end
	for player in self.on do
		if not seen[player] then self.on[player] = nil end
	end
end

return PowerLines
