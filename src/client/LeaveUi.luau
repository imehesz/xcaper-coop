-- The way back to the lobby: the button, "are you sure?", and the vote when you are not alone.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Vote = require(game.ReplicatedStorage.Shared.Vote)
local LabView = require(script.Parent.LabView)
local Sounds = require(script.Parent.Sounds)
local player = Players.LocalPlayer
local LeaveUi = {}
local INK, PALE, SOFT = Color3.fromRGB(12, 18, 36), Color3.fromRGB(233, 247, 255), Color3.fromRGB(170, 190, 220)
local RED, BLUE, ORANGE, GRAY = Color3.fromRGB(215, 60, 60), Color3.fromRGB(58, 78, 120), Color3.fromRGB(255, 150, 60), Color3.fromRGB(70, 76, 92)
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local TOP = 7 -- in front of the hint and reset cards

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end

-- A window with a title, a line of text and two buttons.
local function window(gui, name, anchor, position)
	local card = make("Frame", { Name = name, Visible = false, Active = true, AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(420, 186), BackgroundColor3 = INK, BackgroundTransparency = 0.05, ZIndex = TOP }, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 22) }, card)
	make("UIStroke", { Color = ORANGE, Thickness = 4 }, card)
	local scale = make("UIScale", {}, card)
	local function text(y, h, size, color)
		return make("TextLabel", { Position = UDim2.fromOffset(18, y), Size = UDim2.new(1, -36, 0, h), BackgroundTransparency = 1, FontFace = FONT, TextSize = size, TextColor3 = color, TextWrapped = true, ZIndex = TOP }, card)
	end
	local function choice(id, x, color)
		local b = make("TextButton", { Name = id, Position = UDim2.fromOffset(x, 114), Size = UDim2.fromOffset(184, 54), BackgroundColor3 = color, FontFace = FONT, TextSize = 22, TextColor3 = PALE, ZIndex = TOP }, card)
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, b)
		return b
	end
	local w = { card = card, title = text(14, 36, 27, PALE), words = text(52, 54, 18, SOFT), no = choice("No", 18, BLUE), yes = choice("Yes", 218, RED) }
	function w.show(on)
		if on == card.Visible then return end
		card.Visible = on
		scale.Scale = math.clamp(math.min(gui.AbsoluteSize.X / 460, gui.AbsoluteSize.Y / 300), 0.7, 1)
		if on and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = w.no
		elseif not on and (GuiService.SelectedObject == w.no or GuiService.SelectedObject == w.yes) then
			GuiService.SelectedObject = nil
		end
	end
	return w
end

local function teamSize()
	local size = 0
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Lab") == player:GetAttribute("Lab") then size += 1 end
	end
	return size
end

function LeaveUi.start(gui)
	local function send(what) game.ReplicatedStorage.LeaveRun:FireServer(what) end
	local back = make("TextButton", { Name = "Back", Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(142, 44), BackgroundColor3 = RED, BackgroundTransparency = 0.1, FontFace = FONT, TextColor3 = PALE, TextSize = 18, Text = "Back to lobby" }, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, back)

	local sure = window(gui, "LeaveCard", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.52))
	local vote = window(gui, "VoteCard", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 92)) -- higher up: you may be in the middle of a puzzle
	sure.title.Text, sure.no.Text = "Go back to the lobby?", "Keep playing"
	vote.no.Text, vote.yes.Text = "No, stay", "Yes, go back"

	back.Activated:Connect(function()
		local lab = LabView.current()
		if not lab then return end
		if lab:GetAttribute("Time") then return send("ask") end -- finished anyway
		sure.show(not sure.card.Visible and not lab:GetAttribute("VoteBy"))
	end)
	sure.no.Activated:Connect(function() sure.show(false) end)
	sure.yes.Activated:Connect(function()
		local lab = LabView.current()
		if not lab or teamSize() > 1 and workspace:GetServerTimeNow() < (lab:GetAttribute("VoteAfter") or 0) then return end
		sure.show(false)
		send("ask")
	end)
	vote.no.Activated:Connect(function() send("no") end)
	vote.yes.Activated:Connect(function() send("yes") end)

	RunService.RenderStepped:Connect(function()
		local lab = LabView.current()
		local by = lab and lab:GetAttribute("VoteBy")
		if not lab or by or lab:GetAttribute("Time") then sure.show(false) end
		if by and not vote.card.Visible then Sounds.play("hint") end
		vote.show(by ~= nil)
		if not lab then return end
		local now = workspace:GetServerTimeNow()
		if sure.card.Visible then
			local size = teamSize()
			local wait = size > 1 and math.ceil((lab:GetAttribute("VoteAfter") or 0) - now) or 0
			sure.words.Text = size == 1 and "This run ends and you start from the beginning next time." or `The whole team goes back. {Vote.needed(size)} of {size} players have to say yes.`
			sure.yes.Text = wait > 0 and `Wait {wait} s` or size == 1 and "Yes, go back" or "Ask my team"
			sure.yes.BackgroundColor3 = wait > 0 and GRAY or RED
		end
		if by then
			local mine = player:GetAttribute("Vote")
			local left = math.max(0, math.ceil((lab:GetAttribute("VoteEnds") or now) - now))
			vote.title.Text = lab:GetAttribute("VoteById") == player.UserId and "Asking your team..." or "Go back to the lobby?"
			vote.words.Text = `{by} wants to go back.\nYes votes: {lab:GetAttribute("VoteYes")} of {lab:GetAttribute("VoteNeed")}   ({left} s)`
			vote.no.Visible, vote.yes.Visible = mine == nil, mine == nil
			vote.card.Size = UDim2.fromOffset(420, mine == nil and 186 or 118)
		end
	end)
end

return LeaveUi
