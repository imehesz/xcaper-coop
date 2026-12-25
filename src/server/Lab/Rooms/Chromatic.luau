-- Room 6: turn four columns until every beam has the color of the box in the middle, before that color changes.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Palette = require(script.Parent.Parent.Palette)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB

local BOX = V(0, 0, 2)
local COLUMNS = { V(-16, 0, -11), V(16, 0, -11), V(-16, 0, 15), V(16, 0, 15) }
local REACH = 6.4 -- stand this close and the column turns
local TURN = 0.7 -- seconds per turn
local ROUND = 30 -- seconds until the box picks another color
local SIDES = #Palette

local Chromatic = {}
Chromatic.__index = Chromatic

function Chromatic.new(room)
	local self = setmetatable({ room = room, columns = {}, target = room.rng:NextInteger(1, SIDES) }, Chromatic)
	self.box = Build.model(room.model, "Box")
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do Build.part(self.box, V(0.8, 8, 0.8), room.cf * C(BOX + V(x * 3.6, 4, z * 3.6)), RGB(104, 116, 142)) end
	end
	self.core = Build.part(self.box, V(7, 7.4, 7), room.cf * C(BOX + V(0, 3.9, 0)), Palette[self.target].color, nil, { Name = "Core" })

	for i, pos in COLUMNS do
		local colors = {}
		for k = 1, SIDES do colors[k] = k end
		room.rng:Shuffle(colors)
		-- faces the box: side 1 starts out pointing at it
		local base = room.cf * CFrame.lookAt(pos, BOX)
		local length = (BOX - pos).Magnitude - 9
		Build.disc(room.model, REACH * 2, 0.12, base * C(0, 0.08, 0), RGB(122, 167, 255), Enum.Material.Neon, Build.SOFT)
		Build.disc(room.model, REACH * 2 - 0.7, 0.14, base * C(0, 0.09, 0), RGB(34, 46, 72), nil, Build.SOFT)
		Build.disc(room.model, 7, 6, base * C(0, 3, 0), RGB(0, 0, 0), nil, { Transparency = 1 }) -- solid middle
		local beam = Build.part(room.model, V(1.6, 0.5, length), base * C(0, 0.5, -4.4 - length / 2), RGB(255, 255, 255), nil, { CanCollide = false, Name = "Beam" .. i })
		local root = Build.rigid(room.model, "Column", base, function(parent)
			Build.disc(parent, 6, 5.6, base * C(0, 2.8, 0), RGB(58, 70, 104))
			for k = 1, SIDES do
				local side = base * A(0, (k - 1) * 2 * math.pi / SIDES, 0)
				Build.part(parent, V(3.7, 5.4, 0.7), side * C(0, 2.7, -3.1), Palette[colors[k]].color, nil, { Name = "Side" })
				Build.part(parent, V(1.7, 0.4, 1.7), side * C(0, 5.7, -2.2), Palette[colors[k]].color) -- seen from above
			end
		end)
		self.columns[i] = { pos = pos, base = base, root = root, beam = beam, colors = colors, turns = 0, nextAt = 0 }
		self:refresh(self.columns[i])
	end
	if self:matches() == 4 then self:retarget() end
	return self
end

local function facing(column) return column.colors[(-column.turns) % SIDES + 1] end

function Chromatic:refresh(column) column.beam.Color = Palette[facing(column)].color end

function Chromatic:matches()
	local count = 0
	for _, column in self.columns do
		if facing(column) == self.target then count += 1 end
	end
	return count
end

function Chromatic:retarget()
	self.target = (self.target - 1 + self.room.rng:NextInteger(1, SIDES - 1)) % SIDES + 1
	self.core.Color = Palette[self.target].color
end

function Chromatic:step(now, players)
	if self.solved then return end
	self.until_ = self.until_ or now + ROUND
	if #players == 0 then
		self.until_ = math.max(self.until_, now + ROUND) -- the countdown waits until somebody is here
		return
	end
	for _, column in self.columns do
		local near = false
		for _, p in players do
			if (p.pos - column.pos).Magnitude < REACH then near = true end
		end
		if near and now >= column.nextAt then
			column.nextAt = now + TURN
			column.turns += 1
			TweenService:Create(column.root, TweenInfo.new(0.18), { CFrame = column.base * A(0, column.turns * 2 * math.pi / SIDES, 0) }):Play()
			self:refresh(column)
		end
	end
	if now >= self.until_ then
		self:retarget()
		self.until_ = now + ROUND
	end
	local count = self:matches()
	if count == 4 then
		self.solved = true
		self.box:Destroy()
		self.room.say("All four match! Here is the key")
		self.room.solve(BOX)
	else
		self.room.say(`{count} of 4 match. New color in {math.ceil(self.until_ - now)}`)
	end
end

return Chromatic
