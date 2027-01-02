-- All music and sound effects. Music follows where you are; effects follow the same attributes the screen shows.
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local SoundList = require(game.ReplicatedStorage.Shared.SoundList)
local LabView = require(script.Parent.LabView)
local player = game:GetService("Players").LocalPlayer
local Sounds = {}
local FADE = 1.5 -- seconds from one tune to the next

Sounds.settings = table.clone(SoundList.Default) -- Music and Sfx: 0 to 1

local folder = Instance.new("Folder")
folder.Name = "GameSounds"
local speaker = Instance.new("AudioDeviceOutput")
speaker.Player = player
speaker.Parent = folder

local function connect(from, to)
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = from, to
	wire.Parent = from
end
local knobs = {}
for _, name in { "Music", "Sfx" } do
	knobs[name] = Instance.new("AudioFader")
	knobs[name].Name, knobs[name].Volume = name, 0
	knobs[name].Parent = folder
	connect(knobs[name], speaker)
end
local feet = Instance.new("SoundGroup") -- Roblox makes the footsteps and jumps itself, with old Sounds
feet.Name, feet.Volume = "Feet", 0
feet.Parent = folder

-- Call this after changing Sounds.settings.
function Sounds.refresh()
	local s = Sounds.settings
	local function loud(v) return s.Muted and 0 or v ^ 1.6 end -- to our ears, half as strong is not half as loud
	knobs.Music.Volume, knobs.Sfx.Volume, feet.Volume = loud(s.Music), loud(s.Sfx), loud(s.Sfx)
end

local function newPlayer(name, id, knob)
	local p = Instance.new("AudioPlayer")
	p.Name, p.AutoLoad, p.Asset = name, knob == knobs.Sfx, "rbxassetid://" .. id
	connect(p, knob)
	p.Parent = folder
	return p
end

local pools = {}
function Sounds.play(name, pitch)
	local pool = pools[name]
	if not pool or os.clock() - pool.at < 0.08 then return end
	pool.at, pool.next = os.clock(), pool.next % #pool + 1
	local p = pool[pool.next]
	p:Stop()
	p.TimePosition, p.Volume = 0, SoundList.Sfx[name].Volume
	p.PlaybackSpeed = (pitch or 1) * (SoundList.Sfx[name].Speed or 1) * (0.97 + math.random() * 0.06)
	p:Play()
end
local play = Sounds.play

local function music()
	local tunes = {}
	for name, tune in SoundList.Music do
		tunes[name] = newPlayer(name, tune.Ids[tune.Use], knobs.Music)
		tunes[name].Looping, tunes[name].Volume = true, 0
	end
	RunService.Heartbeat:Connect(function(dt)
		local lab = LabView.current()
		local want = lab and lab:GetAttribute("Escape") or "Lobby"
		for name, p in tunes do
			local full = SoundList.Music[name].Volume
			local goal = name == want and full or 0
			if goal > 0 and not p.IsPlaying then p:Play() end
			p.Volume += math.clamp(goal - p.Volume, -full * dt / FADE, full * dt / FADE)
			if goal == 0 and p.Volume <= 0 and p.IsPlaying then
				p:Stop()
				p.TimePosition = 0
			end
		end
	end)
end

-- Everything that makes a noise in one room. Only for who is in it.
local function hearRoom(room, n, links)
	local keyAt, resetAt = 0, 0
	local function here() return player:GetAttribute("Room") == n end
	table.insert(links, room:GetAttributeChangedSignal("SoundId"):Connect(function()
		local sound = room:GetAttribute("Sound")
		if sound == "reset" then resetAt = os.clock() end
		if not here() then return end
		task.wait(0.05) -- if the key shows up with this message, the key sound is enough
		if os.clock() - keyAt > 0.3 then play(sound) end
	end))
	table.insert(links, room.ChildAdded:Connect(function(child)
		if child.Name ~= "Key" or not here() then return end
		task.wait()
		if os.clock() - resetAt < 0.5 then return end -- put back by a reset, not won
		keyAt = os.clock()
		play("key")
	end))
end

local function hearLab(lab, links)
	table.insert(links, lab.AttributeChanged:Connect(function(name)
		if name:match("^Lock%d") then play("lock")
		elseif name == "Open" then task.delay(0.5, play, "door")
		elseif name == "TimeUsed" then play("go")
		elseif name == "Time" then play("win") end
	end))
	local function add(child)
		local n = tonumber(child.Name:match("^Room(%d+)$"))
		if n then hearRoom(child, n, links) end
	end
	for _, child in lab:GetChildren() do add(child) end
	table.insert(links, lab.ChildAdded:Connect(add))
end

local function effects()
	for name, sound in SoundList.Sfx do
		pools[name] = { at = 0, next = 0 }
		for i = 1, 2 do pools[name][i] = newPlayer(name, sound.Id, knobs.Sfx) end
	end

	local lab, links, count = nil, {}, nil
	RunService.Heartbeat:Connect(function()
		local now = LabView.current()
		if now ~= lab then
			for _, link in links do link:Disconnect() end
			table.clear(links)
			lab, count = now, nil
			if lab then hearLab(lab, links) end
		end
		local start = lab and lab:GetAttribute("StartAt")
		if not start then return end
		local left = math.ceil(start - workspace:GetServerTimeNow())
		if left ~= count then
			if left >= 1 and left <= 3 then play("tick") elseif left == 0 and count then play("go") end
			count = left
		end
	end)

	local function on(attribute, react) player:GetAttributeChangedSignal(attribute):Connect(function() react(player:GetAttribute(attribute)) end) end
	on("Carry", function(kind) if kind then play("pickup") end end)
	on("Room", function(n) if player:GetAttribute("Lab") then play("enter", n and 1 or 0.85) end end)
	on("Pad", function(id) if id then play("step") end end)
	on("PadFull", function(id) if id then play("bad") end end)

	local function button(b)
		if b:IsA("GuiButton") and b.Name ~= "Help" then b.Activated:Connect(function() play("click") end) end
	end
	for _, name in { "LabUi", "SoundUi", "TimeUi" } do
		local gui = player.PlayerGui:FindFirstChild(name)
		if not gui then continue end -- TimeUi: nothing for sale yet
		for _, b in gui:GetDescendants() do button(b) end
		gui.DescendantAdded:Connect(button)
	end
end

function Sounds.start()
	folder.Parent = SoundService
	local function step(s) if s:IsA("Sound") and not s.SoundGroup then s.SoundGroup = feet end end
	for _, s in workspace:GetDescendants() do step(s) end
	workspace.DescendantAdded:Connect(step)
	task.spawn(effects)
	music()
end

return Sounds
