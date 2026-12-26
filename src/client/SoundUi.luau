-- The gear on the left: music and effects volume. Under it the button that silences everything.
local UserInputService = game:GetService("UserInputService")
local Sounds = require(script.Parent.Sounds)
local player = game:GetService("Players").LocalPlayer
local SoundUi = {}
local INK, PALE, CYAN, RED, GROOVE = Color3.fromRGB(12, 18, 36), Color3.fromRGB(233, 247, 255), Color3.fromRGB(70, 225, 255), Color3.fromRGB(215, 60, 60), Color3.fromRGB(58, 78, 120)
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local MID = Vector2.new(0.5, 0.5)

local function make(class, props, parent)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function round(o, r) make("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
-- a piece of an icon: x, y from the middle of the button
local function piece(parent, x, y, w, h, color, turn, r)
	local p = make("Frame", { AnchorPoint = MID, Position = UDim2.new(0.5, x, 0.5, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color, Rotation = turn or 0 }, parent)
	if r then round(p, r) end
	return p
end
local function button(name, y, parent)
	local b = make("TextButton", { Name = name, Position = UDim2.fromOffset(12, y), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = INK, BackgroundTransparency = 0.12, Text = "" }, parent)
	round(b, 14)
	return b
end

function SoundUi.start()
	local remote = game.ReplicatedStorage:WaitForChild("SaveSound")
	local settings = Sounds.settings
	local gui = make("ScreenGui", { Name = "SoundUi", ResetOnSpawn = false, DisplayOrder = 5 }, player:WaitForChild("PlayerGui"))

	local gear = button("Gear", 60, gui) -- right below "Back to lobby"
	for i = 0, 3 do piece(gear, 0, 0, 8, 34, PALE, i * 45, 2) end
	piece(gear, 0, 0, 25, 25, PALE, 0, 13)
	piece(gear, 0, 0, 10, 10, INK, 0, 5)

	local mute = button("Mute", 118, gui)
	piece(mute, -10, 0, 9, 13, PALE, 0, 2)
	local cone = piece(mute, -3, 0, 15, 15, PALE, 45, 2)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.501, 1), NumberSequenceKeypoint.new(1, 1) }), Rotation = -45 }, cone)
	local waves, cross = {}, {}
	for i, h in { 9, 17 } do waves[i] = piece(mute, 4 + i * 5, 0, 3, h, PALE, 0, 2) end
	for i, turn in { 45, -45 } do cross[i] = piece(mute, 12, 0, 4, 17, PALE, turn, 2) end

	local panel = make("Frame", { Name = "Panel", Position = UDim2.fromOffset(72, 60), Size = UDim2.fromOffset(340, 182), BackgroundColor3 = INK, BackgroundTransparency = 0.05, Visible = false, Active = true }, gui)
	round(panel, 18)
	make("UIStroke", { Color = CYAN, Thickness = 3 }, panel)

	local shows = {}
	local function refresh()
		Sounds.refresh()
		mute.BackgroundColor3 = settings.Muted and RED or INK
		for _, p in waves do p.Visible = not settings.Muted end
		for _, p in cross do p.Visible = settings.Muted end
		for _, show in shows do show() end
	end

	local function slider(title, key, y)
		make("TextLabel", { Position = UDim2.fromOffset(20, y), Size = UDim2.new(1, -40, 0, 26), BackgroundTransparency = 1, FontFace = FONT, TextSize = 21, TextColor3 = PALE, Text = title, TextXAlignment = Enum.TextXAlignment.Left }, panel)
		local percent = make("TextLabel", { Position = UDim2.fromOffset(20, y), Size = UDim2.new(1, -40, 0, 26), BackgroundTransparency = 1, FontFace = FONT, TextSize = 21, TextColor3 = CYAN, TextXAlignment = Enum.TextXAlignment.Right }, panel)
		-- the bar is thin, but everything around it can be touched
		local area = make("TextButton", { Name = key, Position = UDim2.fromOffset(64, y + 26), Size = UDim2.new(1, -128, 0, 46), BackgroundTransparency = 1, Text = "", Selectable = false }, panel)
		local bar = make("Frame", { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -28, 0, 12), BackgroundColor3 = GROOVE }, area)
		round(bar, 6)
		local fill = make("Frame", { BackgroundColor3 = CYAN }, bar)
		round(fill, 6)
		local knob = make("Frame", { AnchorPoint = MID, Size = UDim2.fromOffset(28, 28), BackgroundColor3 = PALE }, bar)
		round(knob, 14)
		shows[key] = function()
			local v = settings[key]
			percent.Text = settings.Muted and "Muted" or v <= 0 and "Off" or `{math.round(v * 100)}%`
			fill.Size, knob.Position = UDim2.fromScale(v, 1), UDim2.fromScale(v, 0.5)
		end
		local function set(v)
			settings[key], settings.Muted = math.clamp(math.round(v * 20) / 20, 0, 1), false -- who turns a knob wants to hear it
			refresh()
		end

		local function done()
			remote:FireServer(settings)
			if key == "Sfx" then Sounds.play("step") end
		end

		local held -- the finger or mouse button that is dragging
		local function mouse(input) return held.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType end
		local function follow(input) set((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X) end
		area.InputBegan:Connect(function(input)
			if held or input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			held = input
			follow(input)
		end)
		UserInputService.InputChanged:Connect(function(input)
			if held and (input == held or mouse(input) == Enum.UserInputType.MouseMovement) then follow(input) end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if not held or input ~= held and mouse(input) ~= Enum.UserInputType.MouseButton1 then return end
			held = nil
			done()
		end)
		for _, b in { { "-", 14, -0.1 }, { "+", 280, 0.1 } } do
			local step = make("TextButton", { Name = key .. b[1], Position = UDim2.fromOffset(b[2], y + 26), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = GROOVE, FontFace = FONT, TextSize = 28, TextColor3 = PALE, Text = b[1] }, panel)
			round(step, 14)
			step.Activated:Connect(function()
				set(settings[key] + b[3])
				done()
			end)
		end
	end
	slider("Music", "Music", 14)
	slider("SFX", "Sfx", 94)

	gear.Activated:Connect(function() panel.Visible = not panel.Visible end)
	mute.Activated:Connect(function()
		settings.Muted = not settings.Muted
		refresh()
		remote:FireServer(settings)
	end)

	-- what the player chose last time; silent until it is here
	task.spawn(function()
		while not player:GetAttribute("SoundReady") do player.AttributeChanged:Wait() end
		for key in settings do settings[key] = player:GetAttribute("Sound" .. key) end
		refresh()
	end)
end

return SoundUi
