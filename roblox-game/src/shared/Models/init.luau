--!nonstrict
-- Ready-made models built from plain Roblox parts. The data in Models/* was converted
-- automatically from the Blender files (blender/parts.py), so no mesh import is needed.
local Models = {}
local FOLDERS = { gem = "Gems", sword = "Swords", staff = "Staffs", armor = "Armor", pet = "Pets", egg = "Eggs", mob = "Monsters" }

-- same alphabet as in parts.py: 84 printable characters
local VALUE, BASE = {}, 0
for code = 35, 125 do
	local ch = string.char(code)
	if BASE < 84 and ch ~= "\\" and ch ~= "]" and ch ~= "|" and ch ~= ";" then
		VALUE[code] = BASE
		BASE += 1
	end
end
local HALF = BASE * BASE // 2
local RECORD = 22 -- kind, group, colour (2), position (6), size (6), rotation (6)

local libraries = {}
local RarityEggs = require(script.RarityEggs)
local Things = require(script.Things)
local function library(kind)
	local lib = libraries[kind]
	if not lib and FOLDERS[kind] then
		local raw = require(script:FindFirstChild(FOLDERS[kind]))
		lib = { Lines = {}, Colors = {}, Done = {} }
		for hex in string.gmatch(raw.Palette, "%x%x%x%x%x%x") do
			table.insert(lib.Colors, Color3.fromHex(hex))
		end
		local texts = { raw.Data }
		while script:FindFirstChild(FOLDERS[kind] .. #texts + 1) do -- same palette, more lines
			table.insert(texts, require(script:FindFirstChild(FOLDERS[kind] .. #texts + 1)).Data)
		end
		for _, text in texts do
			for line in string.gmatch(text, "[^\n]+") do
				local id, names, joints, body = string.match(line, "^([^|]*)|([^|]*)|([^|]*)|(.*)$")
				lib.Lines[id] = { names, joints, body }
			end
		end
		libraries[kind] = lib
	end
	return lib
end

-- { Pieces = { { Shape, Glow, Group, Color, Frame, Size } }, Joints = { [group] = Vector3 } } or nil
function Models.Get(id: string): any
	if id == "mob_crystal_colossus" then
		return require(script.Colossus)
	elseif RarityEggs[id] or Things[id] then
		return RarityEggs[id] or Things[id]
	end
	local lib = library(string.match(id, "^%a+"))
	local line = lib and lib.Lines[id]
	if not line then
		return nil
	elseif lib.Done[id] then
		return lib.Done[id]
	end
	local names, body, pieces = string.split(line[1], ","), line[3], {}
	for at = 1, #body, RECORD do
		local b = { string.byte(body, at, at + RECORD - 1) }
		local function number(i, scale)
			return (VALUE[b[i]] * BASE + VALUE[b[i + 1]] - HALF) / scale
		end
		local shape = string.char(b[1])
		local turn = Vector3.new(number(17, 1100), number(19, 1100), number(21, 1100))
		local frame = CFrame.new(number(5, 200), number(7, 200), number(9, 200))
		if turn.Magnitude > 1e-4 then
			frame *= CFrame.fromAxisAngle(turn.Unit, turn.Magnitude)
		end
		table.insert(pieces, {
			Shape = string.upper(shape), Glow = shape == string.lower(shape), Group = names[VALUE[b[2]] + 1], Color = lib.Colors[VALUE[b[3]] * BASE + VALUE[b[4]] + 1],
			Frame = frame, Size = Vector3.new(number(11, 200) + 17, number(13, 200) + 17, number(15, 200) + 17),
		})
	end
	local joints = {}
	for name, x, y, z in string.gmatch(line[2], "(%w+) (%S+) (%S+) ([^;%s]+)") do
		joints[name] = Vector3.new(tonumber(x), tonumber(y), tonumber(z))
	end
	lib.Done[id] = { Pieces = pieces, Joints = joints }
	return lib.Done[id]
end
function Models.Has(id: string): boolean
	local lib = library(string.match(id, "^%a+"))
	return lib ~= nil and lib.Lines[id] ~= nil
end

function Models.Part(piece: any, scale: number?, tint: Color3?): any
	local part = Instance.new(if piece.Shape == "W" then "WedgePart" else "Part")
	part.Name = piece.Group
	part.Size = piece.Size * (scale or 1)
	part.Color = if tint then piece.Color:Lerp(tint, 0.45) else piece.Color
	part.Material = if piece.Glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = piece.Size.Magnitude > 1.2
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if piece.Shape == "C" then
		part.Shape = Enum.PartType.Cylinder
	elseif piece.Shape == "E" then
		local s = piece.Size
		if math.max(s.X, s.Y, s.Z) < math.min(s.X, s.Y, s.Z) * 1.1 then
			part.Shape = Enum.PartType.Ball
		else
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
	end
	return part
end

-- A still model for shops, icons and decoration.
function Models.Build(id: string, cf: CFrame, scale: number?): Model
	local data = Models.Get(id)
	local model = Instance.new("Model")
	model.Name = id
	for _, piece in if data then data.Pieces else {} do
		local part = Models.Part(piece, scale)
		part.Anchored = true
		part.CFrame = cf * CFrame.new(piece.Frame.Position * (scale or 1)) * piece.Frame.Rotation
		part.Parent = model
	end
	return model
end

return Models
