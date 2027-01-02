--!nonstrict
-- The dungeon floor shines like a wet road: a darker copy of everything bright stands upside down under a glass floor.
-- Only on this player's screen, nothing moves, so it costs very little. Off with "Fewer effects".
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Scene = require(script.Parent:WaitForChild("Scene"))
local Mirror = {}
local DARK = Color3.fromRGB(14, 9, 32)
local MOST = 260 -- copies in one dungeon
local SKIP = { Floor = true, FloorInner = true, FloorSeal = true, Stud = true, Barrier = true, Under = true }
local now = nil -- { Arena, Folder, Old, Count }

local function plain(parent, name, size, cf, color)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end

-- Mirrors a place at the height y. Boxes, balls, cylinders and wedges all look the same when their left and
-- right side are swapped; together with the mirror this is an ordinary turn again.
function Mirror.Flip(cf: CFrame, y: number): CFrame
	local px, py, pz, a, b, c, d, e, f, g, h, i = cf:GetComponents()
	return CFrame.new(px, 2 * y - py, pz, -a, b, c, d, -e, -f, -g, h, i)
end

function Mirror.Clear()
	if now then
		now.Folder:Destroy()
		for part, old in now.Old do
			if part.Parent then
				part.Transparency, part.Color = old[1], old[2]
			end
		end
		now = nil
	end
end
local function build(arena, floor, color)
	local folder = Instance.new("Folder")
	folder.Name = "Mirror"
	now = { Arena = arena, Folder = folder, Old = {}, Count = 0, Size = #arena:GetChildren() }
	local function glass(part, clear)
		now.Old[part] = { part.Transparency, part.Color }
		part.Transparency, part.Color = clear, part.Color:Lerp(DARK, 0.4) -- wet ground is darker
	end
	local top, wide = floor.CFrame.Position.Y + 0.4, floor.Size.Y
	local list = {}
	for _, part in arena:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		elseif part.Name == "Floor" then
			glass(part, 0.5)
		elseif part.Name == "FloorInner" then
			glass(part, 1) -- one sheet of glass is enough
		elseif part.Name == "FloorSeal" or part.Name == "Stud" then
			glass(part, if part.Name == "Stud" then 0.8 else 0.45)
		elseif part.Name == "Under" then
			glass(part, 1)
		elseif not SKIP[part.Name] and part.Transparency < 0.5 and part.CFrame.Position.Y > top + 0.8 then
			local s = part.Size
			table.insert(list, { Part = part, Worth = s.X * s.Y * s.Z / math.max(0.3, math.min(s.X, s.Y, s.Z)) * (if part.Material == Enum.Material.Neon then 30 else 1) })
		end
	end
	table.sort(list, function(a, b)
		return a.Worth > b.Worth
	end)
	for i = 1, math.min(MOST, #list) do -- what glows and what is big comes first
		local part = list[i].Part
		local copy = part:Clone()
		for _, child in copy:GetChildren() do
			if not child:IsA("SpecialMesh") then -- the mesh is its shape; lights and signs stay up
				child:Destroy()
			end
		end
		local neon = part.Material == Enum.Material.Neon
		copy.CFrame, copy.Color = Mirror.Flip(part.CFrame, top), part.Color:Lerp(DARK, if neon then 0.08 else 0.25)
		copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch, copy.CastShadow = true, false, false, false, false
		copy.Parent = folder
		now.Count += 1
	end
	local middle = CFrame.new(floor.CFrame.Position)
	local deep = plain(folder, "Deep", Vector3.new(1, wide * 1.7, wide * 1.7), middle * CFrame.new(0, -44, 0) * CFrame.Angles(0, 0, math.pi / 2), DARK)
	deep.Shape = Enum.PartType.Cylinder
	-- light falls in from above
	local lamp = plain(folder, "Shafts", Vector3.new(1, 1, 1), middle, DARK)
	lamp.Transparency = 1
	for k = 0, 4 do
		local turn = k * math.pi * 0.4 + 0.5
		local far = wide * 0.33
		local up, down = Instance.new("Attachment"), Instance.new("Attachment")
		up.Position = Vector3.new(math.sin(turn) * far * 0.7, 34, math.cos(turn) * far * 0.7)
		down.Position = Vector3.new(math.sin(turn + 0.18) * far, 0.6, math.cos(turn + 0.18) * far)
		up.Parent, down.Parent = lamp, lamp
		for layer = 1, 3 do -- three sheets in one another: soft edges
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = up, down
			beam.Width0, beam.Width1 = 5 - layer * 1.2, 15 - layer * 3.6
			beam.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.45))
			beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.94), NumberSequenceKeypoint.new(0.5, 0.96), NumberSequenceKeypoint.new(1, 1) })
			beam.LightEmission, beam.LightInfluence, beam.FaceCamera, beam.Segments = 0.8, 0, true, 1
			beam.Parent = lamp
		end
	end
	folder.Parent = Workspace
end

-- called again and again: the right dungeon, and all its parts have arrived
function Mirror.Update(theme, color)
	local arenas, root = Workspace:FindFirstChild("ActiveDungeons"), Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local arena, floor = nil, nil
	if theme and theme ~= "World" and arenas and root and not Scene.Settings.ReducedEffects then -- the World Boss stands on grass
		for _, each in arenas:GetChildren() do
			local ground = each:FindFirstChild("Floor")
			if ground and (ground.CFrame.Position - root.CFrame.Position).Magnitude < 110 then
				arena, floor = each, ground
			end
		end
	end
	if now and (now.Arena ~= arena or now.Size ~= #arena:GetChildren()) then
		Mirror.Clear()
	end
	if arena and not now then
		build(arena, floor, color)
	end
end
function Mirror.Count()
	return if now then now.Count else 0
end
return Mirror
