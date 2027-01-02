--!strict
-- Which eggs the Egg Shop has right now. New stock every five minutes, the same on every server (counted from UTC).
-- Common is always there. The chances are shown in the shop; they never depend on the player or on Robux.
local Balance = require(script.Parent.Balance)
local Stock = {
	Seconds = 300,
	-- percent for every new stock - TEST: Secret about twice a day, Eternal about once in a day and a half
	Chance = { Common = 100, Uncommon = 50, Rare = 25, Epic = 12, Legendary = 6, Mythical = 2.5, Secret = 0.7, Eternal = 0.25 } :: { [string]: number },
}
-- a fixed "dice" from 0 to 1 for a stock number and an egg
local function dice(slot: number, index: number): number
	local x = (slot * 8 + index) % 2147483647 + 1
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
function Stock.Has(eggId: string, now: number): boolean
	local index = table.find(Balance.RarityOrder, eggId)
	return index ~= nil and dice(Stock.Slot(now), index) * 100 < Stock.Chance[eggId]
end
return Stock
