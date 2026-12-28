-- Everything that moves in the toy factory: gears, presents on the belts, shutters, and the robot that wakes up.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
local TombView = require(script.Parent.TombView)
local ToyRooms = require(script.Parent.ToyRooms)
local ToyView = {}
local BELT = 3 -- studs a second

local function ease(seconds, style, direction, fn)
	local t = 0
	while t < 1 do
		t = math.min(1, t + RunService.RenderStepped:Wait() / seconds)
		fn(TweenService:GetValue(t, style, direction))
	end
end

function ToyView.openLock(lab, n)
	local lock = lab.Hall.Locks["Lock" .. n]
	lock.Turn.Transparency = 0
	lock.Plate.Color = Color3.fromRGB(150, 214, 110)
	lock.Number.SurfaceGui.Enabled = false
	-- this workshop is done for today: the shutter comes down
	local shutter = lab.Hall["Door" .. n].Shutter
	local slats, home = {}, shutter:GetPivot()
	for _, slat in shutter:GetChildren() do
		slats[slat] = { from = home:ToObjectSpace(slat.CFrame), down = slat:GetAttribute("Down") }
		slat.Transparency = 0
	end
	task.spawn(ease, 1.1, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out, function(t)
		for slat, s in slats do slat.CFrame = home * CFrame.new(0, math.max(s.down, 11.6 - 11.8 * t) - s.from.Y, 0) * s.from end
	end)
end

local function eyes(head, open)
	for _, p in head:GetChildren() do
		if p.Name == "Open" then p.Transparency = open and 0 or 1 end
		if p.Name == "Shut" then p.Transparency = open and 1 or 0 end
	end
end

function ToyView.openExit(lab)
	local vault = lab.Hall.Vault
	local head = vault.Head
	vault:SetAttribute("Awake", true)
	local home = head:GetPivot()
	-- it rattles, blinks and looks around
	ease(0.45, Enum.EasingStyle.Linear, Enum.EasingDirection.In, function(t) head:PivotTo(home * CFrame.Angles(0, 0, math.sin(t * 45) * 0.04)) end)
	eyes(head, true)
	task.wait(0.14)
	eyes(head, false)
	task.wait(0.09)
	eyes(head, true)
	task.spawn(function()
		ease(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out, function(t) head:PivotTo(home * CFrame.new(0, t * 0.7, 0) * CFrame.Angles(0, 0, 0.09 * t)) end)
		while vault.Parent do -- and stays happy
			local t = os.clock() * 3
			head:PivotTo(home * CFrame.new(0, 0.7 + math.sin(t * 2) * 0.12, 0) * CFrame.Angles(0, 0, math.cos(t) * 0.09))
			RunService.RenderStepped:Wait()
		end
	end)
	for _, s in { -1, 1 } do -- both arms up!
		local arm = vault[s == -1 and "ArmL" or "ArmR"]
		local shoulder = arm:GetAttribute("Shoulder")
		local hang = shoulder:ToObjectSpace(arm.CFrame)
		task.spawn(function()
			ease(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out, function(t) arm.CFrame = shoulder * CFrame.Angles(0, 0, s * 2.35 * t) * hang end)
			while arm.Parent do
				arm.CFrame = shoulder * CFrame.Angles(0, 0, s * (2.35 + math.sin(os.clock() * 6) * 0.12)) * hang
				RunService.RenderStepped:Wait()
			end
		end)
	end
	local left, right = vault.Left:GetPivot(), vault.Right:GetPivot()
	ease(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, function(t) -- the belly opens towards the sun
		vault.Left:PivotTo(left * CFrame.Angles(0, 1.75 * t, 0))
		vault.Right:PivotTo(right * CFrame.Angles(0, -1.75 * t, 0))
	end)
end

function ToyView.setUp(lab)
	local animate = TombView.setUp(lab) -- the world outside, out of the way of the room camera
	local gears, rides, turns = {}, {}, {}
	local function look(o)
		if o.Name == "Gear" and o:IsA("BasePart") then gears[o] = { home = o.CFrame, hall = o:IsDescendantOf(lab.Hall) } end
		if o.Name == "Present" and o:GetAttribute("Start") then rides[o] = o:GetAttribute("Start") end
		if o.Name == "Turn" then turns[o] = { axis = o:GetAttribute("Axis"), seed = math.random() * 9 } end
	end
	local vault = lab.Hall:WaitForChild("Vault")
	for _, o in lab:GetDescendants() do look(o) end
	local head, asleep = vault:WaitForChild("Head"), nil
	local snores = {}
	for i = 1, 3 do snores[i] = vault:WaitForChild("Snore" .. i) end
	for i, z in snores do snores[i] = { part = z, home = z.CFrame, label = z.SurfaceGui.Text } end
	return function(t)
		animate(t)
		local n = player:GetAttribute("Room")
		local inHall, room = not n, n and lab:FindFirstChild("Room" .. n)
		if room then ToyRooms.update(room, t) end
		t %= 10000
		for gear, g in gears do
			if g.hall == inHall then gear.CFrame = g.home * CFrame.Angles(0, 0, t * gear:GetAttribute("Speed") % (2 * math.pi)) end
		end
		if not inHall then return end
		for ride, start in rides do ride.CFrame = start * CFrame.new(0, 0, (ride:GetAttribute("Offset") + t * BELT) % ride:GetAttribute("Length")) end
		for turn, k in turns do -- wound up: tick, tick, tick
			if turn.Transparency == 0 then
				local at = (t + k.seed) * 1.6
				local step = at // 1 + math.clamp((at % 1) * 3, 0, 1)
				turn.CFrame = k.axis * CFrame.Angles(0, 0, -step * math.pi / 4) * (k.lie or CFrame.identity)
			elseif not k.lie then
				k.lie = k.axis:ToObjectSpace(turn.CFrame)
			end
		end
		-- fast asleep: the head goes up and down, and Z after Z floats away
		local awake = vault:GetAttribute("Awake")
		if not awake then
			asleep = asleep or head:GetPivot()
			head:PivotTo(asleep * CFrame.new(0, math.sin(t * 1.3) * 0.25, 0) * CFrame.Angles(math.sin(t * 1.3) * 0.02, 0, 0.05))
		end
		for i, z in snores do
			local k = (t / 4 + i / 3) % 1
			z.part.CFrame = z.home * CFrame.new(k * 5 + math.sin(k * 9) * 0.6, k * 5, 0) * CFrame.Angles(0, 0, math.sin(k * 7) * 0.3)
			z.label.TextTransparency = awake and 1 or math.clamp(math.abs(k - 0.5) * 2.4 - 0.2, 0, 1)
		end
	end
end

return ToyView
