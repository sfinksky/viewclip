--!strict
-- The egg shop plan: fixed, free, the same on every server. New offers every five minutes.
-- The eight Common eggs are always there; every other egg comes back again and again.
local Pets = require(script.Parent.Pets)
local WINDOW = 300
local Stock = { Window = WINDOW }

local pools: { [string]: { string } } = { Top = {} }
for _, pet in Pets.List do
	local pool = if pet.Rarity == "Mythical" or pet.Rarity == "Secret" or pet.Rarity == "Eternal" then "Top" else pet.Rarity
	pools[pool] = pools[pool] or {}
	table.insert(pools[pool], pet.EggId)
end
local ROWS = { { "Uncommon", 3 }, { "Rare", 2 }, { "Epic", 2 }, { "Legendary", 1 }, { "Top", 1 } }

function Stock.Offers(window: number): { string }
	local list = table.clone(pools.Common)
	for _, row in ROWS do
		local pool, n = pools[row[1] :: string], row[2] :: number
		for i = 0, n - 1 do
			table.insert(list, pool[(window * n + i) % #pool + 1])
		end
	end
	return list
end
function Stock.Has(eggId: string, now: number): boolean
	return table.find(Stock.Offers(math.floor(now / WINDOW)), eggId) ~= nil
end
function Stock.Changes(now: number): number
	return WINDOW - now % WINDOW
end
-- time at which this egg is offered (now, if it is offered already)
function Stock.NextTime(eggId: string, now: number): number?
	local window = math.floor(now / WINDOW)
	for i = 0, 60 do
		if table.find(Stock.Offers(window + i), eggId) then
			return if i == 0 then now else (window + i) * WINDOW
		end
	end
	return nil
end
return Stock
