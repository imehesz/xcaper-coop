-- Builds one team's space station: the hall with the airlock and the escape pod, and the room shells.
local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Build = require(Shared.Build)
local Shell = require(script.Parent.Shell)
local Props = require(script.Parent.Props)
local V, C, A, RGB, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local part, text, model = Build.part, Build.text, Build.model
local NEON = Enum.Material.Neon
local ROOMS = Config.Escapes.SpaceStation.Rooms
local CYAN, NAVY = RGB(70, 225, 255), RGB(28, 38, 70)
local WHITE, LIGHT, GREY, ORANGE = RGB(214, 208, 204), RGB(176, 180, 196), RGB(116, 124, 146), RGB(240, 140, 50)

local Station = {}
Station.HALL = V(110, 40, 100)
Station.KEYHOLE = V(22, 7, -48.2) -- the middle of the socket panel, seen from the middle of the hall
Station.ROOM = 50
local HW, HH, HD = Station.HALL.X / 2, Station.HALL.Y, Station.HALL.Z / 2
local DECK = 2 -- the way through the round airlock is this high
local RING = V(0, 9.6, -HD) -- middle of the airlock

local function socket(n) -- where power cell n goes, looking out of the panel
	return C(Station.KEYHOLE + V(((n - 1) % 3 - 1) * 4, 0.6 - (math.floor((n - 1) / 3) - 1) * 4, 0))
end

local function lamp(m, cf, color) -- a warm wall lamp
	part(m, V(1.6, 5, 0.8), cf, GREY)
	part(m, V(0.9, 4, 0.6), cf * C(0, 0, 0.3), color or RGB(255, 190, 110), NEON)
end

