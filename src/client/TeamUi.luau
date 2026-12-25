-- The card at the top of the screen while you stand on a team pad.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(game.ReplicatedStorage.Shared.Config)
local player = Players.LocalPlayer

local TeamUi = {}
local INK, PALE = Color3.fromRGB(8, 26, 32), Color3.fromRGB(233, 247, 245)
local FONT = Font.fromEnum(Enum.Font.FredokaOne)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end

function TeamUi.start(lobby)
	local byId = {}
	for _, room in Config.Rooms do byId[room.Id] = room end

	local gui = make("ScreenGui", { Name = "TeamUi", ResetOnSpawn = false }, player:WaitForChild("PlayerGui"))
	local card = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(330, 128), BackgroundColor3 = INK, BackgroundTransparency = 0.12, Visible = false }, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 18) }, card)
	local edge = make("UIStroke", { Thickness = 3 }, card)
	local scale = make("UIScale", {}, card)
	local function text(y, h, size)
		return make("TextLabel", { Position = UDim2.fromOffset(12, y), Size = UDim2.new(1, -24, 0, h), BackgroundTransparency = 1, FontFace = FONT, TextSize = size, TextColor3 = PALE }, card)
	end
	local title, status = text(8, 28, 25), text(98, 24, 19)

	local slots = {}
	for i = 1, Config.Team.Max do
		local slot = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, (i - (Config.Team.Max + 1) / 2) * 62, 0, 42), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = Color3.fromRGB(28, 62, 70), Image = "" }, card)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, slot)
		slots[i] = { image = slot, ring = make("UIStroke", { Thickness = 2, Color = Color3.fromRGB(60, 100, 108) }, slot) }
	end

	local faces = {} -- user id -> picture
	local function face(userId)
		if faces[userId] == nil then
			faces[userId] = ""
			task.spawn(function()
				local ok, image = pcall(Players.GetUserThumbnailAsync, Players, userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
				if ok then faces[userId] = image end
			end)
		end
		return faces[userId]
	end

	RunService.RenderStepped:Connect(function()
		local id = player:GetAttribute("Pad") or player:GetAttribute("PadFull")
		local model = id and lobby.Rooms:FindFirstChild(id)
		card.Visible = model ~= nil
		if not model then return end
		local screen = gui.AbsoluteSize
		scale.Scale = screen.Y < 480 and 0.8 or 1

		local room = byId[id]
		title.Text, title.TextColor3, edge.Color = room.Name, room.Color, room.Color
		local n = 0
		for _, p in Players:GetPlayers() do
			if p:GetAttribute("Pad") == id and n < #slots then
				n += 1
				slots[n].image.Image = face(p.UserId)
				slots[n].ring.Color = room.Color
			end
		end
		for i = n + 1, #slots do
			slots[i].image.Image = ""
			slots[i].ring.Color = Color3.fromRGB(60, 100, 108)
		end
		if player:GetAttribute("PadFull") then
			status.Text = "This team is full. Try another door!"
		else
			local left = math.max(0, math.ceil((model:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow()))
			status.Text = `Team {n}/{Config.Team.Max}   Door opens in {left}`
		end
	end)
end

return TeamUi
