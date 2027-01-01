--!strict
-- Every change to a player's profile. No Roblox services in here, so each rule can be
-- tested on its own. A rule first checks everything and only then changes anything:
-- either the whole transaction happens or nothing does.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Gems = require(Shared.Config.Gems)
local Pets = require(Shared.Config.Pets)
local Dungeons = require(Shared.Config.Dungeons)
local Text = require(Shared.Config.Text)
local Formulas = require(Shared.Util.Formulas)

local E = Text.Error
local Rules = {}
type Profile = any

function Rules.NewProfile(now: number): Profile
	return {
		SchemaVersion = Balance.SchemaVersion,
		Gold = 0, Level = 1, Xp = 0, Points = 0,
		Stats = { Strength = 0, Agility = 0, Defense = 0, Vitality = 0, Magic = 0 },
		Gems = {}, -- gemId -> amount
		Gear = { g1 = { Kind = "Sword", Gem = "wooden", Plus = 0 } },
		Equipped = { Weapon = "g1" }, -- slot -> gear key
		Pets = {}, -- key -> { Pet }
		Eggs = {}, -- key -> { Egg, Start? } (Start = incubating since)
		NextKey = 2,
		Farm = { Slots = Balance.StartFarmSlots, Placed = {}, LastAccrual = now, Pending = 0 },
		Index = { Gems = {}, Pets = {} },
		Progress = { HighestRank = "", Clears = {} },
		Tutorial = { Step = 1, Done = false, Flags = {}, FirstClear = false },
		Settings = { ReducedEffects = false },
	}
end

-- Fills in fields that were added later. Unknown gear/pets stay stored but are never used.
function Rules.Normalize(saved: Profile, now: number): Profile
	local function fill(target: any, default: any)
		for key, value in default do
			if target[key] == nil then
				target[key] = value
			elseif type(value) == "table" and type(target[key]) == "table" and next(value) ~= nil and key ~= "Gear" and key ~= "Equipped" then
				fill(target[key], value)
			end
		end
	end
	fill(saved, Rules.NewProfile(now))
	saved.SchemaVersion = Balance.SchemaVersion
	for slot, key in table.clone(saved.Equipped) do
		if not saved.Gear[key] then
			saved.Equipped[slot] = nil
		end
	end
	return saved
end

local function newKey(p: Profile, prefix: string): string
	local key = prefix .. p.NextKey
	p.NextKey += 1
	return key
end
local function count(t: any): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-------------------------------------------------------------- tutorial
function Rules.Tutorial(p: Profile, event: string)
	local t = p.Tutorial
	if t.Done then
		return
	end
	t.Flags[event] = true
	while Text.Tutorial[t.Step] and t.Flags[Text.Tutorial[t.Step].Event] do
		t.Step += 1
	end
	t.Done = Text.Tutorial[t.Step] == nil
end
function Rules.SkipTutorial(p: Profile): (boolean, string?)
	p.Tutorial.Done = true
	return true, nil
end

-------------------------------------------------------------- farm ledger
function Rules.GoldPerSecond(p: Profile): number
	local sum = 0
	for _, key in p.Farm.Placed do
		local pet = p.Pets[key] and Pets.ById[p.Pets[key].Pet]
		if pet then
			sum += pet.GoldPerSecond
		end
	end
	return sum
end
-- Books the time since the last call. Must run BEFORE anything changes the rate.
function Rules.Accrue(p: Profile, now: number)
	local farm = p.Farm
	if now > farm.LastAccrual then
		farm.Pending += Rules.GoldPerSecond(p) * (now - farm.LastAccrual)
		farm.LastAccrual = now
	end
end
function Rules.Collect(p: Profile, now: number): (boolean, string?, number?)
	Rules.Accrue(p, now)
	local whole = math.floor(p.Farm.Pending + 1e-6)
	if whole < 1 then
		return false, E.NothingToCollect, nil
	end
	p.Farm.Pending = math.max(0, p.Farm.Pending - whole) -- the fraction stays
	p.Gold += whole
	return true, `+{Formulas.Comma(whole)} gold`, whole
end
function Rules.BuyFarmSlot(p: Profile): (boolean, string?)
	local price = Balance.FarmSlotPrice[p.Farm.Slots + 1]
	if not price then
		return false, E.Invalid
	elseif p.Gold < price then
		return false, E.Gold
	end
	p.Gold -= price
	p.Farm.Slots += 1
	return true, "New farm slot unlocked!"
end

