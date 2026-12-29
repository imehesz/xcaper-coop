-- Everything that moves in the submarine: fish behind the windows, bubbles, ship doors, and the octopus that wakes up.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
local TombView = require(script.Parent.TombView)
local ToyRooms = require(script.Parent.ToyRooms) -- everything the puzzle rooms move
local SubView = {}

local function ease(seconds, style, direction, fn)
	local t = 0
	while t < 1 do
		t = math.min(1, t + RunService.RenderStepped:Wait() / seconds)
		fn(TweenService:GetValue(t, style, direction))
	end
end

function SubView.openLock(lab, n)
	local lock = lab.Hall.Locks["Lock" .. n]
	local pearl = lock.Pearl
	pearl.Transparency = 0
	local home = pearl:GetAttribute("Home")
	task.spawn(ease, 0.6, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out, function(t) pearl.CFrame = home * CFrame.new(0, 1.4 * (1 - t), 0) end)
	-- this room is done: its door falls shut
	local leaf = lab.Hall["Door" .. n].Leaf
	local open = leaf:GetPivot()
	task.spawn(ease, 0.9, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out, function(t) leaf:PivotTo(open * CFrame.Angles(0, math.rad(112) * t, 0)) end)
end

local function eyes(head, open)
	for _, p in head:GetChildren() do
		if p.Name == "Open" then p.Transparency = open and 0 or 1 end
		if p.Name == "Shut" then p.Transparency = open and 1 or 0 end
	end
end

function SubView.openExit(lab)
	local vault = lab.Hall.Vault
	local head = vault.Head
	vault:SetAttribute("Awake", true)
	local home = head:GetPivot()
	-- it blinks, looks around and lets go
	ease(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, function(t) head:PivotTo(home * CFrame.Angles(0, 0, math.sin(t * 30) * 0.04)) end)
	eyes(head, true)
	task.wait(0.14)
	eyes(head, false)
	task.wait(0.09)
	eyes(head, true)
	task.spawn(function()
		ease(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out, function(t) head:PivotTo(home * CFrame.new(0, t * 0.9, 0)) end)
		while vault.Parent do -- and stays happy
			local t = os.clock() * 3
			head:PivotTo(home * CFrame.new(0, 0.9 + math.sin(t * 2) * 0.15, 0) * CFrame.Angles(0, 0, math.cos(t) * 0.07))
			RunService.RenderStepped:Wait()
		end
	end)
	for i = 1, 6 do -- all arms up, waving goodbye
		local arm = vault["Arm" .. i]
		local shoulder, swing = arm:GetAttribute("Shoulder"), math.rad(arm:GetAttribute("Swing"))
		local hang = shoulder:ToObjectSpace(arm.CFrame)
		task.spawn(function()
			ease(0.9, Enum.EasingStyle.Back, Enum.EasingDirection.Out, function(t) arm.CFrame = shoulder * CFrame.Angles(0, 0, swing * t) * hang end)
			while arm.Parent do
				arm.CFrame = shoulder * CFrame.Angles(0, 0, swing + math.sin(os.clock() * 5 + i) * 0.12) * hang
				RunService.RenderStepped:Wait()
			end
		end)
	end
	task.wait(0.35)
	local hatch = vault.Hatch
	local shut = hatch:GetPivot()
	ease(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, function(t) hatch:PivotTo(shut * CFrame.Angles(0, 1.8 * t, 0)) end) -- outwards, into the sun
end

function SubView.setUp(lab)
	local animate = TombView.setUp(lab) -- the world outside, out of the way of the room camera
	local fish, bubbles = {}, {}
	local function look(o)
		if o.Name == "Swim" and o:GetAttribute("Home") then
			fish[o] = { home = o:GetAttribute("Home"), range = o:GetAttribute("Range"), speed = o:GetAttribute("Speed"), seed = math.random() * 9, hall = o:IsDescendantOf(lab.Hall) }
		elseif o.Name == "Bubble" and o:GetAttribute("Foot") then
			bubbles[o] = { foot = o:GetAttribute("Foot"), high = o:GetAttribute("High"), phase = o:GetAttribute("Phase") }
		end
	end
	local vault = lab.Hall:WaitForChild("Vault")
	for _, o in lab:GetDescendants() do look(o) end
	local head = vault:WaitForChild("Head")
	local arms, snores, asleep = {}, {}, nil
	for i = 1, 6 do
		local arm = vault:WaitForChild("Arm" .. i)
		arms[i] = { part = arm, shoulder = arm:GetAttribute("Shoulder"), hang = arm:GetAttribute("Shoulder"):ToObjectSpace(arm.CFrame) }
	end
	for i = 1, 3 do
		local z = vault:WaitForChild("Snore" .. i)
		snores[i] = { part = z, home = z.CFrame, label = z.SurfaceGui.Text }
	end
	return function(t)
		animate(t)
		local n = player:GetAttribute("Room")
		local inHall, room = not n, n and lab:FindFirstChild("Room" .. n)
		if room then ToyRooms.update(room, t) end
		t %= 10000
		for root, f in fish do
			if f.hall ~= inHall or not f.hall and not root:IsDescendantOf(room) then continue end
			local a = t * f.speed + f.seed
			root.CFrame = f.home * CFrame.new(math.sin(a) * f.range, math.sin(a * 2.3) * f.range * 0.15, 0) * CFrame.Angles(0, math.cos(a) < 0 and math.pi or 0, 0)
		end
		if not inHall then return end
		for b, k in bubbles do
			local up = (t * 0.16 + k.phase) % 1
			b.CFrame = k.foot * CFrame.new(math.sin(t * 2 + k.phase * 20) * 0.25, up * k.high, 0)
		end
		-- fast asleep: it breathes, the arms go up and down with it, and Z after Z floats away
		local awake = vault:GetAttribute("Awake")
		if not awake then
			asleep = asleep or head:GetPivot()
			head:PivotTo(asleep * CFrame.new(0, math.sin(t * 1.3) * 0.3, 0) * CFrame.Angles(math.sin(t * 1.3) * 0.02, 0, 0.03))
			for i, a in arms do a.part.CFrame = a.shoulder * CFrame.new(0, math.sin(t * 1.3) * 0.2, 0) * CFrame.Angles(0, 0, math.sin(t * 1.3 + i) * 0.025) * a.hang end
		end
		for i, z in snores do
			local k = (t / 4 + i / 3) % 1
			z.part.CFrame = z.home * CFrame.new(k * 5 + math.sin(k * 9) * 0.6, k * 5, 0) * CFrame.Angles(0, 0, math.sin(k * 7) * 0.3)
			z.label.TextTransparency = awake and 1 or math.clamp(math.abs(k - 0.5) * 2.4 - 0.2, 0, 1)
		end
	end
end

return SubView
