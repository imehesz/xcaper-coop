-- Walk up to the big cat and it shares some ancient wisdom. Only you see it.
local RunService = game:GetService("RunService")
local LINES = require(game.ReplicatedStorage.Shared.Wisdom)
local Sounds = require(script.Parent.Sounds)
local player = game:GetService("Players").LocalPlayer

local NEAR, FAR = 20, 25 -- studs from the middle of the cat: starts talking / stops
local EACH = 9 -- seconds per line while you stay
local LETTERS = 38 -- typed per second
local HEAD, HEAD_R = Vector3.new(0, 14, 1), 7 -- middle of the head, and how far the bubble stays from it
local INK = Color3.fromRGB(8, 26, 32)

local CatWisdom = {}

-- All lines in random order, then again in a new order; never the same one twice in a row.
local function deck()
	local rng, left, last = Random.new(), {}, nil
	return function()
		if #left == 0 then
			left = table.clone(LINES)
			rng:Shuffle(left)
			if left[#left] == last then left[1], left[#left] = left[#left], left[1] end
		end
		last = table.remove(left)
		return last
	end
end

local function build()
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.Enabled, gui.IgnoreGuiInset = "CatWisdom", false, false, true
	local bubble = Instance.new("Frame")
	bubble.Name, bubble.AnchorPoint, bubble.Size = "Bubble", Vector2.new(0.5, 0.5), UDim2.fromOffset(400, 108)
	bubble.BackgroundColor3 = Color3.fromRGB(255, 250, 235)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 22)
	corner.Parent = bubble
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Thickness = Color3.fromRGB(255, 196, 40), 4
	edge.Parent = bubble
	local scale = Instance.new("UIScale")
	scale.Parent = bubble
	local tail = Instance.new("Frame") -- a square on its corner, half hidden behind the bubble
	tail.Name, tail.AnchorPoint, tail.Position, tail.Size, tail.Rotation = "Tail", Vector2.new(0.5, 0.5), UDim2.fromScale(0, 0.5), UDim2.fromOffset(24, 24), 45
	tail.BackgroundColor3, tail.BorderSizePixel, tail.ZIndex = Color3.fromRGB(255, 196, 40), 0, -1
	tail.Parent = bubble
	local text = Instance.new("TextLabel")
	text.Name, text.Position, text.Size = "Words", UDim2.fromOffset(20, 10), UDim2.new(1, -40, 1, -20)
	text.BackgroundTransparency, text.TextColor3, text.TextSize, text.TextWrapped = 1, INK, 24, true
	text.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	text.Parent = bubble
	bubble.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	return gui, bubble, scale, text, tail
end

function CatWisdom.start()
	local gui, bubble, scale, text, tail = build()
	local nextLine = deck()
	local since -- when the line on screen started

	local function say()
		since = os.clock()
		text.Text = nextLine()
		text.MaxVisibleGraphemes = 0
	end

	RunService.RenderStepped:Connect(function()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local distance = root and not player:GetAttribute("Lab") and root.Position.Magnitude or math.huge -- the cat stands at 0, 0, 0
		if gui.Enabled and distance > FAR then
			gui.Enabled = false
		elseif not gui.Enabled and distance < NEAR then
			gui.Enabled = true
			Sounds.play("meow")
			say()
			scale.Scale = 0
		end
		if not gui.Enabled then return end

		local now = os.clock()
		if now - since > EACH then say() end
		text.MaxVisibleGraphemes = math.floor((now - since) * LETTERS)

		-- beside the cat's head, on the side with more room, but always completely on the screen
		local camera = workspace.CurrentCamera
		local view = camera.ViewportSize
		local full = math.clamp(math.min(view.X / 900, view.Y / 560), 0.7, 1.5)
		scale.Scale += (full - scale.Scale) * 0.2
		local at = camera:WorldToViewportPoint(HEAD)
		if at.Z < 0 then at = Vector3.new(view.X / 2, 0, 0) end
		local w, h = 200 * full + 12, 54 * full + 12
		local gap = if at.Z > 1 then HEAD_R / at.Z * view.Y / 2 / math.tan(math.rad(camera.FieldOfView / 2)) else 0
		local side = at.X > view.X / 2 - 60 and -1 or 1
		bubble.Position = UDim2.fromOffset(math.clamp(at.X + side * (gap + w), w, math.max(w, view.X - w)), math.clamp(at.Y, h + 50, view.Y - h))
		tail.Position = UDim2.fromScale(side < 0 and 1 or 0, 0.5)
	end)
end

return CatWisdom
