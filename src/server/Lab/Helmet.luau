-- A clear bubble with a white and orange collar. The face stays visible.
local Build = require(game.ReplicatedStorage.Shared.Build)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local Helmet = {}

function Helmet.off(character)
	local old = character and character:FindFirstChild("SpaceHelmet")
	if old then old:Destroy() end
end

function Helmet.wear(character)
	local head = character and character:FindFirstChild("Head")
	if not head or character:FindFirstChild("SpaceHelmet") then return end
	local m = Instance.new("Model")
	m.Name = "SpaceHelmet"
	local s = math.max(head.Size.X, head.Size.Y, head.Size.Z)
	local at = head.CFrame * C(0, s * 0.12, 0)
	local ball = Build.part(m, V(s, s, s) * 2.05, at, RGB(200, 238, 255), nil, { Transparency = 0.66, Reflectance = 0.1, CastShadow = false })
	ball.Shape = Enum.PartType.Ball
	Build.blob(m, V(0.04, 0.34, 0.12) * s, at * A(0, math.rad(48), 0) * A(0, 0, math.rad(20)) * C(s, 0, 0), RGB(255, 255, 255), Enum.Material.Neon, { Transparency = 0.4 })
	Build.disc(m, s * 1.5, s * 0.22, at * C(0, -s * 0.8, 0), RGB(238, 242, 248))
	Build.disc(m, s * 1.62, s * 0.1, at * C(0, -s * 0.8, 0), RGB(255, 145, 50))
	m.Parent = character
	for _, p in m:GetChildren() do
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = head, p, p
		p.Anchored = false
	end
end

return Helmet