local function hall(lab, at)
	local m = model(lab, "Hall")
	part(m, V(HW * 2 + 6, 2, HD * 2 + 6), at * C(0, -1, 0), RGB(96, 108, 134))
	for x = -4, 4 do -- floor plates
		for z = -4, 4 do
			part(m, V(11.7, 0.1, 10.6), at * C(x * 12.2, 0.02, z * 11.1), (x + z) % 2 == 0 and RGB(168, 178, 198) or RGB(156, 167, 189), nil, Build.SOFT)
		end
	end
	-- side walls: white panels below, big windows above
	for _, s in { -1, 1 } do
		local wall = at * C(s * HW, 0, 0) * A(0, rad(-s * 90), 0) -- +Z looks into the hall
		part(m, V(HD * 2 + 6, 24, 3), wall * C(0, 12, -1.5), WHITE)
		part(m, V(HD * 2, 3, 1), wall * C(0, 1.5, -0.25), NAVY)
		part(m, V(HD * 2, 0.9, 0.5), wall * C(0, 23.4, 0.2), ORANGE)
		part(m, V(HD * 2 + 6, 4, 3), wall * C(0, HH - 2, -1.5), NAVY)
		part(m, V(HD * 2 + 6, 12, 0.4), wall * C(0, 30, -1.5), RGB(110, 130, 255), nil, { Transparency = 0.93, CastShadow = false })
		for _, z in s == -1 and { 22, 2, -18, 44, -40 } or { -28.5, -9.5, 9.5, 28.5, 47.5, -47 } do -- ribs between the doors, each with a lamp
			local rib = at * C(s * HW, 0, z) * A(0, rad(-s * 90), 0)
			part(m, V(3.4, 24, 1.6), rib * C(0, 12, 0.3), LIGHT)
			part(m, V(2.4, HH - 24, 2.4), rib * C(0, 24 + (HH - 24) / 2, 0.3), NAVY)
			part(m, V(0.8, 8, 0.4), rib * C(0, 29.5, 1.6), ORANGE)
			lamp(m, rib * C(0, 11, 1.2))
		end
	end
	for i = -1, 1 do part(m, V(3, 2.4, HD * 2), at * C(i * 26, HH - 1.4, 0), NAVY) end
	for i = -1, 1 do part(m, V(HW * 2, 1.8, 2.6), at * C(0, HH - 1, i * 30), LIGHT) end
	part(m, V(HW * 2, HH, 3), at * C(0, HH / 2, HD + 1.5), WHITE)
	part(m, V(HW * 2, 3, 1), at * C(0, 1.5, HD - 0.4), NAVY)
	part(m, V(HW * 2 + 6, 2, HD * 2 + 6), at * C(0, HH + 1, 0), NAVY, nil, { Transparency = 1, Name = "Ceiling" }) -- nobody jumps out

	-- back wall: a hole for the airlock, three windows above
	for _, s in { -1, 1 } do
		part(m, V(HW - 9, 23, 3), at * C(s * (HW + 9) / 2, 11.5, -HD - 1.5), WHITE)
		part(m, V(HW - 14, 3, 1), at * C(s * (HW + 14) / 2, 1.5, -HD + 0.4), NAVY)
		part(m, V(4, 14, 3), at * C(s * 18, 30, -HD - 1.5), NAVY)
		part(m, V(4, 14, 3), at * C(s * (HW - 2), 30, -HD - 1.5), NAVY)
	end
	part(m, V(18, 5, 3), at * C(0, 21, -HD - 1.5), WHITE)
	part(m, V(HW * 2, 3, 3), at * C(0, HH - 1.5, -HD - 1.5), NAVY)
	part(m, V(HW * 2, 0.9, 0.5), at * C(0, 23.4, -HD + 0.2), ORANGE)
	part(m, V(HW * 2, 14, 0.4), at * C(0, 30, -HD - 1.5), RGB(110, 130, 255), nil, { Transparency = 0.93, CastShadow = false })

	-- outside: a painted nebula far away and a real planet
	local out = model(m, "Outside")
	Props.sky(out, 860, 560, at * C(0, 130, -HD - 270), 3, nil, 2)
	for _, s in { -1, 1 } do Props.sky(out, 760, 560, at * C(s * (HW + 260), 130, -40) * A(0, rad(-s * 90), 0), 5 + s, nil, 2) end
	Props.sky(out, 700, 760, at * C(0, 408, -60) * A(math.pi / 2, 0, 0), 9, nil, 2)
	local planet = at * C(75, 62, -HD - 190)
	for k = 1, 3 do Build.blob(out, V(1, 1, 1) * (112 + k * 5), planet, RGB(90, 190, 255), NEON, { Transparency = 0.86 + k * 0.03, CanCollide = false, CastShadow = false }) end
	Build.blob(out, V(1, 1, 1) * 112, planet, RGB(40, 120, 200), nil, { CanCollide = false, CastShadow = false })
	for i = 1, 5 do Build.blob(out, V(100 - i * 6, 5 + i, 104), planet * A(0.2, 0, 0.35) * C(0, -34 + i * 12, 3), RGB(120, 200, 245), nil, { CanCollide = false, CastShadow = false }) end
	for i, spot in { V(-70, 34, -110), V(-48, 48, -150), V(-96, 22, -140), V(26, 20, -120) } do
		Props.add(out, "Asteroid", ({ 14, 9, 11, 6 })[i], at * C(spot) * A(i, i * 2, 0), { Name = "Rock" })
	end
	Props.add(out, "Dish", 12, at * C(-34, 42, -HD - 60) * A(rad(20), rad(120), rad(-15)))

	-- doorways, their numbers and the cables to the socket panel
	local portals = {}
	for n, room in ROOMS do
		local cf = Shell.portal(n, at, Station.HALL)
		local d = Shell.doorway(m, "Door" .. n, cf, room.Color, room.Ready, WHITE)
		for _, s in { -1, 1 } do -- rounded shoulders
			part(d, V(3, 3, 1.9), cf * C(s * 5.1, 12.6, 0.62) * A(0, 0, rad(45)), WHITE)
			part(d, V(2.6, 2.4, 2.8), cf * C(s * 5.6, 1.2, 0.8), GREY)
		end
		part(d, V(3, 0.7, 0.3), cf * C(0, 13.1, 1.7), ORANGE)
		text(part(d, V(6, 6, 0.2), cf * C(0, 17.4, 0.5), NAVY, nil, { Transparency = 1, Name = "Number" }), tostring(n), room.Ready and room.Color:Lerp(NAVY, 0.25) or RGB(150, 160, 180), 16)
		if room.Ready then
			portals[n] = cf
			text(part(d, V(13, 2, 0.2), cf * C(0, 21.4, 0.5), NAVY, nil, { Transparency = 1 }), room.Name, NAVY, 30)
			Build.light(part(d, V(1, 1, 1), cf * C(0, 5, 9), room.Color, nil, Build.GHOST), room.Color, 18, 1.2)
			Shell.line(model(m, "Cable" .. n), n, at, cf, Station.HALL, Station.KEYHOLE, room.Color)
		end
	end

	---------------------------------------------------------------- the airlock
	local ring = at * C(RING)
	for i = 0, 23 do
		local a = ring * A(0, 0, i * math.pi / 12)
		part(m, V(2.95, 4.2, 4), a * C(0, 10.6, -0.4), i % 6 == 0 and ORANGE or WHITE, nil, Build.SOFT)
		if i % 2 == 0 then Build.blob(m, V(0.9, 0.9, 0.7), a * C(0, 11.2, 1.7), GREY) end
		part(m, V(2.4, 0.4, 0.3), a * C(0, 8.7, 1.7), CYAN, NEON, { CanCollide = false, Name = "RingLight" })
	end
	part(m, V(22, DECK, 12), at * C(0, DECK / 2 + 0.01, -HD - 1), GREY)
	local ramp = Instance.new("WedgePart")
	ramp.Anchored, ramp.Size, ramp.Color = true, V(12, DECK, 6), GREY
	ramp.CFrame = at * C(0, DECK / 2, -HD + 8) * A(0, math.pi, 0)
	ramp.Parent = m
	part(m, V(24, 24, 3), at * C(0, 12, -HD + 0.5), NAVY, nil, { Transparency = 1, Name = "VaultBlocker" }) -- the only solid bit of the door
	local vault = model(m, "Vault")
	Props.add(vault, "Airlock", V(5, 18, 18), ring * C(0, 0, 1.6) * A(0, rad(90), 0))
	vault.WorldPivot = ring * C(0, 0, 1.6)

	---------------------------------------------------------------- the socket panel: one socket per room
	local k = at * C(Station.KEYHOLE + V(0, 0.6, 0))
	part(m, V(14, 14, 2), k * C(0, 0, -1), WHITE)
	for _, s in { -1, 1 } do
		part(m, V(1, 14.4, 2.2), k * C(s * 7, 0, -1), ORANGE)
		part(m, V(1.6, 9, 1.6), k * C(s * 4, 11.4, -1), GREY) -- pipes going up
	end
	local locks = model(m, "Locks")
	for n, room in ROOMS do
		local cf = at * socket(n)
		local lock = model(locks, "Lock" .. n)
		Build.wheel(lock, 3.3, 0.4, cf * C(0, 0, 0.1), GREY, nil, { Name = "Glow" })
		Build.wheel(lock, 2.7, 0.5, cf * C(0, 0, 0.1), room.Ready and RGB(18, 22, 38) or RGB(168, 178, 196), nil, { Name = "Hole" })
		if room.Ready then text(part(lock, V(2.4, 2.4, 0.1), cf * C(0, 0, 0.4), NAVY, nil, { Transparency = 1, CanCollide = false, Name = "Number" }), tostring(n), RGB(110, 124, 156), 40) end
	end
	local mat = at * C(Station.KEYHOLE.X, 0, -HD + 7)
	Build.disc(m, 10, 0.14, mat * C(0, 0.09, 0), CYAN, NEON, Build.SOFT)
	Build.disc(m, 9, 0.16, mat * C(0, 0.1, 0), RGB(74, 88, 118), nil, Build.SOFT)
	Build.light(part(m, V(1, 1, 1), k * C(0, 0, 6), CYAN, nil, Build.GHOST), RGB(150, 225, 255), 16, 1)
	text(part(m, V(20, 7, 0.4), at * C(41, 11, -HD + 0.1), NAVY, nil, { Transparency = 1 }), "Find the power cells.\nPlug them in.\nFLY HOME!", NAVY, 24)

	part(m, V(19, 8, 0.8), at * C(-32, 18, -HD + 0.4), GREY)
	text(part(m, V(17.6, 6.6, 0.4), at * C(-32, 18, -HD + 0.8), RGB(10, 16, 30), nil, { Name = "Clock" }), "00:00", CYAN, 14)

	-- the cat floats past its own window
	local w = at * C(-34, 7.6, -HD)
	Props.sky(m, 18, 9, w * C(0, 0, 0.15), 11, V(0.85, 0.3, 0.5))
	for _, s in { -1, 1 } do
		part(m, V(20, 1.2, 1.6), w * C(0, s * 5, 0.6), LIGHT)
		part(m, V(1.2, 11, 1.6), w * C(s * 9.6, 0, 0.6), LIGHT)
	end
	Props.cat(m, 5.4, w * C(0, -0.4, 3.4))

	-- cargo and lamps along the walls
	for _, it in {
		{ "Crate", 6, -48, 44, 10 }, { "Crate", 6, -41, 45, -8 }, { "Crate", 5, -45, 44.6, 20, 5.6 }, { "Barrel", 6, 47, 45, 0 }, { "Barrel", 6, 42, 46, 40 },
		{ "Crate", 6, 34, 45, 12 }, { "Barrel", 5.4, -48, -44, 0 }, { "Dish", 7, -20, 44, 200 },
	} do
		local h = it[2]
		Props.add(m, it[1], h, at * C(it[3], (it[6] or 0) + h / 2, it[4]) * A(0, rad(it[5]), 0), { CanCollide = true })
	end
	for _, x in { -30, 0, 30 } do Build.light(part(m, V(1, 1, 1), at * C(x, 26, 0), CYAN, nil, Build.GHOST), RGB(210, 215, 255), 50, 0.45) end

	---------------------------------------------------------------- outside: the launch pad
	local bay = model(m, "Exit")
	local pad = at * C(0, DECK, -HD - 30)
	part(bay, V(44, 2, 48), pad * C(0, -1, 0), GREY)
	Build.disc(bay, 30, 0.3, pad * C(0, 0.1, -4), ORANGE, nil, Build.SOFT)
	Build.disc(bay, 28, 0.32, pad * C(0, 0.11, -4), RGB(84, 96, 124), nil, Build.SOFT)
	for i = 1, 12 do Build.disc(bay, 1.2, 0.5, pad * C(0, 0.2, -4) * A(0, i * math.pi / 6, 0) * C(0, 0, 16.2), CYAN, NEON, Build.SOFT) end
	for _, s in { -1, 1 } do
		part(bay, V(1, 60, 48), pad * C(s * 22, 28, 0), NAVY, nil, { Transparency = 1 })
		for z = -3, 3 do part(bay, V(1, 3, 1), pad * C(s * 21, 1.5, z * 7), WHITE) end
		part(bay, V(0.7, 0.7, 46), pad * C(s * 21, 3, 0), ORANGE)
		part(bay, V(13, 60, 1), pad * C(s * 15.5, 28, 24), NAVY, nil, { Transparency = 1 })
	end
	part(bay, V(44, 60, 1), pad * C(0, 28, -24), NAVY, nil, { Transparency = 1 })
	part(bay, V(18, 40, 1), pad * C(0, 38, 24), NAVY, nil, { Transparency = 1 })
	local pod = model(bay, "Pod")
	Props.add(pod, "Pod", 24, pad * C(0, 12, -6) * A(0, rad(72), 0), { CanCollide = true, Name = "Body" })
	pod.WorldPivot = pad * C(0, 0, -6)
	Build.light(part(bay, V(1, 1, 1), pad * C(0, 20, 8), CYAN, nil, Build.GHOST), RGB(255, 235, 210), 44, 1.2)
	return portals
