-- Submarine room 1: water shoots out of holes. Plug each one with the patch of the same shape before the room is full.
local Build = require(game.ReplicatedStorage.Shared.Build)
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local Pads = require(script.Parent.Parent.Toys.Pads)
local Sea = require(script.Parent.Sea)
local V, C = Vector3.new, CFrame.new
local part, QUIET, K = Build.part, Sea.QUIET, Sea.C

local WAVES = { 2, 3, 4, 5 } -- leaks at once. One more for every extra player
local FULL = 150 -- seconds until the room is full with one leak open
local DRAIN = 4 -- seconds to pump a full room dry
local LOW, HIGH = -0.4, 3.6 -- height of the water
local DWELL = 0.2
local RACK, GAP = 19.4, 7
local PLATES = {}
for _, z in { -10, -0.5, 9 } do for _, x in { -16, 0, 16 } do table.insert(PLATES, V(x, 0, z)) end end
local COLORS = { star = K.YELLOW, heart = K.RED, drop = K.BLUE, moon = K.PURPLE, plus = K.LIME, flower = K.PINK }

local Leaks = {}
Leaks.__index = Leaks

local function rack(i) return V((i - 3.5) * GAP, 0, RACK) end

function Leaks.new(room)
	local self = setmetatable({ room = room, on = {}, open = {}, fixed = {}, patches = {}, wave = 0, due = 0, level = 0, rate = 0, since = workspace:GetServerTimeNow(), told = {} }, Leaks)
	local m, cf = room.model, room.cf
	-- fat pipes from plate to plate
	for i, at in PLATES do
		for _, step in { 1, 3 } do
			local to = PLATES[i + step]
			if to and (step == 3 or i % 3 ~= 0) then
				local mid, long = (at + to) / 2, (to - at).Magnitude
				local aim = cf * CFrame.lookAt(mid + V(0, 0.1, 0), to + V(0, 0.1, 0))
				Build.wheel(m, 1.7, long, aim, step == 1 and K.CORAL or K.GREEN, nil, QUIET)
				for _, k in { -0.18, 0.18 } do Build.wheel(m, 2.1, 0.8, aim * C(0, 0, k * long), K.BRASS, nil, QUIET) end
			end
		end
	end
	for _, at in PLATES do
		Build.disc(m, 7.6, 1, cf * C(at + V(0, 0.5, 0)), K.COPPER, nil, Build.SOFT)
		Build.disc(m, 6.8, 1.1, cf * C(at + V(0, 0.5, 0)), K.STEEL, nil, Build.SOFT)
		for i = 1, 8 do Build.blob(m, V(0.6, 0.4, 0.6), cf * C(at) * CFrame.Angles(0, i * math.pi / 4, 0) * C(0, 1, 3.55), K.BRASS, nil, QUIET) end
	end
	-- the patches: take one, there is always another
	part(m, V(GAP * 6 + 0.6, 0.3, 6.6), cf * C(0, 0.15, RACK), K.WOOD, nil, Build.SOFT)
	local pieces = Build.model(m, "Pieces")
	for i, kind in Sea.SHAPES do
		Build.disc(m, 6, 0.36, cf * C(rack(i) + V(0, 0.16, 0)), COLORS[kind]:Lerp(K.CREAM, 0.5), nil, Build.SOFT)
		local home = cf * C(rack(i) + V(0, 0.6, 0))
		self.patches[i] = { kind = "Patch", shape = kind, home = home, spares = {} }
		self:spare(i, pieces)
	end
	self.pieces = pieces
	local water = part(Sea.movers(m), V(49.6, 0.5, 49.6), cf * C(0, LOW, 0), K.WATER, nil, { Transparency = 0.42, CanCollide = false, CastShadow = false, Name = "Water" })
	self.water = water
	self:flow(workspace:GetServerTimeNow(), 0)
	return self
end

function Leaks:spare(i, folder) -- a new patch on the rack
	local p = self.patches[i]
	local item = { kind = "Patch", shape = p.shape, home = p.home, rack = i }
	item.root = Build.rigid(folder, "Piece", p.home, function(root)
		Build.disc(root, 4.6, 0.3, p.home, K.BRASS, nil, QUIET)
		Sea.shape(root, p.shape, p.home * C(0, 0.2, 0), 3.7, COLORS[p.shape], K.BRASS)
	end)
	p.item = item
end

function Leaks:now(now) return math.clamp(self.level + self.rate * (now - self.since), 0, 1) end

function Leaks:flow(now, rate) -- the water goes up or down at another speed from now on
	self.level, self.since, self.rate = self:now(now), now, rate
	local function pose(k) return self.room.cf * C(0, LOW + (HIGH - LOW) * k, 0) end
	local goal = rate > 0 and 1 or rate < 0 and 0 or self.level
	Motion.go(self.water, pose(self.level), pose(goal), now, rate == 0 and 0 or math.abs(goal - self.level) / math.abs(rate))
