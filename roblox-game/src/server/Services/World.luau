--!nonstrict
-- Builds the hub, eight farm plots and the E arena from simple parts.
-- The hub is baked into the place file, so you can also edit it by hand in Studio.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Dungeons = require(Shared.Config.Dungeons)

local World = {}
World.ArenaRadius = 44
World.ArenaCenter = Vector3.new(0, 0, 3000)
World.ArenaSpacing = 400

local M, C = Enum.Material, Color3.fromRGB
local WOOD, DARKWOOD, STONE, LIGHTSTONE = C(134, 88, 52), C(92, 58, 36), C(130, 128, 140), C(176, 172, 176)
local GRASS, GOLD, PARCH = C(112, 176, 84), C(235, 180, 66), C(244, 226, 188)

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
local function wedge(parent, size, cf, color, material)
	local w = Instance.new("WedgePart")
	w.Name = "Roof"
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = material or M.SmoothPlastic
	w.Anchored = true
	w.Parent = parent
	return w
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
	label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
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
local function tree(parent, cf, scale)
	local t = model(parent, "Tree")
	part(t, "Trunk", Vector3.new(1.6, 7, 1.6) * scale, cf * CFrame.new(0, 3.5 * scale, 0), DARKWOOD, M.Wood)
	for i, v in { { 0, 9, 0, 8 }, { 2.6, 8, 1, 5.5 }, { -2.4, 8.4, -1, 5.5 }, { 0, 12.4, 0, 5 } } do
		part(t, "Leaves", Vector3.new(v[4], v[4] * 0.8, v[4]) * scale, cf * CFrame.new(v[1] * scale, v[2] * scale, v[3] * scale) * CFrame.Angles(0, i, 0.1), if i % 2 == 0 then C(96, 168, 72) else C(78, 148, 66), M.Grass, deco({ CastShadow = true }))
	end
end
local function lantern(parent, cf, lit)
	part(parent, "Post", Vector3.new(0.6, 8, 0.6), cf * CFrame.new(0, 4, 0), DARKWOOD, M.Wood)
	part(parent, "Arm", Vector3.new(2.4, 0.4, 0.4), cf * CFrame.new(0.9, 7.6, 0), DARKWOOD, M.Wood, deco())
	local lamp = part(parent, "Lamp", Vector3.new(1.1, 1.4, 1.1), cf * CFrame.new(1.8, 6.5, 0), C(255, 206, 110), M.Neon, deco())
	part(parent, "LampTop", Vector3.new(1.5, 0.3, 1.5), cf * CFrame.new(1.8, 7.3, 0), C(60, 56, 64), M.Metal, deco())
	if lit then
		light(lamp, C(255, 200, 120), 18, 0.9)
	end
end
-- simple half-timbered house, door towards -Z of cf
local function house(parent, cf, w, d, h, wall, roof)
	local m = model(parent, "House")
	part(m, "Base", Vector3.new(w + 0.8, 1.4, d + 0.8), cf * CFrame.new(0, 0.7, 0), STONE, M.Cobblestone)
	part(m, "Walls", Vector3.new(w, h, d), cf * CFrame.new(0, 1.4 + h / 2, 0), wall, M.SmoothPlastic)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			part(m, "Beam", Vector3.new(0.9, h, 0.9), cf * CFrame.new(sx * w / 2, 1.4 + h / 2, sz * d / 2), DARKWOOD, M.Wood, deco({ CastShadow = true }))
		end
		-- a roof half: wedge slope faces +Z/-Z, so turn it sideways
		wedge(m, Vector3.new(d + 3, h * 0.75, w / 2 + 1.4), cf * CFrame.new(sx * (w / 4 + 0.7), 1.4 + h + h * 0.375, 0) * CFrame.Angles(0, math.rad(-90 * sx), 0), roof, M.WoodPlanks)
	end
	part(m, "Beam", Vector3.new(w + 0.3, 0.8, d + 0.3), cf * CFrame.new(0, 1.8 + h, 0), DARKWOOD, M.Wood, deco())
	part(m, "Beam", Vector3.new(w + 0.3, 0.6, d + 0.3), cf * CFrame.new(0, 1.6 + h * 0.5, 0), DARKWOOD, M.Wood, deco())
	part(m, "Door", Vector3.new(w * 0.24, h * 0.62, 0.5), cf * CFrame.new(0, 1.4 + h * 0.31, -d / 2 - 0.15), DARKWOOD, M.WoodPlanks, deco())
	for _, sx in { -1, 1 } do
		part(m, "Window", Vector3.new(w * 0.16, h * 0.28, 0.4), cf * CFrame.new(sx * w * 0.32, 1.4 + h * 0.6, -d / 2 - 0.2), C(255, 226, 150), M.Neon, deco())
	end
	return m
