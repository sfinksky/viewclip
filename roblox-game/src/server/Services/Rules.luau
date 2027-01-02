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
local Weather = require(Shared.Config.Weather)
local Stock = require(Shared.Config.Stock)
local Codes = require(script.Parent.Codes)
local Eggs = require(Shared.Config.Eggs)
local Wheel = require(Shared.Config.Wheel)
local Quests = require(Shared.Config.Quests)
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
		Pets = {}, -- key -> { Pet, Size?, Mutation?, Unlocked? }
		Eggs = {}, -- key -> { Egg = rarity, Nest?, Start? } (in a nest of the farm since Start)
		NextKey = 2,
		Farm = { Slots = Balance.StartFarmSlots, Placed = {}, LastAccrual = now, Pending = 0 },
		Incubators = Balance.StartIncubators,
		Spin = { Played = 0 }, -- Lucky Wheel: seconds played, Last = time of the last spin
		Boost = { Farm = 0, Speed = 0 }, -- until when
		Decor = {}, -- things won for the farm
		Index = { Gems = {}, Pets = {}, Mutations = {}, Sizes = {} },
		Mastery = {}, -- gemId (weapon family) -> points
		Counters = {}, -- lifetime numbers for quests
		Quests = {}, -- questId -> true (reward taken)
		Titles = {}, -- title -> true
		Title = "",
		Weather = { Goal = "Rain", Progress = {}, Tokens = {} },
		Loadouts = {}, -- "1".."5" -> { Name, Equipped }
		Entitlements = {}, -- game passes confirmed by Roblox
		Restock = { Slot = 0, Seeds = {} }, -- bought new eggs, only until the next normal stock
		Receipts = {}, -- the last purchases, so that Roblox never gives one twice
		Codes = {}, -- code -> true (already used)
		Once = {}, -- one-time gifts already given
		Progress = { HighestRank = "", Clears = {} },
		Tutorial = { Step = 1, Done = false, Flags = {}, FirstClear = false },
		Settings = { ReducedEffects = false, Sound = true, Music = true, Volume = 2 },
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
		if slot ~= "Companion" and not saved.Gear[key] then
			saved.Equipped[slot] = nil
		end
	end
	if saved.Equipped.Companion and not saved.Pets[saved.Equipped.Companion] then
		saved.Equipped.Companion = nil
	end
	saved.Reserved = nil
	for _, egg in saved.Eggs do -- eggs used to belong to one pet and had no nest
		local pet = Pets.ByEgg[egg.Egg]
		egg.Egg = if pet then pet.Rarity else egg.Egg
		egg.Start = if egg.Nest then egg.Start else nil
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
-- shows the steps again; the first-clear gift stays used
function Rules.ReplayTutorial(p: Profile): (boolean, string?)
	p.Tutorial.Step = 1
	p.Tutorial.Done = false
	p.Tutorial.Flags = {}
	return true, nil
end
function Rules.Count(p: Profile, name: string, amount: number?)
	p.Counters[name] = (p.Counters[name] or 0) + (amount or 1)
end

-------------------------------------------------------------- farm ledger
-- without paid boosts: also used for the leaderboard
function Rules.BaseRate(p: Profile): number
	local sum = 0
	for _, key in p.Farm.Placed do
		sum += Formulas.PetRate(p.Pets[key])
	end
	return sum
end
function Rules.GoldPerSecond(p: Profile): number
	return Rules.BaseRate(p) * (if p.Entitlements.DoubleMoney then 2 else 1)
end
-- Books the time since the last call. Must run BEFORE anything changes the rate.
function Rules.Accrue(p: Profile, now: number)
	local farm = p.Farm
	if now > farm.LastAccrual then
		local boosted = math.max(0, math.min(now, p.Boost.Farm) - farm.LastAccrual) -- Lucky Wheel
		farm.Pending += Rules.GoldPerSecond(p) * (now - farm.LastAccrual + boosted * (Wheel.FarmFactor - 1))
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
local function rollRarity(dungeon: any, random: () -> number): string
	local roll, rarity = random(), dungeon.Loot[1][1]
	for _, entry in dungeon.Loot do
		rarity = entry[1]
		roll -= entry[2]
		if roll < 0 then
			break
		end
	end
	return rarity
