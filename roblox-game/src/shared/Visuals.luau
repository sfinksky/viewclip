--!nonstrict
-- Client-side models for enemies and pets. Uses the imported Blender meshes when they are in
-- ReplicatedStorage.VisualAssets, otherwise builds a simple PLACEHOLDER from parts.
-- Every model is a list of anchored parts grouped by joint, so animating is just setting CFrames.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Manifest = require(script.Parent.AssetManifest)
local Pets = require(script.Parent.Config.Pets)

local Visuals = {}
local C, M = Color3.fromRGB, Enum.Material

local function prepare(part)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	return part
end

-- entry: group, size, x, y, z, color, [neon], [shape "Ball"], [rotation in degrees x,y,z]
local function slime()
	local g, k = C(88, 216, 104), C(40, 190, 90)
	return {
		{ "Body", 2.5, 1.9, 2.3, 0, 0.95, 0, g }, { "Body", 1.9, 0.5, 1.7, 0, 2, 0, C(150, 245, 150) },
		{ "Body", 0.34, 0.5, 0.1, -0.45, 1.1, -1.17, C(16, 40, 24) }, { "Body", 0.34, 0.5, 0.1, 0.45, 1.1, -1.17, C(16, 40, 24) },
		{ "Body", 0.5, 1.2, 0.5, 0, 2.6, 0, k, true, nil, 0, 45, 0 }, { "Body", 0.4, 0.9, 0.4, 0.6, 2.4, 0.1, k, false, nil, 0, 30, -24 }, { "Body", 0.4, 0.9, 0.4, -0.6, 2.4, 0.1, k, false, nil, 0, 30, 24 },
	}, { Body = Vector3.zero }
end
local function humanoid(s, main, dark, glow, moss)
	local function b(group, sx, sy, sz, x, y, z, color, neon)
		return { group, sx * s, sy * s, sz * s, x * s, y * s, z * s, color, neon }
	end
	local list = {
		b("Torso", 2.3, 1.9, 1.3, 0, 2.7, 0, main), b("Torso", 1.5, 0.5, 1.1, 0, 1.6, 0, dark), b("Torso", 0.7, 0.8, 0.2, 0, 2.8, -0.68, glow, true),
		b("Head", 1.1, 0.9, 1, 0, 4, -0.15, main), b("Head", 0.24, 0.14, 0.1, -0.25, 4.05, -0.67, glow, true), b("Head", 0.24, 0.14, 0.1, 0.25, 4.05, -0.67, glow, true), b("Head", 1.15, 0.2, 0.25, 0, 4.3, -0.6, dark),
	}
	for _, v in { { "Left", -1 }, { "Right", 1 } } do
		table.insert(list, b(v[1] .. "Arm", 1, 0.7, 1.1, v[2] * 1.5, 3.4, 0, dark))
		table.insert(list, b(v[1] .. "Arm", 0.9, 1.8, 1, v[2] * 1.6, 2.1, -0.05, main))
		table.insert(list, b(v[1] .. "Leg", 0.9, 1.4, 1, v[2] * 0.55, 0.7, 0, dark))
		if moss then
			table.insert(list, b(v[1] .. "Arm", 0.8, 0.25, 0.8, v[2] * 1.5, 3.8, 0, C(120, 168, 56)))
		else
			local spike = b(v[1] .. "Arm", 0.5, 1.5, 0.5, v[2] * 1.65, 4.2, 0, glow, true)
			spike[11], spike[12], spike[13] = 0, 45, v[2] * -18
			table.insert(list, spike)
		end
	end
	local function j(x, y)
		return Vector3.new(x, y, 0) * s
	end
	return list, { Torso = j(0, 1.6), Head = j(0, 3.6), LeftArm = j(-1.4, 3.3), RightArm = j(1.4, 3.3), LeftLeg = j(-0.5, 1.5), RightLeg = j(0.5, 1.5) }