end
-- open market stall with striped awning; customers stand on the -Z side of cf
local function shop(parent, id, title, action, cf, a, b)
	local m = model(parent, id)
	part(m, "Floor", Vector3.new(20, 0.6, 14), cf * CFrame.new(0, 0.5, 0), LIGHTSTONE, M.Cobblestone)
	part(m, "Back", Vector3.new(19, 10, 0.8), cf * CFrame.new(0, 5.8, 6), C(226, 208, 176), M.SmoothPlastic)
	for _, x in { -9.3, -3.1, 3.1, 9.3 } do
		part(m, "Beam", Vector3.new(0.9, 10.4, 1), cf * CFrame.new(x, 6, 5.7), DARKWOOD, M.Wood, deco())
	end
	for _, x in { -9.3, 9.3 } do
		part(m, "Post", Vector3.new(0.9, 9, 0.9), cf * CFrame.new(x, 5.2, -5.6), DARKWOOD, M.Wood)
	end
	for i = 0, 7 do
		part(m, "Awning", Vector3.new(2.7, 0.5, 14.4), cf * CFrame.new(-9.45 + 2.7 * i, 10.5, -0.6) * CFrame.Angles(math.rad(-11), 0, 0), if i % 2 == 0 then a else b, M.Fabric, { CanCollide = false })
		part(m, "Fringe", Vector3.new(2.7, 1.3, 0.3), cf * CFrame.new(-9.45 + 2.7 * i, 8.6, -7.7), if i % 2 == 0 then a else b, M.Fabric, deco())
	end
	local counter = part(m, "Counter", Vector3.new(15, 3, 2.4), cf * CFrame.new(0, 2.2, -3), WOOD, M.WoodPlanks)
	part(m, "CounterTop", Vector3.new(15.6, 0.4, 3), cf * CFrame.new(0, 3.9, -3), DARKWOOD, M.Wood)
	board(counter, "Title", title, C(255, 240, 200), 11.5, 16, 3)
	prompt(counter, action, title, "Shop", id)
	-- shopkeeper
	part(m, "Keeper", Vector3.new(2, 2.4, 1.2), cf * CFrame.new(0, 4.4, 1), a, M.SmoothPlastic, deco())
	part(m, "KeeperHead", Vector3.new(1.5, 1.5, 1.5), cf * CFrame.new(0, 6.4, 1), C(240, 200, 160), M.SmoothPlastic, deco())
	part(m, "KeeperHat", Vector3.new(2.2, 0.5, 2.2), cf * CFrame.new(0, 7.3, 1), DARKWOOD, M.SmoothPlastic, deco())
	for _, x in { -0.35, 0.35 } do
		part(m, "Eye", Vector3.new(0.22, 0.34, 0.1), cf * CFrame.new(x, 6.5, 0.24), C(30, 26, 30), nil, deco())
	end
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
	part(m, "Step", Vector3.new(18, 1, 9), cf * CFrame.new(0, 0.5, 0.5), stone, M.Slate)
	part(m, "Step", Vector3.new(15, 0.8, 6.5), cf * CFrame.new(0, 1.4, 0), stone, M.Slate)
	for _, s in { -1, 1 } do
		part(m, "Pillar", Vector3.new(2.6, 12, 3.2), cf * CFrame.new(s * 6, 7.6, 0), stone, M.Slate)
		part(m, "Foot", Vector3.new(3.6, 1.8, 4.2), cf * CFrame.new(s * 6, 2.6, 0), stone, M.Slate)
		part(m, "Trim", Vector3.new(2.9, 0.6, 3.5), cf * CFrame.new(s * 6, 11.4, 0), color, M.Neon, deco())
		crystal(m, cf * CFrame.new(s * 9.4, 0.2, 1.5), 4, color, true)
	end
	for i = -3, 3 do -- arch stones
		local angle = math.rad(i * 26)
		part(m, "Arch", Vector3.new(3.6, 2.8, 3.4), cf * CFrame.new(math.sin(angle) * 6.1, 12.4 + math.cos(angle) * 5.4, 0) * CFrame.Angles(0, 0, -angle), stone, M.Slate)
	end
	part(m, "Keystone", Vector3.new(2.4, 2.4, 3.8), cf * CFrame.new(0, 18.1, 0) * CFrame.Angles(0, 0, math.rad(45)), color, M.Neon, deco())
	local surface = disc(m, "Surface", 11.4, 0.4, cf * CFrame.new(0, 12, 0) * CFrame.Angles(math.rad(90), 0, 0), color, M.Neon, deco({ Transparency = 0.25 }))
	part(m, "Surface", Vector3.new(9.6, 10.4, 0.4), cf * CFrame.new(0, 6.9, 0), color, M.Neon, deco({ Transparency = 0.25 }))
	light(surface, color, 22, 1.2)
	local pad = part(m, "Pad", Vector3.new(8, 0.3, 4), cf * CFrame.new(0, 1.2, 6.5), color, M.Neon, deco({ Transparency = 0.4 }))
	board(pad, "Title", `{dungeon.Rank} RANK - {dungeon.Name}\n{if dungeon.Open then "Level " .. dungeon.MinLevel .. "+" else "Level " .. dungeon.MinLevel .. "+ (coming soon)"}`, color, 21, 20, 4.4)
	prompt(pad, if dungeon.Open then "Enter" else "Coming soon", `{dungeon.Rank} Rank`, "Portal", dungeon.Rank)
