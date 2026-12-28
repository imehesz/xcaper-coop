-- The "hold for a hint" and "hold to start over" button. Roblox draws its own popup for prompts, but it stays invisible with our room camera.
local Prompts = game:GetService("ProximityPromptService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Config = require(game.ReplicatedStorage.Shared.Config)
local player = game:GetService("Players").LocalPlayer
local HelpButton = {}
local HOW = {
	[Enum.PreferredInput.Touch] = "Hold here",
	[Enum.PreferredInput.Gamepad] = "Hold X",
	[Enum.PreferredInput.KeyboardAndMouse] = "Hold E",
}

-- "Start this room over?" Returns open() and close().
local function confirmation(gui)
	local INK, PALE, RED = Color3.fromRGB(12, 18, 36), Color3.fromRGB(233, 247, 255), Color3.fromRGB(215, 60, 60)
	local function make(class, props, parent)
		local o = Instance.new(class)
		for k, v in props do o[k] = v end
		o.Parent = parent
		return o
	end
	local function round(o, r) make("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
	local font = Font.fromEnum(Enum.Font.FredokaOne)
	local card = make("Frame", { Name = "ResetCard", Visible = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(400, 186), BackgroundColor3 = INK, BackgroundTransparency = 0.05, ZIndex = 5 }, gui)
	round(card, 22)
	make("UIStroke", { Color = Color3.fromRGB(255, 95, 70), Thickness = 4 }, card)
	make("TextLabel", { Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, FontFace = font, TextSize = 30, TextColor3 = PALE, Text = "Start this room over?", ZIndex = 5 }, card)
	make("TextLabel", { Position = UDim2.fromOffset(20, 56), Size = UDim2.new(1, -40, 0, 44), BackgroundTransparency = 1, FontFace = font, TextSize = 18, TextColor3 = Color3.fromRGB(170, 190, 220), TextWrapped = true, Text = "The whole room resets for your team. The clock keeps running.", ZIndex = 5 }, card)
	local function choice(name, text, x, color)
		local b = make("TextButton", { Name = name, Position = UDim2.fromOffset(x, 114), Size = UDim2.fromOffset(174, 54), BackgroundColor3 = color, FontFace = font, TextSize = 22, TextColor3 = PALE, Text = text, ZIndex = 5 }, card)
		round(b, 14)
		return b
	end
	local no = choice("No", "Keep playing", 18, Color3.fromRGB(58, 78, 120))
	local yes = choice("Yes", "Start over", 208, RED)
	local function close()
		if GuiService.SelectedObject == no or GuiService.SelectedObject == yes then GuiService.SelectedObject = nil end
		card.Visible = false
	end
	no.Activated:Connect(close)
	yes.Activated:Connect(function()
		close()
		game.ReplicatedStorage.ResetRoom:FireServer()
	end)
	return card, function()
		card.Visible = true
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = no end
	end, close
end

function HelpButton.start(gui)
	local button = Instance.new("TextButton")
	button.Name, button.Visible, button.AutoButtonColor = "Help", false, false
	button.AnchorPoint, button.Position, button.Size = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -28), UDim2.fromOffset(330, 60)
	button.BackgroundColor3, button.ClipsDescendants, button.Text = Color3.fromRGB(255, 205, 50), true, ""
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = button
	local fill = Instance.new("Frame") -- grows while holding
	fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = UDim2.fromScale(0, 1), Color3.fromRGB(255, 150, 40), 0
	corner:Clone().Parent = fill
	fill.Parent = button
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency, label.ZIndex = UDim2.fromScale(1, 1), 1, 2
	label.FontFace, label.TextSize, label.TextColor3 = Font.fromEnum(Enum.Font.FredokaOne), 24, Color3.fromRGB(40, 30, 10)
	label.Parent = button
	button.Parent = gui

	local card, ask, close = confirmation(gui)
	local current
	local function refresh()
		local how = HOW[UserInputService.PreferredInput] or "Hold"
		if current and current.Name == "Reset" then
			label.Text = `{how} to start over`
			button.BackgroundColor3, fill.BackgroundColor3 = Color3.fromRGB(255, 130, 105), Color3.fromRGB(235, 70, 60)
			button.Visible = not card.Visible
			return
		end
		local price = current and current:GetAttribute("Paid") and "free" or `+{Config.Lab.HelpCost} s`
		label.Text = `{how} for a hint ({price})`
		button.BackgroundColor3, fill.BackgroundColor3 = Color3.fromRGB(255, 205, 50), Color3.fromRGB(255, 150, 40)
		button.Visible = current ~= nil and player:GetAttribute("Hint") == nil -- not while the hint is showing
	end
	card:GetPropertyChangedSignal("Visible"):Connect(refresh)
	player:GetAttributeChangedSignal("Room"):Connect(close)
	Prompts.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "Reset" then ask() end
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
	player:GetAttributeChangedSignal("Hint"):Connect(refresh)

	Prompts.PromptShown:Connect(function(prompt)
		current = prompt
		fill.Size = UDim2.fromScale(0, 1)
		refresh()
	end)
	Prompts.PromptHidden:Connect(function(prompt)
		if current == prompt then
			current = nil
			close() -- walked away
			refresh()
		end
	end)
	local holding = false
	Prompts.PromptButtonHoldBegan:Connect(function(prompt)
		holding = true
		TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) }):Play()
	end)
	Prompts.PromptButtonHoldEnded:Connect(function()
		holding = false
		TweenService:Create(fill, TweenInfo.new(0.1), { Size = UDim2.fromScale(0, 1) }):Play()
	end)
	button.MouseButton1Down:Connect(function()
		if current then current:InputHoldBegin() end
	end)
	local function letGo()
		if current then current:InputHoldEnd() end
	end
	button.MouseButton1Up:Connect(letGo)
	-- With a controller plugged in the button says "Hold X", also to somebody at the keyboard. So there both E and X work, always.
	local KEYS = { [Enum.KeyCode.E] = true, [Enum.KeyCode.X] = true }
	local pressed
	UserInputService.InputBegan:Connect(function(input)
		if not KEYS[input.KeyCode] or UserInputService:GetFocusedTextBox() then return end
		pressed = input.KeyCode
		task.wait() -- Roblox may have started the hold by itself
		if pressed == input.KeyCode and current and not holding and button.Visible then current:InputHoldBegin() end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode ~= pressed then return end
		pressed = nil
		letGo()
	end)
	button.MouseLeave:Connect(letGo)
end

return HelpButton
