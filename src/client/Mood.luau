-- Space is darker than the lobby: other light while you are in the station. Only on your own screen.
local Lighting = game:GetService("Lighting")
local StationView = require(script.Parent.StationView)
local LabView = require(script.Parent.LabView)
local Mood = {}
local SPACE = { Ambient = Color3.fromRGB(112, 110, 150), OutdoorAmbient = Color3.fromRGB(112, 110, 150), Brightness = 1, ExposureCompensation = 0 }

function Mood.start()
	local before
	game:GetService("RunService").Heartbeat:Connect(function()
		local lab = LabView.current()
		local space = lab ~= nil and lab:GetAttribute("Escape") == "SpaceStation"
		if space and not before then
			before = {}
			for k, v in SPACE do before[k], Lighting[k] = Lighting[k], v end
		elseif before and not space then
			for k, v in before do Lighting[k] = v end
			before = nil
			StationView.showAll()
		end
	end)
end

return Mood
