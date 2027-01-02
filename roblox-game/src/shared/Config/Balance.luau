--!strict
-- All numbers of the game in one place. "TEST" marks starting values that playtests may change.
local Balance = {}

Balance.SchemaVersion = 2
Balance.MaxPlayers = 8
Balance.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Secret", "Eternal" }
Balance.RarityColor = {
	Common = Color3.fromHex("FFFFFF"),
	Uncommon = Color3.fromHex("68E57D"),
	Rare = Color3.fromHex("429BFF"),
	Epic = Color3.fromHex("BC6CFF"),
	Legendary = Color3.fromHex("FFB82E"),
	Mythical = Color3.fromHex("FF5050"),
	Secret = Color3.fromHex("000000"), -- always on a light plate
	Eternal = Color3.fromHex("00BFCF"),
} :: { [string]: Color3 }

-- Economy
Balance.GemValue = { Common = 5, Uncommon = 20, Rare = 75, Epic = 350, Legendary = 3750, Mythical = 12000, Secret = 150000 } :: { [string]: number }
Balance.CraftWeapon = { Common = 100, Uncommon = 250, Rare = 800, Epic = 3000, Legendary = 15000, Mythical = 75000 } :: { [string]: number }
Balance.CraftArmor = { Common = 60, Uncommon = 200, Rare = 600, Epic = 2200, Legendary = 10000, Mythical = 50000 } :: { [string]: number }
Balance.SecretUpgradeBase = 150000 -- TEST
Balance.UpgradeCost = { 0.2, 0.3, 0.4, 0.5, 0.6 } -- share of the crafting price for +1..+5
Balance.UpgradeBonus = 0.1 -- per level, additive
Balance.MaxUpgrade = 5

-- Gear
Balance.SwordDamage = { Common = { 12, 18 }, Uncommon = { 22, 30 }, Rare = { 40, 55 }, Epic = { 80, 105 }, Legendary = { 170, 220 }, Mythical = { 300, 380 }, Secret = { 500, 650 } } :: { [string]: { number } }
Balance.SetArmor = { Common = { 10, 20 }, Uncommon = { 25, 40 }, Rare = { 50, 75 }, Epic = { 90, 130 }, Legendary = { 150, 200 }, Mythical = { 220, 300 }, Secret = { 350, 500 } } :: { [string]: { number } }
Balance.WoodenSwordDamage = 10
Balance.StaffDamageFactor = 1.2
Balance.ArmorSlots = { "Helmet", "Chest", "Legs", "Boots" }
Balance.ArmorShare = { Helmet = 0.2, Chest = 0.35, Legs = 0.25, Boots = 0.2 } :: { [string]: number }
Balance.SetBonus = 0.1 -- TEST

-- Combat (TEST)
Balance.SwordCooldown = 0.9
Balance.StaffCooldown = 1.2
Balance.SwordRange = 10
Balance.StaffRange = 45
Balance.ProjectileSpeed = 90
Balance.MaxReduction = 0.65

-- Progression
Balance.LevelCap = 100
Balance.BaseHealth = 100
Balance.PointsPerLevel = 3
Balance.Stats = { "Strength", "Agility", "Defense", "Vitality", "Magic" }
-- TEST: effect of one point
Balance.PerPoint = { Strength = 0.02, Magic = 0.02, Agility = 0.005, Defense = 2, Vitality = 5 } :: { [string]: number }
Balance.MaxAgilityBonus = 0.3

-- Pets
Balance.HatchSeconds = { Common = 5, Uncommon = 15, Rare = 30, Epic = 120, Legendary = 600, Mythical = 3600, Secret = 18000, Eternal = 28800 } :: { [string]: number }
Balance.DaySeconds = 270
Balance.NightSeconds = 30
Balance.NightHatchFactor = 5
Balance.StartFarmSlots = 2
Balance.FarmSlotPrice = { [3] = 2500, [4] = 25000, [5] = 150000 } :: { [number]: number } -- TEST
Balance.StartIncubators = 1
Balance.IncubatorPrice = { [2] = 10000, [3] = 100000 } :: { [number]: number } -- TEST
Balance.EggLevel = { Common = 1, Uncommon = 10, Rare = 25, Epic = 40, Legendary = 60, Mythical = 70, Secret = 80, Eternal = 95 } :: { [string]: number } -- TEST
Balance.MaxReserved = 3
-- Size is only looks: a fixed price, no better income.
Balance.Sizes = { "Normal", "Giant", "Titan" }
Balance.SizeScale = { Normal = 1, Giant = 1.45, Titan = 2 } :: { [string]: number }
Balance.SizePrice = { Giant = 2, Titan = 5 } :: { [string]: number } -- TEST: times the egg price ...
Balance.SizeMinPrice = { Giant = 5000, Titan = 25000 } :: { [string]: number } -- ... but at least this
Balance.MaxEggs = 30
Balance.MaxPets = 200
Balance.MaxGear = 400

-- Parties and harder runs (TEST)
Balance.MaxParty = 3
Balance.PartyHealth = { 1, 1.65, 2.3 }
Balance.PartyDamage = { 1, 1.1, 1.2 }
Balance.FriendXp = 0.1
Balance.Hard = { Health = 1.6, Damage = 1.35, Reward = 1.5 }
Balance.SecretChance = 0.02 -- once per completed S run, never changed by luck or purchases
Balance.LuckPerQuest = 0.02 -- free luck for normal gems, from finished quests
Balance.MaxLuck = 2

-- Weapon mastery: defeating enemies with a weapon family (TEST)
Balance.MaxMastery = 10
Balance.MasteryBonus = 0.01
Balance.MasteryStep = 15 -- level n needs 15 * n * n points
Balance.MasteryPoints = { 1, 2, 8 } -- per enemy of wave 1, 2 and boss

Balance.Loadouts = 2
Balance.ExtraLoadouts = 3

-- World boss (TEST): every hit counts the same, so all levels can help
Balance.WorldBoss = { HitsPerPlayer = 90, MinHits = 10, Gold = 400, Xp = 200, DamageShare = 0.14, StaffHit = 1.3 }

-- coins that lie around in the village
Balance.Coin = { Reach = 6, Back = 45 } -- studs, seconds until it is back
function Balance.CoinGold(level: number): number
	return 2 + math.floor(level / 2)
end

return Balance
