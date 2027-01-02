--!strict
-- ModuleScript: ReplicatedStorage.Shared.GearVisuals
-- Puts armour (imported meshes, or the part-built models from Shared.Models) and weapons on an R15 character. Visuals only:
-- the SERVER calls this after it has checked ownership. Never trust a client request.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Manifest = require(script.Parent:WaitForChild("AssetManifest")) :: any
local Models = require(script.Parent.Models)
local Gems = require(script.Parent.Config.Gems)

local GearVisuals = {}
export type Slot = "Helmet" | "Chest" | "Legs" | "Boots"

local function templates(id: string): Folder?
	local root = ReplicatedStorage:FindFirstChild("VisualAssets")
	local found = root and root:FindFirstChild(id)
	return if found and found:IsA("Folder") then found else nil
end

local function holder(character: Model, name: string): Folder
	local old = character:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = character
	return folder
end

local function attach(template: BasePart, limb: BasePart, c0: CFrame, size: Vector3, parent: Instance)
	local part = template:Clone()
	part.Size = size
	part.Anchored = false
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	if part.Material ~= Enum.Material.Neon then
		part.Reflectance = 0.1 -- a layer of clear varnish on weapons and armor
	end
	part.CFrame = limb.CFrame * c0
	local weld = Instance.new("Weld")
	weld.Part0 = limb
	weld.Part1 = part
	weld.C0 = c0
	weld.Parent = part
	part.Parent = parent
end

function GearVisuals.RemoveArmor(character: Model, slot: Slot)
	local old = character:FindFirstChild("Armor_" .. slot)
	if old then
		old:Destroy()
	end
end

-- gemId e.g. "common_jade". Mixed sets work: every slot is independent.
function GearVisuals.EquipArmor(character: Model, gemId: string, slot: Slot): boolean
	local id = "armor_" .. gemId
	local item, source = Manifest.Items[id], templates(id)
	local folder = holder(character, "Armor_" .. slot)
	if not item or not source then
		local data = Models.Get(id)
		for _, piece in (if data then data.Pieces else {}) :: { any } do
			local ofSlot, limbName = string.match(piece.Group, "^(%a+)%-(%a+)")
			local limb = character:FindFirstChild(limbName or "")
			if ofSlot == slot and limb and limb:IsA("BasePart") then
				-- one scale per limb keeps turned parts undistorted
				local r = limb.Size / (Manifest.LimbSize[limbName] :: Vector3)
				local s = if limbName == "Head" then math.max(r.X, r.Y, r.Z) else (r.X * r.Y * r.Z) ^ (1 / 3)
				attach(Models.Part(piece), limb, CFrame.new(piece.Frame.Position * (if limbName == "Head" then Vector3.new(s, s, s) else r)) * piece.Frame.Rotation, piece.Size * s, folder)
			end
		end
		return false
	end
	for partName, info in item.Parts do
		if info.Slot == slot then
			local limb = character:FindFirstChild(info.Limb)
			local template = source:FindFirstChild(partName)
			if limb and limb:IsA("BasePart") and template and template:IsA("BasePart") then
				-- avatars have different proportions: scale with the real limb
				local ratio = limb.Size / (Manifest.LimbSize[info.Limb] :: Vector3)
				if info.Limb == "Head" then
					-- heads vary in shape; keep the helmet undistorted
					local s = math.max(ratio.X, ratio.Y, ratio.Z)
					ratio = Vector3.new(s, s, s)
				end
				attach(template, limb, CFrame.new(info.Offset * ratio), info.Size * ratio, folder)
			end
		end
	end
	return true
end

function GearVisuals.RemoveWeapon(character: Model)
	local old = character:FindFirstChild("WeaponVisual")
	if old then
		old:Destroy()
	end
end

-- kind = "sword" | "staff"
function GearVisuals.EquipWeapon(character: Model, kind: string, gemId: string): boolean
	local id = `{kind}_{gemId}`
	local item, source = Manifest.Items[id], templates(id)
	local hand = character:FindFirstChild("RightHand")
	if not hand or not hand:IsA("BasePart") then
		return false
	end
	local grip = hand:FindFirstChild("RightGripAttachment")
	local base = if grip and grip:IsA("Attachment") then grip.CFrame else CFrame.Angles(-math.pi / 2, 0, 0)
	if kind == "staff" then
		base *= CFrame.Angles(math.rad(75), 0, 0) -- carried almost upright
	end
	local folder = holder(character, "WeaponVisual")
	-- light trail of a swing; clients switch it on for a moment
	local low, high, trail = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
	local gem = Gems.ById[gemId]
	low.Name, high.Name, trail.Name = "TrailLow", "TrailHigh", "SwingTrail"
	low.CFrame, high.CFrame = base * CFrame.new(0, 1.2, 0), base * CFrame.new(0, 4.4, 0)
	for _, name in { "TrailLow", "TrailHigh" } do
		local old = hand:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	low.Parent, high.Parent = hand, hand
	trail.Attachment0, trail.Attachment1 = low, high
	trail.Color = ColorSequence.new(if gem then gem.Color else Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new(0.5, 1)
	trail.Lifetime = 0.18
	trail.LightEmission = 0.5
	trail.Enabled = false
	trail.Parent = folder
	if not item or not source then
		local data = Models.Get(id)
		for _, piece in (if data then data.Pieces else {}) :: { any } do
			attach(Models.Part(piece), hand, base * piece.Frame, piece.Size, folder)
		end
		if not data then -- the wooden starter sword
			local wood, dark = Color3.fromRGB(176, 124, 76), Color3.fromRGB(104, 66, 42)
			for _, e: any in {
				{ "B", 0.3, 1.1, 0.3, 0, 0, dark }, { "B", 1.5, 0.3, 0.4, 0, 0.6, dark }, { "B", 0.6, 2.4, 0.2, 0, 1.9, wood },
				{ "B", 0.14, 2.3, 0.26, 0, 1.9, Color3.fromRGB(206, 156, 104) }, { "B", 0.42, 0.42, 0.2, 0, 3.1, wood, 45 }, { "B", 0.45, 0.3, 0.45, 0, -0.65, dark },
			} do
				local piece = { Shape = e[1], Glow = false, Group = "Wood", Color = e[7], Size = Vector3.new(e[2], e[3], e[4]) }
				attach(Models.Part(piece), hand, base * CFrame.new(e[5], e[6], 0) * CFrame.Angles(0, 0, math.rad(e[8] or 0)), piece.Size, folder)
			end
		end
		return false
	end
	for partName, info in item.Parts do
		local template = source:FindFirstChild(partName)
		if template and template:IsA("BasePart") then
			attach(template, hand, base * CFrame.new(info.Offset), info.Size, folder)
		end
	end
	return true
end

return GearVisuals
