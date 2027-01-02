--!nonstrict
-- Builds the hub, eight farm plots and all seven arenas from simple parts.
-- The hub is baked into the place file, so you can also edit it by hand in Studio.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Dungeons = require(Shared.Config.Dungeons)
local Models = require(Shared.Models)
local Wheel = require(Shared.Config.Wheel)
local Fonts = require(Shared.Config.Fonts)

local World = {}
World.ArenaRadius = 44
World.Nests = 4 -- per farm: 1 free, 2 for gold, 1 optional extra
function World.Radius(theme: string): number
	return if theme == "World" then 58 else World.ArenaRadius
end
World.WheelAt = { -30, 52, -110 } -- x, z, turn
World.BallAt = Vector3.new(-150, 2.2, 158) -- middle of the football field
World.ArenaCenter = Vector3.new(0, 0, 3000)
World.ArenaSpacing = 400

local M, C = Enum.Material, Color3.fromRGB
local WOOD, DARKWOOD, STONE, LIGHTSTONE = C(196, 124, 62), C(122, 72, 42), C(146, 150, 178), C(250, 228, 172)
local GRASS, GOLD, PARCH = C(98, 208, 70), C(255, 198, 50), C(255, 240, 200)

local function part(parent, name, size, cf, color, material, extra)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in extra or {} do
		p[key] = value
	end
	p.Parent = parent
	return p
end
local function at(x, y, z, ry)
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(ry or 0), 0)
end
-- upright cylinder
local function disc(parent, name, diameter, height, cf, color, material, extra)
	extra = extra or {}
	extra.Shape = Enum.PartType.Cylinder
	return part(parent, name, Vector3.new(height, diameter, diameter), cf * CFrame.Angles(0, 0, math.rad(90)), color, material, extra)
end
local DECO = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
local function deco(extra)
	local t = table.clone(DECO)
	for key, value in extra or {} do
		t[key] = value
	end
	return t
end
local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
local function light(parent, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness or 1
	l.Parent = parent
end
-- text that always faces the player
local function board(parent, name, text, color, offset, width, height)
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Size = UDim2.fromScale(width or 12, height or 3)
	gui.StudsOffsetWorldSpace = Vector3.new(0, offset or 4, 0)
	gui.MaxDistance = 160
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.FontFace = Fonts.Big
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	local outline = Instance.new("UIStroke")
	outline.Thickness = 2.5
	outline.Color = C(20, 15, 34)
	outline.Parent = label
	label.TextStrokeColor3 = C(30, 20, 20)
	label.Parent = gui
	gui.Parent = parent
	return label
end
local function prompt(parent, action, object, kind, value)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = 0
	p.MaxActivationDistance = 14
	p.RequiresLineOfSight = false
	p:SetAttribute("Kind", kind)
	p:SetAttribute("Value", value or "")
	p.Parent = parent
	return p
end
local function crystal(parent, cf, height, color, neon)
	part(parent, "Crystal", Vector3.new(height * 0.32, height, height * 0.32), cf * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, math.rad(45), 0), color, if neon then M.Neon else M.Glass, deco())
	part(parent, "Crystal", Vector3.new(height * 0.24, height * 0.6, height * 0.24), cf * CFrame.new(height * 0.26, height * 0.27, 0) * CFrame.Angles(0, 0.5, math.rad(-24)), color, M.SmoothPlastic, deco())
	part(parent, "Crystal", Vector3.new(height * 0.2, height * 0.5, height * 0.2), cf * CFrame.new(-height * 0.24, height * 0.22, 0) * CFrame.Angles(0, 0.3, math.rad(28)), color, M.SmoothPlastic, deco())
end
local LEAVES = { { C(74, 200, 70), C(110, 224, 84) }, { C(58, 184, 92), C(92, 212, 112) }, { C(255, 138, 190), C(255, 174, 212) }, { C(255, 166, 54), C(255, 196, 84) } }
local function ball(parent, name, size, cf, color, material, extra)
	extra = deco(extra)
	extra.Shape = Enum.PartType.Ball
	return part(parent, name, Vector3.new(size, size, size), cf, color, material, extra)
end
local function tree(parent, cf, scale, kind)
	local t = model(parent, "Tree")
	local colors = LEAVES[kind or 1]
	disc(t, "Trunk", 1.9 * scale, 7 * scale, cf * CFrame.new(0, 3.5 * scale, 0), DARKWOOD, M.SmoothPlastic)
	for i, v in { { 0, 9, 0, 8.4 }, { 3.2, 7.8, 1, 5.6 }, { -3, 8.2, -1, 5.8 }, { 0.4, 7.6, -3, 5.2 }, { 0, 12.6, 0, 5.6 } } do
		ball(t, "Leaves", v[4] * scale, cf * CFrame.new(v[1] * scale, v[2] * scale, v[3] * scale), colors[i % 2 + 1], nil, { CastShadow = true })
	end
end
local function lantern(parent, cf, lit)
	part(parent, "Post", Vector3.new(0.6, 8, 0.6), cf * CFrame.new(0, 4, 0), DARKWOOD, M.SmoothPlastic)
	part(parent, "Arm", Vector3.new(2.4, 0.4, 0.4), cf * CFrame.new(0.9, 7.6, 0), DARKWOOD, M.SmoothPlastic, deco())
	local lamp = part(parent, "Lamp", Vector3.new(1.1, 1.4, 1.1), cf * CFrame.new(1.8, 6.5, 0), C(255, 206, 110), M.Neon, deco())
	part(parent, "LampTop", Vector3.new(1.5, 0.3, 1.5), cf * CFrame.new(1.8, 7.3, 0), C(60, 56, 64), M.Metal, deco())
	if lit then
		light(lamp, C(255, 200, 120), 18, 0.9)
	end
end
-- round pointed roof out of many thin discs, a little bent like in a fairy tale
local function cone(m, cf, width, height, color, tip)
	local n = 12
	for k = 0, n - 1 do
		local f = k / n
		disc(m, "Roof", math.max(0.7, width * (1 - f) ^ 1.25), height / n + 0.06, cf * CFrame.new(f * f * width * 0.06, height * (f + 0.5 / n), 0), if k % 4 == 3 then color:Lerp(C(255, 255, 255), 0.35) else color, nil, { CanCollide = false })
	end
	ball(m, "RoofBall", width * 0.11, cf * CFrame.new(width * 0.06, height * 1.02, 0), tip or GOLD)
end
-- round cottage, door towards -Z of cf
local function house(parent, cf, w, d, h, wall, roof)
	local m = model(parent, "House")
	local white, r = C(255, 250, 240), w / 2
	disc(m, "Base", w + 1.4, 1.2, cf * CFrame.new(0, 0.6, 0), STONE)
	disc(m, "Walls", w, h, cf * CFrame.new(0, 1.2 + h / 2, 0), wall)
	disc(m, "Belt", w + 0.3, h * 0.09, cf * CFrame.new(0, 1.2 + h * 0.06, 0), roof:Lerp(white, 0.45), nil, deco())
	disc(m, "Belt", w + 0.5, h * 0.1, cf * CFrame.new(0, 1.2 + h * 0.96, 0), white, nil, deco())
	cone(m, cf * CFrame.new(0, 1.2 + h, 0), w * 1.42, h * 1.15, roof)
	for k = 0, 13 do -- soft drops around the edge of the roof
		local a = k / 14 * math.pi * 2
		ball(m, "RoofDrop", w * 0.17, cf * CFrame.new(math.sin(a) * w * 0.68, 1.2 + h, math.cos(a) * w * 0.68), if k % 2 == 0 then roof else white)
	end
	-- flat round pieces that look out of the wall at an angle
	local function round(name, a, y, size, deep, color, material)
		disc(m, name, size, 0.5, cf * CFrame.Angles(0, a, 0) * CFrame.new(0, y, -r + 0.1 - deep) * CFrame.Angles(math.rad(90), 0, 0), color, material, deco())
	end
	local door, top = w * 0.3, 1.2 + h * 0.42
	part(m, "DoorFrame", Vector3.new(door + 0.8, top - 1.2, 0.5), cf * CFrame.new(0, 1.2 + (top - 1.2) / 2, -r), white, nil, deco())
	round("DoorFrame", 0, top, door + 0.8, 0, white)
	part(m, "Door", Vector3.new(door, top - 1.2, 0.5), cf * CFrame.new(0, 1.2 + (top - 1.2) / 2, -r - 0.2), WOOD, nil, deco())
	round("Door", 0, top, door, 0.4, WOOD)
	ball(m, "Knob", door * 0.16, cf * CFrame.new(door * 0.3, 1.2 + h * 0.24, -r - 0.5), GOLD)
	round("DoorWindow", 0, top + door * 0.05, door * 0.5, 0.55, C(255, 236, 150), M.Neon)
	for _, a in { -0.95, 0.95, 2.2, -2.2 } do
		round("WindowFrame", a, 1.2 + h * 0.56, h * 0.42, 0, white)
		round("Window", a, 1.2 + h * 0.56, h * 0.31, 0.15, C(255, 232, 140), M.Neon)
		local cross = cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 1.2 + h * 0.56, -r - 0.32)
		part(m, "WindowBar", Vector3.new(h * 0.32, h * 0.03, 0.2), cross, white, nil, deco())
		part(m, "WindowBar", Vector3.new(h * 0.03, h * 0.32, 0.2), cross, white, nil, deco())
		for k = -1, 1 do -- flowers under the window
			ball(m, "WindowFlower", h * 0.11, cross * CFrame.new(k * h * 0.11, -h * 0.24, 0), ({ C(255, 110, 170), C(255, 214, 70), C(170, 120, 255) })[k + 2])
		end
	end
	disc(m, "Step", door + 2.4, 0.5, cf * CFrame.new(0, 0.25, -r - 1.2), LIGHTSTONE)
	disc(m, "Step", door + 1.2, 0.9, cf * CFrame.new(0, 0.45, -r - 0.6), LIGHTSTONE)
	local chimney = cf * CFrame.new(w * 0.34, 1.2 + h * 1.35, w * 0.12)
	disc(m, "Chimney", w * 0.14, h * 0.7, chimney, C(226, 126, 110), nil, deco())
	disc(m, "Chimney", w * 0.18, h * 0.1, chimney * CFrame.new(0, h * 0.36, 0), white, nil, deco())
	for k = 1, 3 do
		ball(m, "Smoke", w * (0.07 + k * 0.035), chimney * CFrame.new(k * k * w * 0.035, h * (0.36 + k * 0.2), 0), white, nil, { Transparency = 0.1 + k * 0.15 })
	end
	for _, v in { { -1, 0.17 }, { 1, 0.17 }, { -0.82, 0.13 }, { 0.82, 0.13 } } do
		ball(m, "Bush", w * v[2] * 1.5, cf * CFrame.new(v[1] * w * 0.38, 0.9, -r * 0.88 - 0.4), C(76, 196, 76))
	end
	return m
end
-- open market stall with striped awning; customers stand on the -Z side of cf
-- a friendly block figure behind the counter
-- Everybody at the stands is somebody special. The client moves them (attribute Keeper, arm parts: Arm).
-- All numbers are in body units: feet 0, shoulders 2.2, head 3.1, front is -Z.
local function keeper(parent, kind, name, cf, scale, shirt, skin)
	local m = model(parent, "Person")
	m:SetAttribute("Keeper", kind)
	m:SetAttribute("Shoulder", Vector3.new(1.4, 0.8, 0) * scale)
	local function put(made, arm)
		if arm then
			made:SetAttribute("Arm", true)
		end
		return made
	end
	local function b(n, x, y, z, w, h, d, color, arm, turn, material)
		return put(part(m, n, Vector3.new(w, h, d) * scale, cf * CFrame.new(x * scale, y * scale, z * scale) * CFrame.Angles(0, 0, math.rad(turn or 0)), color, material, deco()), arm)
	end
	local function o(n, x, y, z, size, color, arm) -- round
		return put(ball(m, n, size * scale, cf * CFrame.new(x * scale, y * scale, z * scale), color), arm)
	end
	local function c(n, x, y, z, diameter, height, color, arm, flat, material) -- disc; flat = looks to the front
		return put(disc(m, n, diameter * scale, height * scale, cf * CFrame.new(x * scale, y * scale, z * scale) * CFrame.Angles(if flat then math.rad(90) else 0, 0, 0), color, material, deco()), arm)
	end
	local body = b("Keeper", 0, 1.2, 0, 2, 2.4, 1.1, shirt)
	b("KeeperHead", 0, 3.1, 0, 1.4, 1.4, 1.4, skin)
	for _, x in { -1, 1 } do
		o("Ear", x * 0.74, 3.05, 0, 0.36, skin)
		c("EyeWhite", x * 0.32, 3.25, -0.7, 0.42, 0.08, C(255, 255, 255), false, true)
		c("Eye", x * 0.3, 3.23, -0.74, 0.24, 0.08, C(26, 20, 34), false, true)
	end
	board(body, "Name", name, C(255, 255, 255), 4.6 * scale, 8, 1.5)
	return b, o, c
end
local function outline(m)
	local h = Instance.new("Highlight") -- dark cartoon line around the whole shop
	h.FillTransparency = 1
	h.OutlineColor = C(24, 18, 38)
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = m
end
-- front is -Z: counter, striped roof with a round edge, big name sign
local function shop(parent, id, title, action, cf, a, b)
	local m = model(parent, id)
	part(m, "FloorEdge", Vector3.new(25, 0.5, 19), cf * CFrame.new(0, 0.35, 0), a, M.SmoothPlastic)
	part(m, "Floor", Vector3.new(23.6, 0.6, 17.6), cf * CFrame.new(0, 0.55, 0), C(255, 236, 196), M.SmoothPlastic)
	part(m, "Back", Vector3.new(21, 13.5, 0.8), cf * CFrame.new(0, 7.45, 7), a:Lerp(C(255, 255, 255), 0.55), M.SmoothPlastic)
	for i = -3, 3 do
		part(m, "BackStripe", Vector3.new(1.3, 13.5, 0.2), cf * CFrame.new(i * 3, 7.45, 6.55), a:Lerp(C(255, 255, 255), 0.36), M.SmoothPlastic, deco())
	end
	for _, x in { -10.4, 10.4 } do
		for _, z in { -6.6, 6.6 } do
			disc(m, "Post", 1.5, 13, cf * CFrame.new(x, 7.1, z), C(255, 250, 240), M.SmoothPlastic)
			disc(m, "PostRing", 2, 1, cf * CFrame.new(x, 1.3, z), a, M.SmoothPlastic, deco())
		end
	end
	for i = 0, 8 do
		local color = if i % 2 == 0 then a else b
		local x = -11.2 + 2.8 * i
		part(m, "Awning", Vector3.new(2.8, 0.9, 18.6), cf * CFrame.new(x, 14.6, -0.4) * CFrame.Angles(math.rad(-9), 0, 0), color, M.SmoothPlastic, { CanCollide = false })
		part(m, "Fringe", Vector3.new(2.8, 1.5, 0.7), cf * CFrame.new(x, 12.5, -9.6), color, M.SmoothPlastic, deco())
		disc(m, "Fringe", 2.78, 0.56, cf * CFrame.new(x, 11.8, -9.6) * CFrame.Angles(math.rad(90), 0, 0), color, M.SmoothPlastic, deco())
	end
	local counter = part(m, "Counter", Vector3.new(17, 3, 2.6), cf * CFrame.new(0, 2.3, -3.6), a, M.SmoothPlastic)
	for i = -2, 2 do
		part(m, "CounterPanel", Vector3.new(2.5, 2, 0.2), cf * CFrame.new(i * 3.2, 2.2, -4.95), b, M.SmoothPlastic, deco())
	end
	part(m, "CounterTop", Vector3.new(18, 0.6, 3.5), cf * CFrame.new(0, 4.05, -3.6), C(255, 206, 110), M.SmoothPlastic)
	for _, x in { -11.6, 11.6 } do -- two little round towers
		disc(m, "Tower", 4.6, 17, cf * CFrame.new(x, 8.7, 7.4), C(255, 250, 240))
		for _, y in { 2, 9, 16.4 } do
			disc(m, "TowerRing", 5.1, 1, cf * CFrame.new(x, y, 7.4), a, nil, deco())
		end
		cone(m, cf * CFrame.new(x, 17.2, 7.4), 7.4, 8, a)
	end
	-- big painted name sign on the roof
	part(m, "SignEdge", Vector3.new(17, 4.8, 0.7), cf * CFrame.new(0, 16, -9.9), C(255, 206, 70), M.SmoothPlastic, deco())
	local sign = part(m, "Sign", Vector3.new(16, 3.9, 0.7), cf * CFrame.new(0, 16, -10.1), a:Lerp(C(20, 15, 34), 0.25), M.SmoothPlastic, deco())
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Title"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(0.94, 0.86)
	label.Position = UDim2.fromScale(0.03, 0.07)
	label.BackgroundTransparency = 1
	label.Text = title
	label.TextScaled = true
	label.FontFace = Fonts.Big
	label.TextColor3 = C(255, 255, 255)
	local line = Instance.new("UIStroke")
	line.Thickness = 8
	line.Color = C(20, 15, 34)
	line.Parent = label
	label.Parent = gui
	gui.Parent = sign
	prompt(counter, action, title, "Shop", id)
	return m
end
local function egg(parent, cf, size, color)
	part(parent, "Egg", Vector3.new(size, size, size), cf * CFrame.new(0, size * 0.55, 0), color, M.SmoothPlastic, deco({ Shape = Enum.PartType.Ball }))
	part(parent, "Egg", Vector3.new(size, size, size) * 0.8, cf * CFrame.new(0, size * 0.85, 0), color, M.SmoothPlastic, deco({ Shape = Enum.PartType.Ball }))
end

