--!strict
-- Which eggs the Egg Shop has right now. New stock every five minutes, the same on every server (counted from UTC).
-- Common is always there. The chances are shown in the shop; they never change.
-- "Restock" (Robux, Config.Store) throws the dice once more for one player until the next new stock. Eggs that are there stay there.
local Balance = require(script.Parent.Balance)
local Stock = {
	Seconds = 300,
	-- percent for every new stock
	Chance = { Common = 100, Uncommon = 75, Rare = 50, Epic = 25, Legendary = 10, Mythical = 7, Secret = 5, Eternal = 2.5 } :: { [string]: number },
}
-- a fixed "dice" from 0 to 1 for a stock number and an egg
local function dice(slot: number, index: number, seed: number): number
	local x = (slot * 8 + index + seed * 97) % 2147483647 + 1
	for _ = 1, 4 do
		x = bit32.bxor(x, bit32.rshift(x, 15))
		x = x * 48271 % 2147483647
	end
	return x / 2147483647
end
function Stock.Slot(now: number): number
	return math.floor(now / Stock.Seconds)
end
function Stock.Left(now: number): number
	return Stock.Seconds - now % Stock.Seconds
end
export type Restock = { Slot: number, Seeds: { number } }
function Stock.Has(eggId: string, now: number, restock: Restock?): boolean
	local index, slot = table.find(Balance.RarityOrder, eggId), Stock.Slot(now)
	if not index then
		return false
	elseif dice(slot, index, 0) * 100 < Stock.Chance[eggId] then
		return true
	end
	if restock and restock.Slot == slot then
		for _, seed in restock.Seeds do
			if dice(slot, index, seed) * 100 < Stock.Chance[eggId] then
				return true
			end
		end
	end
	return false
end
return Stock
