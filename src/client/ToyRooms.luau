-- Everything that moves inside the toy factory's puzzle rooms: toys on belts, the turning table, the claw.
local Motion = require(game.ReplicatedStorage.Shared.Motion)
local ToyRooms = {}
local shown = setmetatable({}, { __mode = "k" }) -- [part] = where it was drawn last
local last = 0
local RED, GREEN = Color3.fromRGB(222, 74, 58), Color3.fromRGB(60, 200, 80)

function ToyRooms.update(room, t)
	local dt = math.clamp(t - last, 0, 0.1)
	last = t
	local movers = room:FindFirstChild("Movers")
	if not movers then return end
	local soft = 1 - math.exp(-dt * 22) -- the server's news comes a little late: glide over it
	for _, p in movers:GetChildren() do
		local cf = Motion.at(p, t)
		if not cf then continue end
		local was = shown[p]
		if was and (was.Position - cf.Position).Magnitude < 5 then cf = was:Lerp(cf, soft) end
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
