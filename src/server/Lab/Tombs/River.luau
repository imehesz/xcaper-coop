-- Tomb room 8: bring the cat, the mouse and the cheese over the river. The raft takes one of them at a time, and
-- whoever is left on a bank without the raft gets hungry: the cat chases the mouse, the mouse eats the cheese.
local TweenService = game:GetService("TweenService")
local Build = require(game.ReplicatedStorage.Shared.Build)
local Props = require(script.Parent.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part = Build.part
local NEON = Enum.Material.Neon

local NEAR, FAR = -8, 13 -- where the banks end
local DOCK = { -4.2, 9.2 } -- middle of the raft at each bank
local BANK = { -12.5, 18 } -- where the three wait
local HIGH = 0.6 -- of the banks
local RIDE, BOARD, DRIFT = 2, 0.8, 1.5 -- seconds: on the way, before it leaves, before it comes back empty
local BRIDGE = 9 -- x of the crocodile bridge
local THINGS = {
	{ kind = "Cat", model = "FatCat", size = 5, x = -14 },
	{ kind = "Mouse", model = "Mouse", size = 4, x = 10 },
	{ kind = "Cheese", model = "Cheese", size = 3.2, x = 18.5 },
}
local HUNGRY = { { 1, 2, "The cat chased the mouse away! Try again" }, { 2, 3, "The mouse ate the cheese! Try again" } }
local SANDY, EDGE, LOG = RGB(222, 182, 124), RGB(166, 124, 82), RGB(150, 98, 56)
local GOLD, DULL = RGB(255, 206, 96), RGB(150, 112, 74)

local River = {}
River.__index = River

function River.new(room)
	local self = setmetatable({ room = room, things = {}, crocs = {}, guard = {}, side = 1, fresh = {}, welds = {} }, River)
	local m, rng = room.model, room.rng
	part(m, V(49.4, 0.24, FAR - NEAR), room.cf * C(0, 0.13, (NEAR + FAR) / 2), RGB(34, 122, 190), nil, Build.SOFT)
	for _ = 1, 16 do -- light on the waves
		part(m, V(rng:NextNumber(2, 5), 0.06, 0.3), room.cf * C(rng:NextNumber(-21, 21), 0.27, rng:NextNumber(NEAR + 1.5, FAR - 1.5)), RGB(120, 200, 236), nil, Build.SOFT)
	end
	for _, bank in { { -24.8, NEAR }, { FAR, 24.8 } } do
		local deep = bank[2] - bank[1]
		part(m, V(49.4, HIGH, deep), room.cf * C(0, HIGH / 2, bank[1] + deep / 2), SANDY)
	end
	for _, z in { NEAR, FAR } do part(m, V(49.4, 0.5, 0.8), room.cf * C(0, 0.27, z), EDGE, nil, Build.SOFT) end
	for _, x in { -22.5, -19.5, 22.5 } do -- reeds
		for k = 0, 4 do
			local cf = room.cf * C(x + rng:NextNumber(-1.2, 1.2), 0, NEAR + 1 + rng:NextNumber(-0.8, 0.8)) * A(rng:NextNumber(-0.12, 0.12), 0, rng:NextNumber(-0.12, 0.12))
			local h = 3 + k * 0.5
			Build.disc(m, 0.28, h, cf * C(0, h / 2, 0), RGB(86, 150, 62), nil, Build.SOFT)
			Build.disc(m, 0.6, 1.1, cf * C(0, h, 0), RGB(122, 78, 44), nil, Build.SOFT)
		end
	end

	-- the raft
	local at = self:dock(1)
	self.raft = Build.rigid(m, "Raft", at, function(p)
		for i = -3, 3 do
			Build.disc(p, 1.15, 7 - math.abs(i % 2) * 0.5, at * C(i * 1.12, 0, 0) * A(rad(90), 0, 0), i % 2 == 0 and LOG or RGB(172, 118, 70))
		end
		for _, z in { -2.2, 2.2 } do part(p, V(8.1, 0.25, 0.7), at * C(0, 0.55, z), RGB(222, 190, 130)) end
		part(p, V(8, 0.9, 7), at * C(0, 0.05, 0), LOG, nil, { Name = "Deck", Transparency = 1 })
	end)
	self.raft.Deck.CanCollide = true

	for i, t in THINGS do
		for side = 1, 2 do
			local spot = room.cf * C(t.x, HIGH, BANK[side])
			Build.disc(m, 6, 0.14, spot, side == 2 and GOLD or DULL, side == 2 and NEON or nil, Build.SOFT)
			Build.disc(m, 5.3, 0.2, spot, RGB(196, 150, 98), nil, Build.SOFT)
		end
		local home = self:spot(i, 1)
		local root = Build.rigid(m, t.kind, home, function(p) Props.face(p, t.model, t.size, home) end)
		self.things[i] = { root = root, home = home, kind = "Animal", side = 1, index = i }
	end

	for i, c in { { -14, 0, 9, 1 }, { 15, 5.5, 8, -1 }, { -13, 8.5, 6, -1 } } do -- x, z, how far it swims, direction
		local root = Build.rigid(m, "Croc", room.cf * C(c[1], 0.4, c[2]) * A(0, rad(90), 0), function(p) Props.face(p, "Croc", i == 3 and 2.1 or 2.8, p.CFrame) end)
		self.crocs[i] = { root = root, x = c[1], z = c[2], far = c[3], turn = c[4], seed = i * 2 }
	end
	return self
end

function River:dock(side) return self.room.cf * C(0, 0.55, DOCK[side]) end
function River:spot(i, side) return self.room.cf * C(THINGS[i].x, HIGH + THINGS[i].size / 2 + 0.1, BANK[side]) end

function River:settle(thing, side)
	thing.side, thing.home = side, self:spot(thing.index, side)
	thing.root.CFrame = thing.home
end

-- What goes wrong on that bank once the raft has left it? Whatever somebody holds is safe.
function River:trouble(side)
	for _, h in HUNGRY do
		local a, b = self.things[h[1]], self.things[h[2]]
		if a.side == side and b.side == side and not a.holder and not b.holder then return h end
	end
	return nil
end

function River:leave(now, riders, cargo)
	local from = self.side
	self.side, self.arrive, self.cargo, self.leaveAt = 3 - from, now + RIDE, cargo, nil
	self.riders = riders
	if cargo then cargo.side = nil end
	for _, p in riders do
		local root = p.player.Character and p.player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1, w.Parent = self.raft, root, self.raft
			table.insert(self.welds, w)
		end
	end
	self.ride = TweenService:Create(self.raft, TweenInfo.new(RIDE, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = self:dock(self.side) })
	self.ride:Play()
	local bad = not self.solved and self:trouble(from)
	if bad then
		self.lost = true
		self.room.say(bad[3], "bad")
		local eater, food = self.things[bad[1]].root, self.things[bad[2]].root
		TweenService:Create(eater, TweenInfo.new(0.6, Enum.EasingStyle.Back), { CFrame = food.CFrame * C(-2.4, 0, 0.5) }):Play()
		if bad[1] == 1 then
			TweenService:Create(food, TweenInfo.new(1.2), { CFrame = food.CFrame * C(11, 0, 0) }):Play()
		else
			for _, p in food:GetDescendants() do
				if p:IsA("BasePart") then TweenService:Create(p, TweenInfo.new(1), { Transparency = 1 }):Play() end
			end
		end
	end
end

function River:land(now, players)
	for _, w in self.welds do w:Destroy() end
	table.clear(self.welds)
	self.ride:Cancel() -- or its last bit would still move the raft after a new start
	if self.lost and not self.loose then -- let go of the raft first, or it would pull people along when it jumps back
		self.loose, self.arrive = true, now + 0.4
		return
	end
	self.arrive = nil
	self.raft.CFrame = self:dock(self.side)
	if self.lost then -- from the beginning
		self.lost, self.loose, self.cargo, self.side = nil, nil, nil, 1
		self.raft.CFrame = self:dock(1)
		table.clear(self.fresh)
		for _, thing in self.things do
			if thing.holder then self.room.items:release(thing.holder) end
			self:settle(thing, 1)
			for _, p in thing.root:GetDescendants() do if p:IsA("BasePart") then p.Transparency = 0 end end
		end
		for _, p in players do self.room.back(p.player) end
		return
	end
	for _, p in self.riders do self.fresh[p.player] = true end
	local cargo = self.cargo
	self.cargo = nil
	if cargo then
		if cargo.holder then
			self.guard[cargo.holder] = cargo
			self.room.items:release(cargo.holder)
		end
		self:settle(cargo, self.side)
	end
	if self.solved then return end
	local over = 0
	for _, thing in self.things do if thing.side == 2 then over += 1 end end
	if over < 3 then
		if cargo then self.room.say(`{over} of 3 are across`) end
		return
	end
	self.solved = true
	self.room.say("Everybody is across! The crocodiles are your bridge back")
	part(self.room.model, V(4.4, 1.5, FAR - NEAR + 1), self.room.cf * C(BRIDGE, 0.75, (NEAR + FAR) / 2), LOG, nil, { Transparency = 1 })
	Build.disc(self.room.model, 6.4, 0.16, self.room.cf * C(-3, HIGH + 0.06, 18.6), RGB(14, 40, 62), nil, Build.SOFT)
	self.room.solve(V(-3, 0, 20))
end

function River:swim(now)
	for i, c in self.crocs do
		local cf
		if self.solved and i < 3 then
			cf = C(BRIDGE, 0.2, i == 1 and -2.6 or 7.6)
		else
			local t = now % 10000 * 0.35 + c.seed
			local ahead = math.cos(t) * c.turn > 0 and 1 or -1
			cf = C(c.x + math.sin(t) * c.turn * c.far * 0.5, 0.35 + math.sin(t * 5) * 0.12, c.z) * A(0, rad(90 * ahead), 0)
		end
		c.root:SetAttribute("Goal", self.room.cf * cf) -- the client swims there
	end
end

function River:step(now, players)
	if #players > 0 then self:swim(now) end
	local items = self.room.items
	if self.arrive then
		if now >= self.arrive then self:land(now, players) end
	end
	local moving = self.arrive ~= nil
	local aboard, cargo, load, there, others = {}, nil, 0, 0, 0
	local seen = {}
	for _, p in players do
		seen[p.player] = true
		local held = items:holding(p.player)
		local onRaft = not moving and math.abs(p.pos.X) < 4.4 and math.abs(p.pos.Z - DOCK[self.side]) < 3.7
		local riding = false
		if moving then for _, r in self.riders do riding = riding or r.player == p.player end end
		if onRaft then
			table.insert(aboard, p)
			if held and held.kind == "Animal" then
				load += 1
				cargo = held
			end
		else
			self.fresh[p.player] = nil
			if not riding and p.pos.Z > NEAR + 0.4 and p.pos.Z < FAR - 0.4 and p.y < 3.5 then
				if held and held.kind == "Animal" then items:release(p.player) end
				self.room.say(`Splash! {p.player.DisplayName} fell in, and the crocodiles giggle`, "splash")
				self.room.back(p.player)
				continue
			end
		end
		if (p.pos.Z > 2.5) == (self.side == 2) then there += 1 else others += 1 end
		if riding or onRaft or self.solved then continue end

		-- pick up and put down on the banks; step away before the same one does something again
		local last = self.guard[p.player]
		if last then
			if (p.pos - V(THINGS[last.index].x, 0, p.pos.Z)).Magnitude < 4.6 and math.abs(p.pos.Z - BANK[last.side or 1]) < 4.6 then continue end
			self.guard[p.player] = nil
		end
		for i, thing in self.things do
			if not thing.side or (p.pos - V(THINGS[i].x, 0, BANK[thing.side])).Magnitude > 3.4 then continue end
			if held == thing then
				items:release(p.player)
				self.guard[p.player] = thing
			elseif not held and not thing.holder and not self.lost and items:take(p.player, thing) then
				self.guard[p.player] = thing
			end
			break
		end
	end
	for player in self.guard do if not seen[player] then self.guard[player] = nil end end
	for player in self.fresh do if not seen[player] then self.fresh[player] = nil end end
	if moving or #players == 0 then return end

	-- when does the raft leave?
	local ready = #aboard > 0
	for _, p in aboard do if self.fresh[p.player] then ready = false end end -- just arrived: get off first
	if ready and load > 1 then
		if not self.full then self.room.say("Too heavy! The raft only takes one of them", "bad") end
		self.full, ready = true, false
	elseif load < 2 then
		self.full = nil
	end
	local drift = #aboard == 0 and there == 0 and others > 0 -- nobody there who could bring it back
	if not ready and not drift or self.crew ~= #aboard then
		self.crew, self.leaveAt = #aboard, nil
	end
	if ready or drift then
		self.leaveAt = self.leaveAt or now + (drift and DRIFT or BOARD)
		if now >= self.leaveAt then self:leave(now, aboard, cargo) end
	end
end

return River
