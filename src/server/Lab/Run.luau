-- One team's run through the lab, from arriving to being back in the lobby.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Build = require(Shared.Build)
local World = require(script.Parent.World)
local Items = require(script.Parent.Items)
local LOGIC = {
	require(script.Parent.Rooms.Arrival),
	require(script.Parent.Rooms.Shapes),
	require(script.Parent.Rooms.ThreeInRow),
	require(script.Parent.Rooms.Spectrum),
	require(script.Parent.Rooms.Glitch),
	require(script.Parent.Rooms.Chromatic),
	require(script.Parent.Rooms.Reflection),
	require(script.Parent.Rooms.Sudoku),
	require(script.Parent.Rooms.Alchemy),
}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local SETTINGS = Config.Lab
local TICK = 0.1

local Run = {}
Run.__index = Run
local byPlayer, slots, nextId = {}, {}, 0

local folder = Instance.new("Folder")
folder.Name = "Labs"
folder.Parent = workspace

local function rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return humanoid and humanoid.Health > 0 and root or nil
end

function Run.of(player) return byPlayer[player] end

function Run.start(team)
	local slot = 1
	while slots[slot] do slot += 1 end
	slots[slot] = true
	nextId += 1

	local model = Instance.new("Model")
	model.Name = "Lab" .. nextId
	model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	local self = setmetatable({
		slot = slot, model = model, items = Items.new(), players = {}, rooms = {}, keys = {}, locks = {}, connections = {},
		rng = Random.new(), startAt = workspace:GetServerTimeNow() + SETTINGS.CountIn, state = "countin",
	}, Run)
	self.world = World.build(model, C(1500 + (slot - 1) * 700, 0, 0))
	for n, shell in self.world.rooms do
		shell.seed = self.rng:NextInteger(1, 2 ^ 31 - 1)
		self:fill(n)
		self.locks[n] = false
		shell.help.Triggered:Connect(function(player) self:help(player, n) end)
	end
	model:SetAttribute("StartAt", self.startAt)

	local i = 0
	for _, player in team do
		if player.Parent == Players and not byPlayer[player] then
			i += 1
			byPlayer[player] = self
			self.players[player] = { spot = i, movedAt = 0 }
			model:AddPersistentPlayer(player)
			table.insert(self.connections, player.CharacterAdded:Connect(function(character)
				character:WaitForChild("HumanoidRootPart", 10)
				task.wait(0.2)
				if byPlayer[player] == self then self:arrive(player) end
			end))
		end
	end
	model.Parent = folder
	for player in self.players do
		player:SetAttribute("Lab", model.Name)
		self:arrive(player)
	end
	task.spawn(function()
		while self.state ~= "gone" do
			self:step(workspace:GetServerTimeNow())
			task.wait(TICK)
		end
	end)
	return self
end

-- Put the puzzle into room n. The same seed gives the same puzzle again.
function Run:fill(n)
	local shell = self.world.rooms[n]
	local room = { model = shell.model, cf = shell.cf, rng = Random.new(shell.seed), items = self.items }
	room.say = function(message) shell.model:SetAttribute("Say", message) end
	room.solve = function(at) -- at: where the key shows up, seen from the middle of the room
		local home = shell.cf * C(at + V(0, 3, 0))
		self.keys[n] = { root = Build.key(shell.model, "Key", home, tostring(n)), home = home, kind = "Key", lock = n }
		return self.keys[n]
	end
	self.rooms[n] = LOGIC[n].new(room)
end

-- Somebody confirmed "start this room over": same puzzle, from the beginning. Everybody in it goes back to the door.
-- Not possible any more once its key has been picked up.
function Run:reset(player)
	local state, now = self.players[player], workspace:GetServerTimeNow()
	local n = state and state.room
	local shell = n and self.world.rooms[n]
	if self.state ~= "running" or not shell or not rootOf(player) or not shell.reset.Enabled or now < (shell.resetAt or 0) then return end
	shell.resetAt = now + 2
	for other, otherState in self.players do
		if otherState.room == n then self.items:release(other) end
	end
	for _, thing in shell.model:GetChildren() do
		if thing.Name ~= "Shell" then thing:Destroy() end
	end
	self.keys[n] = nil
	shell.model:SetAttribute("Say", nil)
	self:fill(n)
	for other, otherState in self.players do
		if otherState.room == n and rootOf(other) then self:enter(other, n) end
	end
	self:news(`{player.DisplayName} started {SETTINGS.Rooms[n].Name} over`)
