-- Everything that moves inside the toy factory's puzzle rooms: toys on belts, the turning table, the claw.
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local ToyRooms = {}
local shown = setmetatable({}, { __mode = "k" }) -- [part] = where it was drawn last
local last = 0
local RED, GREEN = Color3.fromRGB(222, 74, 58), Color3.fromRGB(60, 200, 80)

-- Shapes that are carried do not turn with whoever carries them: you see how they will lie in the box.
local function steady(room)
	local pieces = room:FindFirstChild("Pieces")
	for _, p in pieces and pieces:GetChildren() or {} do
		local weld = p:FindFirstChild("Carry")
		if weld and weld.Part0 then weld.C0 = CFrame.new(0, 4.4, 0) * weld.Part0.CFrame.Rotation:Inverse() * room:GetPivot().Rotation end
	end
end

-- What is inside a marble turns as far as the marble rolled.
local function roll(p, way)
	local core = p:FindFirstChild("Core")
	local weld = core and core:FindFirstChild("Roll")
	local flat = Vector3.new(way.X, 0, way.Z)
	if not weld or flat.Magnitude < 0.001 then return end
	local turn = CFrame.fromAxisAngle(Vector3.yAxis:Cross(flat).Unit, way.Magnitude / core:GetAttribute("Ball"))
	local side = p.CFrame.Rotation
	weld.C0 = (side:Inverse() * turn * side * weld.C0):Orthonormalize()
end

function ToyRooms.update(room, t)
	steady(room)
	local dt = math.clamp(t - last, 0, 0.1)
	last = t
	local movers = room:FindFirstChild("Movers")
	if not movers then return end
	local soft = 1 - math.exp(-dt * 22) -- the server's news comes a little late: glide over it
	for _, p in movers:GetChildren() do
		local cf = Motion.at(p, t)
		if not cf then
			shown[p] = nil
			continue
		end
		local was = shown[p]
		if was and (was.Position - cf.Position).Magnitude < 5 then
			cf = was:Lerp(cf, soft)
			roll(p, cf.Position - was.Position)
		end
		shown[p] = cf
		p.CFrame = cf
	end

	local set, claw = room:FindFirstChild("ClawSet"), movers:FindFirstChild("Claw")
	if not set or not claw then return end
	local mid = set:GetPivot()
	local at = mid:PointToObjectSpace(claw.Position)
	local bridge, trolley, cable, ring = set:FindFirstChild("Bridge"), set:FindFirstChild("Trolley"), set:FindFirstChild("Cable"), set:FindFirstChild("Ring")
	if not (bridge and trolley and cable and ring) then return end
	bridge.CFrame = mid * CFrame.new(at.X, 12.4, 0)
	trolley.CFrame = mid * CFrame.new(at.X, 12.4, at.Z)
	local long = math.max(0.1, 12 - at.Y - 1)
	cable.Size = Vector3.new(0.25, long, 0.25)
	cable.CFrame = mid * CFrame.new(at.X, 12 - long / 2, at.Z)
	ring.CFrame = mid * CFrame.new(at.X, ring:GetAttribute("High") or 1, at.Z)
	-- green: grab now and you catch something
	local drop, catch, good = ring:GetAttribute("Drop"), ring:GetAttribute("Catch"), false
	if not drop or not catch then return end
	for _, p in movers:GetChildren() do
		if p.Name ~= "Toy" or not p:GetAttribute("Axis") then continue end
		local there = Motion.at(p, t + drop)
		if there then
			local d = mid:PointToObjectSpace(there.Position)
			good = good or (Vector3.new(d.X, 0, d.Z) - Vector3.new(at.X, 0, at.Z)).Magnitude < catch
		end
	end
	if ring:GetAttribute("Good") ~= good then
		ring:SetAttribute("Good", good)
		for _, p in ring:GetChildren() do if p:IsA("BasePart") then p.Color = good and GREEN or RED end end
	end
end

return ToyRooms
