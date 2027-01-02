--!strict
-- One egg per rarity. Opening it gives one random pet of that rarity; the chances are always shown in the shop.
-- Eggs cost only gold from playing, never Robux.
local Balance = require(script.Parent.Balance)
local Pets = require(script.Parent.Pets)
export type Entry = { Pet: Pets.Pet, Weight: number, Chance: number }
export type Egg = { Id: string, Name: string, Price: number, Model: string, Pool: { Entry } }
local PRICE = { Common = 25, Uncommon = 700, Rare = 3000, Epic = 10000, Legendary = 33000, Mythical = 100000, Secret = 700000, Eternal = 1900000 } :: { [string]: number } -- TEST

local Eggs = { List = {} :: { Egg }, ById = {} :: { [string]: Egg } }
for _, rarity in Balance.RarityOrder do
	local pool, sum = {} :: { Entry }, 0
	for _, pet in Pets.List do
		if pet.Rarity == rarity then
			table.insert(pool, { Pet = pet, Weight = 0, Chance = 0 })
		end
	end
	for i, entry in pool do -- the pets that earn more are a little rarer
		entry.Weight = #pool + 2 - i
		sum += entry.Weight
	end
	for _, entry in pool do
		entry.Chance = entry.Weight / sum
	end
	local egg = { Id = rarity, Name = rarity .. " Egg", Price = PRICE[rarity], Model = "egg_" .. string.lower(rarity), Pool = pool }
	table.insert(Eggs.List, egg)
	Eggs.ById[rarity] = egg
end
function Eggs.Roll(id: string, random: () -> number): Pets.Pet
	local pool, at = Eggs.ById[id].Pool, random()
	for _, entry in pool do
		at -= entry.Chance
		if at < 0 then
			return entry.Pet
		end
	end
	return pool[#pool].Pet
end
return Eggs