end

function Leaks:count()
	local n = 0
	for _ in self.open do n += 1 end
	return n
end

function Leaks:burst(many)
	local spots, kinds = {}, table.clone(Sea.SHAPES)
	for i in PLATES do table.insert(spots, i) end
	self.room.rng:Shuffle(spots)
	self.room.rng:Shuffle(kinds)
	for n = 1, many do
		local i = spots[n]
		if self.fixed[i] then self.fixed[i]:Destroy() self.fixed[i] = nil end
		local hole = Build.model(self.room.model, "Leak")
		local at = self.room.cf * C(PLATES[i] + V(0, 1.1, 0))
		Sea.shape(hole, kinds[n], at, 5, K.DEEP, K.STEEL)
		hole:SetAttribute("Shape", kinds[n]) -- for the test bot
		hole:SetAttribute("Spot", PLATES[i])
		local source = part(hole, V(1, 0.2, 1), at * C(0, 0.2, 0), K.WATER, nil, Build.GHOST)
		Sea.spray(source, 16, 11)
		self.open[i] = { shape = kinds[n], model = hole }
	end
end

function Leaks:plug(i)
	local leak = self.open[i]
	leak.model:Destroy()
	self.open[i] = nil
	local lid = Build.model(self.room.model, "Lid")
	local at = self.room.cf * C(PLATES[i] + V(0, 1.1, 0))
	Build.disc(lid, 5.6, 0.3, at, K.BRASS, nil, Build.SOFT)
	Sea.shape(lid, leak.shape, at * C(0, 0.2, 0), 4.2, COLORS[leak.shape], K.BRASS)
	self.fixed[i] = lid
end

function Leaks:use(player, spot)
	local items = self.room.items
	local held = items:holding(player)
	if held and held.kind ~= "Patch" then return end
	if spot < 0 then
		if held then
			local same = held.rack == -spot
			items:release(player)
			held.root:Destroy()
			if same then return end
		end
		local item = self.patches[-spot].item
		if items:take(player, item) then self:spare(-spot, self.pieces) end
		return
	end
	if not held then
		self.room.say("Fetch the patch with the same shape!")
	elseif held.shape ~= self.open[spot].shape then
		self.room.say("That patch does not fit here", "bonk")
	else
		items:release(player)
		held.root:Destroy()
		self:plug(spot)
		local left = self:count()
		self.room.say(left > 0 and `Plugged! {left} to go` or "All dry! For now...")
	end
end

function Leaks:step(now, players)
	if self.solved then return end
	Pads.step(self.on, now, players, DWELL, function(p)
		for i = 1, 6 do if (p.pos - rack(i)).Magnitude < 2.9 then return -i end end
		for i in self.open do if (p.pos - PLATES[i]).Magnitude < 3.8 then return i end end
		return nil
	end, function(player, spot) return self:use(player, spot) end)

	for _, item in self.pieces:GetChildren() do -- a patch somebody dropped by leaving
		if item.Anchored and not item:FindFirstChild("Carry") then
			local mine = false
			for _, p in self.patches do mine = mine or p.item.root == item end
			if not mine then item:Destroy() end
		end
	end

	local open = self:count()
	if self.running and open == 0 then
		self.running, self.due = false, now + 2.6
		if self.wave == #WAVES then
			self.solved = true
			self:flow(now, -1 / DRAIN)
			self.room.say("Not one leak left! Your pearl is by the door")
			self.room.solve(V(0, 0, -16.5))
			return
		end
	end
	if #players > 0 and not self.running and now >= self.due then
		self.wave += 1
		self.running = true
		self:burst(math.min(6, WAVES[self.wave] + #players - 1))
		self.room.say(self.wave == 1 and "Leaks! Plug them with the patch of the same shape" or `More leaks! {self.wave} of {#WAVES}`, "splash")
		open = self:count()
	end
	local rate = #players == 0 and 0 or open > 0 and open / FULL or -1 / DRAIN
	if rate ~= self.rate and not (rate < 0 and self:now(now) <= 0 and self.rate == 0) then self:flow(now, rate) end
	if self.rate < 0 and self:now(now) <= 0 then self:flow(now, 0) end
	if self:now(now) >= 1 then -- full: pump it out and do this wave again
		for _, leak in self.open do leak.model:Destroy() end
		self.open, self.running = {}, false
		self.wave -= 1
		self.due = now + DRAIN + 1
		self:flow(now, -1 / DRAIN)
		self.room.say("The room is full of water! Pumping it out, then try again", "splash")
		for _, p in players do
			local held = self.room.items:holding(p.player)
			if held and held.kind == "Patch" then
				self.room.items:release(p.player)
				held.root:Destroy()
			end
			self.room.back(p.player)
		end
	end
end

return Leaks