end

-- 44 x 44 plot, entrance at -Z of cf
local function plot(parent, index, cf)
	local m = model(parent, "Plot" .. index)
	m:SetAttribute("Owner", 0)
	local base = part(m, "Base", Vector3.new(44, 0.6, 44), cf * CFrame.new(0, 0.3, 0), C(128, 192, 92), M.Grass)
	m.PrimaryPart = base
	part(m, "Path", Vector3.new(6, 0.2, 26), cf * CFrame.new(0, 0.7, -9), LIGHTSTONE, M.Cobblestone)
	local function fence(x, z, length, turned)
		local f = cf * CFrame.new(x, 0, z) * CFrame.Angles(0, if turned then math.rad(90) else 0, 0)
		for _, y in { 1.5, 2.7 } do
			part(m, "Rail", Vector3.new(length, 0.4, 0.3), f * CFrame.new(0, y, 0), WOOD, M.Wood, deco())
		end
		for i = 0, math.floor(length / 5.5) do
			part(m, "FencePost", Vector3.new(0.7, 3.4, 0.7), f * CFrame.new(-length / 2 + i * length / math.floor(length / 5.5), 1.9, 0), DARKWOOD, M.Wood, deco())
		end
	end
	fence(-21.5, 0, 43, true)
	fence(21.5, 0, 43, true)
	fence(0, 21.5, 43)
	fence(-13, -21.5, 17)
	fence(13, -21.5, 17)
	house(m, cf * CFrame.new(-12, 0.5, 15), 10, 8, 6, C(240, 224, 194), if index % 2 == 0 then C(176, 76, 64) else C(70, 112, 172))
	-- name sign
	local sign = part(m, "Sign", Vector3.new(8, 3, 0.5), cf * CFrame.new(8.5, 4, -22.2), WOOD, M.WoodPlanks, deco({ CastShadow = true }))
	part(m, "SignPost", Vector3.new(0.6, 3, 0.6), cf * CFrame.new(8.5, 1.6, -22), DARKWOOD, M.Wood, deco())
	board(sign, "Title", `Free Farm {index}`, PARCH, 2.8, 13, 2.4)
	-- gold collection chest
	local chest = part(m, "GoldChest", Vector3.new(4, 2.2, 2.8), cf * CFrame.new(12, 1.7, 14), DARKWOOD, M.WoodPlanks)
	part(m, "ChestLid", Vector3.new(4.2, 0.9, 3), cf * CFrame.new(12, 3.2, 14), WOOD, M.WoodPlanks, deco())
	part(m, "ChestGold", Vector3.new(0.9, 1, 0.3), cf * CFrame.new(12, 2.6, 12.5), GOLD, M.Metal, deco())
	disc(m, "ChestRing", 8, 0.2, cf * CFrame.new(12, 0.7, 14), GOLD, M.Neon, deco({ Transparency = 0.5 }))
	board(chest, "Gold", "", C(255, 220, 110), 4, 10, 2)
	prompt(chest, "Collect gold", "Farm", "Collect", tostring(index))
	-- six pet spots (the sixth stays unused until an optional later slot)
	for i = 0, 5 do
		local spot = disc(m, "Spot" .. i + 1, 7, 0.16, cf * CFrame.new(-12 + 12 * (i % 3), 0.66, if i < 3 then -7 else 4), C(150, 208, 110), M.Grass, deco())
		spot:SetAttribute("Spot", i + 1)
	end