end

function Run:news(message)
	self.model:SetAttribute("News", message)
	self.model:SetAttribute("NewsId", (self.model:GetAttribute("NewsId") or 0) + 1)
end

-- Solved: no more help or starting over, the buttons go dark.
function Run:closeButtons(n)
	local shell = self.world.rooms[n]
	for _, prompt in { shell.help, shell.reset } do
		prompt.Enabled = false
		prompt.Parent.Color = Color3.fromRGB(96, 104, 124)
		local ring = prompt.Parent.Parent.Ring
		ring.Color, ring.Material = Color3.fromRGB(58, 70, 104), Enum.Material.SmoothPlastic
	end
end

-- Somebody pressed the help button. Everybody in that room sees the hint until they walk out.
-- The first time costs the team time; after that the hint of this room is free.
function Run:help(player, n)
	local state, prompt = self.players[player], self.world.rooms[n].help
	if self.state ~= "running" or not state or state.room ~= n or not prompt.Enabled then return end
	for other, otherState in self.players do
		if otherState.room == n then other:SetAttribute("Hint", n) end
	end
	if prompt:GetAttribute("Paid") then return end
	prompt:SetAttribute("Paid", true)
	self.model:SetAttribute("Penalty", (self.model:GetAttribute("Penalty") or 0) + SETTINGS.HelpCost)
	self:news(`{player.DisplayName} asked for help: +{SETTINGS.HelpCost} seconds`)
end

-- Put a player in the hall (first arrival, or after a respawn).
function Run:arrive(player)
	local state, root = self.players[player], rootOf(player)
	if not root then return end
	state.room = nil
	player:SetAttribute("Room", nil)
	player:SetAttribute("Hint", nil)
	self:move(player, self.world.at * C((state.spot - 2.5) * 6, 3.2, 26))
	root.Anchored = self.state == "countin"
end

function Run:move(player, cf)
	local state = self.players[player]
	state.movedAt = workspace:GetServerTimeNow()
	player.Character:PivotTo(cf)
end

-- Just inside room n, with the door behind them.
function Run:enter(player, n)
	self:move(player, self.world.rooms[n].door * C(self.rng:NextNumber(-2, 2), 3.2, 8) * A(0, math.pi, 0))
end

-- true when someone walked into a doorway
local function through(door, position)
	local p = door:PointToObjectSpace(position)
	return math.abs(p.X) < 4.6 and p.Z < 2.8 and p.Z > -6 and p.Y < 14
end

