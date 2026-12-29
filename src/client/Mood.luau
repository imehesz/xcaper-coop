-- Some escapes are darker than the lobby: other light while you are in them. Only on your own screen.
local Lighting = game:GetService("Lighting")
local StationView = require(script.Parent.StationView)
local LabView = require(script.Parent.LabView)
local Mood = {}
local MOODS = {
	SpaceStation = { Ambient = Color3.fromRGB(112, 110, 150), OutdoorAmbient = Color3.fromRGB(112, 110, 150), Brightness = 1, ExposureCompensation = 0 },
	PharaohTomb = { Ambient = Color3.fromRGB(100, 82, 112), OutdoorAmbient = Color3.fromRGB(100, 82, 112), Brightness = 0.6, ExposureCompensation = -0.1 },
	HauntedMansion = { Ambient = Color3.fromRGB(104, 90, 136), OutdoorAmbient = Color3.fromRGB(104, 90, 136), Brightness = 0.5, ExposureCompensation = 0 },
	ToyFactory = { Ambient = Color3.fromRGB(168, 150, 132), OutdoorAmbient = Color3.fromRGB(168, 150, 132), Brightness = 0.9, ExposureCompensation = 0 },
	Submarine = { Ambient = Color3.fromRGB(142, 146, 146), OutdoorAmbient = Color3.fromRGB(142, 146, 146), Brightness = 0.8, ExposureCompensation = 0 },
}

function Mood.start()
	local before, current
	game:GetService("RunService").Heartbeat:Connect(function()
		local lab = LabView.current()
		local mood = lab and MOODS[lab:GetAttribute("Escape")]
		if mood == current then return end
		if before then
			for k, v in before do Lighting[k] = v end
			before = nil
			StationView.showAll()
		end
		current = mood
		if mood then
			before = {}
			for k, v in mood do before[k], Lighting[k] = Lighting[k], v end
		end
	end)
end

return Mood
