-- One team's run through the lab, from arriving to being back in the lobby.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Vote = require(Shared.Vote)
local Records = require(script.Parent.Parent.Records)
local Items = require(script.Parent.Items)
local Helmet = require(script.Parent.Helmet)
-- One world (hall + room shells) and one list of room puzzles per escape, in door order.
local ESCAPES = {
	NeonLab = {
		world = require(script.Parent.World),
		logic = {
			require(script.Parent.Rooms.Arrival),
			require(script.Parent.Rooms.Shapes),
			require(script.Parent.Rooms.ThreeInRow),
			require(script.Parent.Rooms.Spectrum),
			require(script.Parent.Rooms.Glitch),
			require(script.Parent.Rooms.Chromatic),
			require(script.Parent.Rooms.Reflection),
			require(script.Parent.Rooms.Sudoku),
			require(script.Parent.Rooms.Alchemy),
		},
	},
	SpaceStation = {
		world = require(script.Parent.Station),
		logic = {
			require(script.Parent.Space.Airlock),
			require(script.Parent.Space.Drift),
			require(script.Parent.Space.PowerLines),
			require(script.Parent.Space.Belt),
			require(script.Parent.Space.StarMap),
			require(script.Parent.Space.CargoBay),
			require(script.Parent.Space.GravityFlip),
			require(script.Parent.Space.Garden),
			require(script.Parent.Space.RobotRepair),
		},
	},
	PharaohTomb = {
		world = require(script.Parent.Tomb),
		logic = {
			require(script.Parent.Tombs.Sunbeam),
			require(script.Parent.Tombs.Scales),
			require(script.Parent.Tombs.Mummy),
			require(script.Parent.Tombs.Pairs),
			require(script.Parent.Tombs.Pyramid),
			require(script.Parent.Tombs.Torches),
			require(script.Parent.Tombs.Mural),
			require(script.Parent.Tombs.River),
			require(script.Parent.Tombs.Scarabs),
		},
	},
	HauntedMansion = {
		world = require(script.Parent.Mansion),
		logic = {
			require(script.Parent.Mansions.Portraits),
			require(script.Parent.Mansions.Kitchen),
			require(script.Parent.Mansions.Shy),
			require(script.Parent.Mansions.Dinner),
			require(script.Parent.Mansions.Chess),
			require(script.Parent.Mansions.Library),
			require(script.Parent.Mansions.Attic),
			require(script.Parent.Mansions.Mirror),
			require(script.Parent.Mansions.Candles),
		},
	},
	ToyFactory = {
		world = require(script.Parent.Factory),
		logic = { -- the empty ones get their puzzles later
			require(script.Parent.Toys.Sorting),
			require(script.Parent.Toys.Paint),
			require(script.Parent.Toys.Claw),
			require(script.Parent.Toys.Gift),
			require(script.Parent.Toys.Gears),
			require(script.Parent.Toys.Marbles),
			require(script.Parent.Toys.Teddies),
			require(script.Parent.Toys.Yard),
			require(script.Parent.Toys.Parade),
		},
	},
	Submarine = {
		world = require(script.Parent.Sub),
		logic = {
			require(script.Parent.Subs.Leaks),
			require(script.Parent.Subs.Tanks),
			require(script.Parent.Subs.Sonar),
			require(script.Parent.Subs.Flood),
			require(script.Parent.Subs.School),
			require(script.Parent.Subs.Ropes),
			require(script.Parent.Subs.Shuffle),
			require(script.Parent.Subs.Cheeky),
			require(script.Parent.Subs.Bubbles),
		},
	},
}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local SETTINGS = Config.Lab
local TICK = 0.1
local GIVE_UP = 30 -- errors in one room (about 3 seconds) before its key is given away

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

