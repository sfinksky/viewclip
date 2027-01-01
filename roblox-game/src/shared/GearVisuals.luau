--!strict
-- ModuleScript: ReplicatedStorage.Shared.GearVisuals
-- Puts imported armour and weapons on an R15 character. Visuals only:
-- the SERVER calls this after it has checked ownership. Never trust a client request.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Manifest = require(script.Parent:WaitForChild("AssetManifest")) :: any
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
	part.CFrame = limb.CFrame * c0
	local weld = Instance.new("Weld")
	weld.Part0 = limb
	weld.Part1 = part
	weld.C0 = c0
	weld.Parent = part
	part.Parent = parent
end

-- PLACEHOLDER look until the Blender meshes are imported: plain blocks in the gem's colours.
local function block(size: Vector3, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = "Placeholder"
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end
local BLOCKS = { -- slot -> limb -> size (share of limb), offset (share of limb), use gem colour
	Helmet = { { "Head", Vector3.new(1.12, 0.45, 1.12), Vector3.new(0, 0.42, 0), false }, { "Head", Vector3.new(0.25, 0.25, 0.2), Vector3.new(0, 0.45, -0.6), true } },
	Chest = {
		{ "UpperTorso", Vector3.new(1.1, 1.04, 1.16), Vector3.zero, false }, { "UpperTorso", Vector3.new(0.25, 0.3, 0.2), Vector3.new(0, 0.15, -0.6), true },
		{ "LeftUpperArm", Vector3.new(1.2, 0.7, 1.2), Vector3.new(0, 0.2, 0), false }, { "RightUpperArm", Vector3.new(1.2, 0.7, 1.2), Vector3.new(0, 0.2, 0), false },
	},
	Legs = { { "LowerTorso", Vector3.new(1.1, 1.1, 1.14), Vector3.zero, false }, { "LeftUpperLeg", Vector3.new(1.1, 0.9, 1.1), Vector3.zero, false }, { "RightUpperLeg", Vector3.new(1.1, 0.9, 1.1), Vector3.zero, false } },
	Boots = { { "LeftFoot", Vector3.new(1.14, 1.2, 1.14), Vector3.zero, false }, { "RightFoot", Vector3.new(1.14, 1.2, 1.14), Vector3.zero, false }, { "LeftLowerLeg", Vector3.new(1.12, 0.5, 1.12), Vector3.new(0, -0.2, 0), false }, { "RightLowerLeg", Vector3.new(1.12, 0.5, 1.12), Vector3.new(0, -0.2, 0), false } },
} :: { [string]: { { any } } }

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
		local gem = Gems.ById[gemId]
		for _, b in if gem then BLOCKS[slot] else {} do
			local limb = character:FindFirstChild(b[1])
			if limb and limb:IsA("BasePart") then
				attach(block(limb.Size, if b[4] then gem.Color else gem.Cloth, if b[4] then Enum.Material.Neon else nil), limb, CFrame.new(limb.Size * b[3]), limb.Size * b[2], folder)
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
	if not item or not source then
		local gem = Gems.ById[gemId]
		local blade = if gem then Color3.fromRGB(196, 200, 212) else Color3.fromRGB(176, 124, 76)
		local wood, color = Color3.fromRGB(104, 66, 42), if gem then gem.Color else Color3.fromRGB(134, 90, 56)
		local function piece(size: Vector3, offset: CFrame, tint: Color3, material: Enum.Material?)
			attach(block(size, tint, material), hand, base * offset, size, folder)
		end
		if kind == "staff" then
			piece(Vector3.new(0.28, 5, 0.28), CFrame.new(0, 0.3, 0), wood, Enum.Material.Wood)
			piece(Vector3.new(0.8, 1.1, 0.8), CFrame.new(0, 3.2, 0) * CFrame.Angles(0, math.rad(45), 0), color, Enum.Material.Neon)
		else
			piece(Vector3.new(0.3, 1.1, 0.3), CFrame.new(0, 0, 0), wood, Enum.Material.Wood)
			piece(Vector3.new(1.5, 0.3, 0.4), CFrame.new(0, 0.6, 0), color)
			piece(Vector3.new(0.55, 2.8, 0.18), CFrame.new(0, 2.1, 0), blade, if gem then Enum.Material.Metal else Enum.Material.Wood)
			piece(Vector3.new(0.39, 0.39, 0.18), CFrame.new(0, 3.5, 0) * CFrame.Angles(0, 0, math.rad(45)), blade, if gem then Enum.Material.Metal else Enum.Material.Wood)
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
