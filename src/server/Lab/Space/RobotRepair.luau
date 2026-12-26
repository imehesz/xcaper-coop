-- Space room 9: the robot lost its program. Put a new one together from arrows and send it to the power cell.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Program = require(script.Parent.Parent.Program)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON = Enum.Material.Neon

local SLOTS, BEAT = 12, 0.5 -- commands that fit, seconds per command
local DWELL, AGAIN = 0.12, 0.75 -- until a pad works, and until it works again while you stay on it
local CELL, MID = 5.6, V(-6.6, 0, 9)
local INK, PALE, CYAN, GREEN, RED, ORANGE = RGB(24, 30, 58), RGB(225, 235, 255), RGB(70, 230, 255), RGB(80, 255, 120), RGB(255, 80, 70), RGB(255, 170, 50)
local PADS = {
	{ "L", V(-19, 0, -10.5), CYAN }, { "F", V(-9.5, 0, -10.5), CYAN }, { "R", V(0, 0, -10.5), CYAN },
	{ "UNDO", V(9.5, 0, -10.5), ORANGE }, { "GO", V(19, 0, -10.5), GREEN },
}

local Robot = {}
Robot.__index = Robot

local function place(i)
	local c, r = Program.spot(i)
	return MID + V((c - (Program.COLS + 1) / 2) * CELL, 0, (r - (Program.ROWS + 1) / 2) * CELL)
end

-- An arrow on a flat surface, +Z out of it: straight on, or bent to the left or right.
local function arrow(parent, cf, kind, size, color)
	cf *= C(0, 0, 0.06)
	local function bar(w, h, x, y) part(parent, V(w, h, 0.12) * V(size, size, 1), cf * C(x * size, y * size, 0), color, NEON, Build.SOFT) end
	local function tip(x, y, turn) Build.triangle(parent, 0.62 * size, 0.42 * size, 0.12, cf * C(x * size, y * size, 0) * A(0, 0, turn), color, NEON, Build.SOFT) end
	if kind == "F" then
		bar(0.2, 0.55, 0, -0.17)
		tip(0, 0.28, 0)
	else
		local s = kind == "L" and -1 or 1
		bar(0.2, 0.62, -s * 0.22, -0.15)
		bar(0.42, 0.2, -s * 0.11, 0.16)
		tip(s * 0.27, 0.16, -s * math.pi / 2)
	end
end

