-- Everything that moves in the lab: locks, the big door, the clock, floating keys.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(game.ReplicatedStorage.Shared.Config)
local player = game:GetService("Players").LocalPlayer
local StationView = require(script.Parent.StationView)
local TombView = require(script.Parent.TombView)
local MansionView = require(script.Parent.MansionView)
local ToyView = require(script.Parent.ToyView)
local SubView = require(script.Parent.SubView)
local LabView = {}
local GREEN = Color3.fromRGB(80, 255, 120)

function LabView.clock(seconds)
	seconds = math.max(0, seconds)
	return string.format("%02d:%02d", seconds // 60, seconds % 60)
end

-- Seconds on the clock: running time plus what the hints cost.
function LabView.elapsed(lab, now)
	return lab:GetAttribute("Time") or now - (lab:GetAttribute("StartAt") or now) + (lab:GetAttribute("Penalty") or 0)
end

function LabView.config(lab) return Config.Escapes[lab:GetAttribute("Escape")] end

function LabView.current()
	local labs = workspace:FindFirstChild("Labs")
	return labs and labs:FindFirstChild(player:GetAttribute("Lab") or "")
end

local function burst(part, color)
	local e = Instance.new("ParticleEmitter")
	e.Color, e.LightEmission = ColorSequence.new(color), 0.8
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime, e.Speed, e.SpreadAngle, e.Rate = NumberRange.new(0.6, 1.3), NumberRange.new(12, 26), Vector2.new(180, 180), 0
	e.Parent = part
	e:Emit(60)
	task.delay(2, function() e:Destroy() end)
end

-- Calls fn with 0..1 every frame and waits until it is done. (Not a tween on a loose value: those can be
-- garbage collected halfway, and then the big door never opens.)
local function ease(seconds, fn)
	local t = 0
	while t < 1 do
		t = math.min(1, t + RunService.RenderStepped:Wait() / seconds)
		fn(TweenService:GetValue(t, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut))
	end
end

local function openLock(lab, n)
	local lock = lab.Hall.Locks["Lock" .. n]
	lock.Glow.Color = GREEN
	lock.Body.SurfaceGui.Text.TextColor3 = GREEN
	burst(lock.Body, GREEN)
	local home = lock.Shackle:GetPivot()
	task.spawn(ease, 0.4, function(t) lock.Shackle:PivotTo(home * CFrame.new(0, 1.3 * t, 0) * CFrame.Angles(0, 0, 0.45 * t)) end)
	for _, p in lab.Hall["Door" .. n]:GetChildren() do
		if p.Name == "Edge" or p.Name == "Sheet" then p.Color = GREEN end
	end
	lab.Hall["Door" .. n].Number.SurfaceGui.Text.TextColor3 = GREEN
end

local function openVault(lab)
	local vault = lab.Hall.Vault
	local wheel = vault.Wheel
	local spin = wheel:GetPivot()
	ease(0.9, function(t) wheel:PivotTo(spin * CFrame.Angles(0, 0, -t * 5)) end)
	local home = vault:GetPivot()
	ease(1.6, function(t) vault:PivotTo(home * CFrame.Angles(0, -1.9 * t, 0)) end)
end

local function setUp(lab)
	local rooms = LabView.config(lab).Rooms
	local style = ({ SpaceStation = StationView, PharaohTomb = TombView, HauntedMansion = MansionView, ToyFactory = ToyView, Submarine = SubView })[lab:GetAttribute("Escape")] or { openLock = openLock, openExit = openVault }
	local hall = lab:WaitForChild("Hall")
	hall:WaitForChild("Exit")
	hall:WaitForChild("Clock"):WaitForChild("SurfaceGui"):WaitForChild("Text")
	local done, opened = {}, false
	local animate = style.setUp and style.setUp(lab)
	return function(t)
		hall.Clock.SurfaceGui.Text.Text = LabView.clock(LabView.elapsed(lab, t))
		for n, room in rooms do
			if room.Ready and not done[n] and lab:GetAttribute("Lock" .. n) then
				done[n] = true
				style.openLock(lab, n)
			end
		end
		if lab:GetAttribute("Open") and not opened then
			opened = true
			task.delay(0.5, style.openExit, lab)
		end
		if animate then animate(t) end
		-- resting keys float and turn. A carried key is unanchored: moving it would drag its carrier along.
		for n in rooms do
			local room = lab:FindFirstChild("Room" .. n)
			local key = room and room:FindFirstChild("Key")
			if key and key.Anchored and key:GetAttribute("Height") then
				key.CFrame = CFrame.new(key.Position.X, key:GetAttribute("Height") + 0.2 + math.sin(t * 2.5) * 0.4, key.Position.Z) * CFrame.Angles(0, t * 2 % (2 * math.pi), 0)
			end
		end
	end
end

function LabView.start()
	local lab, update
	RunService.RenderStepped:Connect(function()
		local now = LabView.current()
		if now ~= lab then
			lab, update = now, nil
			if now then
				task.spawn(function()
					local fn = setUp(now)
					if lab == now then update = fn end
				end)
			end
		end
		if update and lab.Parent then update(workspace:GetServerTimeNow()) end
	end)
end

return LabView
