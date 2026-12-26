-- Tomb room 2: find the treasures that weigh exactly as much as the fat cat.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Weights = require(script.Parent.Parent.Weights)
local Props = require(script.Parent.Parent.Props)
local Tomb = require(script.Parent.Parent.Tomb)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part, text = Build.part, Build.text

local GOLD, DEEP, DARK, STONE = RGB(244, 184, 52), RGB(204, 138, 34), RGB(74, 52, 44), RGB(166, 146, 128)
local TOP, ARM, DROP = V(0, 13.2, 1), 11.5, 7.4 -- where the beam turns, its half length, how far the bowls hang down
local BOWL = V(ARM, 0, 1) -- on the floor under the empty bowl
local SPOTS = { V(-20, 0, 18.5), V(-12, 0, 20), V(-4, 0, 20.5), V(4, 0, 20.5), V(12, 0, 20), V(20, 0, 18.5) }
local INSIDE = { V(-1.6, 0.7, 1.2), V(1.6, 0.7, 1.2), V(0, 0.7, -1.7), V(0, 3.1, 0.6), V(-1.7, 3.1, -1.3), V(1.7, 3.1, -1.3) } -- in the bowl
local MOVE = TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- The six treasures, each about 3 studs high. cf: the middle.
local DRAW = {
	function(p, cf) Tomb.pot(p, cf * C(0, -1.5, 0), 2.9, GOLD) end,
	function(p, cf) Props.face(p, "Scarab", 1.9, cf * C(0, -0.5, 0) * A(0, 0.5, 0)) end,
	function(p, cf) -- gold bars
		for i, at in { V(-0.95, -1, 0), V(0.95, -1, 0), V(0, 0, 0) } do
			part(p, V(1.8, 0.95, 3.4), cf * C(at), i == 3 and GOLD or DEEP)
			part(p, V(1.2, 0.1, 2.7), cf * C(at + V(0, 0.48, 0)), RGB(255, 214, 104))
		end
	end,
	function(p, cf) -- a stone block
		part(p, V(2.7, 2.7, 2.7), cf * C(0, -0.1, 0), RGB(150, 138, 130))
		for _, y in { -1.3, 1.1 } do part(p, V(2.95, 0.5, 2.95), cf * C(0, y, 0), RGB(178, 166, 154)) end
	end,
	function(p, cf) Tomb.pyramid(p, cf * C(0, -1.5, 0), 3.8, 3, RGB(228, 176, 104), Enum.Material.SmoothPlastic) end,
	function(p, cf) -- a ruby on a golden foot
		Build.disc(p, 2.4, 0.5, cf * C(0, -1.3, 0), GOLD)
		Build.disc(p, 1.2, 0.8, cf * C(0, -0.8, 0), DEEP)
		part(p, V(1.9, 1.9, 1.9), cf * C(0, 0.6, 0) * A(rad(45), 0, rad(35.3)), RGB(222, 40, 70), nil, { Reflectance = 0.1 })
	end,
}

local Scales = {}
Scales.__index = Scales

local function tablet(m, cf, words) -- leaning back, to be read from above
	local h = cf * C(0, 1.5, 0) * A(rad(-40), 0, 0)
	part(m, V(7.4, 3.8, 0.8), h, STONE)
	part(m, V(6.8, 3.2, 0.2), h * C(0, 0, 0.4), RGB(214, 178, 132))
	return text(part(m, V(6.4, 2.8, 0.1), h * C(0, 0, 0.52), STONE, nil, { Transparency = 1, CanCollide = false }), words, DARK, 32)
end

local function bowl(m, name, cf) -- cf: the hook it hangs from
	return Build.rigid(m, name, cf, function(p)
		for i = 0, 2 do
			local top, rim = cf.Position, (cf * A(0, i * math.pi * 2 / 3, 0) * C(0, -DROP + 0.5, -4)).Position
			part(p, V(0.24, 0.24, (top - rim).Magnitude), CFrame.lookAt((top + rim) / 2, rim), DEEP)
		end
		Build.blob(p, V(8.6, 2.8, 8.6), cf * C(0, -DROP - 0.1, 0), DEEP)
		Build.disc(p, 8.9, 0.5, cf * C(0, -DROP + 0.4, 0), GOLD)
		Build.disc(p, 7.9, 0.54, cf * C(0, -DROP + 0.42, 0), RGB(170, 108, 30))
		Build.blob(p, V(1, 1, 1), cf, GOLD)
	end)
end

-- Where the beam and the two bowls are when the cat is `diff` heavier.
local function pose(room, diff)
	local angle = diff == 0 and 0 or math.sign(diff) * math.clamp(3 + math.abs(diff) * 0.8, 3, 14)
	local beam, flat = room.cf * C(TOP) * A(0, 0, rad(angle)), room.cf.Rotation
	return beam, flat + (beam * V(-ARM, 0, 0)), flat + (beam * V(ARM, 0, 0))
end