end
-- Luck (1 to 2, only from free quests) is the chance to roll twice and keep the better rarity.
-- Server Luck xN: every gem is rolled N times and the best one counts.
function Rules.RollGem(dungeon: any, random: () -> number, luck: number?, rolls: number?): string
	local rarity = rollRarity(dungeon, random)
	for _ = 2, rolls or 1 do
		local again = rollRarity(dungeon, random)
		rarity = if Balance.GemValue[again] > Balance.GemValue[rarity] then again else rarity
	end
	if luck and luck > 1 and random() < luck - 1 then
		local second = rollRarity(dungeon, random)
		if Balance.GemValue[second] > Balance.GemValue[rarity] then
			rarity = second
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
	Rules.Count(p, "Crafted")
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
-- one tap: the strongest weapon and the strongest piece for every slot
function Rules.EquipBest(p: Profile): (boolean, string?)
	local best: { [string]: { Key: string, Value: number } } = {}
	for key, gear in p.Gear do
		local slot = if Formulas.IsWeapon(gear.Kind) then "Weapon" else gear.Kind
		local value = Formulas.GearValue(gear)
		local now = best[slot]
		local worn = p.Equipped[slot] == key
		if not now or value > now.Value or (value == now.Value and worn) then
			best[slot] = { Key = key, Value = value }
		end
	end
	for _, each in best do
		Rules.Equip(p, each.Key)
	end
	return true, "You are wearing your best gear now!"
end
function Rules.Unequip(p: Profile, slot: unknown): (boolean, string?)
	if type(slot) ~= "string" or not Balance.ArmorShare[slot] then -- the weapon can only be swapped
		return false, E.Invalid
	end
	p.Equipped[slot] = nil
	return true, nil
end

local function loadoutKey(p: Profile, slot: unknown): string?
	if type(slot) ~= "number" or slot % 1 ~= 0 or slot < 1 or slot > Formulas.LoadoutSlots(p) then
		return nil
	end
	return tostring(slot)
end
local LOADOUT_SLOTS = { "Weapon", "Helmet", "Chest", "Legs", "Boots" }
function Rules.SaveLoadout(p: Profile, slot: unknown): (boolean, string?)
	local key = loadoutKey(p, slot)
	if not key then
		return false, E.Invalid
	end
	local equipped = {}
	for _, name in LOADOUT_SLOTS do
		equipped[name] = p.Equipped[name]
	end
	p.Loadouts[key] = { Name = "Preset " .. key, Equipped = equipped }
	return true, "Preset saved"
end
function Rules.UseLoadout(p: Profile, slot: unknown): (boolean, string?)
	local key = loadoutKey(p, slot)
	local loadout = key and p.Loadouts[key]
	if not loadout then
		return false, E.Invalid
	end
	for _, name in LOADOUT_SLOTS do
		local gear = loadout.Equipped[name]
		if gear and p.Gear[gear] then -- only things that are still owned
			p.Equipped[name] = gear
		elseif name ~= "Weapon" then
			p.Equipped[name] = nil
		end
	end
	return true, "Preset equipped"
end

-------------------------------------------------------------- eggs and pets
function Rules.BuyEgg(p: Profile, eggId: unknown, now: number): (boolean, string?)
	local egg = if type(eggId) == "string" then Eggs.ById[eggId] else nil
	if not egg or egg.Id == "Royal" then -- the Royal Egg never costs gold
		return false, E.Invalid
	elseif not Stock.Has(egg.Id, now, p.Restock) then
		return false, E.NoStock
	elseif p.Gold < egg.Price then
		return false, E.Gold
	elseif count(p.Eggs) >= Balance.MaxEggs then
		return false, E.BagFull
	end
	p.Gold -= egg.Price
	p.Eggs[newKey(p, "e")] = { Egg = egg.Id }
	Rules.Tutorial(p, "BuyEgg")
	return true, `{egg.Name} bought! Put it in a nest on your farm.`
end
-- an egg that was paid with Robux always arrives, even when the bag is full
function Rules.EggSpace(p: Profile): boolean
	return count(p.Eggs) < Balance.MaxEggs
end
function Rules.GiveEgg(p: Profile, eggId: string): string
	p.Eggs[newKey(p, "e")] = { Egg = eggId }
	return `{Eggs.ById[eggId].Name}! Look at the bar at the bottom.`
end
-- new dice for the eggs that are sold out (only this player, only until the next stock)
function Rules.CanRestock(p: Profile, now: number): boolean
	for id in Stock.Chance do
		if not Stock.Has(id, now, p.Restock) then
			return true
		end
	end
	return false
