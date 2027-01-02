-- The fastest escapes of all time, one solo and one team list per door.
-- The lists go out as attributes of the door's model (SoloBoard, TeamBoard); the client draws the screens.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local UserService = game:GetService("UserService")
local Config = require(game.ReplicatedStorage.Shared.Config)
local SETTINGS = Config.Records

-- Runs played in Studio get lists of their own, so tests never end up on the real screens.
local PREFIX = game:GetService("RunService"):IsStudio() and "Studio_" or ""

local Records = {}
local boards, order = {}, {} -- boards[door][kind] = { rows = { { key, ms } }, ... }, fastest first
local names = {} -- [userId] = display name
local saving = 0

-- "User_12" or "T_12_34": the same people always share one key, so a team is on the list once, with its best time.
-- Keys may have 50 characters at most: "T_" leaves room for four user ids of 11 digits.
local function keyOf(userIds)
	local ids = table.clone(userIds)
	table.sort(ids)
	return (#ids == 1 and "User_" or "T_") .. table.concat(ids, "_")
end

local function idsOf(key)
	local ids = {}
	for id in string.gmatch(key, "%-?%d+") do table.insert(ids, tonumber(id)) end
	return ids
end

-- Put one time into a list. Keeps the best one per key and only the top of the list.
function Records.insert(rows, key, ms)
	for i, row in rows do
		if row.key == key then
			if row.ms <= ms then return end
			table.remove(rows, i)
			break
		end
	end
	local at = #rows + 1
	while at > 1 and rows[at - 1].ms > ms do at -= 1 end
	table.insert(rows, at, { key = key, ms = ms })
	rows[SETTINGS.Top + 1] = nil
end

local function learnNames(rows)
	local unknown, seen = {}, {}
	for _, row in rows do
		for _, id in idsOf(row.key) do
			if not names[id] and not seen[id] then
				seen[id] = true
				table.insert(unknown, id)
			end
		end
	end
	if #unknown == 0 then return end
	local ok, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, unknown)
	if not ok then return end -- "???" until the next look
	for _, info in infos do names[info.Id] = info.DisplayName end
end

local function show(board)
	learnNames(board.rows)
	local list = {}
	for i, row in board.rows do
		local who = {}
		for k, id in idsOf(row.key) do who[k] = names[id] or "???" end
		list[i] = { who, row.ms }
	end
	board.model:SetAttribute(board.kind .. "Board", HttpService:JSONEncode(list))
end

local function read(board)
	local ok, page = pcall(function() return board.store:GetSortedAsync(true, SETTINGS.Top):GetCurrentPage() end)
	if not ok then
		if not board.warned then warn(`No {board.kind} records for {board.model.Name}: {page}`) end
		board.warned = true
		return
	end
	local rows = {}
	for i, entry in page do rows[i] = { key = entry.key, ms = entry.value } end
	for key, ms in board.unsaved do Records.insert(rows, key, ms) end
	board.rows = rows
	show(board)
end

local function save(board, key, ms)
	saving += 1
	for try = 1, 4 do
		local ok = pcall(board.store.UpdateAsync, board.store, key, function(old)
			return if old and old <= ms then nil else ms
		end)
		if ok then
			if board.unsaved[key] == ms then board.unsaved[key] = nil end
			break
		end
		if try < 4 then task.wait(try * 3) end
	end
	saving -= 1
end

-- Somebody got out. userIds: everybody who started that run; one = solo.
function Records.finish(door, userIds, seconds, members)
	local board = boards[door] and boards[door][#userIds == 1 and "Solo" or "Team"]
	if not board or #userIds == 0 then return end
	for id, name in members do names[id] = name end
	local key, ms = keyOf(userIds), math.floor(seconds * 1000)
	board.unsaved[key] = math.min(ms, board.unsaved[key] or ms)
	Records.insert(board.rows, key, ms)
	task.spawn(show, board)
	task.spawn(save, board, key, ms)
end

function Records.start(models)
	for door, model in models do
		boards[door] = {}
		for _, kind in { "Solo", "Team" } do
			local ok, store = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, `{PREFIX}{kind}_{door}`)
			local board = { kind = kind, model = model, store = ok and store, rows = {}, unsaved = {} }
			boards[door][kind] = board
			table.insert(order, board)
		end
	end
	task.spawn(function()
		for _, board in order do read(board) end
		while true do -- then one list at a time: other servers have records too
			for _, board in order do
				task.wait(SETTINGS.Refresh)
				read(board)
			end
		end
	end)
	game:BindToClose(function()
		local giveUp = os.clock() + 20
		while saving > 0 and os.clock() < giveUp do task.wait(0.2) end
	end)
end

return Records
