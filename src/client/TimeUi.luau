-- The time item on the left, under the sound buttons: BUY is there all the time (lobby too), USE only during a run.
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local ITEM = require(game.ReplicatedStorage.Shared.Config).TimeItem
local LabView = require(script.Parent.LabView)
local Sounds = require(script.Parent.Sounds)
local player = game:GetService("Players").LocalPlayer
local TimeUi = {}
local INK, PALE, GREEN, GRAY = Color3.fromRGB(12, 18, 36), Color3.fromRGB(233, 247, 255), Color3.fromRGB(80, 255, 120), Color3.fromRGB(150, 160, 180)
local FONT = Font.fromEnum(Enum.Font.FredokaOne)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end

-- A button with a big line and a small line. Returns it and both lines.
local function button(name, x, width, color, parent)
	local b = make("TextButton", { Name = name, Position = UDim2.fromOffset(x, 176), Size = UDim2.fromOffset(width, 54), BackgroundColor3 = color, BackgroundTransparency = 0.12, Text = "" }, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, b)
	local function line(y, h, size)
		return make("TextLabel", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, FontFace = FONT, TextSize = size, TextColor3 = PALE }, b)
	end
	return b, line(5, 23, 21), line(28, 20, 17)
end

function TimeUi.start()
	if ITEM.Id == 0 and not RunService:IsStudio() then return end -- not for sale yet
	local gui = make("ScreenGui", { Name = "TimeUi", ResetOnSpawn = false, DisplayOrder = 4 }, player:WaitForChild("PlayerGui"))
	local buy, title, offer = button("Buy", 12, 104, INK, gui)
	make("UIStroke", { Color = GREEN, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, buy)
	local use, useTitle, useText = button("Use", 124, 84, GREEN, gui)
	useTitle.TextColor3, useText.TextColor3, useTitle.Text = INK, INK, "USE"
	title.TextColor3 = GREEN

	local price = ITEM.Id == 0 and "FREE" or `\u{E002}{ITEM.Price}`
	if ITEM.Id ~= 0 then
		task.spawn(function() -- Roblox may show different players different prices
			local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, ITEM.Id, Enum.InfoType.Product)
			if ok and info.PriceInRobux then price = `\u{E002}{info.PriceInRobux}` end
		end)
	end

	local function ask(what)
		return function() game.ReplicatedStorage.TimeItem:FireServer(what) end
	end
	buy.Activated:Connect(ask("buy"))
	use.Activated:Connect(ask("use"))

	local had
	player:GetAttributeChangedSignal("TimeItems"):Connect(function()
		local own = player:GetAttribute("TimeItems") or 0
		if had and own > had then Sounds.play("pickup") end
		had = own
	end)

	RunService.RenderStepped:Connect(function()
		local lab = LabView.current()
		if lab and lab:GetAttribute("Time") then lab = nil end -- finished: like in the lobby
		local now = workspace:GetServerTimeNow()
		local own, used = player:GetAttribute("TimeItems") or 0, lab and lab:GetAttribute("TimeUsed") or 0
		local full = own + used >= ITEM.Max
		title.Text = own > 0 and `-{ITEM.Seconds}s  x{own}` or `-{ITEM.Seconds}s`
		offer.Text = not full and `BUY {price}` or used >= ITEM.Max and "ALL USED" or "FULL"
		offer.TextColor3 = full and GRAY or PALE

		use.Visible = lab ~= nil and own > 0 and used < ITEM.Max and now >= (lab:GetAttribute("StartAt") or now)
		if use.Visible then
			local ready = LabView.elapsed(lab, now) >= ITEM.Seconds -- the clock never goes below zero
			use.BackgroundTransparency = ready and 0 or 0.6
			useText.Text = ready and `-{ITEM.Seconds} sec` or `in {math.ceil(ITEM.Seconds - LabView.elapsed(lab, now))}`
		end
	end)
end

return TimeUi