-- stands at cf, walk-in side is +Z
local function portal(parent, dungeon, cf)
	local m = model(parent, "Portal_" .. dungeon.Rank)
	local color = dungeon.Color
	local stone = if dungeon.Theme == "Celestial" then C(236, 226, 206) elseif dungeon.Theme == "Ice" then C(170, 200, 226) elseif dungeon.Theme == "Void" then C(56, 46, 72) elseif dungeon.Theme == "Fire" then C(86, 72, 74) else STONE
	part(m, "Step", Vector3.new(18, 1, 9), cf * CFrame.new(0, 0.5, 0.5), stone, M.SmoothPlastic)
	part(m, "Step", Vector3.new(15, 0.8, 6.5), cf * CFrame.new(0, 1.4, 0), stone, M.SmoothPlastic)
	for _, s in { -1, 1 } do
		part(m, "Pillar", Vector3.new(2.6, 12, 3.2), cf * CFrame.new(s * 6, 7.6, 0), stone, M.SmoothPlastic)
		part(m, "Foot", Vector3.new(3.6, 1.8, 4.2), cf * CFrame.new(s * 6, 2.6, 0), stone, M.SmoothPlastic)
		part(m, "Trim", Vector3.new(2.9, 0.6, 3.5), cf * CFrame.new(s * 6, 11.4, 0), color, M.Neon, deco())
		crystal(m, cf * CFrame.new(s * 9.4, 0.2, 1.5), 4, color, true)
	end
	for i = -3, 3 do -- arch stones
		local angle = math.rad(i * 26)
		part(m, "Arch", Vector3.new(3.6, 2.8, 3.4), cf * CFrame.new(math.sin(angle) * 6.1, 12.4 + math.cos(angle) * 5.4, 0) * CFrame.Angles(0, 0, -angle), stone, M.SmoothPlastic)
	end
	part(m, "Keystone", Vector3.new(2.4, 2.4, 3.8), cf * CFrame.new(0, 18.1, 0) * CFrame.Angles(0, 0, math.rad(45)), color, M.Neon, deco())
	local surface = disc(m, "Surface", 11.4, 0.4, cf * CFrame.new(0, 12, 0) * CFrame.Angles(math.rad(90), 0, 0), color, M.Neon, deco({ Transparency = 0.25 }))
	part(m, "Surface", Vector3.new(9.6, 10.4, 0.4), cf * CFrame.new(0, 6.9, 0), color, M.Neon, deco({ Transparency = 0.25 }))
	light(surface, color, 22, 1.2)
	local pad = part(m, "Pad", Vector3.new(8, 0.3, 4), cf * CFrame.new(0, 1.2, 6.5), color, M.Neon, deco({ Transparency = 0.4 }))
	board(pad, "Title", `{dungeon.Rank} RANK - {dungeon.Name}\nLevel {dungeon.MinLevel}+`, color, 21, 20, 4.4)
	prompt(pad, "Choose", `{dungeon.Rank} Rank`, "Portal", dungeon.Rank)
end