-------------------------------------------------------------- progress
function Rules.AddXp(p: Profile, amount: number): number
	local before = p.Level
	p.Xp += amount
	while p.Level < Balance.LevelCap and p.Xp >= Formulas.XpForNext(p.Level) do
		p.Xp -= Formulas.XpForNext(p.Level)
		p.Level += 1
		p.Points += Balance.PointsPerLevel
	end
	if p.Level >= Balance.LevelCap then
		p.Xp = 0
	end
	return p.Level - before
end
function Rules.SpendPoint(p: Profile, stat: unknown): (boolean, string?)
	if type(stat) ~= "string" or not table.find(Balance.Stats, stat) then
		return false, E.Invalid
	elseif p.Points < 1 then
		return false, E.NoPoints
	end
	p.Points -= 1
	p.Stats[stat] += 1
	Rules.Tutorial(p, "SpendPoint")
	return true, nil
end

-------------------------------------------------------------- gems
function Rules.AddGem(p: Profile, gemId: string, amount: number)
	p.Gems[gemId] = (p.Gems[gemId] or 0) + amount
	p.Index.Gems[gemId] = true
end
function Rules.RollGem(dungeon: any, random: () -> number): string
	local roll, rarity = random(), dungeon.Loot[1][1]
	for _, entry in dungeon.Loot do
		rarity = entry[1]
		roll -= entry[2]
		if roll < 0 then
			break
		end
	end
	local pool = Gems.ByRarity[rarity]
	return pool[math.min(#pool, math.floor(random() * #pool) + 1)].Id
end
function Rules.SellGem(p: Profile, gemId: unknown, amount: unknown, confirmed: unknown): (boolean, string?)
	local gem = if type(gemId) == "string" then Gems.ById[gemId] else nil
	if not gem or type(amount) ~= "number" or amount ~= amount or amount < 1 or amount > 1e6 or amount % 1 ~= 0 then
		return false, E.Invalid
	elseif (p.Gems[gem.Id] or 0) < amount then
		return false, E.NotOwned
	elseif Balance.GemValue[gem.Rarity] >= Balance.GemValue.Legendary and confirmed ~= true then
		return false, E.Confirm
	end
	if not p.Tutorial.Done and not p.Tutorial.Flags.CraftArmor and gem.Rarity == "Common" then
		local commons = -amount
		for id, n in p.Gems do
			if Gems.ById[id] and Gems.ById[id].Rarity == "Common" then
				commons += n
			end
		end
		if commons < 1 then
			return false, E.KeepGem
		end
	end
	local value = Balance.GemValue[gem.Rarity] * amount
	p.Gems[gem.Id] -= amount
	if p.Gems[gem.Id] == 0 then
		p.Gems[gem.Id] = nil
	end
	p.Gold += value
	Rules.Tutorial(p, "SellGem")
	return true, `Sold {amount}x {gem.Name} for {Formulas.Comma(value)} gold`
end

-------------------------------------------------------------- gear
function Rules.Craft(p: Profile, kind: unknown, gemId: unknown, confirmed: unknown): (boolean, string?)
	local gem = if type(gemId) == "string" then Gems.ById[gemId] else nil
	if not gem or type(kind) ~= "string" or not (Formulas.IsWeapon(kind) or Balance.ArmorShare[kind]) then
		return false, E.Invalid
	end
	local secret = gem.Rarity == "Secret"
	local cost = Formulas.CraftCost(kind, gem.Id)
	local armor = not Formulas.IsWeapon(kind)
	local kinds = if secret and armor then Balance.ArmorSlots else { kind } -- one Secret gem = whole set
	if (p.Gems[gem.Id] or 0) < 1 then
		return false, E.Gem
	elseif p.Gold < cost then
		return false, E.Gold
	elseif count(p.Gear) + #kinds > Balance.MaxGear then
		return false, E.BagFull
	elseif secret and confirmed ~= true then
		return false, E.Confirm
	end
	p.Gems[gem.Id] -= 1
	if p.Gems[gem.Id] == 0 then
		p.Gems[gem.Id] = nil
	end
	p.Gold -= cost
	for _, each in kinds do
		p.Gear[newKey(p, "g")] = { Kind = each, Gem = gem.Id, Plus = 0 }
	end
	if armor then
		Rules.Tutorial(p, "CraftArmor")
	end
	return true, `Crafted {gem.Name} {if #kinds > 1 then "Armor Set" else kind}!`
end
function Rules.Upgrade(p: Profile, key: unknown, expectedPlus: unknown): (boolean, string?)
	local gear = if type(key) == "string" then p.Gear[key] else nil
	if not gear then
		return false, E.NotOwned
	elseif expectedPlus ~= gear.Plus then -- a second click on an old screen must not buy twice
		return false, E.Busy
	end
	local cost = Formulas.UpgradeCost(gear)
	if not cost then
		return false, E.MaxUpgrade
	elseif p.Gold < cost then
		return false, E.Gold
	end
	p.Gold -= cost
	gear.Plus += 1
	return true, `Upgraded to +{gear.Plus}!`
end
function Rules.Equip(p: Profile, key: unknown): (boolean, string?)
	local gear = if type(key) == "string" then p.Gear[key] else nil
	if not gear then
		return false, E.NotOwned
	end
	local weapon = Formulas.IsWeapon(gear.Kind)
	p.Equipped[if weapon then "Weapon" else gear.Kind] = key
	if not weapon then
		Rules.Tutorial(p, "EquipArmor")
	end
	return true, nil
end
function Rules.Unequip(p: Profile, slot: unknown): (boolean, string?)
	if type(slot) ~= "string" or not Balance.ArmorShare[slot] then -- the weapon can only be swapped
		return false, E.Invalid
	end
	p.Equipped[slot] = nil
	return true, nil
end

-------------------------------------------------------------- eggs and pets
local function fillIncubators(p: Profile, now: number)
	local busy, waiting = 0, {}
	for key, egg in p.Eggs do
		if egg.Start then
			busy += 1
		else
			table.insert(waiting, key)
		end
	end
	table.sort(waiting, function(a, b)
		local x, y = tonumber(string.sub(a, 2)) or 0, tonumber(string.sub(b, 2)) or 0
		return x < y
	end)
	for _, key in waiting do
		if busy >= Balance.StartIncubators then
			break
		end
		p.Eggs[key].Start = now
		busy += 1
	end
end
function Rules.BuyEgg(p: Profile, eggId: unknown, now: number): (boolean, string?)
	local pet = if type(eggId) == "string" then Pets.ByEgg[eggId] else nil
	if not pet or not Balance.ShopRarities[pet.Rarity] then
		return false, E.NotForSale
	elseif p.Gold < pet.Price then
		return false, E.Gold
	elseif count(p.Eggs) >= Balance.MaxEggs then
		return false, E.BagFull
	end
	p.Gold -= pet.Price
	p.Eggs[newKey(p, "e")] = { Egg = pet.EggId }
	fillIncubators(p, now)
	Rules.Tutorial(p, "BuyEgg")
	return true, `Bought {pet.Name} Egg`
end
function Rules.ClaimEgg(p: Profile, key: unknown, now: number): (boolean, string?)
	local egg = if type(key) == "string" then p.Eggs[key] else nil
	local pet = egg and Pets.ByEgg[egg.Egg]
	if not egg or not pet then
		return false, E.NotOwned
	elseif not egg.Start or Formulas.HatchProgress(egg.Start, now) < Balance.HatchSeconds[pet.Rarity] then
		return false, E.NotHatched
	elseif count(p.Pets) >= Balance.MaxPets then
		return false, E.BagFull
	end
	p.Eggs[key :: string] = nil
	p.Pets[newKey(p, "p")] = { Pet = pet.Id }
	p.Index.Pets[pet.Id] = true
	fillIncubators(p, now)
	Rules.Tutorial(p, "ClaimPet")
	return true, `{pet.Name} hatched!`
end
function Rules.PlacePet(p: Profile, key: unknown, now: number): (boolean, string?)
	if type(key) ~= "string" or not p.Pets[key] or table.find(p.Farm.Placed, key) then
		return false, E.NotOwned
	elseif #p.Farm.Placed >= p.Farm.Slots then
		return false, E.FarmFull
	end
	Rules.Accrue(p, now)
	table.insert(p.Farm.Placed, key)
	Rules.Tutorial(p, "PlacePet")
	return true, nil
end
function Rules.RemovePet(p: Profile, key: unknown, now: number): (boolean, string?)
	local at = table.find(p.Farm.Placed, key)
	if not at then
		return false, E.NotOwned
	end
	Rules.Accrue(p, now)
	table.remove(p.Farm.Placed, at)
	return true, nil
end

-------------------------------------------------------------- dungeon end
function Rules.CompleteDungeon(p: Profile, rank: string): (number, number, number)
	local dungeon = Dungeons.ByRank[rank]
	p.Gold += dungeon.Gold
	local levels = Rules.AddXp(p, dungeon.Xp)
	p.Progress.Clears[rank] = (p.Progress.Clears[rank] or 0) + 1
	local order = "EDCBAS"
	local old = if p.Progress.HighestRank == "" then 0 else string.find(order, p.Progress.HighestRank) :: number
	if string.find(order, rank) :: number > old then
		p.Progress.HighestRank = rank
	end
	Rules.Tutorial(p, "ClearDungeon")
	return dungeon.Gold, dungeon.Xp, levels
end

return Rules
