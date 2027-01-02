-- The time item: bought with Robux, takes seconds off the clock of the run you are in.
-- Can be bought any time, in the lobby too, and is saved until it is used in a run.
local Players = game:GetService("Players")
local DataStores = game:GetService("DataStoreService")
local Market = game:GetService("MarketplaceService")
local STUDIO = game:GetService("RunService"):IsStudio()
local ITEM = require(game.ReplicatedStorage.Shared.Config).TimeItem
local Run = require(script.Parent.Lab.Run)
local RECEIPTS = 50 -- purchase ids remembered per player, so that none is handed out twice

local TimeItems = {}
local store
local memory = {} -- Studio without data store access: [user id] = data
local busy = {} -- [player] = true while a press is being handled

-- Reads, changes and saves what one player owns, in one step. edit(data) returns false to leave it alone.
-- Returns whether it worked, and the data.
local function change(userId, tries, edit)
	local result
	local function update(old)
		local data = { Count = old and old.Count or 0, Receipts = old and old.Receipts or {} }
		local save = edit(data) ~= false
		result = data
		if save then return data, { userId } end
		return nil
	end
	for try = 1, tries do
		local ok, why = pcall(function() store:UpdateAsync("User_" .. userId, update) end)
		if not ok and STUDIO then
			memory[userId] = update(memory[userId]) or memory[userId]
			ok = true
		end
		if ok then
			local player = Players:GetPlayerByUserId(userId)
			if player then player:SetAttribute("TimeItems", result.Count) end
			return true, result
		end
		warn("Time items not saved:", why)
		if try < tries then task.wait(try * 2) end
	end
	return false
end

local function add(userId)
	return change(userId, 3, function(data) data.Count += 1 end)
end

local function look(player)
	change(player.UserId, 2, function() return false end)
end

local function use(player, run)
	if not run:holdTime() then return end
	local taken = false
	local ok = change(player.UserId, 1, function(data)
		taken = data.Count > 0
		if not taken then return false end
		data.Count -= 1
	end)
	if not ok or not taken then return run:dropTime() end
	if not run:spendTime(player) then add(player.UserId) end -- the run ended in the meantime
end

-- what: "buy" or "use", from the two buttons (see TimeUi)
local function press(player, what)
	if not player:GetAttribute("TimeItems") then look(player) end
	local own, run = player:GetAttribute("TimeItems") or 0, Run.of(player)
	if what == "use" then
		if run and own > 0 then use(player, run) end
	elseif what == "buy" and own + (run and run:timeTaken() or 0) < ITEM.Max then -- no more than can still be used
		if ITEM.Id ~= 0 then
			Market:PromptProductPurchase(player, ITEM.Id)
		elseif STUDIO then
			add(player.UserId) -- no product yet: free, for testing
		end
	end
end

-- Roblox asks again (next purchase or next visit) until this says PurchaseGranted, so only say it once it is saved.
local function receipt(info)
	if info.ProductId ~= ITEM.Id then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local ok = change(info.PlayerId, 3, function(data)
		if table.find(data.Receipts, info.PurchaseId) then return false end
		data.Count += 1
		table.insert(data.Receipts, info.PurchaseId)
		if #data.Receipts > RECEIPTS then table.remove(data.Receipts, 1) end
	end)
	return ok and Enum.ProductPurchaseDecision.PurchaseGranted or Enum.ProductPurchaseDecision.NotProcessedYet
end

function TimeItems.start()
	pcall(function() store = DataStores:GetDataStore((STUDIO and "Studio_" or "") .. "TimeItems_v1") end)
	local remote = Instance.new("RemoteEvent")
	remote.Name = "TimeItem"
	remote.Parent = game.ReplicatedStorage
	remote.OnServerEvent:Connect(function(player, what)
		if busy[player] then return end
		busy[player] = true
		local ok, why = pcall(press, player, what)
		if not ok then warn("Time item:", why) end
		task.wait(0.3)
		busy[player] = nil
	end)
	Market.ProcessReceipt = receipt
	Players.PlayerAdded:Connect(look)
	for _, player in Players:GetPlayers() do task.spawn(look, player) end
end

return TimeItems
