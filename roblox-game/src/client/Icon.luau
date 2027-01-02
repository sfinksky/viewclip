--!nonstrict
-- Small 3D pictures for the menus: the real models in a ViewportFrame.
-- Every picture is built once and reused, because menus are redrawn often.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Models = require(Shared.Models)
local Icon = {}
local cache, used, waiting = {}, {}, {}
local RunService = game:GetService("RunService")

-- where the limbs of a standing character are, to put armour pieces together
local LIMBS = { Head = { 0, 1.5 }, UpperTorso = { 0, 0 }, LowerTorso = { 0, -1 }, UpperArm = { 1.5, 0.2 }, LowerArm = { 1.5, -0.7 }, Hand = { 1.5, -1.4 }, UpperLeg = { 0.5, -1.8 }, LowerLeg = { 0.5, -3 }, Foot = { 0.5, -3.8 } }
local function limbAt(name)
	if LIMBS[name] then
		return Vector3.new(LIMBS[name][1], LIMBS[name][2], 0)
	end
	local side, limb = string.match(name, "^(%a-t)(%u%a+)$") -- LeftFoot, RightUpperArm
	local at = limb and LIMBS[limb]
	return if at then Vector3.new(at[1] * (if side == "Left" then -1 else 1), at[2], 0) else Vector3.zero
end

local function build(id, slot)
	local data = Models.Get(id)
	if not data then
		return nil
	end
	local view, model = Instance.new("ViewportFrame"), Instance.new("Model")
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(190, 186, 196)
	view.LightColor = Color3.fromRGB(255, 250, 236)
	view.LightDirection = Vector3.new(0.5, -1, 0.9)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, piece in data.Pieces do
		local ofSlot, limb = string.match(piece.Group, "^(%a+)%-(%a+)")
		if not slot or ofSlot == slot then
			local part = Models.Part(piece)
			part.Anchored = true
			part.CFrame = (if slot then CFrame.new(limbAt(limb)) else CFrame.new()) * piece.Frame
			local at, r = part.CFrame.Position, math.min(piece.Size.Magnitude, math.max(piece.Size.X, piece.Size.Y, piece.Size.Z) * 1.1) / 2
			low, high = low:Min(at - Vector3.one * r), high:Max(at + Vector3.one * r)
			part.Parent = model
		end
	end
	local center, size = (low + high) / 2, high - low
	local camera = Instance.new("Camera")
	camera.FieldOfView = 20
	local long = string.match(id, "^sword") or string.match(id, "^staff")
	local distance = math.max(size.X, size.Y, size.Z * 0.8) * (if long then 2.6 else 2.9) + 0.5
	local eye = center + Vector3.new(-0.5, 0.35, -1).Unit * distance
	camera.CFrame = CFrame.lookAt(eye, center) * (if long then CFrame.Angles(0, 0, math.rad(40)) else CFrame.new())
	camera.Parent = view
	view.CurrentCamera = camera
	model.Parent = view
	return view
end

-- a picture that stays, for the buttons on the screen
function Icon.Single(id, slot, props)
	local view = build(id, slot)
	if view then
		for name, value in props do
			view[name] = value
		end
	end
	return view
end

-- Call before the rows are destroyed: pictures go back into the box.
function Icon.Collect()
	for _, view in used do
		view.Parent = nil
	end
	table.clear(used)
	table.clear(waiting)
end
-- id: model id; slot: armour slot or nil
local function place(each)
	for copy = 1, 4 do -- the same picture may be needed twice
		local name = `{each.Id}/{tostring(each.Slot)}{copy}`
		if cache[name] == nil then
			if each.Ready then
				return false -- has to be built: later
			end
			cache[name] = build(each.Id, each.Slot) or false
		end
		local view = cache[name]
		if view and not used[name] then
			used[name] = view
			view.Position = each.Position
			view.Size = each.Size
			view.ZIndex = each.Z
			view.ImageColor3 = if each.Dark then Color3.fromRGB(34, 28, 58) else Color3.new(1, 1, 1) -- dark: only the shape, not found yet
			view.Parent = each.Parent
			return true
		end
	end
	return true
end
-- The models have many pieces, so new pictures appear one after the other instead of stopping the game.
RunService.Heartbeat:Connect(function()
	local start = os.clock()
	while waiting[1] and os.clock() - start < 0.004 do
		place(table.remove(waiting, 1))
	end
end)
function Icon.Put(id, slot, parent, position, size, z, dark)
	if not Models.Get(id) then
		return false
	end
	local each = { Id = id, Slot = slot, Parent = parent, Position = position, Size = size, Z = z, Dark = dark, Ready = true }
	if not place(each) then
		each.Ready = nil
		table.insert(waiting, each)
	end
	return true
end
return Icon
