-- The "hold for help" button. Roblox draws its own popup for prompts, but it stays invisible with our room camera.
local Prompts = game:GetService("ProximityPromptService")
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

	local current
	local function refresh()
		local price = current and current:GetAttribute("Paid") and "free" or `+{Config.Lab.HelpCost} s`
		label.Text = `{HOW[UserInputService.PreferredInput] or "Hold"} for a hint ({price})`
		button.Visible = current ~= nil and player:GetAttribute("Hint") == nil -- not while the hint is showing
	end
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
			refresh()
		end
	end)
	Prompts.PromptButtonHoldBegan:Connect(function(prompt)
		TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) }):Play()
	end)
	Prompts.PromptButtonHoldEnded:Connect(function()
		TweenService:Create(fill, TweenInfo.new(0.1), { Size = UDim2.fromScale(0, 1) }):Play()
	end)
	button.MouseButton1Down:Connect(function()
		if current then current:InputHoldBegin() end
	end)
	local function letGo()
		if current then current:InputHoldEnd() end
	end
	button.MouseButton1Up:Connect(letGo)
	button.MouseLeave:Connect(letGo)
end

return HelpButton
