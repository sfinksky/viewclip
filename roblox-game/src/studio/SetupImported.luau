-- STUDIO COMMAND BAR SCRIPT (not for the running game).
-- After importing one or more .glb files: paste everything here into the
-- Command Bar and press Enter. It finds the imported meshes in Workspace,
-- corrects their size, makes glow parts Neon and files them under
-- ReplicatedStorage.VisualAssets.<item id>.<part name>. Safe to run repeatedly.
local RS = game:GetService("ReplicatedStorage")
local Manifest = require(RS:WaitForChild("Shared"):WaitForChild("AssetManifest"))

local root = RS:FindFirstChild("VisualAssets") or Instance.new("Folder")
root.Name = "VisualAssets"
root.Parent = RS

-- The glTF importer may add "_Node" or wrap a mesh in a Model of the same name.
local function keyFor(inst)
	local node = inst
	while node and node ~= workspace do
		local id, part = string.match((string.gsub(node.Name, "_Node$", "")), "^(.-)__(.+)$")
		local item = id and Manifest.Items[id]
		if item and item.Parts[part] then
			return id, part, item.Parts[part]
		end
		node = node.Parent
	end
	return nil
end

local moved, distorted = 0, {}
for _, mesh in workspace:GetDescendants() do
	if mesh:IsA("MeshPart") then
		local id, part, info = keyFor(mesh)
		if id then
			local folder = root:FindFirstChild(id) or Instance.new("Folder")
			folder.Name = id
			folder.Parent = root
			local old = folder:FindFirstChild(part)
			if old then
				old:Destroy()
			end
			-- uniform scale is fine (import units); anything else means a rotated import
			local r = mesh.Size / info.Size
			if info.Size.Magnitude > 0.5 and math.abs(r.X / r.Y - 1) > 0.1 then
				table.insert(distorted, `{id}/{part}`)
			end
			mesh.Name = part
			mesh.Size = info.Size
			mesh.CFrame = CFrame.new(info.Offset)
			mesh.Anchored = true
			mesh.CanCollide = false
			mesh.CanTouch = false
			mesh.CanQuery = false
			if info.Glow then
				local surface = mesh:FindFirstChildOfClass("SurfaceAppearance")
				if surface then
					surface:Destroy()
				end
				mesh.TextureID = ""
				mesh.Material = Enum.Material.Neon
				mesh.Color = info.Glow
			end
			mesh.Parent = folder
			moved += 1
		end
	end
end

-- remove only the now empty containers of our own items
for _, inst in workspace:GetDescendants() do
	if inst:IsA("Model") and inst.Parent and #inst:GetChildren() == 0 then
		local clean = string.gsub(inst.Name, "_Node$", "")
		if Manifest.Items[clean] or Manifest.Items[(string.match(clean, "^(.-)__") or "")] then
			inst:Destroy()
		end
	end
end
print(`[SetupImported] {moved} meshes filed under ReplicatedStorage.VisualAssets`)
if #distorted > 0 then
	warn(`[SetupImported] unexpected proportions, check import rotation: {table.concat(distorted, ", ")}`)
end