end
function Rules.Restock(p: Profile, now: number, random: () -> number): string
	local slot, before = Stock.Slot(now), {}
	if p.Restock.Slot ~= slot then
		p.Restock = { Slot = slot, Seeds = {} }
	end
	for id in Stock.Chance do
		before[id] = Stock.Has(id, now, p.Restock)
	end
	table.insert(p.Restock.Seeds, math.floor(random() * 1e7) + 1)
	local new = {}
	for _, egg in Eggs.List do
		if not before[egg.Id] and Stock.Has(egg.Id, now, p.Restock) then
			table.insert(new, egg.Name)
		end
	end
	return if #new > 0 then "New in stock: " .. table.concat(new, ", ") else "New stock! This time no new egg was there."
end
-- "Incubators" in the profile is the number of nests
function Rules.BuyIncubator(p: Profile): (boolean, string?)
	local price = Balance.IncubatorPrice[p.Incubators + 1]
	if not price then
		return false, E.Invalid
	elseif p.Gold < price then
		return false, E.Gold
	end
	p.Gold -= price
	p.Incubators += 1
	return true, "New nest unlocked!"
end
function Rules.PlaceEgg(p: Profile, key: unknown, nest: unknown, now: number): (boolean, string?)
	local egg = if type(key) == "string" then p.Eggs[key] else nil
	if not egg or egg.Nest then
		return false, E.NotOwned
	elseif type(nest) ~= "number" or nest % 1 ~= 0 or nest < 1 then
		return false, E.Invalid
	elseif nest > Formulas.Incubators(p) then
		return false, E.NestLocked
	end
	for _, other in p.Eggs do
		if other.Nest == nest then
			return false, E.NestFull
		end
	end
	egg.Nest, egg.Start = nest, now
	Rules.Tutorial(p, "PlaceEgg")
	return true, nil
end
-- third value: the pet that came out, so that the client can show it
function Rules.ClaimEgg(p: Profile, key: unknown, now: number, random: () -> number): (boolean, string?, string?)
	local egg = if type(key) == "string" then p.Eggs[key] else nil
	if not egg or not Eggs.ById[egg.Egg] then
		return false, E.NotOwned, nil
	elseif not egg.Start or Formulas.HatchProgress(egg.Start, now) < Balance.HatchSeconds[egg.Egg] then
		return false, E.NotHatched, nil
	elseif count(p.Pets) >= Balance.MaxPets then
		return false, E.BagFull, nil
	end
	local pet = Eggs.Roll(egg.Egg, random)
	p.Eggs[key :: string] = nil
	p.Pets[newKey(p, "p")] = { Pet = pet.Id }
	p.Index.Pets[pet.Id] = true
	Rules.Count(p, "Hatched")
	Rules.Tutorial(p, "ClaimPet")
	return true, nil, pet.Id
end

-------------------------------------------------------------- Lucky Wheel
export type SpinResult = { Index: number, Text: string, Gems: { string }? }
function Rules.Spin(p: Profile, now: number, random: () -> number, quick: boolean?): (boolean, string?, SpinResult?)
	if Formulas.SpinWait(p, now, quick) > 0 then
		return false, E.SpinWait, nil
	end
	local index, at = #Wheel.List, random() * 100
	for i, prize in Wheel.List do
		at -= prize.Chance
		if at < 0 then
			index = i
			break
		end
	end
	Rules.Accrue(p, now) -- old rate until now
	p.Spin.Last = now
	local key, text, gems = Wheel.List[index].Key, Wheel.List[index].Text, nil :: { string }?
	local boost = now + Wheel.TurnSeconds + Wheel.BoostSeconds
	if key == "Gems" then
		local best = Dungeons.List[1]
		for _, dungeon in Dungeons.List do
			best = if p.Level >= dungeon.MinLevel then dungeon else best
		end
		local names = {}
		gems = {}
		for _ = 1, Wheel.Gems do
			local id = Rules.RollGem(best, random, Formulas.Luck(p))
			Rules.AddGem(p, id, 1)
			table.insert(gems :: { string }, id)
			table.insert(names, Gems.ById[id].Name)
		end
		text = table.concat(names, ", ")
	elseif key == "Farm" then
		p.Boost.Farm = boost
	elseif key == "Speed" then
		p.Boost.Speed = boost
	else
		local gold = Wheel.GoldPerLevel * p.Level
		if key == "Statue" and not p.Decor.GoldenDragon then
			p.Decor.GoldenDragon = true
			return true, nil, { Index = index, Text = text }
		elseif key == "Statue" then
			gold = Wheel.GoldAgain * p.Level
		end
		p.Gold += gold
		text = `+{Formulas.Comma(gold)} gold`
	end
	return true, nil, { Index = index, Text = text, Gems = gems }
