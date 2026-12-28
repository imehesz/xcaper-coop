-- Everything that moves in the pharaoh's tomb: the ankhs in their slots, the fires, the big door.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
local TombView = {}
local GREEN, GLOW = Color3.fromRGB(80, 255, 120), Color3.fromRGB(255, 214, 90)

local function ease(seconds, style, direction, fn)
	local t = 0
	while t < 1 do
		t = math.min(1, t + RunService.RenderStepped:Wait() / seconds)
		fn(TweenService:GetValue(t, style, direction))
	end
end

function TombView.openLock(lab, n)
	local lock = lab.Hall.Locks["Lock" .. n]
	lock.Gold.Transparency = 0
	lock.Hole.Color, lock.Hole.Material = GLOW, Enum.Material.Neon
	lock.Number.SurfaceGui.Enabled = false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = GLOW, 7, 1.5, lock.Gold
	for _, p in lab.Hall["Door" .. n]:GetChildren() do
		if p.Name == "Edge" or p.Name == "Sheet" then p.Color = GREEN end
	end
end

function TombView.openExit(lab)
	local vault = lab.Hall.Vault
	local home = vault:GetPivot()
	local source = Instance.new("Part")
	source.Anchored, source.CanCollide, source.CanQuery, source.Transparency, source.Size = true, false, false, 1, Vector3.new(18, 0.4, 3)
	source.CFrame, source.Parent = home * CFrame.new(0, 0.4, 2.5), lab.Hall
	local dust = Instance.new("ParticleEmitter")
	dust.Texture, dust.Rate = "rbxasset://textures/particles/smoke_main.dds", 45
	dust.Color, dust.SpreadAngle = ColorSequence.new(Color3.fromRGB(240, 204, 146)), Vector2.new(50, 50)
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 5) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	dust.Lifetime, dust.Speed, dust.Parent = NumberRange.new(0.8, 1.5), NumberRange.new(3, 7), source
	-- the stone cat shakes itself awake, then sinks into the floor
	ease(0.7, Enum.EasingStyle.Linear, Enum.EasingDirection.In, function(t)
		vault:PivotTo(home * CFrame.new(math.sin(t * 60) * 0.16, 0, 0))
	end)
	ease(1.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In, function(t)
		vault:PivotTo(home * CFrame.new(math.sin(t * 70) * 0.06, -22 * t, 0))
	end)
	dust.Enabled = false
	task.delay(2, function() source:Destroy() end)
end

function TombView.setUp(lab)
	local outside = lab.Hall:WaitForChild("Outside")
	local flames, beams, movers, shown, last = {}, {}, {}, nil, nil
	local function look(o)
		if o.Name == "Flame" then flames[o] = { size = o.Mesh.Scale, seed = math.random() * 50 } end
		if o.Name == "Sunbeam" then beams[o] = o.Transparency end
		if o.Name == "Beetle" or o.Name == "Croc" or o.Name == "Shy" then movers[o] = true end
	end
	for _, o in lab:GetDescendants() do look(o) end
	lab.DescendantAdded:Connect(function(o) -- a room that was started over has new fires
		if o:IsA("SpecialMesh") and o.Parent and o.Parent.Name == "Flame" then look(o.Parent) end
		if o.Name == "Beetle" or o.Name == "Croc" or o.Name == "Shy" then look(o) end
	end)
	lab.DescendantRemoving:Connect(function(o) flames[o], movers[o] = nil, nil end)
	return function(t)
		t %= 10000
		-- animals: the server says ten times a second where they are going
		local follow = 1 - math.exp(-12 * math.clamp(t - (last or t), 0, 0.2))
		last = t
		for o in movers do
			local goal = o:GetAttribute("Goal")
			if goal then o.CFrame = o.CFrame:Lerp(goal, follow) end
		end
		local parent = not player:GetAttribute("Room") and lab.Hall or nil -- not in the way of the room camera
		if outside.Parent ~= parent then outside.Parent = parent end
		-- the sunbeam fades when you look at it from close by, or its edges show
		local d = (workspace.CurrentCamera.CFrame.Position - lab.Hall.Vault.WorldPivot.Position) * Vector3.new(1, 0, 1) - Vector3.new(0, 0, 48)
		local clear = math.clamp((d.Magnitude - 18) / 22, 0, 1)
		if clear ~= shown then
			shown = clear
			for beam, full in beams do
				local keys = {}
				for i, k in full.Keypoints do keys[i] = NumberSequenceKeypoint.new(k.Time, 1 - (1 - k.Value) * (0.12 + 0.88 * clear)) end
				beam.Transparency = NumberSequence.new(keys)
			end
		end
		for flame, f in flames do
			local k = math.noise(t * 4, f.seed)
			flame.Mesh.Scale = f.size * Vector3.new(1 - k * 0.2, 1 + k * 0.45, 1 - k * 0.2)
		end
	end
end

return TombView
