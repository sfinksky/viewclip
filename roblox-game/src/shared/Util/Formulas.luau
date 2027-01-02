--!strict
-- Pure maths, used by server (authoritative) and client (previews only).
local Config = script.Parent.Parent.Config
local Balance = require(Config.Balance)
local Gems = require(Config.Gems)
local Pets = require(Config.Pets)
local Weather = require(Config.Weather)
local Wheel = require(Config.Wheel)

local Formulas = {}
export type Gear = { Kind: string, Gem: string, Plus: number }

function Formulas.Round(x: number): number
	return math.floor(x + 0.5)
end

function Formulas.XpForNext(level: number): number
	if level < 10 then
		return Balance.FirstLevels[level]
	elseif level < 25 then
		return 220 + 25 * (level - 10)
	elseif level < 40 then
		return 500 + 45 * (level - 25)
	elseif level < 60 then
		return 1200 + 90 * (level - 40)
	elseif level < 80 then
		return 2500 + 140 * (level - 60)
	end
	return 5000 + 200 * (level - 80)
end

local function byPosition(gemId: string, span: { [string]: { number } }): number
	local gem = Gems.ById[gemId]
	local range, count = span[gem.Rarity], #Gems.ByRarity[gem.Rarity]
	return Formulas.Round(range[1] + (range[2] - range[1]) * (gem.Index - 1) / (count - 1))
end

function Formulas.IsWeapon(kind: string): boolean
	return kind == "Sword" or kind == "Staff"
end

-- Four whole numbers that always add up to the set score.
local function armorPiece(gemId: string, slot: string): number
	local total, used = byPosition(gemId, Balance.SetArmor), 0
	for _, name in Balance.ArmorSlots do
		local value = if name == "Boots" then total - used else Formulas.Round(total * Balance.ArmorShare[name])
		if name == slot then
			return value
		end
		used += value
	end
	return 0
end

-- damage for weapons, armor score for armor
function Formulas.GearValue(gear: Gear): number
	local base
	if gear.Gem == "wooden" then
		base = Balance.WoodenSwordDamage
	elseif gear.Kind == "Sword" then
		base = byPosition(gear.Gem, Balance.SwordDamage)
	elseif gear.Kind == "Staff" then
		base = Formulas.Round(byPosition(gear.Gem, Balance.SwordDamage) * Balance.StaffDamageFactor)
	else
		base = armorPiece(gear.Gem, gear.Kind)
	end
	return base * (1 + Balance.UpgradeBonus * gear.Plus)
end

function Formulas.CraftCost(kind: string, gemId: string): number
	local rarity = Gems.ById[gemId].Rarity
	return (if Formulas.IsWeapon(kind) then Balance.CraftWeapon[rarity] else Balance.CraftArmor[rarity]) or 0
end

function Formulas.UpgradeCost(gear: Gear): number?
	local share = Balance.UpgradeCost[gear.Plus + 1]
	if not share then
		return nil
	end
	local base = 100
	if gear.Gem ~= "wooden" then
		base = if Gems.ById[gear.Gem].Rarity == "Secret" then Balance.SecretUpgradeBase else Formulas.CraftCost(gear.Kind, gear.Gem)
	end
	return Formulas.Round(base * share)
end

function Formulas.ArmorScore(profile: any): (number, string?)
	local sum, first, same = 0, nil :: string?, true
	for _, slot in Balance.ArmorSlots do
		local gear = profile.Gear[profile.Equipped[slot] or ""]
		if gear then
			sum += Formulas.GearValue(gear)
			first = first or gear.Gem
			same = same and gear.Gem == first
		else
			same = false
		end
	end
	local set = if same then first else nil
	if set then
		sum *= 1 + Balance.SetBonus
	end
	return sum + profile.Stats.Defense * Balance.PerPoint.Defense, set
end

function Formulas.Reduction(score: number): number
	return math.min(Balance.MaxReduction, score / (score + 200))