end

function Rules.PlacePet(p: Profile, key: unknown, now: number): (boolean, string?)
	if type(key) ~= "string" or not p.Pets[key] or table.find(p.Farm.Placed, key) then
		return false, E.NotOwned
	elseif #p.Farm.Placed >= Formulas.FarmSlots(p) then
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

function Rules.SetCompanion(p: Profile, key: unknown): (boolean, string?)
	if key == nil or key == p.Equipped.Companion then
		p.Equipped.Companion = nil
		return true, nil
	elseif type(key) ~= "string" or not p.Pets[key] then
		return false, E.NotOwned
	end
	p.Equipped.Companion = key
	return true, nil
end
-- Giant and Titan are only bigger, not richer. A bought size can be switched freely.
function Rules.SetSize(p: Profile, key: unknown, size: unknown): (boolean, string?)
	local pet = if type(key) == "string" then p.Pets[key] else nil
	if not pet then
		return false, E.NotOwned
	elseif type(size) ~= "string" or not Balance.SizeScale[size] then
		return false, E.Invalid
	end
	pet.Sizes = pet.Sizes or {}
	if size ~= "Normal" and not pet.Sizes[size] then
		local price = Formulas.SizePrice(pet.Pet, size)
		if p.Gold < price then
			return false, E.Gold
		end
		p.Gold -= price
		pet.Sizes[size] = true
		p.Index.Sizes[size] = true
	end
	pet.Size = if size == "Normal" then nil else size
	return true, nil
end

-------------------------------------------------------------- weather tasks and mutations
function Rules.SetWeatherGoal(p: Profile, id: unknown): (boolean, string?)
	if type(id) ~= "string" or not Weather.ById[id] then
		return false, E.Invalid
	end
	p.Weather.Goal = id -- the progress of every task is kept
	return true, nil
end
function Rules.WeatherProgress(p: Profile, now: number): string?
	local goal = Weather.ById[p.Weather.Goal]
	local progress = (p.Weather.Progress[goal.Id] or 0) + (if Weather.At(now) == goal.Id then Weather.MatchBonus else 1)
	if progress >= goal.Clears then
		p.Weather.Tokens[goal.Id] = (p.Weather.Tokens[goal.Id] or 0) + 1
		p.Weather.Progress[goal.Id] = progress - goal.Clears
		return goal.Mutation
	end
	p.Weather.Progress[goal.Id] = progress
	return nil
end
-- Uses a finished task on a pet of your choice. Mutations a pet already knows are free to switch.
function Rules.Mutate(p: Profile, key: unknown, mutation: unknown, now: number): (boolean, string?)
	local pet = if type(key) == "string" then p.Pets[key] else nil
	local kind = if type(mutation) == "string" then Weather.ByMutation[mutation] else nil
	if not pet then
		return false, E.NotOwned
	elseif not kind then
		return false, E.Invalid
	end
	pet.Unlocked = pet.Unlocked or {}
	if not pet.Unlocked[kind.Mutation] then
		local tokens = p.Weather.Tokens[kind.Id] or 0
		if tokens < 1 then
			return false, E.NoToken
		end
		p.Weather.Tokens[kind.Id] = tokens - 1
		pet.Unlocked[kind.Mutation] = true
		p.Index.Mutations[kind.Mutation] = true
	end
	Rules.Accrue(p, now) -- old rate until now
	pet.Mutation = kind.Mutation
	return true, `{Pets.ById[pet.Pet].Name} is now {kind.Mutation}!`
end

-------------------------------------------------------------- codes
function Rules.Redeem(p: Profile, text: unknown): (boolean, string?)
	if type(text) ~= "string" or #text > 40 then
		return false, E.CodeWrong
	end
	local code = string.upper((string.gsub(text, "%s", "")))
	local reward = Codes[code]
	if not reward then
		return false, E.CodeWrong
	elseif p.Codes[code] then
		return false, E.CodeUsed
	end
	p.Codes[code] = true
	local parts = {}
	if reward.Gold then
		p.Gold += reward.Gold
		table.insert(parts, `+{Formulas.Comma(reward.Gold)} gold`)
	end
	for id, amount in reward.Gems or {} do
		Rules.AddGem(p, id, amount)
		table.insert(parts, `+{amount} {Gems.ById[id].Name}`)
	end
	return true, "Code works! " .. table.concat(parts, ", ")
