-- Everything that moves in the lobby: doors, pads, signs, gears, lights.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(game.ReplicatedStorage.Shared.Config)

local player = game:GetService("Players").LocalPlayer
local LobbyView = {}

-- A door panel either sinks into the floor or swings on its hinge (its pivot).
local function doorMover(panel)
	local home = panel:GetPivot()
	local swing, sink = panel:GetAttribute("Swing"), panel:GetAttribute("Sink")
	local amount = Instance.new("NumberValue")
	amount.Changed:Connect(function(t)
		if swing then
			panel:PivotTo(home * CFrame.Angles(0, math.rad(swing) * t, 0))
		else
			panel:PivotTo(home * CFrame.new(0, -sink * t, 0))
		end
	end)
	return function(open)
		TweenService:Create(amount, TweenInfo.new(open and 1.1 or 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Value = open and 1 or 0 }):Play()
	end
end

local function setUpRoom(room, model)
	local move = doorMover(model:WaitForChild("Panel"))
	local pad = model:WaitForChild("Pad")
	local ring, lamps = pad:WaitForChild("Ring"), {}
	for i = 1, Config.Team.Max do lamps[i] = pad:WaitForChild("Lamp" .. i) end
	local line = model:WaitForChild("Line")
	local sign = pad:WaitForChild("SignAnchor"):WaitForChild("Sign"):WaitForChild("Text")
	local lineColor, dim = line.Color, Color3.fromRGB(38, 56, 62)

	local wasOpen = false
	return function(t)
		local state, count = model:GetAttribute("State") or "Idle", model:GetAttribute("Count") or 0
		local open = state == "Open"
		if open ~= wasOpen then
			wasOpen = open
			move(open)
		end
		for i, lamp in lamps do lamp.Color = (open or i <= count) and room.Color or dim end
		local busy = state ~= "Idle"
		local pulse = 0.5 + 0.5 * math.sin(t * (busy and 9 or 2))
		ring.Color = room.Color:Lerp(busy and Color3.new(1, 1, 1) or Color3.new(0, 0, 0), pulse * (busy and 0.5 or 0.3))
		line.Color = busy and lineColor:Lerp(room.Color, 0.5 + pulse * 0.5) or lineColor
		if open or player:GetAttribute("Pad") == room.Id then
			sign.Text = "" -- the open door, or the card on your screen, already says it
		elseif state == "Countdown" then
			local left = math.max(0, math.ceil((model:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow()))
			sign.Text = `{count}/{Config.Team.Max}   {left}`
		else
			sign.Text = "Step here"
		end
	end
end

-- A room that is not Ready: everything about its door is gray, dark and still.
local function grayOut(model)
	local function gray(o)
		if o:IsA("BasePart") then
			local c = o.Color
			local shade = 0.22 + 0.38 * (c.R * 0.3 + c.G * 0.59 + c.B * 0.11)
			o.Color = Color3.new(shade, shade, shade * 1.04)
			if o.Material == Enum.Material.Neon or o.Material == Enum.Material.CorrodedMetal then o.Material = Enum.Material.SmoothPlastic end -- glow and rust have a color of their own
			if o:HasTag("Flame") then o.Transparency = 1 end
		elseif o:IsA("Light") or o:IsA("ParticleEmitter") then
			o.Enabled = false
		elseif o:IsA("TextLabel") then
			o.TextColor3 = Color3.fromRGB(165, 168, 174)
			if o.Name == "Tagline" then o.Text = "Coming soon" end
			if o.Parent.Name == "Sign" and o.Name == "Text" then o.Text = "Not open yet" end
		end
	end
	model.DescendantAdded:Connect(gray)
	for _, o in model:GetDescendants() do gray(o) end
end

function LobbyView.start(lobby)
	local updates, closed = {}, {}
	for _, room in Config.Rooms do
		local model = lobby:WaitForChild("Rooms"):WaitForChild(room.Id)
		if room.Ready then
			local function go(o) -- the saved lobby still says so behind doors that opened later
				if o:IsA("TextLabel") and o.Text == "COMING\nSOON" then o.Text = "GO!" end
			end
			model.DescendantAdded:Connect(go)
			for _, o in model:GetDescendants() do go(o) end
			table.insert(updates, setUpRoom(room, model))
		else
			table.insert(closed, model)
			grayOut(model)
		end
	end
	local function isClosed(o)
		for _, model in closed do if o:IsDescendantOf(model) then return true end end
		return false
	end

	local function tagged(tag, fn)
		for _, o in CollectionService:GetTagged(tag) do
			if o:IsDescendantOf(lobby) and not isClosed(o) then table.insert(updates, fn(o)) end
		end
	end
	tagged("Gear", function(gear)
		local home, speed = gear:GetPivot(), gear:GetAttribute("Speed")
		return function(t) gear:PivotTo(home * CFrame.Angles(0, 0, t * speed)) end
	end)
	tagged("Belt", function(box) -- blocks that ride along a conveyor and start over
		local home, length, offset = box.CFrame, box:GetAttribute("Length"), box:GetAttribute("Offset")
		return function(t)
			local along = (t * 1.6 + offset) % length
			box.CFrame = home * CFrame.new(along, 0, 0)
			box.Transparency = math.clamp(1 - math.min(along, length - along) / 0.7, 0, 1)
		end
	end)
	tagged("Flame", function(flame)
		local size, seed = flame.Size, math.random() * 50
		return function(t) flame.Size = size * (0.9 + 0.25 * math.noise(t * 5, seed)) end
	end)
	tagged("Bob", function(model)
		local home = model:GetPivot()
		return function(t) model:PivotTo(home * CFrame.new(0, math.sin(t * 1.5) * 0.25, 0)) end
	end)
	tagged("LabTile", function(tile)
		local colors = { Color3.fromRGB(255, 90, 220), Color3.fromRGB(90, 230, 255), Color3.fromRGB(140, 255, 90), Color3.fromRGB(255, 225, 80), Color3.fromRGB(40, 60, 72) }
		local seed, shown = tile:GetAttribute("Seed"), nil
		return function(t)
			local i = (math.floor(t / 1.2 + seed * 0.37) * 7 + seed * 3) % #colors + 1
			if i ~= shown then
				shown = i
				tile.Color = colors[i]
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		local t = workspace:GetServerTimeNow() % 100000
		for _, update in updates do update(t) end
	end)
end

return LobbyView
