--!strict
-- ModuleScript: ReplicatedStorage.Shared.GearVisuals
-- Puts imported armour and weapons on an R15 character. Visuals only:
-- the SERVER calls this after it has checked ownership. Never trust a client request.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Manifest = require(script.Parent:WaitForChild("AssetManifest")) :: any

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
	if not item or not source then
		warn(`[GearVisuals] {id} is missing - import it and run SetupImported first`)
		return false
	end
	local folder = holder(character, "Armor_" .. slot)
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
	if not item or not source or not hand or not hand:IsA("BasePart") then
		warn(`[GearVisuals] cannot equip {id}`)
		return false
	end
	local grip = hand:FindFirstChild("RightGripAttachment")
	local base = if grip and grip:IsA("Attachment") then grip.CFrame else CFrame.Angles(-math.pi / 2, 0, 0)
	if kind == "staff" then
		base *= CFrame.Angles(math.rad(75), 0, 0) -- carried almost upright
	end
	local folder = holder(character, "WeaponVisual")
	for partName, info in item.Parts do
		local template = source:FindFirstChild(partName)
		if template and template:IsA("BasePart") then
			attach(template, hand, base * CFrame.new(info.Offset), info.Size, folder)
		end
	end
	return true
end

return GearVisuals
