local Players = game:GetService("Players")
local Config = require(game.ReplicatedStorage.Shared.Config)
local Pads = require(script.Parent.Pads)
local Records = require(script.Parent.Records)
local Run = require(script.Parent.Lab.Run)
require(script.Parent.SoundSettings).start()
require(script.Parent.TimeItems).start()

-- What players can ask for during a run: "Back to lobby" and "start this room over".
for name, method in { LeaveRun = "leaving", ResetRoom = "reset" } do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = game.ReplicatedStorage
	remote.OnServerEvent:Connect(function(player, what)
		local run = Run.of(player)
		if run then run[method](run, player, what) end
	end)
end

local rooms = workspace:WaitForChild("Lobby"):WaitForChild("Rooms")

-- A full team just finished its countdown. The escapes plug in here.
local function launch(room, team)
	task.wait(1.2) -- let the door open first
	Run.start(team, room.Id)
end

local pads = {}
for _, room in Config.Rooms do
	if not room.Ready then continue end -- gray door, dead pad (see LobbyView)
	local model = rooms:WaitForChild(room.Id)
	pads[room.Id] = { room = room, model = model, center = model:GetAttribute("PadCenter"), logic = Pads.new() }
end

local models = {}
for id, pad in pads do models[id] = pad.model end
Records.start(models)

local function standingOn(pad)
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			local d = root.Position - pad.center
			if math.abs(d.Y) < 9 and Vector2.new(d.X, d.Z).Magnitude <= Config.Team.PadRadius then
				table.insert(list, player)
			end
		end
	end
	return list
end

-- Clients draw everything from these attributes, no remote events needed.
while true do
	local now = workspace:GetServerTimeNow()
	local where, full = {}, {}
	for id, pad in pads do
		local standing = standingOn(pad)
		local team = Pads.step(pad.logic, standing, now, Config.Team)
		for _, p in pad.logic.members do where[p] = id end
		if pad.logic.state == "Countdown" and #pad.logic.members >= Config.Team.Max then
			for _, p in standing do
				if where[p] ~= id then full[p] = id end
			end
		end
		pad.model:SetAttribute("State", pad.logic.state)
		pad.model:SetAttribute("Count", #pad.logic.members)
		pad.model:SetAttribute("EndsAt", pad.logic.endsAt)
		if team then task.spawn(launch, pad.room, team) end
	end
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Pad", where[player])
		player:SetAttribute("PadFull", full[player])
	end
	task.wait(0.15)
end