function Robot.new(room)
	local self = setmetatable({ room = room, program = {}, slots = {}, on = {} }, Robot)
	local m, puzzle = room.model, Program.puzzle(room.rng, 8, 10)
	self.puzzle = puzzle
	local wide, deep = Program.COLS * CELL, Program.ROWS * CELL
	part(m, V(wide + 0.8, 0.1, deep + 0.8), room.cf * C(MID) * C(0, 0.06, 0), ORANGE, nil, Build.SOFT)
	part(m, V(wide, 0.14, deep), room.cf * C(MID) * C(0, 0.06, 0), RGB(58, 68, 100), nil, Build.SOFT)
	for i = 1, Program.COLS * Program.ROWS do
		local cf = room.cf * C(place(i))
		part(m, V(CELL - 0.3, 0.1, CELL - 0.3), cf * C(0, 0.12, 0), RGB(136, 148, 176), nil, Build.SOFT)
		if puzzle.blocks[i] then
			part(m, V(4.6, 4.6, 4.6), cf * C(0, 2.4, 0), INK, nil, { Transparency = 1 })
			Props.add(m, i % 3 == 0 and "Barrel" or "Crate", 4.5, cf * C(0, 2.45, 0))
		end
	end
	local g = room.cf * C(place(puzzle.goal))
	Build.disc(m, 5, 0.24, g * C(0, 0.12, 0), CYAN, NEON, Build.SOFT)
	Build.disc(m, 4.3, 0.28, g * C(0, 0.12, 0), INK, nil, Build.SOFT)
	self.shown = Props.add(m, "Cell", 3.2, g * C(0, 2, 0), { Transparency = 0.2 })
	Build.light(self.shown, CYAN, 12, 1.6)

	-- built right where it starts: welded parts only follow their root once the room is in the workspace
	self.at, self.dir, self.turn = puzzle.start, puzzle.dir, puzzle.dir
	self.bot = Build.rigid(m, "Robot", self:pose(), function(root)
		Props.add(root, "Loader", 5.6, root.CFrame * C(0, 2.9, 0) * A(0, rad(-90), 0)) -- looks along -Z
		arrow(root, root.CFrame * C(0, 0.3, -3.4) * A(-math.pi / 2, 0, 0), "F", 2, GREEN) -- shows where it is heading
	end)

	-- the screen with the program
	self.screen = room.cf * C(18, 4.4, 9.5) * A(rad(-62), 0, 0)
	part(m, V(12.6, 16, 0.8), self.screen * C(0, 0, -0.5), RGB(214, 208, 204))
	part(m, V(11.6, 15, 0.2), self.screen * C(0, 0, -0.1), RGB(14, 16, 44))
	part(m, V(8, 1.2, 8), room.cf * C(18, 0.6, 8.5), RGB(104, 116, 142))
	for k = 1, SLOTS do
		local cf = self.screen * C(((k - 1) % 3 - 1) * 3.7, 5.3 - (k - 1) // 3 * 3.55, 0.05)
		self.slots[k] = { cf = cf, back = part(m, V(3.3, 3.2, 0.1), cf, RGB(38, 46, 84), nil, Build.SOFT), icon = Build.model(m, "Icon" .. k) }
	end

	for _, pad in PADS do
		local cf = room.cf * C(pad[2])
		Build.disc(m, 7, 0.2, cf * C(0, 0.12, 0), pad[3], NEON, Build.SOFT)
		Build.disc(m, 6.2, 0.24, cf * C(0, 0.12, 0), INK, nil, Build.SOFT)
		local flat = cf * C(0, 0.26, 0) * A(-math.pi / 2, 0, 0)
		if #pad[1] == 1 then
			arrow(m, flat, pad[1], 4.6, PALE)
		else
			Build.text(part(m, V(5.4, 5.4, 0.1), flat, INK, nil, { Transparency = 1, CanCollide = false }), pad[1], pad[3], 30)
		end
	end
	return self
end

function Robot:pose() -- where the robot belongs right now
	return self.room.cf * C(place(self.at)) * A(0, -self.turn * math.pi / 2, 0)
end

function Robot:home()
	self.at, self.dir, self.turn = self.puzzle.start, self.puzzle.dir, self.puzzle.dir
	self.running = nil
	TweenService:Create(self.bot, TweenInfo.new(0.6), { CFrame = self:pose() }):Play()
	for _, slot in self.slots do slot.back.Color = RGB(38, 46, 84) end
end

function Robot:press(now, name)
	local count = #self.program
	if name == "GO" then
		if count == 0 then return self.room.say("The program is empty") end
		self.running, self.beat = 0, now + 0.2
		self.room.say("Beep boop!")
	elseif name == "UNDO" then
		if count == 0 then return end
		self.program[count] = nil
		self.slots[count].icon:ClearAllChildren()
	elseif count == SLOTS then
		self.room.say("The program is full. Try GO or UNDO", "bad")
	else
		self.program[count + 1] = name
		arrow(self.slots[count + 1].icon, self.slots[count + 1].cf, name, 2.7, CYAN)
	end
end

function Robot:drive(now) -- the next command
	if self.pause then -- after a crash or the last command: back to the start
		self.pause = nil
		return self:home()
	end
	self.running += 1
	self.beat = now + BEAT
	local command = self.program[self.running]
	if self.running > 1 then self.slots[self.running - 1].back.Color = RGB(38, 46, 84) end
	if not command then
		self.room.say("It stopped too early. Add more commands", "bad")
		self.pause, self.beat = true, now + 1
		return
	end
	self.slots[self.running].back.Color = RGB(40, 130, 90)
	local to, dir = Program.run(self.puzzle.blocks, self.at, self.dir, command)
	if not to then
		self.slots[self.running].back.Color = RED
		self.room.say(`CRASH! Command {self.running} is wrong`, "bonk")
		TweenService:Create(self.bot, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 1, true), { CFrame = self:pose() * C(0, 0, -1) }):Play()
		self.pause, self.beat = true, now + 1.4
		return
	end
	self.at, self.dir = to, dir
	self.turn += command == "R" and 1 or command == "L" and -1 or 0
	TweenService:Create(self.bot, TweenInfo.new(BEAT * 0.8, Enum.EasingStyle.Sine), { CFrame = self:pose() }):Play()
	if to == self.puzzle.goal then self.arriveAt = now + BEAT end
end

function Robot:step(now, players)
	if self.solved then return end
	if self.arriveAt then
		if now < self.arriveAt then return end
		self.solved = true
		self.shown:Destroy()
		for k in self.program do self.slots[k].back.Color = RGB(40, 130, 90) end
		self.room.say("Beep! The robot found it. Thank you!")
		self.room.solve(place(self.puzzle.goal))
		return
	end
	if self.running and now >= self.beat then self:drive(now) end
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local name
		for _, pad in PADS do if (p.pos - pad[2]).Magnitude < 3.3 then name = pad[1] end end
		local on = self.on[p.player]
		if not on or on.name ~= name then
			on = { name = name, at = now + DWELL }
			self.on[p.player] = on
		end
		if name and now >= on.at and not self.running then
			on.at = name == "GO" and math.huge or now + AGAIN
			self:press(now, name)
		end
	end
	for player in self.on do if not seen[player] then self.on[player] = nil end end
end

return Robot
