-- The two screens above each door: fastest solo runs and fastest teams.
-- A few big rows at a time, so they can be read from the floor; the pages take turns.
local HttpService = game:GetService("HttpService")
local Config = require(game.ReplicatedStorage.Shared.Config)
local SECONDS = 5 -- per page
local ROWS = { Solo = 4, Team = 3 } -- per page; a team needs room for up to 4 names
local LONGEST = { 14, 14, 8, 8 } -- letters per name for 1, 2, 3 and 4 players, the rest is cut off
local MEDALS = { Color3.fromRGB(255, 205, 70), Color3.fromRGB(205, 218, 232), Color3.fromRGB(226, 150, 90) }
local WHITE, DIM = Color3.fromRGB(233, 247, 245), Color3.fromRGB(130, 160, 168)
local FONT = Font.fromEnum(Enum.Font.FredokaOne)

local RecordScreens = {}

local function clock(ms)
	return string.format("%d:%02d.%d", ms // 60000, ms // 1000 % 60, ms // 100 % 10)
end

local function people(names)
	local most, short = LONGEST[#names] or 8, {}
	for i, name in names do
		short[i] = if utf8.len(name) > most then string.sub(name, 1, utf8.offset(name, most) - 1) .. "…" else name
	end
	return table.concat(short, " + ")
end

local function label(parent, x, y, w, h, color, align)
	local t = Instance.new("TextLabel")
	t.Position, t.Size = UDim2.fromScale(x, y), UDim2.fromScale(w, h)
	t.BackgroundTransparency, t.TextScaled, t.FontFace, t.Text = 1, true, FONT, ""
	t.TextColor3, t.TextXAlignment = color, align or Enum.TextXAlignment.Left
	t.Parent = parent
	return t
end

local function setUp(room, model, kind, title)
	local screen = model:WaitForChild("Boards"):WaitForChild(kind)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud, gui.LightInfluence = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 24, 0 -- text tops out at 100 px
	gui.MaxDistance = 400
	gui.Parent = screen
	label(gui, 0.04, 0.015, 0.92, 0.115, room.Color:Lerp(Color3.new(1, 1, 1), 0.25), Enum.TextXAlignment.Center).Text = title
	local empty = label(gui, 0.1, 0.42, 0.8, 0.2, DIM, Enum.TextXAlignment.Center)
	empty.Text = room.Ready and "No times yet.\nBe the first!" or "Coming soon"
	if not room.Ready then return function() end end

	local rows, perPage = {}, ROWS[kind]
	local pitch = 0.855 / perPage
	for i = 1, perPage do
		local y = 0.135 + (i - 1) * pitch
		rows[i] = {
			rank = label(gui, 0.01, y + pitch * 0.1, 0.15, pitch * 0.7, DIM, Enum.TextXAlignment.Center),
			who = label(gui, 0.18, y, 0.8, pitch * 0.56, WHITE),
			time = label(gui, 0.18, y + pitch * 0.55, 0.8, pitch * 0.4, room.Color:Lerp(Color3.new(1, 1, 1), 0.4)),
		}
	end

	local list, shownPage = {}, nil
	local function draw(page)
		shownPage = page
		empty.Visible = #list == 0
		for i, row in rows do
			local rank = i + page * perPage
			local entry = list[rank]
			row.rank.TextColor3, row.who.TextColor3 = MEDALS[rank] or DIM, MEDALS[rank] or WHITE
			row.rank.Text = entry and tostring(rank) or ""
			row.who.Text = entry and people(entry[1]) or ""
			row.time.Text = entry and clock(entry[2]) or ""
		end
	end
	local function load()
		local text = model:GetAttribute(kind .. "Board")
		list = text and HttpService:JSONDecode(text) or {}
		shownPage = nil
	end
	model:GetAttributeChangedSignal(kind .. "Board"):Connect(load)
	load()
	return function(now)
		local pages = math.max(1, math.ceil(#list / perPage))
		local page = now // SECONDS % pages
		if page ~= shownPage then draw(page) end
	end
end

function RecordScreens.start(lobby)
	local updates = {}
	for _, room in Config.Rooms do
		local model = lobby:WaitForChild("Rooms"):WaitForChild(room.Id)
		table.insert(updates, setUp(room, model, "Solo", "FASTEST SOLO"))
		table.insert(updates, setUp(room, model, "Team", "FASTEST TEAMS"))
	end
	task.spawn(function()
		while true do
			local now = workspace:GetServerTimeNow()
			for _, update in updates do update(now) end
			task.wait(0.25)
		end
	end)
end

return RecordScreens