end

-------------------------------------------------------------- quests and titles
function Rules.ClaimQuest(p: Profile, id: unknown): (boolean, string?)
	local quest = if type(id) == "string" then Quests.ById[id] else nil
	if not quest or p.Quests[quest.Id] then
		return false, E.Invalid
	elseif quest.Value(p) < quest.Need then
		return false, E.QuestOpen
	end
	p.Quests[quest.Id] = true
	p.Gold += quest.Gold
	if quest.Title then
		p.Titles[quest.Title] = true
	end
	return true, `+{Formulas.Comma(quest.Gold)} gold{if quest.Title then ` and the title "{quest.Title}"` else ""}`
end
function Rules.SetTitle(p: Profile, title: unknown): (boolean, string?)
	if title ~= "" and (type(title) ~= "string" or not (p.Titles[title] or title == "VIP" and p.Entitlements.Vip)) then
		return false, E.NotOwned
	end
	p.Title = title
	return true, nil
end
function Rules.SetSetting(p: Profile, name: unknown, value: unknown): (boolean, string?)
	if name == "Volume" and (value == 1 or value == 2 or value == 3) then -- quiet, normal, loud
		p.Settings.Volume = value
		return true, nil
	end
	if (name ~= "ReducedEffects" and name ~= "Sound" and name ~= "Music") or type(value) ~= "boolean" then
		return false, E.Invalid
	end
	p.Settings[name :: string] = value
	return true, nil
end

-------------------------------------------------------------- game passes
-- owned: { [key] = true } exactly as confirmed by Roblox. Returns true if something changed.
function Rules.SetEntitlements(p: Profile, owned: { [string]: boolean }, now: number): boolean
	Rules.Accrue(p, now) -- earlier time still counts with the earlier rate
	local before, after = p.Entitlements, {}
	local different = false
	for key in owned do
		after[key] = true
		different = different or not before[key]
	end
	for key in before do
		different = different or not after[key]
	end
	p.Entitlements = after
	if after.StarterPack and not p.Once.StarterPack then
		p.Once.StarterPack = true
		for _, kind in { "Sword", "Helmet", "Chest", "Legs", "Boots" } do
			p.Gear[newKey(p, "g")] = { Kind = kind, Gem = "common_jade", Plus = 0 }
		end
	end
	return different
end

-------------------------------------------------------------- dungeon end
function Rules.AddKill(p: Profile, gemId: string?, wave: number)
	Rules.Count(p, "Kills")
	if gemId then
		p.Mastery[gemId] = (p.Mastery[gemId] or 0) + (Balance.MasteryPoints[wave] or 1)
	end
end
export type RunEnd = { Gold: number, Xp: number, Levels: number, Secret: string?, Mutation: string? }
function Rules.CompleteDungeon(p: Profile, rank: string, now: number, random: () -> number, hard: boolean?, friend: boolean?): RunEnd
	local dungeon = Dungeons.ByRank[rank]
	local factor = if hard then Balance.Hard.Reward else 1
	local gold = math.floor(dungeon.Gold * factor * (if p.Entitlements.DoubleMoney then 2 else 1))
	local xp = math.floor(dungeon.Xp * factor * (if friend then 1 + Balance.FriendXp else 1))
	p.Gold += gold
	local levels = Rules.AddXp(p, xp)
	p.Progress.Clears[rank] = (p.Progress.Clears[rank] or 0) + 1
	Rules.Count(p, "Runs")
	if hard then
		Rules.Count(p, "HardRuns")
	end
	local old = if p.Progress.HighestRank == "" then 0 else string.find(Dungeons.Order, p.Progress.HighestRank) :: number
	if string.find(Dungeons.Order, rank) :: number > old then
		p.Progress.HighestRank = rank
	end
	local secret = nil
	if rank == "S" and random() < Balance.SecretChance then -- at most one, not changed by luck
		local pool = Gems.ByRarity.Secret
		secret = pool[math.min(#pool, math.floor(random() * #pool) + 1)].Id
		Rules.AddGem(p, secret :: string, 1)
	end
	Rules.Tutorial(p, "ClearDungeon")
	return { Gold = gold, Xp = xp, Levels = levels, Secret = secret, Mutation = Rules.WeatherProgress(p, now) }
end

return Rules
