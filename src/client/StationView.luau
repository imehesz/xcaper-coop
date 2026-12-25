-- Everything that moves in the space station's hall: sockets, the airlock, the floating cat, the launch.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Belt = require(game.ReplicatedStorage.Shared.Belt)
local Players = game:GetService("Players")
local StationView = {}
local GREEN, CYAN = Color3.fromRGB(80, 255, 120), Color3.fromRGB(70, 235, 255)

local function ease(seconds, style, direction, fn)
	local t = 0
	while t < 1 do
		t = math.min(1, t + RunService.RenderStepped:Wait() / seconds)
		fn(TweenService:GetValue(t, style, direction))
	end
end

function StationView.openLock(lab, n)
	local lock = lab.Hall.Locks["Lock" .. n]
	lock.Glow.Color, lock.Glow.Material = CYAN, Enum.Material.Neon
	lock.Hole.Color, lock.Hole.Material = CYAN, Enum.Material.Neon
	lock.Number.SurfaceGui.Text.TextColor3 = Color3.fromRGB(12, 40, 70)
	for _, p in lab.Hall["Door" .. n]:GetChildren() do
		if p.Name == "Edge" or p.Name == "Sheet" then p.Color = GREEN end
	end
end

function StationView.openExit(lab)
	for _, p in lab.Hall:GetChildren() do
		if p.Name == "RingLight" then p.Color = GREEN end
	end
	-- the round door turns loose, then rolls away to the left
	local vault = lab.Hall.Vault
	local home = vault:GetPivot()
	ease(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, function(t) vault:PivotTo(home * CFrame.new(0, 0, 2.4 * t)) end)
	ease(1.7, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, function(t) vault:PivotTo(home * CFrame.new(-20 * t, 0, 2.4) * CFrame.Angles(0, 0, 20 / 9 * t)) end)
end

local function launch(lab)
	local pod = lab.Hall.Exit.Pod
	local home = pod:GetPivot()
	local fire = Instance.new("Part")
	fire.Anchored, fire.CanCollide, fire.Transparency, fire.Size = true, false, 1, Vector3.new(9, 1, 9)
	fire.CFrame, fire.Parent = home * CFrame.new(0, 1, 0), pod
	local e = Instance.new("ParticleEmitter")
	e.EmissionDirection, e.Rate, e.LightEmission = Enum.NormalId.Bottom, 180, 0.7
	e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 240, 255)), ColorSequenceKeypoint.new(0.3, Color3.fromRGB(255, 190, 80)), ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 110, 130)) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 9) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.7, 1.4), NumberRange.new(22, 34), Vector2.new(22, 22)
	e.Parent = fire
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Parent = Color3.fromRGB(255, 190, 110), 50, 3, fire
	StationView.camera = home * CFrame.new(34, 8, 26) -- where LabCamera watches the launch from
	StationView.target = pod
	ease(1.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, function(t) -- engines warm up
		pod:PivotTo(home * CFrame.new(math.random() * 0.24 * t, 0, math.random() * 0.24 * t))
	end)
	ease(7, Enum.EasingStyle.Quad, Enum.EasingDirection.In, function(t)
		if lab.Parent then pod:PivotTo(home * CFrame.new(0, 190 * t, 0) * CFrame.Angles(0, t * 1.5, 0)) end
	end)
end

-- Hide the characters who fly off in the pod, and show them again.
local hidden = {}
local function see(character, visible)
	if visible and not hidden[character] then return end
	hidden[character] = not visible or nil
	for _, p in character:GetDescendants() do
		if p:IsA("BasePart") then p.LocalTransparencyModifier = visible and 0 or 1 end
	end
end

function StationView.showAll()
	for character in table.clone(hidden) do see(character, true) end
end

function StationView.setUp(lab)
	local cat = lab.Hall:WaitForChild("SpaceCat")
	local home = cat:GetPivot()
	local rocks = {}
	local outside = lab.Hall:WaitForChild("Outside")
	for _, o in outside:GetChildren() do
		if o.Name == "Rock" then rocks[o] = o.CFrame end
	end
	local launched = false
	StationView.camera, StationView.target = nil, nil
	return function(t)
		local parent = not Players.LocalPlayer:GetAttribute("Room") and lab.Hall or nil -- not in the way of the room camera
		if outside.Parent ~= parent then outside.Parent = parent end
		cat:PivotTo(home * CFrame.new(math.sin(t * 0.4) * 3.4, math.sin(t * 0.9) * 0.6, 0) * CFrame.Angles(math.sin(t * 0.7) * 0.2, math.sin(t * 0.4) * 0.6, math.sin(t * 0.5) * 0.35))
		local n = Players.LocalPlayer:GetAttribute("Room")
		local room = n and lab:FindFirstChild("Room" .. n)
		for _, rock in room and room:GetChildren() or {} do -- the asteroid belt
			local speed, full = rock:GetAttribute("Speed"), rock:GetAttribute("Full")
			if not speed or not full then continue end
			local offset = rock:GetAttribute("Offset")
			local x = Belt.x(speed, offset, t)
			rock.Size = full * math.max(0.01, Belt.scale(x))
			rock.CFrame = room:GetPivot() * CFrame.new(rock:GetAttribute("At") + Vector3.new(x, 0, 0)) * CFrame.Angles(t * 0.7 + offset, t * 0.4, -speed * t * 0.12)
		end
		for rock, cf in rocks do rock.CFrame = cf * CFrame.Angles(t * 0.05, t * 0.08, 0) end
		if lab:GetAttribute("Time") then
			if not launched then
				launched = true
				task.spawn(launch, lab)
			end
			for _, other in Players:GetPlayers() do -- everybody is on board
				if other.Character then see(other.Character, other:GetAttribute("Lab") ~= lab.Name) end
			end
		end
	end
end

return StationView
