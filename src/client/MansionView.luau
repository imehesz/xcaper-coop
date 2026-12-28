-- Everything that moves in the haunted mansion: ghosts in their frames, the knocker, the front door.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TombView = require(script.Parent.TombView)
local MansionView = {}
local AJAR = math.rad(100) -- how far the room doors stand open, see Mansion.AJAR

local function ease(seconds, style, direction, fn)
	local t = 0
	while t < 1 do
		t = math.min(1, t + RunService.RenderStepped:Wait() / seconds)
		fn(TweenService:GetValue(t, style, direction))
	end
end

function MansionView.openLock(lab, n)
	local lock = lab.Hall.Locks["Lock" .. n]
	lock.Ghost.Transparency, lock.Glow.Transparency = 0, 0
	lock.Number.SurfaceGui.Enabled = false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = Color3.fromRGB(130, 255, 180), 8, 0.7, lock.Glow
	-- this room is done: its mist goes away and its doors fall shut
	local door = lab.Hall["Door" .. n]
	door:FindFirstChild("Mist", true).Enabled = false
	door:SetAttribute("Shut", true)
	local left, right = door.LeafL:GetPivot(), door.LeafR:GetPivot()
	task.spawn(ease, 0.9, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out, function(t)
		door.LeafL:PivotTo(left * CFrame.Angles(0, AJAR * t, 0))
		door.LeafR:PivotTo(right * CFrame.Angles(0, -AJAR * t, 0))
	end)
end

function MansionView.openExit(lab)
	local vault = lab.Hall.Vault
	local knocker = vault.Right.Knocker
	local home = knocker.CFrame
	for _ = 1, 3 do -- knock, knock, knock
		ease(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, function(t) knocker.CFrame = home + vault.WorldPivot.LookVector * -0.8 * t end)
		ease(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.In, function(t) knocker.CFrame = home + vault.WorldPivot.LookVector * -0.8 * (1 - t) end)
	end
	local left, right = vault.Left:GetPivot(), vault.Right:GetPivot()
	ease(1.7, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, function(t) -- both halves swing out into the night
		vault.Left:PivotTo(left * CFrame.Angles(0, 1.75 * t, 0))
		vault.Right:PivotTo(right * CFrame.Angles(0, -1.75 * t, 0))
	end)
end

function MansionView.setUp(lab)
	local animate = TombView.setUp(lab) -- flickering flames, and the graveyard out of the way of the room camera
	local ghosts = {}
	for _, lock in lab.Hall:WaitForChild("Locks"):GetChildren() do
		local ghost = lock:FindFirstChild("Ghost")
		if ghost then ghosts[ghost] = { home = ghost.CFrame, seed = math.random() * 50 } end
	end
	-- eyes in the dark doorways: there for a while, now and then a blink, then gone and back somewhere else
	local eyes = {}
	for n = 1, 9 do
		local door = lab.Hall:FindFirstChild("Door" .. n)
		local pair = door and door:FindFirstChild("Eyes")
		if pair then eyes[n] = { door = door, pair = pair, home = pair:GetPivot(), seed = math.random() * 9 } end
	end
	return function(t)
		animate(t)
		for _, e in eyes do
			local clock = t % 10000 + e.seed
			local turn, at = clock // 9, clock % 9
			local open = at < 3.6 and not (at > 1.9 and at < 2.04) and not e.door:GetAttribute("Shut")
			if e.turn ~= turn then
				e.turn = turn
				e.pair:PivotTo(e.home * CFrame.new(math.random(-20, 20) / 10, math.random(-30, 20) / 10, 0))
			end
			if e.open ~= open then
				e.open = open
				for _, p in e.pair:GetChildren() do p.Transparency = open and 0 or 1 end
			end
		end
		for ghost, g in ghosts do -- at home, and happy about it
			if ghost.Transparency == 0 then
				local swing = (t + g.seed) % 1000 * 2
				ghost.CFrame = (g.home + Vector3.new(0, math.sin(swing) * 0.15, 0)) * CFrame.Angles(math.sin(swing * 0.7) * 0.08, 0, 0)
			end
		end
	end
end

return MansionView