function Scales.new(room)
	local self = setmetatable({ room = room, things = {}, load = {}, guard = {} }, Scales)
	local puzzle, m = Weights.puzzle(room.rng, #SPOTS, 11), room.model
	self.cat = puzzle.cat

	-- the scale: a post, a beam and two bowls
	local foot = room.cf * C(TOP.X, 0, TOP.Z)
	Build.disc(m, 8, 0.8, foot * C(0, 0.4, 0), DEEP)
	Build.disc(m, 6.4, 0.8, foot * C(0, 1.1, 0), GOLD)
	Build.disc(m, 1.7, 12, foot * C(0, 7, 0), GOLD)
	for _, y in { 2.2, 4, 10.6 } do Build.disc(m, 2.6, 0.7, foot * C(0, y, 0), y == 4 and RGB(22, 128, 134) or DEEP) end
	Build.blob(m, V(1.8, 3, 1.8), foot * C(0, TOP.Y + 2, 0), GOLD, nil, Build.SOFT)
	-- built the way it hangs at the start: welded parts do not follow until the room is in the world
	local pivot, left, right = pose(room, self.cat)
	self.beam = Build.rigid(m, "ScaleBeam", pivot, function(p)
		part(p, V(ARM * 2, 0.9, 0.9), pivot, GOLD, nil, { Shape = Enum.PartType.Cylinder })
		Build.wheel(p, 2.6, 1.6, pivot, DEEP)
		for _, s in { -1, 1 } do
			Build.wheel(p, 1.8, 1, pivot * C(s * ARM, 0, 0), DEEP)
			part(p, V(ARM * 0.5, 1.3, 1.3), pivot * C(s * ARM * 0.36, 0, 0), DEEP, nil, { Shape = Enum.PartType.Cylinder })
		end
	end)
	self.left, self.right = bowl(m, "CatBowl", left), bowl(m, "EmptyBowl", right)
	-- the cat sits in the left bowl
	local fat = Props.face(self.left, "FatCat", 6.8, self.left.CFrame * C(0, -DROP + 4, 0.9) * A(0, 0.25, 0), { Massless = true })
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1, weld.Parent = self.left, fat, fat
	fat.Anchored = false
	for _, s in { -1, 1 } do -- stones under the bowls keep people from standing in them
		local under = room.cf * C(s * ARM, 0, BOWL.Z)
		Build.disc(m, 8.4, 0.9, under * C(0, 0.45, 0), STONE)
		Build.disc(m, 7.6, 0.2, under * C(0, 0.95, 0), s == 1 and RGB(22, 128, 134) or RGB(196, 142, 86), nil, Build.SOFT)
		Build.disc(m, 7, 14, under * C(0, 7, 0), STONE, nil, { Transparency = 1 })
	end
	tablet(m, room.cf * C(-ARM, 0, 10), `CAT: {self.cat}`)
	self.sign = tablet(m, room.cf * C(ARM, 0, 10), "0")

	local order = { 1, 2, 3, 4, 5, 6 }
	room.rng:Shuffle(order)
	for i, spot in SPOTS do
		local home = room.cf * C(spot + V(0, 1.9, 0))
		Build.disc(m, 5.4, 0.3, room.cf * C(spot + V(0, 0.15, 0)), STONE, nil, Build.SOFT)
		Build.disc(m, 4.6, 0.36, room.cf * C(spot + V(0, 0.15, 0)), RGB(196, 142, 86), nil, Build.SOFT)
		local root = Build.rigid(m, "Treasure" .. i, home, function(p) DRAW[order[i]](p, home) end)
		root:SetAttribute("Weight", puzzle.weights[i])
		self.things[i] = { root = root, home = home, kind = "Treasure", spot = spot, weight = puzzle.weights[i] }
	end
	return self
end

-- Swing the beam and the bowls to where the weights pull them.
function Scales:settle()
	local sum = 0
	for _, thing in self.load do sum += thing.weight end
	local diff = self.cat - sum
	local pivot, left, right = pose(self.room, diff)
	local function go(root, cf)
		TweenService:Create(root, MOVE, { CFrame = cf }):Play()
	end
	go(self.beam, pivot)
	go(self.left, left)
	go(self.right, right)
	for i, thing in self.load do go(thing.root, right * C(INSIDE[i] + V(0, -DROP + 1.4, 0))) end
	self.sign.Text = tostring(sum)
	if diff == 0 then
		self.solved = true
		self.sign.TextColor3 = RGB(20, 130, 60)
		self.room.say("Perfect balance! Here is your ankh")
		self.room.solve(V(0, 0, 11))
	elseif #self.load > 0 then
		self.room.say(diff > 0 and "The cat is heavier" or "Too heavy! Start over with the red button", diff < 0 and "bad" or nil)
	end
end

function Scales:step(_, players)
	if self.solved then return end
	local items, seen = self.room.items, {}
	for _, p in players do
		seen[p.player] = true
		-- after picking up or putting down you have to step away first, or it would jump back and forth
		local guard = self.guard[p.player]
		if guard then
			if (p.pos - guard.at).Magnitude < guard.reach then continue end
			self.guard[p.player] = nil
		end
		local held = items:holding(p.player)
		if held and held.kind == "Treasure" then
			if (p.pos - BOWL).Magnitude < 6.6 then -- in it goes, and there it stays
				items:release(p.player, held.root.CFrame)
				table.insert(self.load, held)
				self:settle()
				if self.solved then return end
			elseif (p.pos - held.spot).Magnitude < 3.2 then
				items:release(p.player)
				self.guard[p.player] = { at = held.spot, reach = 4.6 }
			end
		elseif not held then
			for _, thing in self.things do
				if not thing.holder and not table.find(self.load, thing) and (p.pos - thing.spot).Magnitude < 3.2 and items:take(p.player, thing) then
					self.guard[p.player] = { at = thing.spot, reach = 4.6 }
					break
				end
			end
		end
	end
	for player in self.guard do
		if not seen[player] then self.guard[player] = nil end
	end
end

return Scales