function Run.start(team, id)
	local escape = ESCAPES[id]
	local slot = 1
	while slots[slot] do slot += 1 end
	slots[slot] = true
	nextId += 1

	local model = Instance.new("Model")
	model.Name = "Lab" .. nextId
	model:SetAttribute("Escape", id)
	model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	local self = setmetatable({
		id = id, crew = {}, names = {}, -- user ids of everybody who started, and [user id] = name
		escape = escape, config = Config.Escapes[id], slot = slot, model = model, items = Items.new(), players = {}, rooms = {}, fails = {}, solves = {}, keys = {}, locks = {}, connections = {},
		rng = Random.new(), startAt = workspace:GetServerTimeNow() + SETTINGS.CountIn, state = "countin",
		timeUsed = 0, timeHeld = 0, voteAfter = 0,
	}, Run)
	self.world = escape.world.build(model, C(1500 + (slot - 1) * 700, 0, 0))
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
			table.insert(self.crew, player.UserId)
			self.names[player.UserId] = player.DisplayName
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
	room.say = function(message, sound) -- sound: a name from SoundList, "step" if left out
		shell.model:SetAttribute("Say", message)
		self:noise(n, sound or "step")
	end
	room.sound = function(sound) self:noise(n, sound) end -- without a message
	room.solve = function(at) -- at: where the key shows up, seen from the middle of the room
		local home = shell.cf * C(at + V(0, 3, 0))
		self.keys[n] = { root = self.escape.world.item(shell.model, "Key", home, tostring(n)), home = home, kind = "Key", lock = n }
		self.keys[n].root:SetAttribute("Height", home.Y) -- the client floats it around this
		return self.keys[n]
	end
	room.back = function(player) self:enter(player, n) end -- to the door, for whoever fell
	self.fails[n], self.solves[n] = 0, room.solve
	self.rooms[n] = self.escape.logic[n].new(room)
end

-- The puzzle in room n ran into an error. The other rooms play on; if this one keeps failing,
-- its key shows up by the door, so the team can still get out.
function Run:broken(n, why)
	self.fails[n] += 1
	if self.fails[n] == 1 then warn(`{self.id} room {n} ({self.config.Rooms[n].Name}): {why}`) end
	if self.fails[n] ~= GIVE_UP or self.keys[n] then return end
	local shell = self.world.rooms[n]
	local at = shell.cf:PointToObjectSpace((shell.door * C(0, 0, 10)).Position)
	self.solves[n](V(at.X, 0, at.Z))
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
	self:noise(n, "reset")
	self:fill(n)
	for other, otherState in self.players do
		if otherState.room == n and rootOf(other) then self:enter(other, n) end
	end
	self:news(`{player.DisplayName} started {self.config.Rooms[n].Name} over`)
end

-- A sound for everybody in room n. The number makes the same sound twice in a row count as two.
function Run:noise(n, sound)
	local model = self.world.rooms[n].model
	model:SetAttribute("Sound", sound)
	model:SetAttribute("SoundId", (model:GetAttribute("SoundId") or 0) + 1)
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

-- Somebody pressed the help button; their own screen shows the hint (see HelpButton).
-- The first time costs the team time; after that the hint of this room is free for everybody.
function Run:help(player, n)
	local state, prompt = self.players[player], self.world.rooms[n].help
	if self.state ~= "running" or not state or state.room ~= n or not prompt.Enabled then return end
	if prompt:GetAttribute("Paid") then return end
	prompt:SetAttribute("Paid", true)
	self.model:SetAttribute("Penalty", (self.model:GetAttribute("Penalty") or 0) + SETTINGS.HelpCost)
	self:news(`{player.DisplayName} asked for help: +{SETTINGS.HelpCost} seconds`)
end

-- Time items (see TimeItems). The whole team shares the limit. Saving takes a moment, so a use is
-- first held, then spent or dropped.
function Run:timeTaken() return self.state == "done" and 0 or self.timeUsed + self.timeHeld end

function Run:timeAllowed()
	return (self.state == "running" or self.state == "open") and self.timeUsed + self.timeHeld < Config.TimeItem.Max
end

