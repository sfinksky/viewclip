--!nonstrict
-- Client-side models for enemies and pets. Uses the imported Blender meshes when they are in
-- ReplicatedStorage.VisualAssets, otherwise the same model built from parts (Shared.Models).
-- Every model is a list of anchored parts grouped by joint, so animating is just setting CFrames.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Manifest = require(script.Parent.AssetManifest)
local Models = require(script.Parent.Models)

local Visuals = {}

local function prepare(part)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	return part
end

function Visuals.Create(id, parent, scale, tint)
	scale = scale or 1
	local assets = ReplicatedStorage:FindFirstChild("VisualAssets")
	local source, item = assets and assets:FindFirstChild(id), Manifest.Items[id]
	local parts, joints = {}, {}
	if source and item then -- imported Blender meshes win, if somebody added them
		for name, info in item.Parts do
			local template = source:FindFirstChild(name)
			if template then
				local part = prepare(template:Clone())
				part.Size *= scale
				table.insert(parts, { Part = part, Offset = CFrame.new(info.Offset * scale), Group = (string.gsub(name, "_Glow$", "")) })
			end
		end
		for name, at in item.Joints or {} do
			joints[name] = at * scale
		end
	else
		local data = Models.Get(id) or Models.Get("mob_crystal_slime")
		for _, piece in data.Pieces do
			table.insert(parts, { Part = prepare(Models.Part(piece, scale, tint)), Offset = CFrame.new(piece.Frame.Position * scale) * piece.Frame.Rotation, Group = piece.Group })
		end
		for name, at in data.Joints do
			joints[name] = at * scale
		end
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