-- 44 x 44 plot, entrance at -Z of cf
local function plot(parent, index, cf)
	local m = model(parent, "Plot" .. index)
	m:SetAttribute("Owner", 0)
	local base = part(m, "Base", Vector3.new(44, 0.6, 44), cf * CFrame.new(0, 0.3, 0), C(140, 226, 92), M.SmoothPlastic)
	m.PrimaryPart = base
	part(m, "Path", Vector3.new(6, 0.2, 26), cf * CFrame.new(0, 0.7, -9), LIGHTSTONE, M.SmoothPlastic)
	local function fence(x, z, length, turned)
		local f = cf * CFrame.new(x, 0, z) * CFrame.Angles(0, if turned then math.rad(90) else 0, 0)
		for _, y in { 1.5, 2.7 } do
			part(m, "Rail", Vector3.new(length, 0.4, 0.3), f * CFrame.new(0, y, 0), C(255, 255, 255), M.SmoothPlastic, deco())
		end
		for i = 0, math.floor(length / 5.5) do
			disc(m, "FencePost", 0.9, 3.4, f * CFrame.new(-length / 2 + i * length / math.floor(length / 5.5), 1.9, 0), C(255, 255, 255), nil, deco())
			ball(m, "FenceBall", 1.1, f * CFrame.new(-length / 2 + i * length / math.floor(length / 5.5), 3.8, 0), C(255, 255, 255))
		end
	end
	fence(-21.5, 0, 43, true)
	fence(21.5, 0, 43, true)
	fence(0, 21.5, 43)
	fence(-13, -21.5, 17)
	fence(13, -21.5, 17)
	-- name sign
	local sign = part(m, "Sign", Vector3.new(8, 3, 0.5), cf * CFrame.new(8.5, 4, -22.2), WOOD, M.SmoothPlastic, deco({ CastShadow = true }))
	part(m, "SignPost", Vector3.new(0.6, 3, 0.6), cf * CFrame.new(8.5, 1.6, -22), DARKWOOD, M.SmoothPlastic, deco())
	board(sign, "Title", `Free Farm {index}`, PARCH, 2.8, 13, 2.4)
	prompt(sign, "Look at pets", "Farm", "Farm", tostring(index))
	-- nests for eggs at the entrance; locked ones are pale (the server colours them)
	for i = 1, World.Nests do
		local at = cf * CFrame.new(-17 + (i - 1) % 2 * 7 + math.floor((i - 1) / 2) * 27, 0.6, -14)
		local nest = disc(m, "Nest" .. i, 4.6, 0.9, at * CFrame.new(0, 0.35, 0), C(214, 158, 84), M.SmoothPlastic, { CanCollide = false, Transparency = 0.65 })
		disc(m, "NestInside", 3.3, 0.94, at * CFrame.new(0, 0.36, 0), C(150, 98, 52), M.SmoothPlastic, deco())
		for k = 0, 7 do -- straw
			part(m, "Straw", Vector3.new(2, 0.3, 0.3), at * CFrame.Angles(0, k * math.pi / 4, 0) * CFrame.new(0, 0.75, 2) * CFrame.Angles(0, 0.3, 0.16), if k % 2 == 0 then C(255, 214, 110) else C(236, 184, 84), M.SmoothPlastic, deco())
		end
		prompt(nest, "Look", "Egg nest", "Nest", `{index}/{i}`).MaxActivationDistance = 7
	end
	-- eight pet spots: five for gold, three for the optional extras (the Golden Dragon stands between the last two)
	for i = 0, 7 do
		local spot = disc(m, "Spot" .. i + 1, 7, 0.16, cf * CFrame.new(if i == 7 then 12 else -12 + 12 * (i % 3), 0.66, -7 + i // 3 * 11), C(186, 244, 128), M.SmoothPlastic, deco())
		spot:SetAttribute("Spot", i + 1)
	end
end

World.Bouncers = { { -66, 76 }, { 66, 76 }, { -93, -1 }, { 93, -1 }, { -46, -112 }, { 46, -112 }, { 0, -150 }, { -96, 120 }, { 96, 120 } }
-- The village lies in a valley: round green hills, high mountains with snow, fir trees and a waterfall.
local function mountains(m)
	part(m, "Land", Vector3.new(1000, 4, 1000), CFrame.new(0, -2.6, 0), C(88, 190, 70))
	-- a step on a rounded rectangle around the village; far = distance from the edge
	local function edge(f, far)
		local a = f * math.pi * 2
		local x, z = math.sin(a), math.cos(a)
		local k = (math.abs(x) ^ 5 + math.abs(z) ^ 5) ^ -0.2
		return x * k * (222 + far), z * k * (202 + far)
	end
	local greens = { C(104, 212, 84), C(86, 194, 76), C(124, 224, 96) }
	local function fir(cf, size)
		disc(m, "Trunk", 1.6 * size, 5, cf * CFrame.new(0, 0.5, 0), DARKWOOD, nil, deco())
		for k = 0, 3 do
			disc(m, "Fir", (9 - k * 2.1) * size, 3 * size, cf * CFrame.new(0, (3.6 + k * 2.7) * size, 0), if k % 2 == 0 then C(44, 158, 92) else C(58, 180, 104), nil, deco())
		end
	end
	for i = 0, 43 do -- soft hills close to the village
		local x, z = edge(i / 44, 9 + i % 3 * 5)
		local size = 46 + i * 7 % 5 * 6
		ball(m, "Hill", size, CFrame.new(x, -size * 0.24, z), greens[i % 3 + 1])
		fir(CFrame.new(x, size * 0.25, z), 0.9 + i % 4 * 0.2)
		if i % 2 == 0 then
			fir(CFrame.new(x * 0.95, size * 0.19, z * 0.95), 0.8)
		end
	end
	local rocks = { { C(150, 142, 196), C(176, 168, 220) }, { C(134, 150, 204), C(160, 178, 228) }, { C(176, 146, 190), C(202, 172, 212) } }
	for i = 0, 27 do
		local back = i % 2
		local x, z = edge((i + 0.5) / 28, 62 + back * 62)
		local wide, high = 108 + i * 5 % 4 * 12 + back * 34, 74 + i * 7 % 5 * 13 + back * 46
		local colors, n = rocks[i % 3 + 1], 20
		for k = 0, n - 1 do
			local f = k / n
			local snow = f > 0.62
			local color = if snow then C(250, 252, 255) elseif f < 0.14 then greens[k % 2 + 1] else colors[1]:Lerp(colors[2], f * 1.3 + k % 3 * 0.12)
			disc(m, if snow then "Snow" else "Rock", wide * 1.15 * (1 - f) ^ 1.16, high / n + 0.3, CFrame.new(x + math.sin(k * 0.6 + i) * 3, high * (f + 0.5 / n) - 1, z + math.cos(k * 0.5 + i) * 3), color, nil, deco())
		end
		ball(m, "Snow", wide * 0.045, CFrame.new(x + math.sin(12 + i) * 3, high - 1, z + math.cos(10 + i) * 3), C(250, 252, 255))
	end
	-- waterfall behind the portals
	local fall = CFrame.new(0, 0, -206)
	disc(m, "Cliff", 52, 58, fall * CFrame.new(0, 28, -18), C(150, 142, 196), nil, deco())
	disc(m, "CliffTop", 55, 4, fall * CFrame.new(0, 58, -18), greens[1], nil, deco())
	for k = -3, 3 do
		disc(m, "Water", 4.4, 58, fall * CFrame.new(k * 2.9, 29, 7.4 - math.abs(k) * 0.5), if k % 2 == 0 then C(92, 200, 255) else C(190, 236, 255), nil, deco())
	end
	disc(m, "PondEdge", 46, 0.7, CFrame.new(0, 0.1, -178), LIGHTSTONE)
	disc(m, "Pond", 42, 0.8, CFrame.new(0, 0.15, -178), C(92, 200, 255), nil, deco())
	for k = 0, 8 do
		ball(m, "Foam", 4 + k % 3, CFrame.new(k * 2.9 - 11.6, 0.6, -196 + k % 2 * 2), C(255, 255, 255))
	end
end
-- before somebody is moved far away: get off the bench first
function World.StandUp(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if seat then
		local weld = seat:FindFirstChild("SeatWeld")
		if weld then
			weld:Destroy()
		end
		humanoid.Sit = false
	end
end
function World.BuildHub(): Model
	local hub = Instance.new("Model")
	hub.Name = "WorldHub"
	part(hub, "Ground", Vector3.new(440, 4, 400), CFrame.new(0, -2, 0), GRASS, M.SmoothPlastic)
	for x = -5, 5 do -- bright checker pattern
		for z = -5, 4 do
			if (x + z) % 2 == 0 then
				part(hub, "Tile", Vector3.new(40, 0.1, 40), at(x * 40, 0.02, z * 40 + 20), C(84, 192, 60), M.SmoothPlastic, deco())
			end
		end
	end
	disc(hub, "PlazaEdge", 160, 0.5, at(0, 0.05, 0), C(255, 176, 66), M.SmoothPlastic)
	disc(hub, "Plaza", 152, 0.5, at(0, 0.15, 0), C(255, 230, 168), M.SmoothPlastic)
	for i = 0, 15 do -- rays from the middle to the portals and shops
		part(hub, "PlazaRay", Vector3.new(5, 0.12, 44), at(0, 0.38, 0, i * 22.5) * CFrame.new(0, 0, 51), C(255, 216, 138), M.SmoothPlastic, deco())
	end
	disc(hub, "PlazaRing", 58, 0.5, at(0, 0.24, 22), C(72, 170, 255), M.SmoothPlastic)
	disc(hub, "PlazaCenter", 51, 0.5, at(0, 0.3, 22), C(196, 232, 255), M.SmoothPlastic)

	-- spawn in front (south), looking at the portals
	disc(hub, "SpawnStone", 22, 0.8, at(0, 0.5, 62), LIGHTSTONE, M.SmoothPlastic)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Size = Vector3.new(12, 0.4, 12)
	spawn.CFrame = CFrame.new(0, 1, 62)
	spawn.Color = C(240, 200, 110)
	spawn.Material = M.Neon
	spawn.Transparency = 0.4
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = hub

	local portals = model(hub, "Portals")
	for i, dungeon in Dungeons.List do
		local angle = math.rad(-65 + (i - 1) * 26)
		local position = Vector3.new(math.sin(angle) * 64, 0.3, -math.cos(angle) * 64)
		portal(portals, dungeon, CFrame.new(position) * CFrame.Angles(0, -angle, 0))
	end

	local shops = model(hub, "Shops")
	-- cf:-Z is the customer side: left shop looks right, right shop looks left, smith looks to the spawn
	local eggShop = shop(shops, "EggShop", "Egg Shop", "Buy eggs", at(-52, 0.2, 14, -90), C(255, 84, 132), C(255, 250, 244))
	local seller = shop(shops, "GemSeller", "Gem Seller", "Sell gems", at(52, 0.2, 14, 90), C(158, 84, 255), C(246, 238, 255))
	local smith = shop(shops, "Blacksmith", "Blacksmith", "Craft & upgrade", at(0, 0.2, -18, 180), C(255, 122, 36), C(66, 62, 88))
	for i, color in { C(240, 228, 204), C(240, 152, 60), C(236, 230, 240), C(140, 100, 70) } do
		egg(eggShop, at(-52, 0.2, 14, -90) * CFrame.new(-9 + i * 3.6, 4.35, -3.6), 1.5, color)
	end
	for i, color in { C(53, 178, 74), C(190, 30, 50), C(155, 208, 40), C(66, 155, 255) } do
		crystal(seller, at(52, 0.2, 14, 90) * CFrame.new(-9 + i * 3.6, 4.35, -3.6), 1.7, color, false)
	end
	do -- Grandpa Otto sells the eggs: bald, white beard, glasses, walking stick, a chick on his shoulder
		local skin, hair, wool = C(255, 214, 176), C(244, 244, 250), C(196, 96, 60)
		local b, o, c = keeper(eggShop, "Opa", "Grandpa Otto", at(-52, 0.2, 14, -90) * CFrame.new(0, 2.2, 0), 1.5, C(250, 240, 214), skin)
		for _, x in { -1, 1 } do
			b("Cardigan", x * 0.72, 1.2, 0, 0.66, 2.44, 1.24, wool)
			c("Glasses", x * 0.33, 3.2, -0.78, 0.62, 0.06, C(255, 196, 50), false, true)
			c("Lens", x * 0.33, 3.2, -0.8, 0.5, 0.06, C(214, 240, 255), false, true)
			c("Pupil", x * 0.3, 3.18, -0.83, 0.2, 0.06, C(26, 20, 34), false, true)
			b("Eyebrow", x * 0.36, 3.64, -0.76, 0.56, 0.16, 0.2, hair, false, x * -12)
			o("Hair", x * 0.72, 3.35, 0.25, 0.62, hair)
			o("Moustache", x * 0.28, 2.76, -0.78, 0.5, hair)
			o("BowTie", x * 0.24, 2.24, -0.66, 0.36, C(70, 150, 255))
		end
		b("GlassesBridge", 0, 3.24, -0.86, 0.2, 0.08, 0.06, C(255, 196, 50))
		o("Hair", 0, 3.3, 0.62, 0.8, hair)
		o("Nose", 0, 2.98, -0.84, 0.36, C(255, 178, 150))
		for _, v in { { 0, 2.4, 0.8 }, { -0.42, 2.5, 0.62 }, { 0.42, 2.5, 0.62 }, { 0, 1.98, 0.56 }, { 0, 1.66, 0.34 } } do
			o("Beard", v[1], v[2], -0.62, v[3], hair)
		end
		for y = 0, 1 do
			o("Button", 0, 1.2 - y * 0.6, -0.6, 0.18, C(120, 72, 42))
		end
		b("Sleeve", -1.45, 1.25, -0.4, 0.85, 0.85, 1.5, wool)
		o("Hand", -1.45, 1.25, -1.3, 0.8, skin)
		b("Sleeve", 1.45, 1.25, -0.4, 0.85, 0.85, 1.5, wool, true)
		o("Hand", 1.45, 1.25, -1.3, 0.8, skin, true)
		c("Stick", 1.45, 0.9, -1.35, 0.2, 2.6, C(150, 92, 50), true)
		o("StickTop", 1.45, 2.3, -1.35, 0.46, C(255, 196, 50), true)
		o("Chick", -1.3, 2.75, 0, 0.8, C(255, 226, 74))
		o("Chick", -1.3, 3.25, -0.1, 0.56, C(255, 226, 74))
		o("Beak", -1.3, 3.2, -0.42, 0.18, C(255, 140, 40))
		for _, x in { -0.12, 0.12 } do
			o("ChickEye", -1.3 + x, 3.35, -0.36, 0.1, C(26, 20, 34))
		end
	end
	do -- Madam Luna buys the gems: a fortune teller with a star hat, long hair and a floating crystal
		local skin, robe, hair, gold = C(206, 150, 110), C(112, 62, 214), C(66, 220, 205), C(255, 206, 70)
		local b, o, c = keeper(seller, "Luna", "Madam Luna", at(52, 0.2, 14, 90) * CFrame.new(0, 2.2, 0), 1.5, robe, skin)
		c("HatBrim", 0, 3.84, 0, 2.5, 0.16, robe)
		c("HatBand", 0, 4.02, 0, 1.6, 0.26, gold)
		for k = 0, 7 do -- bent pointed hat
			c("Hat", k * k * 0.014, 4.26 + k * 0.24, 0, 1.5 - k * 0.18, 0.28, if k % 3 == 2 then C(150, 96, 255) else robe)
		end
		o("HatStar", 0.72, 6.2, 0, 0.42, gold)
		b("HatMoon", 0, 4.32, -0.78, 0.34, 0.34, 0.1, gold, false, 45, M.Neon)
		for _, x in { -1, 1 } do
			for k = 0, 4 do
				o("Hair", x * (0.8 + k * 0.04), 3.3 - k * 0.42, 0.1, 0.62 - k * 0.05, hair)
			end
			o("Earring", x * 0.78, 2.68, -0.2, 0.24, gold)
			o("Cheek", x * 0.48, 2.9, -0.66, 0.24, C(255, 130, 150))
			b("Lash", x * 0.36, 3.5, -0.76, 0.42, 0.09, 0.08, C(26, 20, 34), false, x * -14)
			b("Smile", x * 0.26, 2.8, -0.72, 0.24, 0.13, 0.08, C(220, 50, 90), false, x * 38)
		end
		b("Fringe", 0, 3.66, -0.66, 1.36, 0.26, 0.2, hair)
		b("Mouth", 0, 2.72, -0.72, 0.4, 0.14, 0.08, C(220, 50, 90))
		c("Collar", 0, 2.38, 0, 1.9, 0.2, gold)
		b("Jewel", 0, 1.95, -0.62, 0.4, 0.4, 0.16, C(255, 84, 190), false, 45, M.Neon)
		b("Belt", 0, 0.6, 0, 2.08, 0.26, 1.18, gold)
		b("Sleeve", -1.45, 1.25, -0.4, 0.95, 0.95, 1.5, robe)
		o("Hand", -1.45, 1.25, -1.35, 0.7, skin)
		o("Magic", -1.45, 2.3, -1.4, 1.05, C(160, 110, 255))
		b("MagicCore", -1.45, 2.3, -1.4, 0.8, 0.8, 0.8, C(120, 255, 240), false, 45, M.Neon)
		b("Sleeve", 1.45, 1.25, -0.4, 0.95, 0.95, 1.5, robe, true)
		o("Hand", 1.45, 1.25, -1.35, 0.7, skin, true)
	end
	do -- the blacksmith: furnace with real fire, glowing metal, anvil, tools
		local cf = at(0, 0.2, -18, 180)
		local brick, dark, hot = C(150, 92, 84), C(66, 62, 88), C(255, 140, 30)
		local function b(name, x, y, z, w, h, d, color, material, extra)
			return part(smith, name, Vector3.new(w, h, d), cf * CFrame.new(x, y, z), color, material, extra)
		end
		b("Furnace", -15.4, 4.8, 1, 8, 9, 10, brick)
		for i = 0, 3 do -- bricks of two colours
			b("Brick", -15.4 + (i % 2 * 2 - 1) * 2, 1.8 + i * 2.1, -4.1, 3.4, 1.6, 0.3, C(176, 112, 98), nil, deco())
		end
		b("FurnaceRim", -15.4, 9.6, 1, 9.2, 1, 11.2, dark)
		b("Chimney", -15.4, 14, 2.4, 5, 8.6, 5, brick)
		b("ChimneyRim", -15.4, 18.4, 2.4, 6.2, 1.2, 6.2, dark)
		b("Mouth", -15.4, 3.6, -4.25, 5.4, 5, 0.5, C(40, 26, 34), nil, deco())
		local glow = b("Fire", -15.4, 2.8, -4.5, 4.4, 3, 0.4, hot, M.Neon, deco())
		b("FireCore", -15.4, 2.3, -4.75, 2.6, 1.7, 0.3, C(255, 226, 90), M.Neon, deco())
		light(glow, C(255, 140, 50), 26, 2)
		local fire = Instance.new("Fire")
		fire.Size, fire.Heat = 6, 7
		fire.Parent = glow
		local smoke = Instance.new("Smoke")
		smoke.Size, smoke.RiseVelocity, smoke.Opacity = 3, 5, 0.25
		smoke.Parent = b("SmokePoint", -15.4, 18.8, 2.4, 1, 0.4, 1, dark, nil, deco())
		-- melted metal runs into a mould
		b("Gutter", -10.6, 2.9, -4.6, 5, 0.7, 1.9, dark)
		b("Melt", -10.6, 3.25, -4.6, 4.8, 0.25, 1.2, hot, M.Neon, deco())
		-- big anvil with a sword that is still hot
		disc(smith, "Stump", 4, 2, cf * CFrame.new(15.4, 1.2, -6.4), WOOD, M.SmoothPlastic)
		b("AnvilFoot", 15.4, 2.6, -6.4, 3.2, 0.8, 2.2, dark)
		b("AnvilNeck", 15.4, 3.4, -6.4, 1.8, 1, 1.5, dark)
		b("Anvil", 15.4, 4.5, -6.4, 5.2, 1.4, 2.4, C(98, 96, 128))
		b("AnvilHorn", 18.6, 4.7, -6.4, 1.8, 0.9, 1.4, C(98, 96, 128), nil, deco())
		b("HotBlade", 14.8, 5.35, -6.4, 4.6, 0.3, 0.8, hot, M.Neon, deco())
		local sparks = Instance.new("Sparkles")
		sparks.SparkleColor = C(255, 190, 70)
		sparks.Parent = b("SparkPoint", 14.6, 5.6, -6.4, 0.6, 0.2, 0.6, hot, M.Neon, deco())
		-- barrel with water, crate with coal
		disc(smith, "Barrel", 3.8, 4, cf * CFrame.new(15.6, 2.2, 3.6), WOOD, M.SmoothPlastic)
		for _, y in { 1, 3.4 } do
			disc(smith, "BarrelRing", 4.1, 0.5, cf * CFrame.new(15.6, y, 3.6), dark, M.SmoothPlastic, deco())
		end
		disc(smith, "BarrelWater", 3.2, 0.2, cf * CFrame.new(15.6, 4.25, 3.6), C(70, 190, 255), M.Neon, deco())
		-- the smith himself: strong, bearded, leather apron, hammer in the hand
		local who = cf * CFrame.new(-3.4, 1, 0)
		local skin, hair = C(240, 184, 140), C(206, 84, 30)
		local p, o, c = keeper(smith, "Smith", "Big Bruno", who, 1.9, C(74, 70, 98), skin)
		p("Apron", 0, 1.15, -0.6, 1.5, 2.1, 0.16, C(150, 84, 44))
		p("Pocket", 0, 0.8, -0.7, 0.8, 0.5, 0.1, C(112, 60, 32))
		for _, x in { -1, 1 } do
			o("Shoulder", x * 1.3, 2, 0, 1.2, skin)
			p("Eyebrow", x * 0.34, 3.56, -0.76, 0.5, 0.18, 0.16, hair, false, x * 14)
			o("Moustache", x * 0.3, 2.78, -0.78, 0.56, hair)
			c("Goggles", x * 0.36, 3.82, -0.74, 0.56, 0.2, C(255, 196, 50), false, true)
			c("GoggleGlass", x * 0.36, 3.82, -0.8, 0.4, 0.16, C(96, 214, 255), false, true)
			p("Arm", x * 1.5, 1.35, -0.55, 0.98, 0.98, 1.9, skin, x == 1)
			p("Glove", x * 1.5, 1.35, -1.4, 1.12, 1.12, 0.7, C(112, 60, 32), x == 1)
		end
		p("GogglesStrap", 0, 3.82, 0, 1.46, 0.26, 1.46, C(60, 44, 52))
		for _, v in { { 0, 2.42, 0.9 }, { -0.45, 2.52, 0.7 }, { 0.45, 2.52, 0.7 }, { -0.24, 2, 0.6 }, { 0.24, 2, 0.6 }, { 0, 1.66, 0.46 } } do
			o("Beard", v[1], v[2], -0.64, v[3], hair)
		end
		o("Nose", 0, 3.02, -0.84, 0.42, C(255, 160, 130))
		for k = -1, 1 do
			o("Hair", k * 0.42, 4.02, 0.1, 0.7, hair)
		end
		p("HammerStick", 1.5, 2.1, -1.5, 0.26, 2.4, 0.26, WOOD, true)
		p("HammerHead", 1.5, 3.3, -1.5, 0.9, 0.9, 1.6, C(98, 96, 128), true)
	end

	do -- shop goods: the real models
		local function show(shopModel, id, cf, scale)
			Models.Build(id, cf, scale).Parent = shopModel
		end
		for i, id in { "egg_common", "egg_rare", "egg_legendary", "egg_secret" } do
			show(eggShop, id, at(-52, 0.2, 14, -90) * CFrame.new(-10 + i * 4, 0.9, 4.2), 1.3)
		end
		do -- the Royal Egg on its own golden stand
			local stand = at(-52, 0.2, 14, -90) * CFrame.new(16, 0, -9)
			disc(eggShop, "RoyalStand", 5, 0.9, stand * CFrame.new(0, 0.45, 0), C(255, 198, 50), M.SmoothPlastic)
			disc(eggShop, "RoyalStand", 4, 0.9, stand * CFrame.new(0, 1.3, 0), C(226, 52, 130), M.SmoothPlastic)
			show(eggShop, "egg_royal", stand * CFrame.new(0, 1.75, 0), 1.7)
		end
		for i, id in { "gem_rare_sapphire", "gem_epic_phoenix_heart", "gem_legendary_dragonfire" } do
			show(seller, id, at(52, 0.2, 14, 90) * CFrame.new(-10 + i * 5, if i == 2 then 10.2 else 6.8, 5.4), 2.2)
		end
		for i, id in { "sword_rare_ruby", "sword_epic_diamond", "sword_legendary_dragonfire", "staff_epic_astral_lotus" } do
			show(smith, id, at(0, 0.2, -18, 180) * CFrame.new(-1.6 + i * 2.5, 6, 6), 1.25)
		end
		-- huge turning signs on the roofs (attribute Spin, moved by the client)
		local function sign(shopModel, id, cf, scale)
			local m = Models.Build(id, cf, scale)
			m:SetAttribute("Spin", true)
			m.Parent = shopModel
		end
		sign(eggShop, "egg_legendary", at(-54, 17.2, 14, -90), 4)
		sign(seller, "gem_rare_sapphire", at(54, 22.5, 14, 90), 6)
		local hammer = model(smith, "HammerSign")
		hammer:SetAttribute("Spin", true)
		local top = at(0, 23.4, -20, 180) * CFrame.Angles(0, 0, math.rad(-32))
		disc(hammer, "Stick", 1.3, 10, top, WOOD, M.SmoothPlastic, deco())
		disc(hammer, "Grip", 1.7, 2.4, top * CFrame.new(0, -4.2, 0), C(244, 62, 74), M.SmoothPlastic, deco())
		part(hammer, "Head", Vector3.new(7.4, 3.6, 3.6), top * CFrame.new(0, 4.6, 0), C(124, 124, 160), nil, deco())
		for _, x in { -3.5, 3.5 } do
			part(hammer, "HeadEdge", Vector3.new(1.2, 4.3, 4.3), top * CFrame.new(x, 4.6, 0), C(255, 198, 50), nil, deco())
		end
		for _, each in { eggShop, seller, smith } do
			outline(each)
		end
		-- statue in the middle of the plaza
		disc(hub, "StatueBase", 9, 1.4, at(0, 0.9, 22), STONE, M.SmoothPlastic)
		disc(hub, "StatueTop", 7, 0.8, at(0, 1.9, 22), LIGHTSTONE, M.SmoothPlastic)
		disc(hub, "StatueWater", 15, 0.3, at(0, 0.5, 22), C(120, 200, 235), M.Glass, deco())
		for i, dungeon in Dungeons.List do -- one crystal for each rank
			crystal(hub, at(0, 2.2, 22) * CFrame.Angles(0, i * math.pi / 3, 0) * CFrame.new(0, 0, 1.9) * CFrame.Angles(math.rad(16), 0, 0), 3.4, dungeon.Color, true)
		end
		crystal(hub, at(0, 2.2, 22), 7, C(255, 226, 130), true)
	end

	-- entrance to the optional world boss, behind the spawn
	do
		local cf = at(0, 0, 112, 180)
		local m = model(hub, "WorldBossGate")
		local cyan = Dungeons.WorldBoss.Color
		disc(m, "Ring", 30, 0.5, cf * CFrame.new(0, 0.1, 0), C(120, 130, 150), M.SmoothPlastic)
		for i = -2, 2 do
			if i ~= 0 then
				crystal(m, cf * CFrame.new(i * 5.4, 0, -2 + math.abs(i) * 1.6) * CFrame.Angles(0, 0, math.rad(-i * 7)), 16 - math.abs(i) * 3, if i % 2 == 0 then C(150, 120, 240) else cyan, true)
			end
		end
		local surface = disc(m, "Surface", 9, 0.4, cf * CFrame.new(0, 6, -3) * CFrame.Angles(math.rad(90), 0, 0), cyan, M.Neon, deco({ Transparency = 0.3 }))
		light(surface, cyan, 24, 1.3)
		local pad = part(m, "Pad", Vector3.new(8, 0.3, 4), cf * CFrame.new(0, 0.5, 4), cyan, M.Neon, deco({ Transparency = 0.4 }))
		board(pad, "Title", "WORLD BOSS - Crystal Colossus\nAll levels together, up to 8 players", cyan, 15, 20, 4.4)
		prompt(pad, "Join", "World Boss", "World", "")
		part(hub, "WorldPath", Vector3.new(8, 0.3, 26), at(0, 0.05, 88), LIGHTSTONE, M.SmoothPlastic)
	end

	local plots = model(hub, "FarmPlots")
	for i = 1, 8 do
		local left = i <= 4
		local z = -84 + 50 * ((i - 1) % 4)
		-- entrance (-Z of the plot) points to the plaza
		plot(plots, i, at(if left then -118 else 118, 0, z + 8, if left then -90 else 90))
		part(hub, "FarmPath", Vector3.new(24, 0.3, 6), at(if left then -86 else 86, 0.05, z + 8), LIGHTSTONE, M.SmoothPlastic)
	end
	for _, x in { -84, 84 } do
		part(hub, "FarmPath", Vector3.new(7, 0.3, 170), at(x, 0.04, -1), LIGHTSTONE, M.SmoothPlastic)
	end

	-- Lucky Wheel: five colours, one free spin after an hour of playing
	do
		local m = model(hub, "LuckyWheel")
		local cf = at(World.WheelAt[1], 0, World.WheelAt[2], World.WheelAt[3])
		disc(m, "Floor", 15, 0.5, cf * CFrame.new(0, 0.2, 0), LIGHTSTONE, M.SmoothPlastic)
		for _, x in { -5.4, 5.4 } do
			part(m, "Post", Vector3.new(1.2, 9.5, 1.2), cf * CFrame.new(x * 0.72, 4.6, 1.5) * CFrame.Angles(0, 0, math.rad(x * 2)), C(158, 84, 255), M.SmoothPlastic)
		end
		local middle = cf * CFrame.new(0, 8.2, 0)
		local flat = CFrame.Angles(math.rad(90), 0, 0)
		disc(m, "Rim", 13.2, 0.9, middle * CFrame.new(0, 0, 0.5) * flat, GOLD, M.SmoothPlastic, deco({ CastShadow = true }))
		for i, prize in Wheel.List do
			for k = 0, 7 do -- each colour is a fan of thin boards
				local turn = math.rad(((i - 1) * 8 + k + 0.5) * 9)
				part(m, "Slice", Vector3.new(1, 5.9, 0.3), middle * CFrame.Angles(0, 0, turn) * CFrame.new(0, 2.95, (k % 2) * 0.05 - i * 0.02), prize.Color, M.SmoothPlastic, deco())
			end
			-- what you can win stands on the wheel itself
			local panel = part(m, "Prize", Vector3.new(3.8, 3.6, 0.1), middle * CFrame.Angles(0, 0, math.rad((i - 0.5) * 72)) * CFrame.new(0, 3.9, -0.32), prize.Color, M.SmoothPlastic, deco({ Transparency = 1 }))
			local gui = Instance.new("SurfaceGui")
			gui.Name = "Words"
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 60
			gui.LightInfluence = 0
			for _, line in { { prize.Sign, 0, 0.5 }, { prize.Name, 0.5, 0.27 }, { `{prize.Chance}%`, 0.77, 0.22 } } do
				local words = Instance.new("TextLabel")
				words.BackgroundTransparency = 1
				words.Position = UDim2.fromScale(0, line[2])
				words.Size = UDim2.fromScale(1, line[3])
				words.Text = line[1]
				words.TextScaled = true
				words.FontFace = Fonts.Big
				words.TextColor3 = C(255, 255, 255)
				local outline = Instance.new("UIStroke")
				outline.Thickness = 4
				outline.Color = C(20, 15, 34)
				outline.Parent = words
				words.Parent = gui
			end
			gui.Parent = panel
			ball(m, "Light", 1, middle * CFrame.Angles(0, 0, math.rad((i - 1) * 72)) * CFrame.new(0, 6.2, -0.2), C(255, 255, 255), M.Neon, deco())
		end
		ball(m, "Hub", 2.4, middle, GOLD)
		part(m, "Pointer", Vector3.new(1.5, 1.5, 0.6), middle * CFrame.new(0, 7, -0.5) * CFrame.Angles(0, 0, math.rad(45)), C(255, 62, 74), M.SmoothPlastic, deco())
		local counter = part(m, "Counter", Vector3.new(5, 2.4, 1.6), cf * CFrame.new(0, 1.5, -2.4), C(255, 84, 132), M.SmoothPlastic)
		board(counter, "Title", "LUCKY WHEEL", C(255, 236, 90), 16.2, 16, 3)
		board(counter, "Timer", "One free spin every few hours", C(255, 255, 255), 13.9, 13, 1.5)
		prompt(counter, "Spin", "Lucky Wheel", "Wheel", "Wheel")
	end

	-- three leaderboards behind the place where players appear (the server writes the names); the way to the world boss stays free
	do
		local m = model(hub, "Leaderboards")
		for i, def in { { "Robux", "TOP SUPPORTERS", C(62, 198, 96) }, { "Rate", "MOST GOLD / SECOND", C(255, 176, 48) }, { "Time", "MOST TIME PLAYED", C(82, 130, 255) } } do
			-- seen from the village the first one is on the right side
			local side = ({ 38, 19.5, -19.5 })[i]
			local cf = at(side, 9.2, if i == 1 then 97 else 102, side * 0.75)
			part(m, "Floor", Vector3.new(18, 0.5, 8), cf * CFrame.new(0, -9, 0), LIGHTSTONE, M.SmoothPlastic)
			part(m, "Frame", Vector3.new(16.4, 17.4, 0.8), cf * CFrame.new(0, 0, 0.3), def[3], M.SmoothPlastic)
			for _, x in { -6.5, 6.5 } do
				disc(m, "Post", 1.3, 3, cf * CFrame.new(x, -8.4, 1.4), C(255, 255, 255))
				ball(m, "Ball", 2, cf * CFrame.new(x * 1.24, 8.6, 0.3), C(255, 226, 110))
			end
			local sign = part(m, def[1], Vector3.new(15, 16, 0.4), cf, C(44, 38, 86), M.SmoothPlastic)
			local gui = Instance.new("SurfaceGui")
			gui.Name = "Words"
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			gui.LightInfluence = 0
			gui.MaxDistance = 130
			local function words(parent, name, text, x, y, w, h, color, left)
				local label = Instance.new("TextLabel")
				label.Name = name
				label.Text = text
				label.Position = UDim2.fromScale(x, y)
				label.Size = UDim2.fromScale(w, h)
				label.BackgroundTransparency = 1
				label.TextScaled = true
				label.FontFace = Fonts.Big
				label.TextColor3 = color
				label.TextXAlignment = if left == nil then Enum.TextXAlignment.Center elseif left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
				label.Parent = parent
				return label
			end
			local head = Instance.new("Frame")
			head.Name = "Head"
			head.Size = UDim2.fromScale(1, 0.13)
			head.BackgroundColor3 = def[3]
			head.BorderSizePixel = 0
			head.Parent = gui
			words(head, "Title", def[2], 0.04, 0.16, 0.92, 0.7, C(255, 255, 255))
			words(gui, "Where", "", 0.05, 0.14, 0.9, 0.045, C(190, 186, 230))
			for k = 1, 10 do
				local row = Instance.new("Frame")
				row.Name = "Row" .. k
				row.Position = UDim2.fromScale(0.03, 0.195 + (k - 1) * 0.079)
				row.Size = UDim2.fromScale(0.94, 0.071)
				row.BorderSizePixel = 0
				row.BackgroundColor3 = if k == 1 then C(255, 190, 50) elseif k == 2 then C(168, 180, 214) elseif k == 3 then C(222, 138, 82) else C(66, 58, 122)
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0.25, 0)
				corner.Parent = row
				words(row, "Place", tostring(k), 0.01, 0.14, 0.1, 0.72, C(255, 255, 255))
				words(row, "Who", "-", 0.13, 0.14, 0.47, 0.72, C(255, 255, 255), true)
				words(row, "Value", "", 0.61, 0.14, 0.37, 0.72, C(255, 244, 190), false)
				row.Parent = gui
			end
			gui.Parent = sign
		end
	end

	-- training area and reserved places (announced for later updates)
	local side = model(hub, "TrainingArea")
	part(side, "Floor", Vector3.new(24, 0.5, 20), at(-42, 0.2, 84), C(206, 176, 124), M.Sand)
	for i = -1, 1 do
		part(side, "Dummy", Vector3.new(0.8, 6, 0.8), at(-42 + i * 7, 3.2, 88), DARKWOOD, M.SmoothPlastic)
		part(side, "Dummy", Vector3.new(2.4, 3, 1.6), at(-42 + i * 7, 4.4, 88), C(222, 188, 120), M.SmoothPlastic)
		part(side, "Dummy", Vector3.new(1.7, 1.7, 1.7), at(-42 + i * 7, 6.9, 88), C(222, 188, 120), M.SmoothPlastic)
		part(side, "Dummy", Vector3.new(5, 0.6, 0.6), at(-42 + i * 7, 5.1, 88), DARKWOOD, M.SmoothPlastic)
	end
	local trainingSign = part(side, "SignPost", Vector3.new(0.8, 5, 0.8), at(-29, 2.5, 76), DARKWOOD, M.SmoothPlastic)
	board(trainingSign, "Title", "Training Area\nTest your damage", PARCH, 4, 11, 3)
	local dummy = part(side, "Target", Vector3.new(3, 5, 3), at(-42, 4.5, 88), WOOD, nil, deco({ Transparency = 1 }))
	dummy:SetAttribute("Training", true)
	local quest = part(hub, "QuestBoard", Vector3.new(9, 6, 0.6), at(42, 5, 82, 24), WOOD, M.SmoothPlastic)
	for _, x in { -4, 4 } do
		part(hub, "QuestPost", Vector3.new(0.8, 8, 0.8), at(42, 4, 82, 24) * CFrame.new(x, 0, 0.3), DARKWOOD, M.SmoothPlastic)
	end
	for i, v in { { -2.6, 1 }, { 0.2, 1.2 }, { 2.8, 0.7 }, { -1.4, -1.3 }, { 1.6, -1.2 } } do
		part(hub, "Note", Vector3.new(1.9, 2, 0.1), at(42, 5, 82, 24) * CFrame.new(v[1], v[2], -0.36) * CFrame.Angles(0, 0, i % 2 * 0.1), PARCH, nil, deco())
	end
	board(quest, "Title", "Quest Board", PARCH, 5, 11, 2.2)
	prompt(quest, "Read", "Quest Board", "Menu", "Quests")

	-- scenery
	local decoModel = model(hub, "Scenery")
	for i, v in { { -60, -112, 0 }, { -24, -122, 0 }, { 22, -122, 0 }, { 60, -112, 0 } } do
		house(decoModel, at(v[1], 0, v[2], 180), 20, 15, 12, if i % 2 == 0 then C(255, 236, 190) else C(255, 222, 170), ({ C(244, 74, 74), C(54, 140, 255), C(168, 88, 255), C(255, 146, 40) })[i])
	end
	for i, v in { { -172, -120 }, { -168, -60 }, { -174, 0 }, { -168, 60 }, { -172, 120 }, { 172, -120 }, { 168, -60 }, { 174, 0 }, { 168, 60 }, { 172, 120 }, { -120, 128 }, { -76, 120 }, { -34, 124 }, { 36, 126 }, { 74, 118 }, { 120, 130 }, { -100, -126 }, { 100, -126 }, { -42, -100 }, { 42, -100 }, { 0, -104 }, { -66, 98 }, { 66, 98 } } do
		tree(decoModel, at(v[1], 0, v[2], i * 47), 0.9 + (i * 7 % 5) * 0.12, ({ 1, 2, 1, 3, 2, 4 })[i % 6 + 1])
	end
	for i = 0, 9 do
		local angle = math.rad(i * 36 + 18)
		lantern(decoModel, CFrame.new(math.sin(angle) * 72, 0.2, math.cos(angle) * 72) * CFrame.Angles(0, angle + math.rad(90), 0), i % 2 == 0)
	end
	for i = 0, 35 do -- flowers
		local angle, r = i * 2.39, 84 + (i * 13 % 11)
		local x, z = math.sin(angle) * 20 + (if i % 2 == 0 then -50 else 50), 100 + math.cos(angle) * 10
		if i > 17 then
			x, z = math.sin(angle) * r, math.cos(angle) * r * 1.1
		end
		if math.abs(x) < 78 and math.abs(z) > 78 then
			part(decoModel, "Stem", Vector3.new(0.2, 1, 0.2), at(x, 0.5, z), C(80, 140, 60), nil, deco())
			part(decoModel, "Flower", Vector3.new(0.9, 0.5, 0.9), at(x, 1.1, z, i * 30), ({ C(250, 120, 150), C(255, 214, 90), C(240, 240, 255), C(170, 130, 240) })[i % 4 + 1], nil, deco())
		end
	end
	for _, v in { { 0, -199, 440, 3 }, { 0, 199, 440, 3 }, { -219, 0, 3, 400 }, { 219, 0, 3, 400 } } do
		part(hub, "Barrier", Vector3.new(v[3], 400, v[4]), at(v[1], 198, v[2]), STONE, nil, { Transparency = 1, CanQuery = false })
	end
	mountains(model(hub, "Mountains"))
	-- jump pads: the client throws the player into the air, then the glider opens
	local bouncers = model(hub, "Bouncers")
	for i, v in World.Bouncers do
		local color = ({ C(255, 64, 92), C(255, 140, 30), C(176, 84, 255), C(40, 150, 255) })[i % 4 + 1]
		local white, pale = C(255, 255, 255), color:Lerp(C(255, 255, 255), 0.25)
		local spot = at(v[1], 0, v[2]) * CFrame.Angles(0, math.atan2(v[1], v[2]), 0) -- the face looks to the middle of the village
		disc(bouncers, "Stem", 5, 4, spot * CFrame.new(0, 2, 0), C(255, 244, 224))
		for k, size in { 13, 12.2, 10.4, 7.6 } do -- a big round hat
			disc(bouncers, "Cap", size, 1, spot * CFrame.new(0, 3.5 + k * 0.9, 0), if k % 2 == 1 then color else pale, nil, deco({ CastShadow = true }))
		end
		local top = disc(bouncers, "Top", 5, 0.8, spot * CFrame.new(0, 7.7, 0), pale, nil, { CanCollide = false })
		top:SetAttribute("Bounce", true)
		for k = 0, 5 do
			ball(bouncers, "Dot", 2, spot * CFrame.Angles(0, k * math.pi / 3, 0) * CFrame.new(0, 5.5, 5.5), white)
		end
		for _, x in { -1, 1 } do
			ball(bouncers, "Eye", 1.1, spot * CFrame.new(x * 1, 2.5, -2.2), C(40, 30, 60))
			ball(bouncers, "EyeLight", 0.4, spot * CFrame.new(x * 1 - 0.15, 2.8, -2.65), white)
			ball(bouncers, "Cheek", 0.7, spot * CFrame.new(x * 1.7, 1.9, -1.75), C(255, 150, 180))
		end
		disc(bouncers, "Glow", 17, 0.24, spot * CFrame.new(0, 0.14, 0), C(255, 236, 90), M.Neon, deco())
		disc(bouncers, "GlowInside", 15, 0.3, spot * CFrame.new(0, 0.16, 0), C(96, 212, 84), nil, deco())
		disc(bouncers, "Beam", 4.4, 46, spot * CFrame.new(0, 31, 0), color, M.Neon, deco({ Transparency = 0.82 })) -- seen from far away
		for k = 0, 4 do -- a family of little ones around it
			local small = spot * CFrame.Angles(0, k * 1.256 + 0.4, 0) * CFrame.new(0, 0, 8.4)
			local size = 0.8 + k % 3 * 0.3
			disc(bouncers, "Little", 0.7 * size, 1.5 * size, small * CFrame.new(0, 0.75 * size, 0), C(255, 244, 224), nil, deco())
			disc(bouncers, "Little", 2.2 * size, 0.6 * size, small * CFrame.new(0, 1.7 * size, 0), pale, nil, deco())
			disc(bouncers, "Little", 1.4 * size, 0.5 * size, small * CFrame.new(0, 2.2 * size, 0), color, nil, deco())
		end
		local arrow = model(bouncers, "Arrow") -- turns and floats (Scene)
		arrow:SetAttribute("Spin", true)
		for _, turn in { 0, math.pi / 2 } do
			local cf = spot * CFrame.new(0, 11.4, 0) * CFrame.Angles(0, turn, 0)
			part(arrow, "ArrowStick", Vector3.new(1.3, 3.4, 0.5), cf * CFrame.new(0, 0, 0), C(255, 226, 60), M.Neon, deco())
			for _, x in { -1, 1 } do
				part(arrow, "ArrowHead", Vector3.new(1.2, 3, 0.5), cf * CFrame.new(x * 0.95, 1.5, 0) * CFrame.Angles(0, 0, x * 0.8), C(255, 226, 60), M.Neon, deco())
			end
		end
		board(top, "Title", "JUMP + FLY!", C(255, 236, 90), 9.5, 17, 3.6).Parent.MaxDistance = 320
	end
	-- just for fun, behind the farms and around the village
	do
		local fun = model(hub, "Fun")
		local white, black = C(255, 255, 255), C(40, 36, 60)
		local function seat(parent, size, cf, color)
			local s = Instance.new("Seat")
			s.Name, s.Size, s.CFrame, s.Color, s.Anchored = "Seat", size, cf, color, true
			s.TopSurface = Enum.SurfaceType.Smooth
			s.Parent = parent
		end
		local function sign(cf, text, color)
			part(fun, "SignPost", Vector3.new(0.6, 4, 0.6), cf * CFrame.new(0, 2, 0), DARKWOOD)
			board(part(fun, "Sign", Vector3.new(6, 2.4, 0.5), cf * CFrame.new(0, 4.6, 0), WOOD), "Title", text, color, 2.6, 13, 2.2)
		end
		do -- football: push the ball into a goal (Bootstrap puts it back into the middle)
			local cf = at(World.BallAt.X, 0, World.BallAt.Z)
			local f = model(fun, "Football")
			part(f, "Field", Vector3.new(62, 0.2, 36), cf * CFrame.new(0, 0.1, 0), C(70, 180, 66))
			for i = -2, 2, 2 do
				part(f, "Stripe", Vector3.new(12.4, 0.22, 36), cf * CFrame.new(i * 12.4, 0.11, 0), C(88, 202, 78), nil, deco())
			end
			for _, v in { { 0, 17.7, 62, 0.5 }, { 0, -17.7, 62, 0.5 }, { 30.7, 0, 0.5, 36 }, { -30.7, 0, 0.5, 36 }, { 0, 0, 0.5, 36 } } do
				part(f, "Line", Vector3.new(v[3], 0.24, v[4]), cf * CFrame.new(v[1], 0.14, v[2]), white, nil, deco())
			end
			for _, way in { -1, 1 } do
				local g = cf * CFrame.new(way * 30, 0, 0)
				local color = if way < 0 then C(255, 84, 100) else C(64, 150, 255)
				for _, z in { -5.5, 5.5 } do
					disc(f, "GoalPost", 0.8, 7, g * CFrame.new(0, 3.5, z), color)
				end
				part(f, "GoalTop", Vector3.new(0.8, 0.8, 11.8), g * CFrame.new(0, 7, 0), color)
				part(f, "Net", Vector3.new(0.3, 7, 11), g * CFrame.new(way * 3.4, 3.5, 0), white, nil, { Transparency = 0.6 })
			end
			local foot = part(f, "FunBall", Vector3.new(3.6, 3.6, 3.6), CFrame.new(World.BallAt), white, nil, { Shape = Enum.PartType.Ball, Anchored = false, CustomPhysicalProperties = PhysicalProperties.new(0.15, 0.4, 0.75) })
			for _, v in { Vector3.new(0, 1, 0), Vector3.new(0, -1, 0), Vector3.new(1, 0.3, 0), Vector3.new(-1, -0.3, 0), Vector3.new(0, 0.3, 1), Vector3.new(0, -0.3, -1) } do
				local spot = part(f, "BallSpot", Vector3.new(1.3, 1.3, 1.3), CFrame.new(World.BallAt + v.Unit * 1.24), black, nil, deco({ Shape = Enum.PartType.Ball, Anchored = false, Massless = true }))
				local weld = Instance.new("Weld")
				weld.Part0, weld.Part1 = foot, spot
				weld.C0 = CFrame.new(v.Unit * 1.24)
				weld.Parent = spot
			end
			sign(cf * CFrame.new(0, 0, -21), "FOOTBALL! Push the ball", C(255, 236, 90))
		end
		do -- pond with a giant rubber duck; small ducks swim around it
			local cf = at(150, 0, 160)
			disc(fun, "PondEdge", 44, 0.5, cf * CFrame.new(0, 0.1, 0), C(244, 216, 150))
			disc(fun, "Pond", 39, 0.5, cf * CFrame.new(0, 0.2, 0), C(72, 186, 255), nil)
			disc(fun, "PondLight", 28, 0.5, cf * CFrame.new(0, 0.24, 0), C(112, 210, 255), nil, deco())
			local function duck(parent, d, s, color)
				ball(parent, "Duck", 5 * s, d * CFrame.new(0, 2 * s, 0), color)
				ball(parent, "Duck", 3.6 * s, d * CFrame.new(0, 2.5 * s, 2 * s), color)
				ball(parent, "Duck", 3.7 * s, d * CFrame.new(0, 5.2 * s, -1.2 * s), color)
				part(parent, "Beak", Vector3.new(1.9, 0.6, 1.4) * s, d * CFrame.new(0, 4.9 * s, -3.4 * s), C(255, 140, 40), nil, deco())
				for _, x in { -1, 1 } do
					ball(parent, "Eye", 0.7 * s, d * CFrame.new(x * 0.9 * s, 5.8 * s, -2.7 * s), black)
					ball(parent, "Wing", 2.6 * s, d * CFrame.new(x * 2 * s, 2.3 * s, 0.6 * s), color:Lerp(C(255, 170, 40), 0.3))
				end
			end
			duck(fun, cf * CFrame.Angles(0, math.rad(30), 0), 2, C(255, 218, 60))
			local swim = model(fun, "Ducks")
			swim:SetAttribute("Spin", true)
			for i = 0, 4 do
				duck(swim, cf * CFrame.Angles(0, i / 5 * math.pi * 2, 0) * CFrame.new(15.5, 0.7, 0), 0.5, ({ white, C(255, 226, 90), C(255, 150, 190), C(130, 220, 120), C(150, 190, 255) })[i + 1])
			end
		end
		do -- camp fire with logs to sit on, a tent, and marshmallows
			local cf = at(0, 0, 166)
			disc(fun, "Sand", 30, 0.3, cf * CFrame.new(0, 0.12, 0), C(244, 216, 150))
			for i = 0, 9 do
				ball(fun, "Stone", 1.6, cf * CFrame.Angles(0, i * math.pi / 5, 0) * CFrame.new(3, 0.5, 0), STONE)
			end
			for i = 0, 3 do
				part(fun, "Log", Vector3.new(0.8, 4, 0.8), cf * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0.8, 1.6, 0) * CFrame.Angles(0, 0, 0.5), DARKWOOD, nil, deco())
			end
			local flame = part(fun, "Flame", Vector3.new(1.4, 2.2, 1.4), cf * CFrame.new(0, 1.8, 0) * CFrame.Angles(0, 0.8, 0), C(255, 150, 40), M.Neon, deco())
			local fire = Instance.new("Fire")
			fire.Size, fire.Heat = 7, 9
			fire.Parent = flame
			light(flame, C(255, 160, 70), 30, 1.6)
			for i = 0, 3 do
				local l = cf * CFrame.Angles(0, (i + 0.5) * math.pi / 2, 0) * CFrame.new(0, 0, 9)
				part(fun, "LogSeat", Vector3.new(8, 1.6, 1.6), l * CFrame.new(0, 0.9, 0), WOOD)
				for _, x in { -2, 2 } do
					seat(fun, Vector3.new(2.4, 0.3, 1.7), l * CFrame.new(x, 1.8, 0), C(255, 120, 130))
					disc(fun, "Stick", 0.16, 4, l * CFrame.new(x + 1.2, 2.6, -1.6) * CFrame.Angles(-1, 0, 0), WOOD, nil, deco())
					ball(fun, "Marshmallow", 0.7, l * CFrame.new(x + 1.2, 3.7, -3.3), C(255, 240, 244))
				end
			end
			local tent = cf * CFrame.new(-22, 0, 4) * CFrame.Angles(0, 0.9, 0)
			for _, x in { -1, 1 } do
				part(fun, "Tent", Vector3.new(0.5, 11, 12), tent * CFrame.new(x * 2.9, 4.2, 0) * CFrame.Angles(0, 0, x * 0.6), if x < 0 then C(255, 120, 70) else C(255, 150, 90))
			end
			part(fun, "TentFloor", Vector3.new(11, 0.3, 12), tent * CFrame.new(0, 0.2, 0), C(110, 90, 200))
		end
		for i, v in { { -60, 72, 168, 8 }, { 84, 88, 150, 9 }, { -150, 80, -130, 10 }, { 140, 96, -150, 9 } } do -- hot-air balloons
			local m = model(fun, "Balloon")
			m:SetAttribute("Spin", true)
			local cf, r = at(v[1], v[2], v[3]), v[4]
			local a, b = ({ C(255, 84, 100), C(64, 160, 255), C(255, 170, 50), C(176, 96, 255) })[i], C(255, 244, 224)
			for k = 0, 8 do
				local y = (k - 4) / 4.6
				disc(m, "Cloth", 2 * r * math.sqrt(1 - y * y), r * 0.44, cf * CFrame.new(0, y * r * 1.05, 0), if k % 2 == 0 then a else b, nil, deco())
			end
			disc(m, "Cloth", r * 0.7, r * 0.3, cf * CFrame.new(0, -r * 1.06, 0), a, nil, deco())
			part(m, "Basket", Vector3.new(4, 3, 4), cf * CFrame.new(0, -r - 6, 0), WOOD, nil, deco())
			for _, x in { -1.7, 1.7 } do
				for _, z in { -1.7, 1.7 } do
					part(m, "Rope", Vector3.new(0.2, 4.6, 0.2), cf * CFrame.new(x, -r - 2.6, z), DARKWOOD, nil, deco())
				end
			end
		end
		do -- a banana monument. Nobody knows why.
			local cf = at(-64, 0, 158)
			disc(fun, "BananaBase", 8, 1.6, cf * CFrame.new(0, 0.8, 0), LIGHTSTONE)
			for k = 0, 10 do
				local a = (k - 5) * 0.2
				part(fun, "Banana", Vector3.new(2.6, 1.8, 2.6) * (1 - math.abs(k - 5) * 0.085), cf * CFrame.new(4 - math.cos(a) * 6, 8 + math.sin(a) * 6, 0) * CFrame.Angles(0, 0, a), if k == 0 or k == 10 then C(110, 74, 40) else C(255, 220, 50), nil, { CanCollide = false })
			end
			for _, z in { -0.5, 0.5 } do
				ball(fun, "BananaEye", 0.7, cf * CFrame.new(-3.3, 9.3, z), black)
			end
			board(part(fun, "BananaPlate", Vector3.new(4, 1, 0.3), cf * CFrame.new(0, 1, -4), GOLD), "Title", "The Banana", C(255, 226, 74), 13.5, 12, 2.2)
		end
		do -- ice cream cart
			local cf = at(62, 0, 156, 20)
			part(fun, "Cart", Vector3.new(8, 4, 4.4), cf * CFrame.new(0, 3.4, 0), C(255, 170, 206))
			part(fun, "CartStripe", Vector3.new(8.2, 0.9, 4.6), cf * CFrame.new(0, 3.2, 0), white, nil, deco())
			for _, x in { -2.6, 2.6 } do
				disc(fun, "Wheel", 2.8, 0.6, cf * CFrame.new(x, 1.4, -2.4) * CFrame.Angles(math.pi / 2, 0, 0), black, nil, deco())
				disc(fun, "WheelHub", 1.2, 0.7, cf * CFrame.new(x, 1.4, -2.45) * CFrame.Angles(math.pi / 2, 0, 0), GOLD, nil, deco())
			end
			disc(fun, "Pole", 0.4, 7, cf * CFrame.new(0, 8, 0), white)
			cone(fun, cf * CFrame.new(0, 11, 0), 11, 3, C(92, 200, 255))
			for i, color in { C(255, 130, 170), C(150, 230, 170), C(140, 90, 60) } do
				local ice = cf * CFrame.new(-4 + i * 2, 5.4, -0.9)
				disc(fun, "Cone", 0.9, 1.4, ice * CFrame.new(0, 0.7, 0), C(230, 170, 90), nil, deco())
				ball(fun, "Scoop", 1.7, ice * CFrame.new(0, 2, 0), color)
				ball(fun, "Cherry", 0.5, ice * CFrame.new(0, 3, 0), C(230, 40, 60))
			end
			for i = 0, 1 do -- picnic blankets next to it
				local p = cf * CFrame.new(14, 0, i * 12 - 6)
				for x = 0, 3 do
					for z = 0, 3 do
						part(fun, "Blanket", Vector3.new(2, 0.12, 2), p * CFrame.new(x * 2 - 3, 0.1, z * 2 - 3), if (x + z) % 2 == 0 then C(255, 90, 100) else white, nil, deco())
					end
				end
				ball(fun, "Melon", 2.2, p * CFrame.new(-1, 1, 1), if i == 0 then C(70, 180, 80) else C(255, 150, 50))
				seat(fun, Vector3.new(2.2, 0.3, 2.2), p * CFrame.new(1.6, 0.3, -1.6), C(120, 150, 255))
			end
		end
		for i, v in { { -104, 84 }, { 104, -104 }, { -14, -140 }, { 196, 60 }, { -196, -30 } } do -- garden gnomes hide in five places
			local cf = at(v[1], 0, v[2], i * 70)
			local color = ({ C(255, 84, 100), C(64, 160, 255), C(255, 170, 50), C(176, 96, 255), C(70, 200, 100) })[i]
			disc(fun, "Gnome", 1.8, 1.8, cf * CFrame.new(0, 0.9, 0), color:Lerp(black, 0.3), nil, deco())
			ball(fun, "GnomeHead", 1.7, cf * CFrame.new(0, 2.2, 0), C(255, 214, 176))
			ball(fun, "GnomeBeard", 1.3, cf * CFrame.new(0, 1.7, -0.5), white)
			ball(fun, "GnomeNose", 0.5, cf * CFrame.new(0, 2.2, -0.9), C(255, 150, 130))
			cone(fun, cf * CFrame.new(0, 2.7, 0), 2, 2.6, color)
		end
	end
	World.BuildMore(hub.Fun)
	for _, name in { "Portals", "Shops", "Bouncers" } do -- the client waits until all of it has arrived
		hub:SetAttribute(name, #(hub:FindFirstChild(name) :: Instance):GetDescendants())
	end
	return hub
end

function World.ArenaOrigin(slot: number): Vector3
	return World.ArenaCenter + Vector3.new((slot - 1) * World.ArenaSpacing, 0, 0)
end

-- Shared shell: floor, a low wall with n segments, an invisible barrier and both arches.
local function shell(m, origin, look)
	local R, n = look.R or World.ArenaRadius, look.Segments or 28
	disc(m, "Floor", R * 2 + 6, 0.8, origin, look.Floor, look.FloorMaterial)
	disc(m, "FloorInner", R * 0.92, 0.8, origin * CFrame.new(0, 0.05, 0), look.Inner, look.FloorMaterial)
	disc(m, "FloorSeal", R * 0.32, 0.8, origin * CFrame.new(0, 0.1, 0), look.Seal, look.SealMaterial)
	local white = C(255, 255, 255)
	for x = -R + 2, R - 2, 6 do -- toy studs, flat enough to never hide a red circle
		for z = -R + 2, R - 2, 6 do
			local far = math.sqrt(x * x + z * z)
			if far < R - 1 and math.abs(far - R * 0.46) > 1.8 and math.abs(far - R * 0.16) > 1.8 then
				local under = if far < R * 0.16 then look.Seal elseif far < R * 0.46 then look.Inner else look.Floor
				part(m, "Stud", Vector3.new(2.6, 0.1, 2.6), origin * CFrame.new(x, if far < R * 0.16 then 0.49 elseif far < R * 0.46 then 0.44 else 0.39, z), under:Lerp(white, 0.16), nil, deco())
			end
		end
	end
	local width = 2 * math.pi * (R + 2.5) / n + 0.6
	for i = 0, n - 1 do
		local cf = origin * CFrame.Angles(0, i / n * math.pi * 2, 0) * CFrame.new(0, 0, R + 2.5)
		local h = (look.WallHeight or 7) + (i * 5 % 4) * (look.Uneven or 1.2)
		part(m, "Wall", Vector3.new(width, h, look.WallDepth or 4), cf * CFrame.new(0, h / 2, 0), if i % 2 == 0 then look.Wall else look.Wall2, look.WallMaterial)
		part(m, "Barrier", Vector3.new(width, 60, 1), cf * CFrame.new(0, 30, -1.8), STONE, nil, { Transparency = 1, CanQuery = false })
		-- frosting: a thick top, a stripe in the middle and drops that run down
		local depth = (look.WallDepth or 4)
		part(m, "Frosting", Vector3.new(width + 0.1, 0.9, depth + 0.9), cf * CFrame.new(0, h, 0), look.Stripe, nil, deco())
		if h > 4 then
			part(m, "Stripe", Vector3.new(width + 0.1, 0.8, depth + 0.5), cf * CFrame.new(0, h * 0.45, 0), look.Stripe2, nil, deco())
		end
		for k = -1, 1 do
			local long = math.min(h * 0.4, 0.8 + (i * 3 + k * 5) % 4 * 0.55)
			part(m, "Drop", Vector3.new(1.5, long, depth + 0.7), cf * CFrame.new(k * 3.1, h - long / 2, 0), look.Stripe, nil, deco())
		end
		if look.Segment then
			look.Segment(i, cf, R)
		end
	end
	for _, side in { { z = R - 1, s = 1 }, { z = -R + 1, s = 1.5 } } do
		for _, x in { -6, 6 } do
			part(m, "ArchPillar", Vector3.new(3, 12, 3) * side.s, origin * CFrame.new(x * side.s, 6 * side.s, side.z), look.Arch, look.ArchMaterial)
			part(m, "ArchFoot", Vector3.new(4, 1.6, 4) * side.s, origin * CFrame.new(x * side.s, 0.8 * side.s, side.z), look.Arch2, look.ArchMaterial)
		end
		part(m, "ArchTop", Vector3.new(18, 3, 3.4) * side.s, origin * CFrame.new(0, 13.2 * side.s, side.z), look.Arch2, look.ArchMaterial)
		part(m, "ArchGem", Vector3.new(2, 2, 3.8) * side.s, origin * CFrame.new(0, 13.2 * side.s, side.z) * CFrame.Angles(0, 0, math.rad(45)), look.Glow, M.Neon, deco())
	end
	return R
end
local function torch(m, cf, color, height)
	part(m, "Candle", Vector3.new(0.7, height, 0.7), cf * CFrame.new(0, height / 2, 0), C(236, 226, 204), M.SmoothPlastic, deco())
	part(m, "Flame", Vector3.new(0.5, 0.9, 0.5), cf * CFrame.new(0, height + 0.5, 0) * CFrame.Angles(0, 0.8, 0), color, M.Neon, deco())
end
local function column(m, cf, height, a, b, material, broken)
	part(m, "ColumnFoot", Vector3.new(4.4, 1.2, 4.4), cf * CFrame.new(0, 0.6, 0), b, material)
	disc(m, "Column", 3, height, cf * CFrame.new(0, 1.2 + height / 2, 0), a, material)
	if broken then
		part(m, "ColumnEdge", Vector3.new(2.2, 1.6, 2), cf * CFrame.new(0.3, 1.6 + height, 0) * CFrame.Angles(0.3, 0.5, 0.35), a, material, deco())
	else
		part(m, "ColumnTop", Vector3.new(4.4, 1.2, 4.4), cf * CFrame.new(0, 1.8 + height, 0), b, material)
	end
end

-- small toys that make the arenas colourful (never solid, never in the way)
local function toys(m)
	local function gem(cf, size, color) -- a bunch of crystals
		crystal(m, cf, size, color, true)
		crystal(m, cf * CFrame.new(size * 0.45, 0, 0.6) * CFrame.Angles(0, 1, 0), size * 0.55, color:Lerp(C(255, 255, 255), 0.25), true)
		crystal(m, cf * CFrame.new(-size * 0.42, 0, 0.4) * CFrame.Angles(0, 2, 0), size * 0.62, color, true)
	end
	local function mushroom(cf, size, color)
		disc(m, "Stem", size * 0.34, size, cf * CFrame.new(0, size / 2, 0), C(255, 244, 222), nil, deco())
		disc(m, "Cap", size * 1.25, size * 0.34, cf * CFrame.new(0, size * 1.05, 0), color, M.Neon, deco())
		disc(m, "Cap", size * 0.8, size * 0.3, cf * CFrame.new(0, size * 1.3, 0), color, M.Neon, deco())
	end
	local function barrel(cf, color)
		disc(m, "Barrel", 2.8, 3.6, cf * CFrame.new(0, 1.9, 0), color)
		for _, y in { 0.9, 2.9 } do
			disc(m, "BarrelRing", 3, 0.4, cf * CFrame.new(0, y, 0), C(66, 62, 88), nil, deco())
		end
	end
	return gem, mushroom, barrel
end
local function round(m, cf, size, color, material)
	return ball(m, "Ball", size, cf, color, material)
end
-- two eyes on the side that looks to the middle of the arena
local function eyes(m, cf, size, color)
	for _, x in { -0.2, 0.2 } do
		part(m, "Eye", Vector3.new(size * 0.13, size * 0.24, size * 0.1), cf * CFrame.new(x * size, size * 0.06, -size * 0.47), color or C(30, 22, 44), nil, deco())
	end
end
local function pumpkin(m, cf, size)
	for k = -1, 1 do
		round(m, cf * CFrame.new(k * size * 0.3, size * 0.42, 0), size * (0.94 - math.abs(k) * 0.12), C(255, 140, 36))
	end
	part(m, "Stem", Vector3.new(0.5, 0.9, 0.5), cf * CFrame.new(0, size * 0.98, 0) * CFrame.Angles(0, 0, 0.2), C(84, 190, 70), nil, deco())
	eyes(m, cf * CFrame.new(0, size * 0.46, 0), size, C(255, 236, 110))
	part(m, "Mouth", Vector3.new(size * 0.42, size * 0.1, 0.3), cf * CFrame.new(0, size * 0.26, -size * 0.44), C(255, 236, 110), M.Neon, deco())
end
local function ghost(m, cf, size)
	local white = C(246, 240, 255)
	round(m, cf * CFrame.new(0, size * 0.7, 0), size, white)
	disc(m, "Ghost", size, size * 0.6, cf * CFrame.new(0, size * 0.42, 0), white, nil, deco())
	eyes(m, cf * CFrame.new(0, size * 0.7, 0), size)
	for _, x in { -0.3, 0.3 } do
		part(m, "Cheek", Vector3.new(size * 0.14, size * 0.08, 0.2), cf * CFrame.new(x * size, size * 0.56, -size * 0.45), C(255, 150, 200), nil, deco())
	end
end
local function snowman(m, cf, scarf)
	local white = C(250, 252, 255)
	round(m, cf * CFrame.new(0, 1.5, 0), 3.4, white)
	round(m, cf * CFrame.new(0, 3.7, 0), 2.4, white)
	round(m, cf * CFrame.new(0, 5.2, 0), 1.8, white)
	disc(m, "Scarf", 1.9, 0.5, cf * CFrame.new(0, 4.5, 0), scarf, nil, deco())
	eyes(m, cf * CFrame.new(0, 5.3, 0), 1.8)
	part(m, "Nose", Vector3.new(0.3, 0.3, 1), cf * CFrame.new(0, 5.1, -1.2), C(255, 140, 36), nil, deco())
	disc(m, "Hat", 2, 0.3, cf * CFrame.new(0, 6, 0), C(40, 34, 62), nil, deco())
	disc(m, "Hat", 1.3, 1.2, cf * CFrame.new(0, 6.7, 0), C(40, 34, 62), nil, deco())
end
local function gift(m, cf, size, color, ribbon)
	part(m, "Gift", Vector3.one * size, cf * CFrame.new(0, size / 2, 0), color, nil, deco())
	part(m, "Ribbon", Vector3.new(size * 0.24, size + 0.1, size + 0.1), cf * CFrame.new(0, size / 2, 0), ribbon, nil, deco())
	part(m, "Ribbon", Vector3.new(size + 0.1, size + 0.1, size * 0.24), cf * CFrame.new(0, size / 2, 0), ribbon, nil, deco())
	for _, s in { -1, 1 } do
		part(m, "Bow", Vector3.new(size * 0.45, size * 0.24, size * 0.24), cf * CFrame.new(s * size * 0.2, size * 1.1, 0) * CFrame.Angles(0, 0, s * 0.5), ribbon, nil, deco())
	end
end
-- striped pole with a big round sweet on top
local function lollipop(m, cf, height, a, b)
	for k = 0, 5 do
		disc(m, "Stick", 0.7, height / 6, cf * CFrame.new(0, height / 6 * (k + 0.5), 0), if k % 2 == 0 then C(255, 255, 255) else a, nil, deco())
	end
	for k, size in { 4.4, 3, 1.6 } do
		disc(m, "Sweet", size, 0.8 + k * 0.15, cf * CFrame.new(0, height + 1.8, 0) * CFrame.Angles(math.rad(90), 0, 0), if k % 2 == 1 then a else b, nil, deco())
	end
end
local function strawberry(m, cf, size)
	local red = C(255, 62, 92)
	round(m, cf * CFrame.new(0, size * 0.62, 0), size, red)
	round(m, cf * CFrame.new(0, size * 0.34, 0), size * 0.7, red)
	for k = 0, 4 do
		part(m, "Leaf", Vector3.new(size * 0.22, size * 0.1, size * 0.55), cf * CFrame.new(0, size * 1.1, 0) * CFrame.Angles(0, k * math.pi * 0.4, 0) * CFrame.new(0, 0, size * 0.24) * CFrame.Angles(0.35, 0, 0), C(84, 200, 74), nil, deco())
		part(m, "Seed", Vector3.new(0.16, 0.26, 0.16), cf * CFrame.new((k - 2) * size * 0.16, size * (0.5 + k % 2 * 0.24), -size * 0.48), C(255, 230, 120), nil, deco())
	end
end
local function flowerbox(m, cf, length)
	part(m, "FlowerBox", Vector3.new(length, 1.2, 1.8), cf * CFrame.new(0, 0.7, 0), C(255, 255, 255), nil, deco())
	local colors = { C(255, 110, 170), C(255, 214, 70), C(120, 190, 255), C(190, 120, 255) }
	for k = 0, math.floor(length / 1.4) - 1 do
		local flower = cf * CFrame.new(-length / 2 + 0.9 + k * 1.4, 1.3, 0)
		part(m, "Green", Vector3.new(0.24, 1, 0.24), flower * CFrame.new(0, 0.4, 0), C(70, 180, 60), nil, deco())
		disc(m, "Flower", 1.2, 0.3, flower * CFrame.new(0, 1, 0) * CFrame.Angles(-0.7, 0, 0), colors[k % 4 + 1], nil, deco())
		disc(m, "FlowerMiddle", 0.5, 0.4, flower * CFrame.new(0, 1.02, -0.02) * CFrame.Angles(-0.7, 0, 0), C(255, 250, 220), nil, deco())
	end
end
local function picket(m, cf, length)
	for _, y in { 1, 2.2 } do
		part(m, "Picket", Vector3.new(length, 0.35, 0.3), cf * CFrame.new(0, y, 0), C(255, 255, 255), nil, deco())
	end
	for k = 0, math.floor(length / 1.8) - 1 do
		part(m, "Picket", Vector3.new(0.8, 3.1, 0.4), cf * CFrame.new(-length / 2 + 0.9 + k * 1.8, 1.7, -0.2), C(255, 255, 255), nil, deco())
	end
end
local RAINBOW = { C(255, 84, 92), C(255, 160, 50), C(255, 224, 70), C(92, 220, 90), C(70, 180, 255), C(170, 100, 255) }
local function rainbow(m, cf, radius)
	for band, color in RAINBOW do
		local r = radius - band * 1.1
		for k = 0, 8 do
			local a = math.rad(10 + k * 20)
			part(m, "Rainbow", Vector3.new(r * 0.4, 1.15, 1.6 + k % 2 * 0.1), cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, 0) * CFrame.Angles(0, 0, a + math.pi / 2), color, nil, deco())
		end
	end
	for _, x in { -1, 1 } do
		for k = 0, 2 do
			round(m, cf * CFrame.new(x * (radius - 4) + (k - 1) * 3.2, if k == 1 then 1.4 else 0, -1), if k == 1 then 6 else 4.6, C(255, 255, 255))
		end
	end
end
local function planet(m, cf, size, color, ring)
	round(m, cf, size, color)
	round(m, cf * CFrame.new(size * 0.1, size * 0.1, -size * 0.06), size * 0.95, color:Lerp(C(255, 255, 255), 0.22))
	disc(m, "PlanetRing", size * 1.75, 0.5, cf * CFrame.Angles(0.4, 0, 0.35), ring, M.Neon, deco({ Transparency = 0.25 }))
end

local THEMES = {}

-- D: crypt with purple crystals, candles, sarcophagi, torn crown banners and a throne
function THEMES.Crypt(m, origin)
	local gem, mushroom = toys(m)
	local purple, bone = C(190, 90, 255), C(255, 250, 236)
	part(m, "Under", Vector3.new(150, 6, 150), origin * CFrame.new(0, -3.3, 0), C(84, 58, 150), M.SmoothPlastic)
	local R = shell(m, origin, {
		Stripe = C(255, 150, 226), Stripe2 = C(214, 190, 255), Floor = C(150, 112, 226), Inner = C(178, 140, 246), Seal = C(112, 226, 214), Wall = C(118, 88, 206), Wall2 = C(104, 76, 188), WallMaterial = M.SmoothPlastic, Uneven = 1.2, Arch = C(140, 106, 224), Arch2 = C(255, 130, 214), Glow = purple,
		Segment = function(i, cf)
			if i % 8 == 0 and i ~= 0 then
				pumpkin(m, cf * CFrame.new(-1.4, 0.3, -4) * CFrame.Angles(0, 0.3, 0), 3.2)
				pumpkin(m, cf * CFrame.new(2, 0.3, -4.4) * CFrame.Angles(0, -0.3, 0), 2)
			elseif i % 8 == 4 then
				ghost(m, cf * CFrame.new(0, 2.6, -4), 3)
				mushroom(cf * CFrame.new(3, 0.3, -3.8), 2, C(120, 255, 160))
			end
			part(m, "Cave", Vector3.new(12, 20 + i % 3 * 3, 7), cf * CFrame.new(0, 10, 7), if i % 2 == 0 then C(92, 64, 170) else C(80, 54, 152), M.SmoothPlastic, { CanCollide = false })
			if i % 4 == 1 then
				gem(cf * CFrame.new(0, 0.3, -3.6), 5.5 + i % 3, if i % 8 == 1 then C(255, 90, 200) else C(90, 226, 255))
			elseif i % 4 == 3 then
				for k = -1, 1 do
					torch(m, cf * CFrame.new(k * 1.3, 0.4, -3.2 - math.abs(k) * 0.4), C(255, 190, 110), 1.6 + (k + 2) * 0.6)
				end
			elseif i % 4 == 2 and i ~= 14 then -- banner with a broken crown
				part(m, "Banner", Vector3.new(4.4, 8, 0.3), cf * CFrame.new(0, 11, 2.9), C(255, 96, 190), M.SmoothPlastic, deco())
				for k = -1, 1 do
					part(m, "Crown", Vector3.new(0.7, 1.6 - math.abs(k) * 0.3, 0.3), cf * CFrame.new(k * 0.9, 12, 2.6) * CFrame.Angles(0, 0, math.rad(k * 12)), GOLD, M.SmoothPlastic, deco())
				end
				part(m, "Crown", Vector3.new(2.8, 0.6, 0.3), cf * CFrame.new(0, 11, 2.6), GOLD, M.SmoothPlastic, deco())
				local glow = part(m, "Lantern", Vector3.new(0.9, 1.2, 0.9), cf * CFrame.new(0, 8, -2.6), C(190, 120, 255), M.Neon, deco())
				light(glow, C(180, 120, 255), 32, 1.5)
			end
		end,
	})
	for i = 1, 6 do -- sarcophagi on the edge
		local cf = origin * CFrame.Angles(0, math.rad(i * 60 + 24), 0) * CFrame.new(0, 0, R - 4.5)
		part(m, "Sarcophagus", Vector3.new(8, 2.4, 3.6), cf * CFrame.new(0, 1.4, 0), C(206, 196, 240), M.SmoothPlastic)
		part(m, "Lid", Vector3.new(8.4, 0.7, 4), cf * CFrame.new(if i % 2 == 0 then 0.9 else 0, 2.9, 0) * CFrame.Angles(0, if i % 2 == 0 then 0.14 else 0, 0), C(232, 224, 255), M.SmoothPlastic)
		part(m, "Mark", Vector3.new(3, 0.2, 0.7), cf * CFrame.new(0, 3.3, 0), purple, M.Neon, deco())
	end
	local throne = origin * CFrame.new(0, 0, -R + 6)
	part(m, "ThroneStep", Vector3.new(12, 1, 7), throne * CFrame.new(0, 0.7, 0), C(255, 130, 214), M.SmoothPlastic)
	part(m, "ThroneSeat", Vector3.new(5, 2.4, 3.6), throne * CFrame.new(0, 2.3, -0.5), C(112, 80, 206), M.SmoothPlastic)
	part(m, "ThroneBack", Vector3.new(5, 9, 1), throne * CFrame.new(0, 6, -2), C(112, 80, 206), M.SmoothPlastic)
	for _, x in { -2, 0, 2 } do
		part(m, "ThroneSpike", Vector3.new(0.9, 3 - math.abs(x) * 0.5, 0.9), throne * CFrame.new(x, 11.4, -2) * CFrame.Angles(0, math.rad(45), math.rad(-x * 5)), GOLD, M.SmoothPlastic, deco())
	end
	part(m, "ThroneGem", Vector3.new(1.4, 1.4, 0.5), throne * CFrame.new(0, 8.6, -1.5) * CFrame.Angles(0, 0, math.rad(45)), purple, M.Neon, deco())
	for i = 1, 9 do
		part(m, "Bone", Vector3.new(0.4, 0.4, 1.8), origin * CFrame.Angles(0, i * 2.4, 0) * CFrame.new(0, 0.6, 30 + i % 4 * 2) * CFrame.Angles(0, i, 0), bone, nil, deco())
	end
end

-- C: frozen temple with blue arches, icicles, cyan crystals, snow rim and an altar
function THEMES.Ice(m, origin)
	local gem = toys(m)
	local cyan, snow, ice = C(90, 225, 255), C(240, 248, 255), C(160, 210, 245)
	part(m, "Under", Vector3.new(160, 6, 160), origin * CFrame.new(0, -3.3, 0), snow, M.SmoothPlastic)
	local R = shell(m, origin, {
		Stripe = C(255, 255, 255), Stripe2 = C(150, 226, 255), Floor = C(132, 208, 255), Inner = C(178, 232, 255), Seal = C(70, 178, 255), FloorMaterial = M.SmoothPlastic, SealMaterial = M.SmoothPlastic, Wall = C(84, 158, 252), Wall2 = C(72, 142, 238), Arch = C(110, 190, 255), Arch2 = C(255, 255, 255), Glow = cyan,
		Segment = function(i, cf)
			if i % 8 == 1 then
				snowman(m, cf * CFrame.new(-1, 0.3, -4.2), if i % 16 == 1 then C(255, 62, 84) else C(72, 208, 92))
				gift(m, cf * CFrame.new(2.6, 0.3, -4.4) * CFrame.Angles(0, 0.4, 0), 1.9, C(255, 84, 120), C(255, 232, 110))
			elseif i % 8 == 5 then
				lollipop(m, cf * CFrame.new(-2, 0.3, -3.8), 5, C(255, 62, 84), C(255, 255, 255))
				gift(m, cf * CFrame.new(1.4, 0.3, -4.2), 2.6, C(150, 90, 255), C(120, 240, 255))
				gift(m, cf * CFrame.new(3.8, 0.3, -4.2) * CFrame.Angles(0, 0.5, 0), 1.6, C(72, 208, 92), C(255, 255, 255))
			elseif i % 4 == 3 then
				for k = 0, 2 do -- snowy fir tree
					disc(m, "Fir", 5.4 - k * 1.5, 1.5, cf * CFrame.new(0, 2.2 + k * 1.7, -3.9), C(40, 178, 130), nil, deco())
					disc(m, "FirSnow", 4.6 - k * 1.5, 0.4, cf * CFrame.new(0, 3.1 + k * 1.7, -3.9), snow, nil, deco())
				end
				disc(m, "Trunk", 1, 1.6, cf * CFrame.new(0, 0.9, -3.9), WOOD, nil, deco())
				part(m, "Star", Vector3.one * 1, cf * CFrame.new(0, 7.6, -3.9) * CFrame.Angles(0.8, 0.8, 0), C(255, 224, 80), M.Neon, deco())
			end
			part(m, "SnowTop", Vector3.new(11.2, 1.1, 5), cf * CFrame.new(0, 7.6 + (i * 5 % 4) * 1.2, 0), snow, M.SmoothPlastic, deco())
			part(m, "SnowRim", Vector3.new(11, 1.2, 4), cf * CFrame.new(0, 0.5, -3) * CFrame.Angles(0.18, 0, 0), snow, M.SmoothPlastic, deco())
			part(m, "Peak", Vector3.new(13, 24 + i % 3 * 6, 9), cf * CFrame.new(0, 9, 12) * CFrame.Angles(0.1, 0, i % 2 * 0.06), if i % 2 == 0 then C(150, 214, 255) else C(190, 232, 255), M.SmoothPlastic, { CanCollide = false })
			if i % 4 == 0 then
				gem(cf * CFrame.new(1, 0.3, -4), 6.5, if i % 8 == 0 then cyan else C(255, 130, 220))
			elseif i % 4 == 2 and i ~= 14 then -- temple arch with icicles
				for _, x in { -4, 4 } do
					part(m, "Pillar", Vector3.new(1.8, 15, 1.8), cf * CFrame.new(x, 7.5, -2.6), ice, M.SmoothPlastic, { CastShadow = true })
				end
				part(m, "Beam", Vector3.new(11, 2, 2.2), cf * CFrame.new(0, 15.6, -2.6), C(64, 128, 236), M.SmoothPlastic, deco({ CastShadow = true }))
				for k = -2, 2 do
					local h = 1.6 + (k * 3 + i) % 4 * 0.7
					part(m, "Icicle", Vector3.new(0.6, h, 0.6), cf * CFrame.new(k * 1.5, 14.6 - h / 2, -2.6) * CFrame.Angles(0, math.rad(45), 0), C(206, 238, 255), M.SmoothPlastic, deco({ Transparency = 0.15 }))
				end
				local lamp = part(m, "Lamp", Vector3.new(1.2, 1.2, 1.2), cf * CFrame.new(0, 10.4, -2.6) * CFrame.Angles(0.8, 0.8, 0), cyan, M.Neon, deco())
				light(lamp, cyan, 34, 1.3)
			end
		end,
	})
	local altar = origin * CFrame.new(0, 0, -R + 6)
	part(m, "AltarStep", Vector3.new(13, 1, 8), altar * CFrame.new(0, 0.7, 0), C(64, 128, 236), M.SmoothPlastic)
	part(m, "Altar", Vector3.new(8, 2.6, 3.4), altar * CFrame.new(0, 2.4, 0), C(150, 220, 255), M.SmoothPlastic)
	crystal(m, altar * CFrame.new(0, 3.7, 0), 6, cyan, true)
	for i = 1, 8 do -- snow piles
		disc(m, "SnowPile", 5 + i % 3 * 2, 0.6, origin * CFrame.Angles(0, i * 0.8, 0) * CFrame.new(0, 0.3, 32 + i % 3 * 3), snow, M.SmoothPlastic, deco())
	end
end

-- B: volcano cave, lava behind low barriers, red crystals and a dragon arch
function THEMES.Fire(m, origin)
	local gem, mushroom, barrel = toys(m)
	local lava, black = C(255, 124, 30), C(150, 56, 84)
	disc(m, "Lava", 190, 1, origin * CFrame.new(0, -3, 0), lava, M.Neon, { CanCollide = false })
	disc(m, "Under", 96, 8, origin * CFrame.new(0, -4.5, 0), C(96, 40, 70), M.SmoothPlastic)
	local R = shell(m, origin, {
		Stripe = C(255, 190, 56), Stripe2 = C(255, 120, 60), Floor = C(124, 66, 104), Inner = C(150, 82, 120), Seal = C(255, 184, 62), SealMaterial = M.SmoothPlastic, FloorMaterial = M.SmoothPlastic, WallHeight = 3.4, Uneven = 0.5, WallDepth = 2.6, Wall = black, Wall2 = C(130, 46, 74), WallMaterial = M.SmoothPlastic, Arch = C(178, 62, 84), Arch2 = C(255, 150, 50), ArchMaterial = M.SmoothPlastic, Glow = lava,
		Segment = function(i, cf)
			if i % 4 == 1 then
				mushroom(cf * CFrame.new(-1.6, 0.3, -3.4), 2.6, C(255, 176, 50))
				mushroom(cf * CFrame.new(1, 0.3, -3.8), 1.6, C(255, 90, 150))
			elseif i % 8 == 3 then -- nest with dragon eggs
				disc(m, "Nest", 5, 0.9, cf * CFrame.new(0, 0.7, -4), WOOD, nil, deco())
				for k, color in { C(90, 226, 255), C(190, 110, 255), C(255, 214, 70) } do
					local egg = cf * CFrame.new(k * 1.4 - 2.8, 1.9, -4 + k % 2 * 0.6)
					round(m, egg, 1.9, color)
					round(m, egg * CFrame.new(0, 0.6, 0), 1.4, color:Lerp(C(255, 255, 255), 0.3))
				end
			elseif i % 8 == 7 then
				barrel(cf * CFrame.new(-1.6, 0.3, -4), C(255, 150, 50))
				barrel(cf * CFrame.new(1.6, 0.3, -4), C(120, 70, 210))
			end
			round(m, cf * CFrame.new(i % 5 * 2, -2.4, 16 + i % 4 * 5), 3 + i % 3, C(255, 214, 70), M.Neon) -- lava bubbles
			part(m, "Cave", Vector3.new(20, 46 + i % 4 * 6, 10), cf * CFrame.new(0, 14, 44) * CFrame.Angles(0.08, 0, 0), if i % 2 == 0 then C(170, 66, 84) else C(146, 54, 78), M.SmoothPlastic, { CanCollide = false })
			part(m, "Crack", Vector3.new(0.5, 0.2, 5 + i % 3 * 2), cf * CFrame.new(0, 0.5, -7 - i % 4 * 2) * CFrame.Angles(0, i * 1.3, 0), lava, M.Neon, deco())
			if i % 4 == 0 then
				gem(cf * CFrame.new(0, 0.3, -3.4), 6, if i % 8 == 0 then C(255, 70, 110) else C(255, 206, 60))
			elseif i % 4 == 2 then
				part(m, "Rock", Vector3.new(7, 9 + i % 3 * 4, 6), cf * CFrame.new(3, 0, 16) * CFrame.Angles(0.2, i, 0.15), black, M.SmoothPlastic, { CanCollide = false })
				local brazier = part(m, "Brazier", Vector3.new(2.4, 1, 2.4), cf * CFrame.new(0, 3.8, -0.2), C(255, 196, 64), M.SmoothPlastic, deco())
				local fire = part(m, "Fire", Vector3.new(1.4, 1.8, 1.4), cf * CFrame.new(0, 5, -0.2) * CFrame.Angles(0, 0.8, 0), lava, M.Neon, deco())
				light(fire, C(255, 130, 60), 34, 1.7)
				brazier.Parent = m
			end
		end,
	})
	local top = origin * CFrame.new(0, 21, -R + 1) -- dragon horns, eyes and teeth on the big arch
	for _, s in { -1, 1 } do
		part(m, "Horn", Vector3.new(2.6, 8, 2.6), top * CFrame.new(s * 11, 5, 0) * CFrame.Angles(0, 0, math.rad(-s * 28)), C(255, 168, 60), M.SmoothPlastic, deco({ CastShadow = true }))
		part(m, "HornTip", Vector3.new(1.5, 6, 1.5), top * CFrame.new(s * 14, 10.6, 0) * CFrame.Angles(0, 0, math.rad(-s * 12)), C(255, 226, 120), M.SmoothPlastic, deco())
		part(m, "Eye", Vector3.new(3, 1.2, 1), top * CFrame.new(s * 5.4, 0.4, 2.6) * CFrame.Angles(0, 0, math.rad(s * 18)), C(255, 200, 60), M.Neon, deco())
		for k = 1, 3 do
			part(m, "Tooth", Vector3.new(1, 2.4, 1), top * CFrame.new(s * k * 2.1, -4.4, 1.4) * CFrame.Angles(0, math.rad(45), 0), C(236, 222, 196), M.SmoothPlastic, deco())
		end
	end
end

-- A: floating marble arena above the clouds with a sun mosaic and broken columns
function THEMES.Celestial(m, origin)
	local marble, gold, sun = C(255, 250, 240), C(240, 190, 80), C(255, 214, 90)
	disc(m, "Under", 92, 5, origin * CFrame.new(0, -2.9, 0), C(255, 196, 226), M.SmoothPlastic)
	disc(m, "Under", 70, 8, origin * CFrame.new(0, -8.5, 0), C(196, 176, 255), M.SmoothPlastic)
	disc(m, "Under", 40, 9, origin * CFrame.new(0, -16, 0), C(150, 206, 255), M.SmoothPlastic)
	disc(m, "GoldRim", 93, 0.9, origin * CFrame.new(0, -0.2, 0), gold, M.SmoothPlastic)
	local R = shell(m, origin, {
		Stripe = C(255, 214, 90), Stripe2 = C(255, 255, 255), Floor = C(255, 190, 222), Inner = C(186, 228, 255), Seal = sun, SealMaterial = M.SmoothPlastic, FloorMaterial = M.SmoothPlastic, WallHeight = 2.2, Uneven = 0, WallDepth = 1.6, Wall = C(255, 176, 214), Wall2 = C(170, 206, 255), WallMaterial = M.SmoothPlastic, Arch = marble, Arch2 = gold, ArchMaterial = M.SmoothPlastic, Glow = sun,
		Segment = function(i, cf)
			if i % 4 == 1 then
				lollipop(m, cf * CFrame.new(0, 0.3, -3), 5 + i % 3, RAINBOW[i % 6 + 1], C(255, 255, 255))
			elseif i % 4 == 3 then
				for k = -1, 1 do -- little cloud with a face
					round(m, cf * CFrame.new(k * 1.7, 1.6 + (1 - math.abs(k)) * 0.5, -3.4), 2.6 - math.abs(k) * 0.5, C(255, 255, 255))
				end
				eyes(m, cf * CFrame.new(0, 2, -3.4), 2.7)
			end
			part(m, "GoldTrim", Vector3.new(11.2, 0.4, 2), cf * CFrame.new(0, 2.4, 0), gold, M.SmoothPlastic, deco())
			if i % 4 == 2 and i ~= 14 then
				column(m, cf * CFrame.new(0, 0, -3.4), 8 + i * 7 % 9, marble, gold, M.SmoothPlastic, i % 8 == 2)
			elseif i % 4 == 0 then
				part(m, "Star", Vector3.new(1.8, 1.8, 1.8), cf * CFrame.new(0, 6, 0) * CFrame.Angles(0.8, 0.8, 0), sun, M.Neon, deco())
			end
			local puff = cf * CFrame.new(i % 3 * 6, -14 - i % 4 * 4, 18 + i % 5 * 9)
			part(m, "Cloud", Vector3.new(34, 11, 22), puff, C(255, 255, 255), M.SmoothPlastic, deco({ Shape = Enum.PartType.Ball, Size = Vector3.new(20, 20, 20) + Vector3.one * (i % 4 * 4), Transparency = 0.08 }))
		end,
	})
	for i = 0, 15 do -- sun rays in the floor
		part(m, "Ray", Vector3.new(if i % 2 == 0 then 2.2 else 1.2, 0.2, if i % 2 == 0 then 13 else 9), origin * CFrame.Angles(0, i * math.pi / 8, 0) * CFrame.new(0, 0.48, if i % 2 == 0 then 14 else 12), gold, M.SmoothPlastic, deco())
	end
	for i = 1, 5 do -- floating pieces of the temple
		local cf = origin * CFrame.Angles(0, i * 1.25 + 0.4, 0) * CFrame.new(0, 12 + i * 3, R + 22)
		part(m, "Ruin", Vector3.new(10, 2, 6), cf * CFrame.Angles(0.1, i, 0.15), marble, M.SmoothPlastic, deco())
		disc(m, "Ruin", 2.6, 7, cf * CFrame.new(1, 4, 0) * CFrame.Angles(0.1, i, 0.15), marble, M.SmoothPlastic, deco())
	end
	disc(m, "Sun", 40, 1, origin * CFrame.new(0, 46, -130) * CFrame.Angles(math.rad(90), 0, 0), C(255, 240, 180), M.Neon, deco())
	for i = 0, 2 do -- rainbows around the island
		rainbow(m, origin * CFrame.Angles(0, math.pi + i * math.pi * 2 / 3, 0) * CFrame.new(0, -6, R + 34), 34)
	end
end

-- S: floating obsidian fortress in space, broken gothic arches and a black hole behind
function THEMES.Void(m, origin)
	local gem, mushroom = toys(m)
	local violet, black = C(214, 96, 255), C(74, 50, 180)
	disc(m, "Under", 94, 7, origin * CFrame.new(0, -3.9, 0), C(66, 44, 160), M.SmoothPlastic)
	disc(m, "Under", 66, 12, origin * CFrame.new(0, -13, 0), C(92, 54, 190), M.SmoothPlastic)
	disc(m, "Under", 34, 14, origin * CFrame.new(0, -25, 0), C(150, 70, 220), M.SmoothPlastic)
	local R = shell(m, origin, {
		Stripe = C(255, 110, 226), Stripe2 = C(90, 230, 255), Floor = C(84, 60, 196), Inner = C(108, 80, 230), Seal = C(80, 214, 255), SealMaterial = M.SmoothPlastic, WallHeight = 2.6, Uneven = 0.5, WallDepth = 2, Wall = black, Wall2 = C(88, 60, 202), Arch = C(104, 72, 226), Arch2 = C(255, 100, 220), Glow = violet,
		Segment = function(i, cf)
			if i % 4 == 1 then
				gem(cf * CFrame.new(0, 0.3, -3.2), 5 + i % 3, RAINBOW[i % 6 + 1])
			elseif i % 4 == 3 then
				mushroom(cf * CFrame.new(-1.4, 0.3, -3.2), 2.6, C(90, 240, 255))
				mushroom(cf * CFrame.new(1.2, 0.3, -3.6), 1.7, C(255, 110, 226))
			end
			part(m, "Rune", Vector3.new(4, 0.3, 0.5), cf * CFrame.new(0, 1.6, -1.1), violet, M.Neon, deco())
			if i % 4 == 2 and i ~= 14 then -- broken gothic arch
				for _, x in { -4.4, 4.4 } do
					local h = if x > 0 and i % 8 == 2 then 9 else 17
					part(m, "Pillar", Vector3.new(1.8, h, 1.8), cf * CFrame.new(x, h / 2, 1.4), C(112, 80, 232), M.SmoothPlastic, { CastShadow = true })
					if h > 10 then
						part(m, "Pointed", Vector3.new(1.6, 8, 1.6), cf * CFrame.new(x * 0.52, 19.6, 1.4) * CFrame.Angles(0, 0, math.rad(if x > 0 then 42 else -42)), C(255, 120, 226), M.SmoothPlastic, deco())
					end
				end
				local lamp = part(m, "VoidFlame", Vector3.new(1.3, 2, 1.3), cf * CFrame.new(0, 5, -1.6) * CFrame.Angles(0, 0.8, 0), violet, M.Neon, deco())
				light(lamp, violet, 34, 1.7)
			elseif i % 4 == 0 then
				part(m, "FloatCrystal", Vector3.new(2.4, 7, 2.4), cf * CFrame.new(0, 11 + i % 3 * 3, 8) * CFrame.Angles(0.3, i, 0.25), violet, M.Neon, deco())
				part(m, "FloatRock", Vector3.new(7, 5, 6), cf * CFrame.new(3, 2 + i % 5 * 4, 24) * CFrame.Angles(i, i * 0.7, 0.4), C(120, 84, 220), M.SmoothPlastic, deco())
			end
		end,
	})
	local hole = origin * CFrame.new(0, 52, -150)
	part(m, "BlackHole", Vector3.new(56, 56, 56), hole, C(4, 2, 8), M.SmoothPlastic, deco({ Shape = Enum.PartType.Ball }))
	disc(m, "Halo", 92, 0.6, hole * CFrame.Angles(math.rad(72), 0, math.rad(14)), violet, M.Neon, deco({ Transparency = 0.35 }))
	disc(m, "Halo", 74, 0.8, hole * CFrame.Angles(math.rad(72), 0, math.rad(14)), C(255, 190, 255), M.Neon, deco({ Transparency = 0.25 }))
	for i = 1, 40 do -- stars
		local a, b = i * 2.4, (i * 7 % 40) / 40 * 1.3 - 0.15
		part(m, "StarDot", Vector3.one * (0.8 + i % 3 * 0.4), origin * CFrame.Angles(0, a, 0) * CFrame.Angles(b, 0, 0) * CFrame.new(0, 0, -170), RAINBOW[i % 6 + 1]:Lerp(C(255, 255, 255), 0.45), M.Neon, deco())
	end
	local seat = origin * CFrame.new(0, 0, -R + 6)
	part(m, "Dais", Vector3.new(14, 1, 7), seat * CFrame.new(0, 0.7, 0), black, M.SmoothPlastic)
	for i, def in { { 24, C(255, 150, 70), C(255, 226, 120) }, { 17, C(80, 210, 255), C(255, 255, 255) }, { 30, C(255, 100, 170), C(140, 240, 255) }, { 14, C(120, 230, 110), C(255, 214, 90) } } do
		planet(m, origin * CFrame.Angles(0, i * 1.5 + 2.2, 0) * CFrame.new(0, 22 + i % 2 * 16, 104), def[1], def[2], def[3])
	end
end

-- World boss: a big crystal crater
function THEMES.World(m, origin)
	local gem = toys(m)
	local cyan, violet = C(90, 220, 230), C(150, 120, 240)
	part(m, "Under", Vector3.new(200, 6, 200), origin * CFrame.new(0, -3.3, 0), C(84, 180, 62), M.SmoothPlastic)
	shell(m, origin, {
		Stripe = C(255, 150, 206), Stripe2 = C(255, 255, 255), R = 58, Segments = 34, Floor = C(98, 208, 70), Inner = C(128, 228, 92), Seal = C(90, 214, 246), SealMaterial = M.SmoothPlastic, Wall = C(196, 124, 78), Wall2 = C(178, 108, 68), Arch = C(255, 255, 255), Arch2 = C(255, 130, 190), Glow = cyan,
		Segment = function(i, cf)
			if i % 3 == 1 then
				picket(m, cf * CFrame.new(0, 0.3, -4.6), 9)
				flowerbox(m, cf * CFrame.new(0, 0.3, -3.4), 7)
			elseif i % 6 == 2 then
				strawberry(m, cf * CFrame.new(-1.6, 0.3, -4), 2.8)
				strawberry(m, cf * CFrame.new(1.8, 0.3, -4.4), 2)
			elseif i % 6 == 5 then
				lollipop(m, cf * CFrame.new(0, 0.3, -4), 6, C(255, 110, 180), C(255, 255, 255))
			end
			round(m, cf * CFrame.new(i % 3 * 3 - 3, 15 + i % 5 * 2, -3 - i % 4), 1.8, if i % 2 == 0 then C(255, 150, 210) else C(255, 255, 255)) -- floating sweets
			part(m, "Cliff", Vector3.new(14, 20 + i % 4 * 5, 9), cf * CFrame.new(0, 8, 11) * CFrame.Angles(0.08, 0, 0), if i % 2 == 0 then C(164, 100, 66) else C(148, 88, 60), M.SmoothPlastic, { CanCollide = false })
			if i % 3 == 0 then
				gem(cf * CFrame.new(0, 0.3, -4), 6 + i % 4, if i % 2 == 0 then cyan else violet)
			elseif i % 6 == 1 then
				crystal(m, cf * CFrame.new(0, 12, 6), 14, if i % 4 == 1 then violet else cyan, true)
			elseif i % 6 == 4 then
				local lamp = part(m, "Lamp", Vector3.new(1.4, 1.8, 1.4), cf * CFrame.new(0, 9.4, -1) * CFrame.Angles(0, 0.8, 0), cyan, M.Neon, deco())
				light(lamp, cyan, 40, 1.4)
			end
		end,
	})
end

-- E: The Forgotten Mine. Round, open, low stone walls; players enter at +Z, boss arch at -Z.
function THEMES.Mine(m, origin)
	local green, orange = C(50, 240, 110), C(232, 158, 88)
	part(m, "Under", Vector3.new(150, 6, 150), origin * CFrame.new(0, -3.3, 0), C(150, 92, 66), M.SmoothPlastic)
	local gem, mushroom, barrel = toys(m)
	local R = shell(m, origin, {
		Stripe = C(255, 176, 212), Stripe2 = C(255, 244, 224), Floor = C(236, 184, 124), Inner = C(250, 208, 148), Seal = C(92, 214, 128), FloorMaterial = M.SmoothPlastic, SealMaterial = M.SmoothPlastic, WallMaterial = M.SmoothPlastic, ArchMaterial = M.SmoothPlastic,
		Wall = C(214, 138, 84), Wall2 = C(196, 120, 72), Uneven = 1.4, Arch = C(206, 128, 66), Arch2 = C(150, 88, 48), Glow = green,
		Segment = function(i, cf)
			-- the cave behind: two layers of big rounded rocks
			part(m, "Cave", Vector3.new(14, 22 + i % 3 * 5, 8), cf * CFrame.new(0, 9, 11) * CFrame.Angles(0.06, 0, 0), if i % 2 == 0 then C(168, 102, 72) else C(154, 92, 68), nil, { CanCollide = false })
			part(m, "Cave", Vector3.new(16, 40, 6), cf * CFrame.new(0, 16, 20) * CFrame.Angles(0.1, 0, 0), C(128, 76, 66), nil, { CanCollide = false })
			part(m, "WallTop", Vector3.new(11, 0.9, 4.8), cf * CFrame.new(0, 7.2 + (i * 5 % 4) * 1.4, 0), orange, nil, deco())
			for k = 1, 2 do -- shiny ore in the wall
				local ore = if (i + k) % 3 == 0 then C(90, 210, 255) elseif (i + k) % 3 == 1 then GOLD else green
				part(m, "Ore", Vector3.new(1, 1, 0.6), cf * CFrame.new(k * 5 - 7.5 + i % 3 * 0.7, 2.2 + (i * 3 + k * 2) % 4, -2) * CFrame.Angles(0, 0, 0.8 + i), ore, M.Neon, deco())
			end
			if i % 4 == 2 and i ~= 14 then -- mine entrance with a lantern
				part(m, "Tunnel", Vector3.new(7.6, 9.6, 0.5), cf * CFrame.new(0, 4.8, -2), C(54, 32, 40), nil, deco())
				for _, x in { -4.2, 4.2 } do
					part(m, "Beam", Vector3.new(1.5, 11, 1.5), cf * CFrame.new(x, 5.5, -2.8), WOOD, nil, deco({ CastShadow = true }))
				end
				part(m, "Beam", Vector3.new(11.6, 1.7, 1.8), cf * CFrame.new(0, 11.2, -2.8), C(222, 148, 76), nil, deco({ CastShadow = true }))
				local lamp = part(m, "Lamp", Vector3.new(1.5, 1.9, 1.5), cf * CFrame.new(0, 9.2, -3.4), C(255, 214, 90), M.Neon, deco())
				part(m, "LampTop", Vector3.new(2, 0.4, 2), cf * CFrame.new(0, 10.3, -3.4), C(66, 62, 88), nil, deco())
				light(lamp, C(255, 200, 120), 34, 1.6)
			elseif i % 4 == 0 and i ~= 0 then
				gem(cf * CFrame.new(1, 0.3, -3.8), 6 + i % 3, if i % 8 == 0 then C(70, 200, 255) else green)
			elseif i % 4 == 1 then
				mushroom(cf * CFrame.new(-3, 0.4, -3.4), 2.6, C(255, 96, 170))
				mushroom(cf * CFrame.new(-0.8, 0.4, -3.9), 1.6, C(90, 220, 255))
			elseif i % 8 == 3 then
				barrel(cf * CFrame.new(-2, 0.3, -4), WOOD)
				barrel(cf * CFrame.new(1.2, 0.3, -4.4), C(244, 62, 74))
			end
			if i % 2 == 0 then -- stalactites
				local h = 7 + i % 3 * 3
				part(m, "Stalactite", Vector3.new(2.6, h, 2.6), cf * CFrame.new(0, 24 - h / 2, 4) * CFrame.Angles(0, 0.8, 0), C(188, 116, 78), nil, deco())
				part(m, "Stalactite", Vector3.new(1.4, h, 1.4), cf * CFrame.new(0, 21.4 - h / 2, 4) * CFrame.Angles(0, 0.8, 0), C(214, 138, 84), nil, deco())
			end
		end,
	})
	for i = 0, 11 do -- stepping stones around the middle
		disc(m, "Stone", 4.4 + i % 3 * 0.8, 0.8, origin * CFrame.Angles(0, i * math.pi / 6, 0) * CFrame.new(0, 0.08, 27 + i % 2 * 4), C(255, 226, 176), nil, deco())
	end
	-- rails and mine carts full of gems on the edge
	for _, s in { -1, 1 } do
		for i = -5, 5 do
			local cf = origin * CFrame.Angles(0, s * math.rad(90 + i * 3.4), 0)
			part(m, "Sleeper", Vector3.new(5, 0.3, 1.1) --[[across]], cf * CFrame.new(0, 0.5, R - 5) * CFrame.Angles(0, math.rad(90), 0), DARKWOOD, nil, deco())
			for _, x in { -1.5, 1.5 } do
				part(m, "Rail", Vector3.new(2.9, 0.4, 0.4), cf * CFrame.new(0, 0.85, R - 5 + x), C(170, 176, 208), nil, deco())
			end
		end
		local cart = origin * CFrame.Angles(0, s * math.rad(84), 0) * CFrame.new(0, 0, R - 5)
		part(m, "Cart", Vector3.new(6, 3, 4), cart * CFrame.new(0, 3, 0), if s == 1 then C(54, 140, 255) else C(244, 62, 74))
		part(m, "CartRim", Vector3.new(6.6, 0.7, 4.6), cart * CFrame.new(0, 4.5, 0), C(66, 62, 88), nil, deco())
		for i, color in { green, GOLD, C(255, 96, 170), C(90, 210, 255) } do
			crystal(m, cart * CFrame.new(i * 1.3 - 3.2, 4.2, (i % 2 - 0.5) * 1.4) * CFrame.Angles(0, i, 0), 2.4, color, true)
		end
		for _, x in { -1.9, 1.9 } do
			for _, z in { -1.9, 1.9 } do
				disc(m, "Wheel", 1.8, 0.5, cart * CFrame.new(x, 1.5, z) * CFrame.Angles(math.rad(90), 0, 0), C(66, 62, 88), nil, deco())
			end
		end
	end
end

-- theme: Mine, Crypt, Ice, Fire, Celestial, Void or World
function World.BuildArena(theme: string, slot: number): Model
	local m = Instance.new("Model")
	m.Name = "Arena" .. slot
	THEMES[theme](m, CFrame.new(World.ArenaOrigin(slot)))
	return m
end

-- extra decoration of the Farm Decorations pass
-- the 1% prize of the Lucky Wheel
function World.GoldenDragon(plot: Model)
	local m = model(plot, "GoldenDragon")
	local cf = plot.PrimaryPart.CFrame * CFrame.new(0, 0.3, 14)
	disc(m, "Base", 7, 1.2, cf * CFrame.new(0, 0.6, 0), C(120, 84, 200), M.SmoothPlastic)
	disc(m, "Top", 6, 0.7, cf * CFrame.new(0, 1.5, 0), C(255, 214, 90), M.SmoothPlastic)
	local dragon = Models.Build("pet_storm_dragon", cf * CFrame.new(0, 1.85, 0), 1.9)
	for _, each in dragon:GetChildren() do
		local _, _, bright = each.Color:ToHSV()
		each.Color = C(150, 92, 10):Lerp(C(255, 224, 96), bright)
		each.Material = M.SmoothPlastic
	end
	dragon.Parent = m
	local top = part(m, "Shine", Vector3.new(1, 1, 1), cf * CFrame.new(0, 5, 0), GOLD, nil, deco({ Transparency = 1 }))
	light(top, C(255, 214, 90), 14, 1)
	board(top, "Title", "Golden Dragon", C(255, 226, 110), 4, 10, 2)
end
function World.DecorateFarm(plot: Model)
	local decor = model(plot, "Decor")
	local base = plot.PrimaryPart.CFrame
	for _, at in { { -18, -18 }, { 18, -18 }, { -18, 4 }, { 18, 4 } } do
		lantern(decor, base * CFrame.new(at[1], 0.3, at[2]), true)
	end
	for i = 0, 7 do
		local bed = base * CFrame.new(if i % 2 == 0 then -5 else 5, 0.5, -18 + math.floor(i / 2) * 6)
		part(decor, "Bed", Vector3.new(2, 0.5, 3), bed, DARKWOOD, M.Wood, deco())
		for k = -1, 1 do
			part(decor, "Flower", Vector3.new(0.7, 0.9, 0.7), bed * CFrame.new(0, 0.6, k * 0.9) * CFrame.Angles(0, k, 0), if (i + k) % 2 == 0 then C(255, 130, 170) else C(255, 214, 90), M.SmoothPlastic, deco())
		end
	end
end

-------------------------------------------------------------- more fun behind the village: rainbow, beach, pirate ship, playground, dinosaur
function World.BuildMore(fun)
	local white, dark = C(255, 255, 255), C(40, 36, 60)
	local function seat(size, cf, color)
		local s = Instance.new("Seat")
		s.Name, s.Size, s.CFrame, s.Color, s.Anchored = "Seat", size, cf, color, true
		s.TopSurface = Enum.SurfaceType.Smooth
		s.Parent = fun
	end
	rainbow(model(fun, "BigRainbow"), at(0, 0, -182), 34)
	do -- a snowman on holiday
		local cf = at(142, 0, -158, 180)
		disc(fun, "Beach", 46, 0.5, cf * CFrame.new(0, 0.1, 0), C(250, 222, 150))
		disc(fun, "Sea", 26, 0.5, cf * CFrame.new(8, 0.2, 10), C(64, 190, 255))
		disc(fun, "Sea", 20, 0.5, cf * CFrame.new(8, 0.25, 10), C(120, 220, 255), nil, deco())
		snowman(fun, cf * CFrame.new(-7, 0.3, -4) * CFrame.Angles(0, 0.3, 0), C(255, 84, 130))
		part(fun, "Sunglasses", Vector3.new(1.7, 0.5, 0.3), cf * CFrame.new(-7, 5.7, -4) * CFrame.Angles(0, 0.3, 0) * CFrame.new(0, 0, -0.95), dark, nil, deco())
		for i, x in { -14, 1 } do -- deck chairs
			local chair = cf * CFrame.new(x, 0.3, -6)
			local color = if i == 1 then C(255, 170, 50) else C(64, 160, 255)
			seat(Vector3.new(2.6, 0.4, 4.4), chair * CFrame.new(0, 1.3, 0), color)
			part(fun, "Chair", Vector3.new(2.6, 0.4, 3.6), chair * CFrame.new(0, 2.5, 3.2) * CFrame.Angles(-0.8, 0, 0), color, nil, deco())
			for _, z in { -1.6, 1.6 } do
				part(fun, "ChairLeg", Vector3.new(2.4, 1.2, 0.3), chair * CFrame.new(0, 0.6, z), white, nil, deco())
			end
		end
		disc(fun, "Pole", 0.4, 9, cf * CFrame.new(-10.5, 4.7, -2), white)
		cone(fun, cf * CFrame.new(-10.5, 8.6, -2), 12, 2.6, C(255, 84, 100))
		for _, v in { { -17, 6, 0.2 }, { 18, -6, -0.25 } } do -- palm trees
			local foot = cf * CFrame.new(v[1], 0, v[2])
			for k = 0, 6 do
				disc(fun, "Palm", 1.9 - k * 0.12, 1.9, foot * CFrame.new(v[3] * k * k * 0.35, 0.9 + k * 1.8, 0) * CFrame.Angles(0, 0, -v[3] * k * 0.25), if k % 2 == 0 then C(176, 120, 66) else C(150, 98, 52))
			end
			local crown = foot * CFrame.new(v[3] * 14, 13.2, 0)
			for k = 0, 6 do
				local leaf = crown * CFrame.Angles(0, k * math.pi * 2 / 7, 0)
				part(fun, "PalmLeaf", Vector3.new(1.8, 0.4, 4.6), leaf * CFrame.new(0, 0.5, -2.2) * CFrame.Angles(0.2, 0, 0), C(74, 200, 70), nil, deco())
				part(fun, "PalmLeaf", Vector3.new(1.4, 0.4, 3.8), leaf * CFrame.new(0, 0, -5.6) * CFrame.Angles(-0.45, 0, 0), C(110, 224, 84), nil, deco())
			end
			for k = 0, 2 do
				ball(fun, "Coconut", 1.1, crown * CFrame.Angles(0, k * 2.1, 0) * CFrame.new(0, -0.5, 1), C(110, 70, 40))
			end
		end
		local castle = cf * CFrame.new(-4, 0.3, -15)
		part(fun, "SandCastle", Vector3.new(6, 2.4, 6), castle * CFrame.new(0, 1.2, 0), C(238, 200, 120))
		for k = 0, 3 do
			local tower = castle * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(3, 0, 3)
			disc(fun, "SandTower", 2.2, 3.8, tower * CFrame.new(0, 1.9, 0), C(246, 212, 136))
			cone(fun, tower * CFrame.new(0, 3.8, 0), 2.6, 2, C(255, 110, 150))
		end
	end
	do -- pirate ship: go up the plank
		local cf = at(-142, 0, -158, 205)
		disc(fun, "ShipWater", 50, 0.5, cf * CFrame.new(0, 0.1, 0), C(56, 160, 240))
		disc(fun, "ShipWater", 42, 0.5, cf * CFrame.new(0, 0.15, 0), C(96, 196, 255), nil, deco())
		local wood, light2 = C(150, 92, 50), C(206, 146, 84)
		for k = 0, 3 do
			part(fun, "Hull", Vector3.new(26 + k * 2.4, 1.6, 7 + k * 1.1), cf * CFrame.new(0, 0.8 + k * 1.5, 0), if k % 2 == 0 then wood else C(176, 110, 62))
		end
		part(fun, "Deck", Vector3.new(32, 0.4, 10.4), cf * CFrame.new(0, 6.2, 0), light2)
		for _, z in { -5.2, 5.2 } do
			part(fun, "ShipSide", Vector3.new(if z < 0 then 11 else 33, 1.8, 0.6), cf * CFrame.new(if z < 0 then -11 else 0, 7.2, z), C(255, 196, 60))
		end
		part(fun, "ShipSide", Vector3.new(16, 1.8, 0.6), cf * CFrame.new(8.5, 7.2, -5.2), C(255, 196, 60))
		part(fun, "Stern", Vector3.new(7, 4, 10.4), cf * CFrame.new(12.6, 8.2, 0), wood)
		part(fun, "Bow", Vector3.new(9, 1, 1), cf * CFrame.new(-19, 8.6, 0) * CFrame.Angles(0, 0, -0.35), wood)
		part(fun, "Plank", Vector3.new(4.4, 0.5, 17.6), cf * CFrame.new(-2.6, 3.2, -13.4) * CFrame.Angles(-0.375, 0, 0), light2)
		for i, x in { -7, 5 } do
			local high = if i == 1 then 20 else 24
			disc(fun, "Mast", 1, high, cf * CFrame.new(x, 6 + high / 2, 0), DARKWOOD)
			for k = 0, 1 do
				part(fun, "Sail", Vector3.new(0.5, 6.4 - k * 1.4, 12 - k * 3.4), cf * CFrame.new(x - 1, 6 + high * (0.48 + k * 0.33), 0) * CFrame.Angles(0, 0, 0.08), if (i + k) % 2 == 0 then white else C(255, 84, 100), nil, deco())
			end
			part(fun, "Flag", Vector3.new(3.4, 2, 0.3), cf * CFrame.new(x + 1.7, 6 + high - 0.6, 0), dark, nil, deco())
		end
		for _, x in { -11, 0.5 } do
			disc(fun, "Cannon", 1.5, 3.4, cf * CFrame.new(x, 7.5, 3.6) * CFrame.Angles(math.pi / 2, 0, 0), dark, nil, deco())
		end
		local chest = cf * CFrame.new(-2, 6.4, 2)
		part(fun, "Chest", Vector3.new(3, 1.6, 2), chest * CFrame.new(0, 0.8, 0), wood)
		part(fun, "ChestGold", Vector3.new(2.6, 0.5, 1.6), chest * CFrame.new(0, 1.7, 0), GOLD, M.Neon, deco())
		part(fun, "ChestLid", Vector3.new(3, 0.5, 2), chest * CFrame.new(0, 2.6, 1.2) * CFrame.Angles(-1.1, 0, 0), wood, nil, deco())
	end
	do -- playground: slide and a merry-go-round
		local cf = at(74, 0, -160, 180)
		disc(fun, "PlaySand", 42, 0.4, cf * CFrame.new(0, 0.1, 0), C(250, 222, 150))
		local top = cf * CFrame.new(-10, 0, 8)
		for _, v in { { -2.6, -2.6 }, { 2.6, -2.6 }, { -2.6, 2.6 }, { 2.6, 2.6 } } do
			disc(fun, "PlayPost", 0.9, 14, top * CFrame.new(v[1], 7, v[2]), C(255, 84, 100))
		end
		part(fun, "PlayFloor", Vector3.new(6.4, 0.6, 6.4), top * CFrame.new(0, 8, 0), C(255, 196, 60))
		cone(fun, top * CFrame.new(0, 13.6, 0), 10, 4, C(64, 160, 255))
		for k = 0, 7 do -- stairs
			part(fun, "PlayStep", Vector3.new(1.6, 0.5, 4.6), top * CFrame.new(-3.8 - (7 - k) * 1.5, 1 + k, 0), if k % 2 == 0 then C(92, 210, 90) else C(120, 230, 110))
		end
		local slope = math.atan2(7.4, 15)
		local slide = part(fun, "Slide", Vector3.new(4.2, 0.5, 17), top * CFrame.new(0, 4.3, -10.8) * CFrame.Angles(-slope, 0, 0), C(64, 180, 255), nil, { CustomPhysicalProperties = PhysicalProperties.new(1, 0.1, 0) })
		for _, x in { -2.2, 2.2 } do
			part(fun, "SlideSide", Vector3.new(0.5, 1.6, 17), slide.CFrame * CFrame.new(x, 0.6, 0), C(255, 226, 70))
		end
		local round2 = cf * CFrame.new(9, 0, -1)
		disc(fun, "Carousel", 15, 0.7, round2 * CFrame.new(0, 0.5, 0), C(255, 150, 200))
		disc(fun, "CarouselPole", 1.4, 9, round2 * CFrame.new(0, 5, 0), white)
		cone(fun, round2 * CFrame.new(0, 9.4, 0), 17, 5, C(255, 84, 130))
		local ride = model(fun, "CarouselRide")
		ride:SetAttribute("Spin", true)
		for k = 0, 5 do
			local horse = round2 * CFrame.Angles(0, k * math.pi / 3, 0) * CFrame.new(5.2, 3, 0)
			local color = ({ white, C(255, 196, 70), C(140, 200, 255), C(255, 150, 200), C(150, 230, 140), C(190, 140, 255) })[k + 1]
			disc(ride, "HorsePole", 0.3, 6, horse * CFrame.new(0, 1.4, 0), GOLD, nil, deco())
			part(ride, "Horse", Vector3.new(1.2, 1.4, 2.8), horse, color, nil, deco())
			part(ride, "Horse", Vector3.new(0.9, 1.8, 0.9), horse * CFrame.new(0, 1.2, -1.4) * CFrame.Angles(0.4, 0, 0), color, nil, deco())
			part(ride, "Horse", Vector3.new(0.8, 0.8, 1.5), horse * CFrame.new(0, 2, -2), color, nil, deco())
			part(ride, "Saddle", Vector3.new(1.4, 0.4, 1.2), horse * CFrame.new(0, 0.8, 0.1), C(255, 84, 100), nil, deco())
			for _, v in { { -0.4, -1 }, { 0.4, -1 }, { -0.4, 1 }, { 0.4, 1 } } do
				part(ride, "Horse", Vector3.new(0.4, 1.4, 0.4), horse * CFrame.new(v[1], -1.3, v[2]), color, nil, deco())
			end
		end
	end
	do -- a friendly dinosaur with a tiny party hat
		local cf = at(-74, 0, -160, 200)
		local green, belly = C(96, 206, 92), C(206, 240, 150)
		disc(fun, "DinoGrass", 24, 0.3, cf * CFrame.new(0, 0.1, 0), C(120, 226, 96))
		for _, x in { -2.6, 2.6 } do
			part(fun, "Dino", Vector3.new(2.6, 5, 3.4), cf * CFrame.new(x, 2.5, 0.6), green)
			part(fun, "Dino", Vector3.new(2.8, 1.2, 4.6), cf * CFrame.new(x, 0.6, -0.4), green:Lerp(dark, 0.15))
			part(fun, "DinoArm", Vector3.new(0.9, 0.9, 2.4), cf * CFrame.new(x * 1.25, 8.6, -3.2) * CFrame.Angles(0.3, 0, 0), green, nil, deco())
		end
		part(fun, "Dino", Vector3.new(6.4, 7.6, 5.4), cf * CFrame.new(0, 7.6, 0.6) * CFrame.Angles(-0.12, 0, 0), green)
		part(fun, "DinoBelly", Vector3.new(4.6, 6.4, 0.6), cf * CFrame.new(0, 7.4, -2.3) * CFrame.Angles(-0.12, 0, 0), belly, nil, deco())
		part(fun, "Dino", Vector3.new(5.8, 4.4, 7.4), cf * CFrame.new(0, 13.4, -1.8), green)
		part(fun, "DinoJaw", Vector3.new(5, 1, 5.6), cf * CFrame.new(0, 10.9, -2.8) * CFrame.Angles(-0.12, 0, 0), green:Lerp(dark, 0.1))
		for k = 0, 4 do
			part(fun, "Tooth", Vector3.new(0.5, 0.7, 0.4), cf * CFrame.new(k - 2, 11, -5.4), white, nil, deco())
		end
		for _, x in { -1, 1 } do
			ball(fun, "DinoEye", 2, cf * CFrame.new(x * 1.7, 14.6, -5.1), white)
			ball(fun, "DinoEye", 1.2, cf * CFrame.new(x * 1.65, 14.6, -5.75), dark)
			ball(fun, "DinoCheek", 1, cf * CFrame.new(x * 2.2, 12.7, -5.3), C(255, 150, 170))
			ball(fun, "DinoNose", 0.5, cf * CFrame.new(x * 0.5, 13.2, -5.5), dark)
		end
		for k = 0, 4 do -- tail with spikes
			part(fun, "DinoTail", Vector3.new(4.6 - k * 0.8, 3.8 - k * 0.65, 3), cf * CFrame.new(0, 5.4 - k * 0.95, 4.4 + k * 2.3), green)
			part(fun, "DinoSpike", Vector3.new(0.6, 1.5, 1.5), cf * CFrame.new(0, 7.3 - k * 1.25, 4.4 + k * 2.3) * CFrame.Angles(math.pi / 4, 0, 0), C(255, 150, 60), nil, deco())
		end
		cone(fun, cf * CFrame.new(0, 15.5, -1.6), 3, 3.6, C(255, 84, 160))
	end
	for i, v in { { -36, -186 }, { 36, -186 }, { -110, -134 }, { 110, -134 }, { -108, 176 }, { 108, 184 } } do -- sweets, strawberries and a pumpkin at the edge
		local cf = at(v[1], 0, v[2], if v[2] < 0 then 180 else 0)
		if i <= 2 then
			lollipop(fun, cf, 9, ({ C(255, 84, 130), C(64, 170, 255) })[i], white)
			lollipop(fun, cf * CFrame.new(5, 0, -2), 6, C(176, 96, 255), C(255, 236, 120))
		elseif i <= 4 then
			strawberry(fun, cf, 6)
			strawberry(fun, cf * CFrame.new(5, 0, -1), 3.6)
		else
			pumpkin(fun, cf, 6)
			pumpkin(fun, cf * CFrame.new(6, 0, 1), 3.6)
		end
	end
end

return World