function Run:holdTime()
	local seconds = Config.TimeItem.Seconds
	local clock = workspace:GetServerTimeNow() - self.startAt + (self.model:GetAttribute("Penalty") or 0)
	if not self:timeAllowed() or clock < (self.timeHeld + 1) * seconds then return false end -- never below zero
	self.timeHeld += 1
	return true
end

function Run:dropTime() self.timeHeld -= 1 end

function Run:spendTime(player)
	self.timeHeld -= 1
	if self.state ~= "running" and self.state ~= "open" then return false end
	self.timeUsed += 1
	self.model:SetAttribute("Penalty", (self.model:GetAttribute("Penalty") or 0) - Config.TimeItem.Seconds)
	self.model:SetAttribute("TimeUsed", self.timeUsed)
	self:news(`{player.DisplayName} turned back the clock: -{Config.TimeItem.Seconds} seconds!`)
	return true
end

-- Put a player in the hall (first arrival, or after a respawn).
function Run:arrive(player)
	local state, root = self.players[player], rootOf(player)
	if not root then return end
	state.room = nil
	player:SetAttribute("Room", nil)
	self:move(player, self.world.at * C((state.spot - 2.5) * 6, 3.2, 26))
	root.Anchored = self.state == "countin"
	if self.config.Helmets then Helmet.wear(player.Character) end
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
	if self.vote then self:countVote() end -- the time may be up
	if self.state == "gone" then return end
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
				self:move(player, portal * C(self.rng:NextNumber(-2, 2), 3.2, 9) * A(0, math.pi, 0))
			else
				local at = shell.cf:PointToObjectSpace(root.Position)
				table.insert(inside[state.room], { player = player, pos = V(at.X, 0, at.Z), y = at.Y })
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
		if self.state == "running" then
			local ok, why = pcall(logic.step, logic, now, inside[n])
			if not ok then self:broken(n, why) end
		end
		self.model.Hall["Door" .. n]:SetAttribute("Inside", #inside[n])
		local key = self.keys[n]
		if key and not key.holder and not self.locks[n] then
			local at = self.world.rooms[n].cf:PointToObjectSpace(key.home.Position)
			for _, p in inside[n] do
				if (p.pos - V(at.X, 0, at.Z)).Magnitude < 3.6 and math.abs(p.y - at.Y) < 6 and self.items:take(p.player, key) then
					self:news(`{p.player.DisplayName} has {self.config.Thing} {n}!`)
					self:closeButtons(n)
					break
				end
			end
		end
	end

	-- keys go into the keyhole beside the big door
	local world = self.escape.world
	for _, p in hallFolk do
		local key = self.items:holding(p.player)
		if key and key.lock and Vector2.new(p.pos.X - world.KEYHOLE.X, p.pos.Z + world.HALL.Z / 2 - 7).Magnitude < 6 then
			self.locks[key.lock] = true -- used: nobody can pick it up again
			task.spawn(self.useKey, self, p.player, key)
		end
	end

	if self.state == "open" then
		for _, p in hallFolk do
			if p.pos.Z < -world.HALL.Z / 2 - 8 then
				p.state.out = true
				self.firstOut = self.firstOut or now
			end
		end
		local waiting = 0
		for _, state in self.players do if not state.out then waiting += 1 end end
		self.model:SetAttribute("Waiting", self.firstOut and waiting or nil)
		if self.firstOut and (waiting == 0 or now > self.firstOut + SETTINGS.StragglerWait) then
			self.state, self.closeAt = "done", now + SETTINGS.ReturnAfter
			local seconds = now - self.startAt + (self.model:GetAttribute("Penalty") or 0)
			self.model:SetAttribute("Time", seconds)
			if not self.config.Preview then Records.finish(self.id, self.crew, seconds, self.names) end
		end
	elseif self.state == "done" and now >= self.closeAt then
		self:close()
	end
end

-- The key goes in, then its lock opens.
function Run:useKey(player, key)
	key.root.Name = "UsedKey" -- the client only floats things called "Key"
	self.items:release(player, key.root.CFrame)
	self.escape.world.plug(self.world.at, key.lock, function(seconds, cf)
		if seconds == 0 then
			key.root.CFrame = cf
			return
		end
		local tween = TweenService:Create(key.root, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { CFrame = cf })
		tween:Play()
		tween.Completed:Wait()
	end)
	if self.state == "gone" then return end
	key.root:Destroy()
	self.opened = (self.opened or 0) + 1
	self.model:SetAttribute("Lock" .. key.lock, true)
	local total = 0
	for _ in self.locks do total += 1 end
	if self.opened < total then
		self:news(`{player.DisplayName} {self.config.Text.Used} {key.lock}!`)
		return
	end
	self:news(self.config.Text.Open)
	self.state = "open"
	self.model:SetAttribute("Open", true)
	task.wait(2.3) -- until it has swung open
	local blocker = self.model:FindFirstChild("VaultBlocker", true)
	if blocker then blocker.CanCollide = false end
end

-- "Back to lobby": what = "ask", or "yes" / "no" to a teammate who asked. The team goes back together.
function Run:leaving(player, what)
	local now = workspace:GetServerTimeNow()
	if not self.players[player] then return end
	if self.state == "done" then
		if what == "ask" then self:leave(player) end -- it is over, nobody needs to agree
		return
	end
	if what == "ask" and not self.vote then
		local alone = next(self.players, next(self.players)) == nil
		if not alone and now < self.voteAfter then return end
		self.vote = Vote.new(player, now + SETTINGS.VoteTime)
		player:SetAttribute("Vote", true)
		self.model:SetAttribute("VoteById", player.UserId)
		self.model:SetAttribute("VoteEnds", self.vote.endsAt)
	elseif self.vote and (what == "ask" or what == "yes" or what == "no") then
		if self.vote:answer(player, what ~= "no") then player:SetAttribute("Vote", what ~= "no") end
	else
		return
	end
	self:countVote()
end

function Run:countVote()
	local now = workspace:GetServerTimeNow()
	local result, yes, need = self.vote:count(self.players, now)
	if result == "go" then return self:close() end
	if result == "stay" or self.state == "done" then
		self:endVote()
		self.voteAfter = now + SETTINGS.VoteAgain
		self.model:SetAttribute("VoteAfter", self.voteAfter)
		if self.state ~= "done" then self:news("The team stays. Keep going!") end
		return
	end
	self.model:SetAttribute("VoteYes", yes)
	self.model:SetAttribute("VoteNeed", need)
	self.model:SetAttribute("VoteBy", self.names[self.vote.asker.UserId]) -- last: this one opens the window
end

function Run:endVote()
	self.vote = nil
	self.model:SetAttribute("VoteBy", nil)
	for player in self.players do player:SetAttribute("Vote", nil) end
end

-- One player is gone: disconnected, or everybody is going back.
function Run:leave(player)
	if byPlayer[player] ~= self then return end
	self.items:release(player)
	self.players[player], byPlayer[player] = nil, nil
	for _, name in { "Lab", "Room", "Carry", "Vote" } do player:SetAttribute(name, nil) end
	Helmet.off(player.Character)
	local root = rootOf(player)
	if root and player.Parent then
		root.Anchored = false
		player.Character:PivotTo(C(self.rng:NextNumber(-8, 8), 4, 64))
	end
	if self.vote and next(self.players) then self:countVote() end -- fewer players, so fewer yeses needed
end

function Run:close()
	if self.state == "gone" then return end
	self.state, self.vote = "gone", nil
	for player in table.clone(self.players) do self:leave(player) end
	for _, c in self.connections do c:Disconnect() end
	slots[self.slot] = nil
	task.delay(1, function() self.model:Destroy() end)
end

Players.PlayerRemoving:Connect(function(player)
	if byPlayer[player] then byPlayer[player]:leave(player) end
end)

return Run