function Run:step(now)
	if next(self.players) == nil then return self:close() end
	if self.state == "countin" then
		if now < self.startAt then return end
		self.state = "running"
		for player in self.players do
			local root = rootOf(player)
			if root then root.Anchored = false end
		end
	end

	local inside, hallFolk = {}, {}
	for n in self.rooms do inside[n] = {} end
	for player, state in self.players do
		local root = rootOf(player)
		if not root then
			self.items:release(player)
			continue
		end
		if now - state.movedAt < 0.6 then continue end
		if state.room then
			local shell = self.world.rooms[state.room]
			if through(shell.door, root.Position) then
				local held = self.items:holding(player)
				if held and held.kind ~= "Key" then self.items:release(player) end
				local portal = self.world.portals[state.room]
				state.room = nil
				player:SetAttribute("Room", nil)
				player:SetAttribute("Hint", nil)
				self:move(player, portal * C(self.rng:NextNumber(-2, 2), 3.2, 9) * A(0, math.pi, 0))
			else
				local at = shell.cf:PointToObjectSpace(root.Position)
				table.insert(inside[state.room], { player = player, pos = V(at.X, 0, at.Z) })
			end
		else
			table.insert(hallFolk, { player = player, state = state, pos = self.world.at:PointToObjectSpace(root.Position) })
			if self.state == "running" and not self.items:holding(player) then
				for n, portal in self.world.portals do
					if through(portal, root.Position) then
						state.room = n
						player:SetAttribute("Room", n)
						self:enter(player, n)
						break
					end
				end
			end
		end
	end

	for n, logic in self.rooms do
		if self.state == "running" then logic:step(now, inside[n]) end
		self.model.Hall["Door" .. n]:SetAttribute("Inside", #inside[n])
		local key = self.keys[n]
		if key and not key.holder and not self.locks[n] then
			local at = self.world.rooms[n].cf:PointToObjectSpace(key.home.Position)
			for _, p in inside[n] do
				if (p.pos - V(at.X, 0, at.Z)).Magnitude < 3.6 and self.items:take(p.player, key) then
					self:news(`{p.player.DisplayName} has key {n}!`)
					self:closeButtons(n)
					break
				end
			end
		end
	end

	-- keys go into the keyhole beside the big door
	for _, p in hallFolk do
		local key = self.items:holding(p.player)
		if key and key.lock and Vector2.new(p.pos.X - World.KEYHOLE.X, p.pos.Z + World.HALL.Z / 2 - 7).Magnitude < 6 then
			self.locks[key.lock] = true -- used: nobody can pick it up again
			task.spawn(self.useKey, self, p.player, key)
		end
	end

	if self.state == "open" then
		for _, p in hallFolk do
			if p.pos.Z < -World.HALL.Z / 2 - 8 then
				p.state.out = true
				self.firstOut = self.firstOut or now
			end
		end
		local waiting = 0
		for _, state in self.players do if not state.out then waiting += 1 end end
		self.model:SetAttribute("Waiting", self.firstOut and waiting or nil)
		if self.firstOut and (waiting == 0 or now > self.firstOut + SETTINGS.StragglerWait) then
			self.state, self.closeAt = "done", now + SETTINGS.ReturnAfter
			self.model:SetAttribute("Time", now - self.startAt + (self.model:GetAttribute("Penalty") or 0))
		end
	elseif self.state == "done" and now >= self.closeAt then
		self:close()
	end
end

-- The key slides into the keyhole and turns, then its lock opens.
function Run:useKey(player, key)
	local hole = self.world.at * C(World.KEYHOLE + V(0, 0.7, 0)) * A(0, -math.pi / 2, 0) -- tip towards the wall
	key.root.Name = "UsedKey" -- the client only floats things called "Key"
	self.items:release(player, hole * C(5, 0, 0))
	local function glide(seconds, cf)
		local tween = TweenService:Create(key.root, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { CFrame = cf })
		tween:Play()
		tween.Completed:Wait()
	end
	glide(0.4, hole * C(1.4, 0, 0))
	glide(0.35, hole * C(1.4, 0, 0) * A(math.pi / 2, 0, 0))
	task.wait(0.15)
	if self.state == "gone" then return end
	key.root:Destroy()
	self.opened = (self.opened or 0) + 1
	self.model:SetAttribute("Lock" .. key.lock, true)
	local total = 0
	for _ in self.locks do total += 1 end
	if self.opened < total then
		self:news(`{player.DisplayName} opened lock {key.lock}!`)
		return
	end
	self:news("THE BIG DOOR IS OPEN! GET OUT!")
	self.state = "open"
	self.model:SetAttribute("Open", true)
	task.wait(2.3) -- until it has swung open
	local blocker = self.model:FindFirstChild("VaultBlocker", true)
	if blocker then blocker.CanCollide = false end
end

-- One player goes back to the lobby; the rest play on.
function Run:leave(player)
	if byPlayer[player] ~= self then return end
	self.items:release(player)
	self.players[player], byPlayer[player] = nil, nil
	for _, name in { "Lab", "Room", "Hint", "Carry" } do player:SetAttribute(name, nil) end
	local root = rootOf(player)
	if root and player.Parent then
		root.Anchored = false
		player.Character:PivotTo(C(self.rng:NextNumber(-8, 8), 4, 64))
	end
end

function Run:close()
	if self.state == "gone" then return end
	self.state = "gone"
	for player in table.clone(self.players) do self:leave(player) end
	for _, c in self.connections do c:Disconnect() end
	slots[self.slot] = nil
	task.delay(1, function() self.model:Destroy() end)
end

Players.PlayerRemoving:Connect(function(player)
	if byPlayer[player] then byPlayer[player]:leave(player) end
end)

return Run
