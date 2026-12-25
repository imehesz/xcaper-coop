-- The blocky sunglasses cat from the original game.
local Build = require(game.ReplicatedStorage.Shared.Build)
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB

return function(room, cf, size)
	local parent = Build.model(room, "Kitty")
	local FUR, DARK, INK = RGB(215, 178, 130), RGB(159, 123, 85), RGB(13, 17, 26)
	local u = size or 3.8
	local function box(w, h, d, x, y, z, color) Build.part(parent, V(w, h, d) * u, cf * C(x * u, y * u, z * u), color) end
	box(0.95, 0.62, 0.62, 0, 0.31, 0, FUR)
	box(0.56, 0.46, 0.5, 0, 0.75, 0.2, FUR)
	box(0.16, 0.24, 0.2, -0.18, 0.12, 0.34, FUR)
	box(0.16, 0.24, 0.2, 0.18, 0.12, 0.34, FUR)
	box(0.08, 0.05, 0.06, 0, 0.73, 0.47, RGB(226, 143, 143))
	box(0.2, 0.16, 0.04, -0.14, 0.82, 0.48, INK)
	box(0.2, 0.16, 0.04, 0.14, 0.82, 0.48, INK)
	box(0.5, 0.03, 0.04, 0, 0.89, 0.48, INK)
	for _, s in { -1, 1 } do Build.triangle(parent, 0.22 * u, 0.26 * u, 0.14 * u, cf * C(s * 0.17 * u, 1.1 * u, 0.18 * u), DARK) end
	Build.part(parent, V(0.14, 0.65, 0.14) * u, cf * C(-0.4 * u, 0.75 * u, -0.2 * u) * A(0.6, 0, 0.5), DARK)
	return parent
end
