-- Special ways to move inside a room: low gravity (from Config) and sliding on ice (room attribute "Ice").
-- Your own character is moved by your own game, so all of this happens on the client.
local RunService = game:GetService("RunService")
local Slide = require(game.ReplicatedStorage.Shared.Slide)
local LabView = require(script.Parent.LabView)
local player = game:GetService("Players").LocalPlayer
local RoomMoves = {}
local SPEED = 42 -- studs per second on the ice

local gravity = workspace.Gravity
local changed -- { humanoid, WalkSpeed, JumpHeight } as they were

local function restore()
	workspace.Gravity = gravity
	if changed then
		changed.humanoid.WalkSpeed, changed.humanoid.JumpHeight = changed.walk, changed.jump
		changed = nil
	end
end

local function set(humanoid, walk, jump)
	if changed and changed.humanoid ~= humanoid then changed = nil end
	changed = changed or { humanoid = humanoid, walk = humanoid.WalkSpeed, jump = humanoid.JumpHeight }
	humanoid.WalkSpeed, humanoid.JumpHeight = walk or changed.walk, jump or changed.jump
end

function RoomMoves.start()
	local map, blocks = nil, {}
	local ride -- { c, r, at, to, dir, wait }: where you are on the ice, nil while walking

	RunService.PreSimulation:Connect(function(dt)
		local n, lab = player:GetAttribute("Room"), LabView.current()
		local room = n and lab and lab:FindFirstChild("Room" .. n)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not room or not humanoid or not root or humanoid.Health <= 0 then
			ride = nil
			restore()
			return
		end
		local config = LabView.config(lab).Rooms[n]
		if config.Gravity then
			workspace.Gravity = config.Gravity
			set(humanoid, nil, config.Jump)
			return
		end

		local ice = room:GetAttribute("Ice")
		if not ice or room:GetAttribute("Grip") then
			ride = nil
			restore()
			return
		end
		if ice ~= map then
			map = ice
			for i = 1, #ice do blocks[i] = ice:sub(i, i) == "1" end
		end
		local floor = room:GetPivot()
		local here = floor:PointToObjectSpace(root.Position)
		if ride and (Vector3.new(here.X, 0, here.Z) - ride.at).Magnitude > 5 then ride = nil end -- the server moved you
		local height = humanoid.HipHeight + root.Size.Y / 2 + 0.22

		local function go(dc, dr)
			local c, r = Slide.run(blocks, ride.c, ride.r, dc, dr)
			if c == ride.c and r == ride.r then return end
			ride.c, ride.r, ride.dir = c, r, Vector3.new(dc, 0, dr)
			ride.to = r == 0 and Vector3.new(Slide.position(c, 1).X, 0, Slide.EDGE - 3) or Slide.position(c, r)
		end
		if not ride then
			restore()
			if here.Z < Slide.EDGE or here.Y > 9 then return end
			-- the first step onto the ice
			local c = math.clamp(math.round(here.X / Slide.CELL + (Slide.COLS + 1) / 2), 1, Slide.COLS)
			if blocks[Slide.index(c, 1)] then return end
			ride = { c = c, r = 0, at = Vector3.new(here.X, 0, here.Z), dir = Vector3.new(0, 0, 1), wait = 0 }
			go(0, 1)
			if not ride.to then ride = nil return end
		end

		set(humanoid, 0, 0)
		if ride.to then
			local left = ride.to - ride.at
			local step = SPEED * dt
			if left.Magnitude <= step then
				ride.at, ride.to, ride.wait = ride.to, nil, 0.12
				if ride.r == 0 then -- back on the safe floor
					root.CFrame = floor * (CFrame.new(ride.at + Vector3.new(0, height, 0)) * CFrame.lookAt(Vector3.zero, ride.dir))
					root.AssemblyLinearVelocity = Vector3.zero
					ride = nil
					restore()
					return
				end
			else
				ride.at += left.Unit * step
			end
		else
			ride.wait -= dt
			local want = floor:VectorToObjectSpace(humanoid.MoveDirection)
			if ride.wait <= 0 and want.Magnitude > 0.4 then
				if math.abs(want.X) > math.abs(want.Z) then go(math.sign(want.X), 0) else go(0, math.sign(want.Z)) end
			end
		end
		root.CFrame = floor * (CFrame.new(ride.at + Vector3.new(0, height, 0)) * CFrame.lookAt(Vector3.zero, ride.dir))
		root.AssemblyLinearVelocity = ride.to and floor:VectorToWorldSpace(ride.dir * SPEED) or Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end)
end

return RoomMoves