end

function World.BuildHub(): Model
	local hub = Instance.new("Model")
	hub.Name = "WorldHub"
	part(hub, "Ground", Vector3.new(440, 4, 400), CFrame.new(0, -2, 0), GRASS, M.Grass)
	disc(hub, "PlazaEdge", 158, 0.5, at(0, 0.05, 0), C(150, 142, 138), M.Cobblestone)
	disc(hub, "Plaza", 150, 0.5, at(0, 0.15, 0), C(196, 186, 172), M.Cobblestone)
	disc(hub, "PlazaRing", 58, 0.5, at(0, 0.2, 22), C(166, 156, 150), M.Cobblestone)
	disc(hub, "PlazaCenter", 50, 0.5, at(0, 0.25, 22), C(206, 198, 184), M.Cobblestone)

	-- spawn in front (south), looking at the portals
	disc(hub, "SpawnStone", 22, 0.8, at(0, 0.5, 62), LIGHTSTONE, M.Slate)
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
	local eggShop = shop(shops, "EggShop", "Egg Shop", "Buy eggs", at(-52, 0.2, 14, -90), C(214, 62, 62), C(250, 244, 236))
	local seller = shop(shops, "GemSeller", "Gem Seller", "Sell gems", at(52, 0.2, 14, 90), C(138, 84, 206), C(236, 226, 250))
	local smith = shop(shops, "Blacksmith", "Blacksmith", "Craft & upgrade", at(0, 0.2, -18, 180), C(58, 104, 196), C(232, 236, 246))
	for i, color in { C(240, 228, 204), C(240, 152, 60), C(236, 230, 240), C(140, 100, 70) } do
		egg(eggShop, at(-52, 0.2, 14, -90) * CFrame.new(-9 + i * 3.6, 4, -3), 1.5, color)
	end
	for i, color in { C(53, 178, 74), C(190, 30, 50), C(155, 208, 40), C(66, 155, 255) } do
		crystal(seller, at(52, 0.2, 14, 90) * CFrame.new(-9 + i * 3.6, 4.1, -3), 1.7, color, false)
	end
	do -- forge and anvil
		local cf = at(0, 0.2, -18, 180)
		part(smith, "Forge", Vector3.new(5, 5, 4), cf * CFrame.new(-6.5, 3.2, 3.4), C(96, 92, 100), M.Cobblestone)
		local fire = part(smith, "Fire", Vector3.new(3, 1.6, 0.4), cf * CFrame.new(-6.5, 3.4, 1.3), C(255, 130, 40), M.Neon, deco())
		light(fire, C(255, 140, 60), 14, 1.5)
		part(smith, "Chimney", Vector3.new(2.6, 9, 2.6), cf * CFrame.new(-6.5, 9.5, 7.6), C(96, 92, 100), M.Cobblestone)
		part(smith, "AnvilLeg", Vector3.new(1.4, 1.4, 1.2), cf * CFrame.new(6, 1.5, -8), C(58, 58, 68), M.Metal)
		part(smith, "Anvil", Vector3.new(3.6, 1, 1.5), cf * CFrame.new(6, 2.7, -8), C(72, 72, 84), M.Metal)
	end

	local plots = model(hub, "FarmPlots")
	for i = 1, 8 do
		local left = i <= 4
		local z = -84 + 50 * ((i - 1) % 4)
		-- entrance (-Z of the plot) points to the plaza
		plot(plots, i, at(if left then -118 else 118, 0, z + 8, if left then -90 else 90))
		part(hub, "FarmPath", Vector3.new(24, 0.3, 6), at(if left then -86 else 86, 0.05, z + 8), LIGHTSTONE, M.Cobblestone)
	end
	for _, x in { -84, 84 } do
		part(hub, "FarmPath", Vector3.new(7, 0.3, 170), at(x, 0.04, -1), LIGHTSTONE, M.Cobblestone)
	end

	-- training area and reserved places (announced for later updates)
	local side = model(hub, "TrainingArea")
	part(side, "Floor", Vector3.new(24, 0.5, 20), at(-42, 0.2, 84), C(206, 176, 124), M.Sand)
	for i = -1, 1 do
		part(side, "Dummy", Vector3.new(0.8, 6, 0.8), at(-42 + i * 7, 3.2, 88), DARKWOOD, M.Wood)
		part(side, "Dummy", Vector3.new(2.4, 3, 1.6), at(-42 + i * 7, 4.4, 88), C(222, 188, 120), M.Fabric)
		part(side, "Dummy", Vector3.new(1.7, 1.7, 1.7), at(-42 + i * 7, 6.9, 88), C(222, 188, 120), M.Fabric)
		part(side, "Dummy", Vector3.new(5, 0.6, 0.6), at(-42 + i * 7, 5.1, 88), DARKWOOD, M.Wood)
	end
	local trainingSign = part(side, "SignPost", Vector3.new(0.8, 5, 0.8), at(-29, 2.5, 76), DARKWOOD, M.Wood)
	board(trainingSign, "Title", "Training Area\n(coming soon)", PARCH, 4, 11, 3)
	local quest = part(hub, "QuestBoard", Vector3.new(9, 6, 0.6), at(42, 5, 82, 24), WOOD, M.WoodPlanks)
	for _, x in { -4, 4 } do
		part(hub, "QuestPost", Vector3.new(0.8, 8, 0.8), at(42, 4, 82, 24) * CFrame.new(x, 0, 0.3), DARKWOOD, M.Wood)
	end
	for i, v in { { -2.6, 1 }, { 0.2, 1.2 }, { 2.8, 0.7 }, { -1.4, -1.3 }, { 1.6, -1.2 } } do
		part(hub, "Note", Vector3.new(1.9, 2, 0.1), at(42, 5, 82, 24) * CFrame.new(v[1], v[2], -0.36) * CFrame.Angles(0, 0, i % 2 * 0.1), PARCH, nil, deco())
	end
	board(quest, "Title", "Quest Board\n(coming soon)", PARCH, 5, 11, 3)

	-- scenery
	local decoModel = model(hub, "Scenery")
	for i, v in { { -60, -112, 0 }, { -24, -122, 0 }, { 22, -122, 0 }, { 60, -112, 0 } } do
		house(decoModel, at(v[1], 0, v[2], 180), 20, 15, 12, if i % 2 == 0 then C(238, 218, 184) else C(226, 206, 180), ({ C(178, 82, 64), C(74, 108, 160), C(120, 84, 150), C(178, 110, 58) })[i])
	end
	for i, v in { { -172, -120 }, { -168, -60 }, { -174, 0 }, { -168, 60 }, { -172, 120 }, { 172, -120 }, { 168, -60 }, { 174, 0 }, { 168, 60 }, { 172, 120 }, { -120, 128 }, { -76, 120 }, { -24, 124 }, { 26, 126 }, { 74, 118 }, { 120, 130 }, { -100, -126 }, { 100, -126 }, { -42, -100 }, { 42, -100 }, { 0, -104 }, { -66, 98 }, { 66, 98 } } do
		tree(decoModel, at(v[1], 0, v[2], i * 47), 0.9 + (i * 7 % 5) * 0.12)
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
	for _, v in { { 0, -199, 440, 3 }, { 0, 199, 440, 3 }, { -219, 0, 3, 400 }, { 219, 0, 3, 400 } } do -- low wall + invisible barrier
		part(hub, "Wall", Vector3.new(v[3], 7, v[4]), at(v[1], 3.5, v[2]), STONE, M.Cobblestone)
		part(hub, "Barrier", Vector3.new(v[3], 60, v[4]), at(v[1], 34, v[2]), STONE, nil, { Transparency = 1, CanQuery = false })
	end
	return hub
