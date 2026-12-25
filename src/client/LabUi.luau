-- The screen during a run: clock, locks, hints, news, the finish card and the way back.
local RunService = game:GetService("RunService")
local LabView = require(script.Parent.LabView)
local HelpButton = require(script.Parent.HelpButton)
local player = game:GetService("Players").LocalPlayer
local LabUi = {}
local INK, PALE, CYAN, GREEN, RED = Color3.fromRGB(12, 18, 36), Color3.fromRGB(233, 247, 255), Color3.fromRGB(70, 225, 255), Color3.fromRGB(80, 255, 120), Color3.fromRGB(255, 90, 90)
local FONT = Font.fromEnum(Enum.Font.FredokaOne)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function round(o, r) make("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function label(props, parent, outline)
	local base = { BackgroundTransparency = 1, FontFace = FONT, TextColor3 = PALE, TextSize = 22, Text = "" }
	for k, v in props do base[k] = v end
	local t = make("TextLabel", base, parent)
	if outline then make("UIStroke", { Color = INK, Thickness = outline }, t) end
	return t
end

function LabUi.start()
	local gui = make("ScreenGui", { Name = "LabUi", ResetOnSpawn = false, Enabled = false }, player:WaitForChild("PlayerGui"))
	local bar = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(0, 48), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = INK, BackgroundTransparency = 0.12 }, gui)
	round(bar, 16)
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 10) }, bar)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, bar)
	local fit = make("UIScale", {}, bar)
	local clock = label({ Size = UDim2.fromOffset(96, 40), TextSize = 32, TextColor3 = CYAN }, bar)
	local locks, escape = {}, nil
	local resize
	local function setEscape(new) -- one chip per open room
		escape = new
		for _, chip in locks do chip:Destroy() end
		table.clear(locks)
		for n, room in escape.Rooms do
			if not room.Ready then continue end
			locks[n] = label({ Size = UDim2.fromOffset(34, 34), Text = tostring(n), BackgroundTransparency = 0, BackgroundColor3 = RED, TextColor3 = INK, LayoutOrder = n }, bar)
			round(locks[n], 9)
		end
		resize()
	end
	function resize() -- narrow phones: stay clear of the "Back to lobby" button
		local chips = 0
		for _ in locks do chips += 1 end
		fit.Scale = math.clamp((gui.AbsoluteSize.X - 330) / (130 + 42 * chips), 0.6, 1)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	local hint = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.new(0.9, 0, 0, 26) }, gui, 2)
	local help = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 86), Size = UDim2.new(0.9, 0, 0, 50), TextSize = 20, TextColor3 = Color3.fromRGB(255, 225, 110), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top }, gui, 2)
	local news = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.27), Size = UDim2.new(0.9, 0, 0, 44), TextSize = 32, TextColor3 = Color3.fromRGB(255, 225, 110) }, gui, 3)
	local big = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(1, 0, 0, 150), TextSize = 130 }, gui, 5)

	local back = make("TextButton", { Name = "Back", AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 12, 0, 8), Size = UDim2.fromOffset(142, 44), BackgroundColor3 = INK, BackgroundTransparency = 0.12, FontFace = FONT, TextColor3 = PALE, TextSize = 18, Text = "Back to lobby" }, gui)
	round(back, 14)
	local sureUntil = 0
	back.Activated:Connect(function()
		if os.clock() < sureUntil then
			sureUntil = 0
			game.ReplicatedStorage.LeaveRun:FireServer()
		else
			sureUntil = os.clock() + 3
		end
	end)

	HelpButton.start(gui)

	local card = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(380, 190), BackgroundColor3 = INK, BackgroundTransparency = 0.08, Visible = false }, gui)
	round(card, 22)
	make("UIStroke", { Color = GREEN, Thickness = 4 }, card)
	local won = label({ Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 44), TextSize = 40, TextColor3 = GREEN }, card)
	local time = label({ Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 66), TextSize = 62 }, card)
	label({ Position = UDim2.fromOffset(0, 142), Size = UDim2.new(1, 0, 0, 26), TextSize = 20, Text = "Back to the lobby in a moment..." }, card)

	local newsId, newsUntil = nil, 0
	RunService.RenderStepped:Connect(function()
		local lab = LabView.current()
		gui.Enabled = lab ~= nil
		if not lab then
			newsId = nil
			return
		end
		local config = LabView.config(lab)
		if config ~= escape then setEscape(config) end
		local words = config.Text
		local now = workspace:GetServerTimeNow()
		local since, finish = now - (lab:GetAttribute("StartAt") or now), lab:GetAttribute("Time")
		clock.Text = LabView.clock(LabView.elapsed(lab, now))
		local all = true
		for n, box in locks do
			local open = lab:GetAttribute("Lock" .. n) == true
			box.BackgroundColor3 = open and GREEN or RED
			all = all and open
		end
		big.Text = since < 0 and tostring(math.min(3, math.ceil(-since))) or since < 1 and "GO!" or ""

		local n = player:GetAttribute("Room")
		local waiting = lab:GetAttribute("Waiting")
		local room = n and lab:FindFirstChild("Room" .. n)
		help.Text = n and player:GetAttribute("Hint") == n and config.Rooms[n].Hint or ""
		if player:GetAttribute("Carry") == "Key" then
			hint.Text = n and words.Out or words.Deliver
		elseif n then
			hint.Text = room and room:GetAttribute("Say") or config.Rooms[n].Name -- the hint itself costs time
		elseif all then
			hint.Text = waiting and waiting > 0 and `Waiting for {waiting} more...` or words.Run
		else
			hint.Text = words.Pick
		end

		local id = lab:GetAttribute("NewsId")
		if id ~= newsId then
			newsId, newsUntil = id, id and os.clock() + 3 or 0
		end
		news.Text = os.clock() < newsUntil and lab:GetAttribute("News") or ""
		card.Visible = finish ~= nil
		if finish then
			time.Text, won.Text = LabView.clock(finish), words.Won
			hint.Text, news.Text, help.Text = "", "", ""
		end
		local sure = os.clock() < sureUntil
		back.Text, back.BackgroundColor3 = sure and "Tap to leave" or "Back to lobby", sure and Color3.fromRGB(190, 50, 60) or INK
	end)
end

return LabUi
