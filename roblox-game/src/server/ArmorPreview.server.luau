--!strict
-- TEST SCRIPT: ServerScriptService.ArmorPreview. Remove before release.
-- Dresses every joining player. Change the three values and press Play.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GearVisuals = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GearVisuals")) :: any

local ARMOR = "common_jade"
local WEAPON_KIND = "sword" -- or "staff"
local WEAPON = "common_jade"

if not RunService:IsStudio() then
	return
end

local function dress(player: Player, character: Model)
	if not player:HasAppearanceLoaded() then
		player.CharacterAppearanceLoaded:Wait()
	end
	for _, slot in { "Helmet", "Chest", "Legs", "Boots" } do
		GearVisuals.EquipArmor(character, ARMOR, slot)
	end
	GearVisuals.EquipWeapon(character, WEAPON_KIND, WEAPON)
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		dress(player, character)
	end)
	if player.Character then
		dress(player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