end

function Formulas.MaxHealth(profile: any): number
	return Balance.BaseHealth + profile.Stats.Vitality * Balance.PerPoint.Vitality
end

function Formulas.AgilityBonus(profile: any): number
	return math.min(Balance.MaxAgilityBonus, profile.Stats.Agility * Balance.PerPoint.Agility)
end

-- mastery level of a weapon family (gem id) from its points
function Formulas.Mastery(points: number?): number
	return math.min(Balance.MaxMastery, math.floor(math.sqrt((points or 0) / Balance.MasteryStep)))
end
function Formulas.Luck(profile: any): number
	local done = 0
	for _ in profile.Quests do
		done += 1
	end
	return math.min(Balance.MaxLuck, 1 + done * Balance.LuckPerQuest)
end

-- gold per second of one owned pet, without any paid boost
function Formulas.PetRate(pet: any): number
	local info = pet and Pets.ById[pet.Pet]
	if not info then
		return 0
	end
	local mutation = Weather.ByMutation[pet.Mutation or ""]
	return info.GoldPerSecond * (if mutation then mutation.Factor else 1)
end
function Formulas.FarmSlots(profile: any): number
	return profile.Farm.Slots + (if profile.Entitlements.FarmSlot then 1 else 0) + (if profile.Entitlements.FarmSlot2 then 2 else 0)
end
function Formulas.Incubators(profile: any): number
	return profile.Incubators + (if profile.Entitlements.Incubator then 1 else 0)
end
function Formulas.LoadoutSlots(profile: any): number
	return Balance.Loadouts + (if profile.Entitlements.Loadouts then Balance.ExtraLoadouts else 0)
end
function Formulas.SizePrice(petId: string, size: string): number
	return math.max(Balance.SizeMinPrice[size], Pets.ById[petId].Price * Balance.SizePrice[size])
end

-- damage, cooldown, range, kind
function Formulas.Attack(profile: any): (number?, number?, number?, string?)
	local gear = profile.Gear[profile.Equipped.Weapon or ""]
	if not gear then
		return nil, nil, nil, nil
	end
	local staff = gear.Kind == "Staff"
	local stat = if staff then "Magic" else "Strength"
	local damage = Formulas.GearValue(gear) * (1 + profile.Stats[stat] * Balance.PerPoint[stat] + Formulas.Mastery(profile.Mastery[gear.Gem]) * Balance.MasteryBonus)
	local cooldown = (if staff then Balance.StaffCooldown else Balance.SwordCooldown) / (1 + Formulas.AgilityBonus(profile))
	return Formulas.Round(damage), cooldown, if staff then Balance.StaffRange else Balance.SwordRange, gear.Kind
end

-- Hatch progress between two UTC times. Nights count five times, offline too.
local function progressAt(t: number): number
	local day, night = Balance.DaySeconds, Balance.NightSeconds
	local cycles = math.floor(t / (day + night))
	local p = t - cycles * (day + night)
	return cycles * (day + night * Balance.NightHatchFactor) + math.min(p, day) + math.max(0, p - day) * Balance.NightHatchFactor
end
function Formulas.HatchProgress(from: number, to: number): number
	return if to > from then progressAt(to) - progressAt(from) else 0
end
-- seconds until the Lucky Wheel is free; quick = short times for testing in Studio
function Formulas.SpinWait(profile: any, now: number, quick: boolean?): number
	local spin = profile.Spin
	local first = (if quick then Wheel.Studio else Wheel.First) - spin.Played
	local again = if spin.Last then spin.Last + (if quick then Wheel.Studio else Wheel.Again) - now else 0
	return math.max(0, first, again)
end
function Formulas.IsNight(t: number): boolean
	return t % (Balance.DaySeconds + Balance.NightSeconds) >= Balance.DaySeconds
end

function Formulas.Comma(n: number): string
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = string.gsub(s, "^(%-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

return Formulas
