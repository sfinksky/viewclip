--!strict
-- Optional Robux extras. Every item is a game pass with a fixed, visible content.
-- All numbers are real since version 21 (made in the Creator Dashboard). Id = 0 would mean: not created yet. Such items are shown as "Coming soon" and cannot be bought.
-- Create the pass at https://create.roblox.com, set its price there and put the real number here.
export type Item = { Key: string, Id: number, Price: number, Name: string, Text: string, Grants: { string }? }
local List: { Item } = {
	{ Key = "StarterPack", Id = 2137160288, Price = 49, Name = "Starter Pack", Text = "Jade armor set and Jade sword, once" },
	{ Key = "Vip", Id = 2136998963, Price = 199, Name = "VIP", Text = "Golden name tag, VIP title and a golden glow" },
	{ Key = "SwordEffects", Id = 2136649984, Price = 79, Name = "Sword Effects", Text = "A light trail behind your weapon" },
	{ Key = "PetEffects", Id = 2136618116, Price = 79, Name = "Pet Effects", Text = "Sparkles around your farm pets" },
	{ Key = "FarmTheme", Id = 2136660178, Price = 149, Name = "Blossom Farm Theme", Text = "Pink blossom ground for your farm" },
	{ Key = "DoubleMoney", Id = 2136957343, Price = 299, Name = "2x Money", Text = "Twice the gold from pets and dungeon completion (not from selling gems)" },
	{ Key = "FarmSlot", Id = 2137278446, Price = 199, Name = "+1 Pet Farm Slot", Text = "One more pet works on your farm" },
	{ Key = "FarmSlot2", Id = 2136913359, Price = 349, Name = "+2 Pet Farm Slots", Text = "Two more pets work on your farm" },
	{ Key = "Incubator", Id = 2137330325, Price = 99, Name = "+1 Egg Nest", Text = "One more nest for eggs" },
	{ Key = "Loadouts", Id = 2137023005, Price = 79, Name = "Extra Loadouts", Text = "Three more equipment presets" },
	{ Key = "NametagEffect", Id = 2136805566, Price = 49, Name = "Name Tag Effect", Text = "Rainbow title on your name tag" },
	{ Key = "PortalEffect", Id = 2136771757, Price = 99, Name = "Portal Animation", Text = "A light column when you enter a portal" },
	{ Key = "FarmDecor", Id = 2136901311, Price = 199, Name = "Farm Decorations", Text = "Four lanterns and eight flower beds for your farm" },
	{ Key = "PremiumBundle", Id = 2137248614, Price = 399, Name = "Premium Bundle", Text = "Sword Effects + Pet Effects + Blossom Farm Theme + golden glow", Grants = { "SwordEffects", "PetEffects", "FarmTheme", "Glow" } },
	{ Key = "LegendaryBundle", Id = 2136779640, Price = 599, Name = "Legendary Bundle", Text = "Premium Bundle + Farm Decorations + Name Tag Effect + Portal Animation", Grants = { "SwordEffects", "PetEffects", "FarmTheme", "Glow", "FarmDecor", "NametagEffect", "PortalEffect" } },
}
-- Not offered yet because the content does not exist: Custom Animations and Pet Skins.
local Store = { List = List }
-- Things that can be bought again and again (Developer Products, not passes). Same rule: Id = 0 means "not for sale yet".
-- All of them have to do with chance, so Roblox wants: show the numbers before buying, and do not offer them to players
-- for whom PolicyService says ArePaidRandomItemsRestricted. https://create.roblox.com/docs/production/monetization/paid-random-items
export type Product = { Key: string, Id: number, Price: number, Name: string, Luck: number?, Egg: string? }
Store.Products = {
	{ Key = "Restock", Id = 3759122793, Price = 9, Name = "New Eggs" },
	{ Key = "RoyalEgg", Id = 3759077164, Price = 99, Name = "Royal Egg", Egg = "Royal" },
	{ Key = "Luck2", Id = 3759122827, Price = 199, Name = "Server Luck x2", Luck = 2 },
	{ Key = "Luck3", Id = 3759122853, Price = 299, Name = "Server Luck x3", Luck = 3 },
	{ Key = "Luck4", Id = 3759122872, Price = 449, Name = "Server Luck x4", Luck = 4 },
	{ Key = "Luck5", Id = 3759122894, Price = 649, Name = "Server Luck x5", Luck = 5 },
} :: { Product }
Store.LuckSeconds = 15 * 60
function Store.Product(key: unknown): Product?
	for _, product in Store.Products do
		if product.Key == key then
			return product
		end
	end
	return nil
end
-- luck goes up one step at a time; the highest step only makes the time longer
function Store.NextLuck(active: number): Product
	local best = Store.Products[#Store.Products]
	for i = #Store.Products, 1, -1 do
		local luck = Store.Products[i].Luck
		if luck and luck > active then
			best = Store.Products[i]
		end
	end
	return best
end
-- owned: pass key -> true. Returns everything these passes contain.
function Store.Contents(owned: { [string]: boolean }): { [string]: boolean }
	local all: { [string]: boolean } = {}
	for _, item in List do
		if owned[item.Key] then
			all[item.Key] = true
			for _, key in item.Grants or {} do
				all[key] = true
			end
		end
	end
	return all
end
-- true when this pass would bring nothing new: bought already, or everything in it comes from a bigger bundle
function Store.Has(entitlements: { [string]: any }, item: Item): boolean
	if entitlements[item.Key] then
		return true
	elseif not item.Grants then
		return false
	end
	for _, key in item.Grants do
		if not entitlements[key] then
			return false
		end
	end
	return true
end
function Store.Any(): boolean
	for _, item in List do
		if item.Id > 0 then
			return true
		end
	end
	return false
end
return Store