end

function World.ArenaOrigin(slot: number): Vector3
	return World.ArenaCenter + Vector3.new((slot - 1) * World.ArenaSpacing, 0, 0)
end

-- E: The Forgotten Mine. Round, open, low stone walls; players enter at +Z, boss arch at -Z.
function World.BuildArenaE(slot: number): Model
	local origin = CFrame.new(World.ArenaOrigin(slot))
	local m = Instance.new("Model")
	m.Name = "Arena" .. slot
	local R = World.ArenaRadius
	part(m, "Under", Vector3.new(150, 6, 150), origin * CFrame.new(0, -3.3, 0), C(62, 54, 54), M.Slate)
	disc(m, "Floor", R * 2 + 6, 0.8, origin, C(122, 110, 100), M.Slate)
	disc(m, "FloorInner", 40, 0.8, origin * CFrame.new(0, 0.05, 0), C(138, 124, 110), M.Slate)
	disc(m, "FloorSeal", 14, 0.8, origin * CFrame.new(0, 0.1, 0), C(104, 98, 98), M.Slate)
	local green = C(64, 222, 110)
	local n = 28
	for i = 0, n - 1 do
		local angle = i / n * math.pi * 2
		local cf = origin * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, R + 2.5)
		local h = 7 + (i * 5 % 4) * 1.2
		part(m, "Wall", Vector3.new(10.8, h, 4), cf * CFrame.new(0, h / 2, 0), if i % 2 == 0 then C(112, 106, 110) else C(98, 92, 98), M.Slate)
		part(m, "Cave", Vector3.new(14, 22 + i % 3 * 5, 8), cf * CFrame.new(0, 9, 11) * CFrame.Angles(0.06, 0, 0), C(70, 62, 66), M.Slate, { CanCollide = false })
		part(m, "Barrier", Vector3.new(11, 50, 1), cf * CFrame.new(0, 25, -1.8), STONE, nil, { Transparency = 1, CanQuery = false })
		if i % 4 == 2 then
			for _, x in { -3.8, 3.8 } do
				part(m, "Beam", Vector3.new(1.2, 13, 1.2), cf * CFrame.new(x, 6.5, -2.6), WOOD, M.Wood, deco({ CastShadow = true }))
			end
			part(m, "Beam", Vector3.new(10.6, 1.3, 1.3), cf * CFrame.new(0, 12.6, -2.6), DARKWOOD, M.Wood, deco({ CastShadow = true }))
			local lamp = part(m, "Lamp", Vector3.new(1.1, 1.5, 1.1), cf * CFrame.new(0, 10.8, -2.8), C(255, 200, 100), M.Neon, deco())
			light(lamp, C(255, 190, 110), 34, 1.6)
		elseif i % 4 == 0 then
			crystal(m, cf * CFrame.new(2, 0.3, -3.4), 5, green, true)
		end
	end
	-- entrance arch (+Z) and big stone arch (-Z)
	for _, side in { { z = R - 1, s = 1 }, { z = -R + 1, s = 1.5 } } do
		for _, x in { -6, 6 } do
			part(m, "ArchPillar", Vector3.new(3, 12, 3) * side.s, origin * CFrame.new(x * side.s, 6 * side.s, side.z), C(134, 126, 128), M.Slate)
		end
		part(m, "ArchTop", Vector3.new(18, 3, 3.4) * side.s, origin * CFrame.new(0, 13.2 * side.s, side.z), C(146, 138, 138), M.Slate)
		part(m, "ArchGem", Vector3.new(2, 2, 3.8) * side.s, origin * CFrame.new(0, 13.2 * side.s, side.z) * CFrame.Angles(0, 0, math.rad(45)), green, M.Neon, deco())
	end
	-- rails and mine carts on the edge
	for _, s in { -1, 1 } do
		for i = -5, 5 do
			part(m, "Sleeper", Vector3.new(5, 0.3, 1), origin * CFrame.Angles(0, s * math.rad(90 + i * 3.4), 0) * CFrame.new(0, 0.5, R - 4), DARKWOOD, M.Wood, deco())
			for _, x in { -1.5, 1.5 } do
				part(m, "Rail", Vector3.new(0.35, 0.35, 2.7), origin * CFrame.Angles(0, s * math.rad(90 + i * 3.4), 0) * CFrame.new(0, 0.8, R - 4 + x) * CFrame.Angles(0, math.rad(90), 0), C(128, 122, 126), M.Metal, deco())
			end
		end
		local cart = origin * CFrame.Angles(0, s * math.rad(84), 0) * CFrame.new(0, 0, R - 4)
		part(m, "Cart", Vector3.new(5.4, 2.8, 3.6), cart * CFrame.new(0, 2.8, 0), C(120, 84, 56), M.WoodPlanks)
		part(m, "CartRim", Vector3.new(5.8, 0.5, 4), cart * CFrame.new(0, 4.2, 0), C(88, 86, 96), M.Metal, deco())
		for i, x in { -1.5, 0.2, 1.6 } do
			crystal(m, cart * CFrame.new(x, 4, (i - 2) * 0.6), 1.8, green, true)
		end
		for _, x in { -1.7, 1.7 } do
			for _, z in { -1.6, 1.6 } do
				disc(m, "Wheel", 1.5, 0.4, cart * CFrame.new(x, 1.3, z) * CFrame.Angles(math.rad(90), 0, 0), C(70, 68, 76), M.Metal, deco())
			end
		end
	end
	local entry = part(m, "Entry", Vector3.new(4, 1, 4), origin * CFrame.new(0, 3.5, R - 10), STONE, nil, deco({ Transparency = 1 }))
	entry.Parent = m
	return m
end

return World