end
local function pet(info)
	local c, belly, d = info.Color, info.Belly, info.Dark
	local list = {
		{ "Body", 1.3, 1, 1.8, 0, 1.05, 0.2, c }, { "Body", 0.9, 0.8, 0.2, 0, 1.05, -0.75, belly }, { "Body", 1.7, 1.3, 1.4, 0, 2.2, -0.65, c }, { "Body", 0.6, 0.4, 0.2, 0, 1.95, -1.42, belly },
		{ "Body", 0.2, 0.14, 0.1, 0, 2.05, -1.54, C(50, 32, 36) }, { "Body", 0.28, 0.42, 0.1, -0.45, 2.3, -1.36, C(20, 18, 28) }, { "Body", 0.28, 0.42, 0.1, 0.45, 2.3, -1.36, C(20, 18, 28) },
		{ "Body", 0.35, 0.35, 0.8, 0, 1.4, 1.3, d, false, nil, 35, 0, 0 },
	}
	for _, x in { -0.42, 0.42 } do
		for _, z in { -0.35, 0.8 } do
			table.insert(list, { "Body", 0.4, 0.6, 0.45, x, 0.3, z, c })
		end
		if info.Id == "pet_bunny" then
			table.insert(list, { "Body", 0.3, 1.2, 0.2, x, 3.3, -0.6, c })
		elseif info.Id == "pet_puppy" or info.Id == "pet_lamb" then
			table.insert(list, { "Body", 0.25, 0.9, 0.6, x * 2.2, 2.25, -0.6, d })
		else
			table.insert(list, { "Body", 0.45, 0.45, 0.25, x * 1.3, 2.95, -0.6, d, false, nil, 0, 0, 45 })
		end
	end
	return list, { Body = Vector3.zero }
end

local function placeholder(id)
	local list, joints
	if id == "mob_stone_guardian" then
		list, joints = humanoid(1, C(140, 136, 144), C(108, 104, 112), C(64, 224, 112), true)
	elseif id == "mob_ancient_gem_golem" then
		list, joints = humanoid(1.75, C(124, 120, 132), C(92, 88, 100), C(48, 232, 120), false)
	elseif Pets.ById[id] then
		list, joints = pet(Pets.ById[id])
	else
		list, joints = slime()
	end
	local parts = {}
	for _, e in list do
		local p = prepare(Instance.new("Part"))
		p.Size = Vector3.new(e[2], e[3], e[4])
		p.Color = e[8]
		p.Material = if e[9] then M.Neon else M.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local offset = CFrame.new(e[5], e[6], e[7])
		if e[11] then
			offset *= CFrame.Angles(math.rad(e[11]), math.rad(e[12]), math.rad(e[13]))
		end
		table.insert(parts, { Part = p, Offset = offset, Group = e[1] })
	end
	return parts, joints
end

function Visuals.Create(id, parent)
	local assets = ReplicatedStorage:FindFirstChild("VisualAssets")
	local source, item = assets and assets:FindFirstChild(id), Manifest.Items[id]
	local parts, joints
	if source and item then
		parts, joints = {}, item.Joints or { Body = Vector3.zero }
		for name, info in item.Parts do
			local template = source:FindFirstChild(name)
			if template then
				table.insert(parts, { Part = prepare(template:Clone()), Offset = CFrame.new(info.Offset), Group = (string.gsub(name, "_Glow$", "")) })
			end
		end
	else
		parts, joints = placeholder(id)
	end
	local model = Instance.new("Model")
	model.Name = id
	local list = {}
	for _, entry in parts do
		entry.Part.Parent = model
		table.insert(list, entry.Part)
	end
	model.Parent = parent
	return { Model = model, Entries = parts, Parts = list, Joints = joints, Frames = table.create(#list) }
end

-- pose: group -> rotation CFrame around its joint; missing groups stay still
function Visuals.Pose(visual, base, pose)
	for i, entry in visual.Entries do
		local joint, turn = visual.Joints[entry.Group], pose[entry.Group]
		if turn and joint then
			visual.Frames[i] = base * CFrame.new(joint) * turn * CFrame.new(-joint) * entry.Offset
		else
			visual.Frames[i] = base * entry.Offset
		end
	end
	Workspace:BulkMoveTo(visual.Parts, visual.Frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Visuals