end

-- An empty room. Its pivot is the middle of the floor; the way back is in the -Z wall.
local function roomShell(lab, n, cf)
	local m, room = model(lab, "Room" .. n), ROOMS[n]
	local color, R = room.Color, Station.ROOM / 2
	m.WorldPivot = cf
	local s0 = model(m, "Shell")
	if not room.Pit then -- the Airlock brings its own floor
		part(s0, V(R * 2 + 4, 2, R * 2 + 4), cf * C(0, -1, 0), RGB(108, 120, 146))
		for x = -2, 2 do
			for z = -2, 2 do part(s0, V(9.7, 0.06, 9.7), cf * C(x * 10, 0.02, z * 10), (x + z) % 2 == 0 and RGB(148, 160, 184) or RGB(138, 150, 175), nil, Build.SOFT) end
		end
	end
	local function wall(at, w) -- +Z looks into the room
		part(s0, V(w, 17, 2), at * C(0, 8.5, -1), WHITE)
		part(s0, V(w, 1.6, 0.6), at * C(0, 0.8, 0.1), NAVY)
		part(s0, V(w, 0.4, 0.3), at * C(0, 1.8, 0.3), color, NEON, Build.SOFT)
		part(s0, V(w, 0.8, 0.5), at * C(0, 15.4, 0.1), ORANGE)
		part(s0, V(w, 1.4, 3), at * C(0, 17.4, -0.8), LIGHT)
	end
	local function window(at, w, h, seed, planet)
		Props.sky(s0, w, h, at * C(0, 0, 0.05), seed, planet)
		for _, s in { -1, 1 } do
			part(s0, V(w + 1.6, 0.9, 0.9), at * C(0, s * (h / 2 + 0.3), 0.3), LIGHT)
			part(s0, V(0.9, h + 1.4, 0.9), at * C(s * (w / 2 + 0.3), 0, 0.3), LIGHT)
		end
	end
	wall(cf * C(0, 0, -R), R * 2 + 4)
	window(cf * C(-19.2, 8.6, -R), 8.4, 9, n * 10 + 1)
	window(cf * C(19.2, 8.6, -R), 8.4, 9, n * 10 + 2, V(0.62, 0.45, 0.6))
	for _, s in { -1, 1 } do
		local side = cf * C(s * R, 0, 0) * A(0, rad(-s * 90), 0)
		wall(side, R * 2)
		for i = -1, 1, 2 do window(side * C(i * 12, 8.6, 0), 17, 9, n * 10 + 5 + s + i, s == 1 and i == 1 and V(0.4, 0.55, 0.8) or nil) end
		lamp(s0, side * C(0, 8.6, 0.3))
		Build.disc(s0, 3.4, 18, cf * C(s * (R - 0.4), 9, -R + 0.4), LIGHT) -- round corners
		part(s0, V(3, 18.2, 3), cf * C(s * (R + 0.6), 9, R + 0.2), WHITE)
	end
	part(s0, V(R * 2 + 4, 40, 1), cf * C(0, 8, R + 0.5), NAVY, nil, { Transparency = 1 }) -- the open side
	part(s0, V(R * 2, 0.4, 0.4), cf * C(0, 0.2, R - 0.2), color, NEON, Build.SOFT)
	part(s0, V(R * 2 + 4, 2, R * 2 + 4), cf * C(0, 19, 0), NAVY, nil, { Transparency = 1, Name = "Ceiling" }) -- nobody jumps out
	local door = cf * C(0, 0, -R)
	Shell.doorway(s0, "Way out", door, CYAN, true, WHITE)
	local help = Shell.wallButton(s0, "Help", cf * C(-9.8, 4.6, -R), "?", 21, RGB(255, 200, 30), RGB(255, 190, 40))
	local reset = Shell.wallButton(s0, "Reset", cf * C(9.8, 4.6, -R), nil, nil, RGB(255, 95, 70), RGB(255, 90, 60))
	Build.light(part(s0, V(1, 1, 1), cf * C(0, 17, 0), color, nil, Build.GHOST), RGB(225, 238, 255), 46, 0.7)
	return m, door, help, reset
end

function Station.build(lab, at)
	local info = { at = at, portals = hall(lab, at), rooms = {} }
	local i = 0
	for n in info.portals do
		local cf = at * C((i % 3 - 1) * 160, 0, 220 + math.floor(i / 3) * 110)
		local m, door, help, reset = roomShell(lab, n, cf)
		info.rooms[n] = { model = m, cf = cf, door = door, help = help, reset = reset }
		i += 1
	end
	return info
end

Station.item = Props.cell

-- The power cell slides into its socket, cap first.
function Station.plug(at, n, glide)
	local hole = at * socket(n) * A(math.pi / 2, 0, 0)
	glide(0, hole * C(0, 5, 0))
	glide(0.35, hole * C(0, 3, 0))
	glide(0.4, hole * C(0, -1.2, 0) * A(0, math.pi / 2, 0))
end

return Station
