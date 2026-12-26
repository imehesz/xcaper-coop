-- Inside a puzzle room the camera looks down at the whole room from a fixed angle.
local RunService = game:GetService("RunService")
local StationView = require(script.Parent.StationView)
local player = game:GetService("Players").LocalPlayer
local LabCamera = {}
local TILT, FOV = math.rad(56), 40

-- In the lobby you start out looking slightly up, so the doors AND the screens above them are in view.
local function lookAtDoors()
	local character = player.Character or player.CharacterAdded:Wait()
	local root = character:WaitForChild("HumanoidRootPart", 10)
	task.wait(0.3) -- after the default camera has settled behind the character
	if not root or player:GetAttribute("Lab") then return end
	local eye = root.Position + Vector3.new(0, 1, 13)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(eye, eye + Vector3.new(0, math.tan(math.rad(4)), -1))
end

function LabCamera.start()
	task.spawn(lookAtDoors)
	player:GetAttributeChangedSignal("Lab"):Connect(function()
		if not player:GetAttribute("Lab") then lookAtDoors() end
	end)
	local was
	RunService:BindToRenderStep("LabCamera", Enum.RenderPriority.Camera.Value + 1, function()
		local camera = workspace.CurrentCamera
		local n, labs = player:GetAttribute("Room"), workspace:FindFirstChild("Labs")
		local lab = n and labs and labs:FindFirstChild(player:GetAttribute("Lab") or "")
		local room = lab and lab:FindFirstChild("Room" .. n)
		if room then
			local view = camera.ViewportSize
			local half = math.tan(math.rad(FOV / 2))
			local distance = math.max(90, 27 / (half * view.X / view.Y) + 24) -- narrow screens step back
			local target = room:GetPivot().Position + Vector3.new(0, 0, -7)
			camera.CameraType, camera.FieldOfView = Enum.CameraType.Scriptable, FOV
			camera.CFrame = CFrame.lookAt(target + Vector3.new(0, math.sin(TILT), math.cos(TILT)) * distance, target)
			camera.Focus = CFrame.new(target)
		elseif player:GetAttribute("Lab") and StationView.target and StationView.target:IsDescendantOf(workspace) then -- lift off
			room = StationView.target
			camera.CameraType, camera.FieldOfView = Enum.CameraType.Scriptable, 70
			camera.CFrame = CFrame.lookAt(StationView.camera.Position, room:GetPivot().Position + Vector3.new(0, 10, 0)) * CFrame.Angles(0, -0.62, 0) -- the pod flies left of the finish card
			camera.Focus = room:GetPivot()
		elseif was then
			camera.CameraType, camera.FieldOfView = Enum.CameraType.Custom, 70
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then camera.CFrame = CFrame.lookAt(root.Position - root.CFrame.LookVector * 14 + Vector3.new(0, 6, 0), root.Position) end
		end
		was = room ~= nil
	end)
end

return LabCamera
