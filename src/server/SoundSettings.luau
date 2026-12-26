-- Remembers how loud each player likes it. The client gets the saved values once, as attributes, and reports changes.
local Players = game:GetService("Players")
local DataStores = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local DEFAULT = require(game.ReplicatedStorage.Shared.SoundList).Default
local SoundSettings = {}

local changed = {} -- [player] = settings that are not saved yet
local saving = 0
local store

local function clean(data)
	local function volume(v, default) return type(v) == "number" and v == v and math.clamp(v, 0, 1) or default end
	data = type(data) == "table" and data or {}
	return { Music = volume(data.Music, DEFAULT.Music), Sfx = volume(data.Sfx, DEFAULT.Sfx), Muted = data.Muted == true }
end

local function key(player) return "User_" .. player.UserId end

local function load(player)
	local ok, data = pcall(function() return store:GetAsync(key(player)) end)
	if not player.Parent then return end
	for name, value in clean(ok and data) do player:SetAttribute("Sound" .. name, value) end
	player:SetAttribute("SoundReady", true)
end

local function save(player)
	local data = changed[player]
	changed[player] = nil
	if not data then return end
	saving += 1
	local ok, why = pcall(function() store:SetAsync(key(player), data, { player.UserId }) end)
	saving -= 1
	if not ok then warn("Sound settings not saved:", why) end
end

function SoundSettings.start()
	pcall(function() store = DataStores:GetDataStore((RunService:IsStudio() and "Studio_" or "") .. "Sound_v1") end)
	local remote = Instance.new("RemoteEvent")
	remote.Name = "SaveSound"
	remote.Parent = game.ReplicatedStorage
	remote.OnServerEvent:Connect(function(player, data) changed[player] = clean(data) end)
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do task.spawn(load, player) end
	Players.PlayerRemoving:Connect(save)
	game:BindToClose(function()
		for player in table.clone(changed) do task.spawn(save, player) end
		while saving > 0 do task.wait() end
	end)
end

return SoundSettings
