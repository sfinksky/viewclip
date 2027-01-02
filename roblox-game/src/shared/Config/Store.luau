--!strict
-- Optional Robux extras. Every item is a game pass with a fixed, visible content - never luck.
-- Id = 0 means: not created yet. Such items are shown as "Coming soon" and cannot be bought.
-- Create the pass at https://create.roblox.com, set its price there and put the real number here.
export type Item = { Key: string, Id: number, Price: number, Name: string, Text: string, Grants: { string }? }
local List: { Item } = {
	{ Key = "StarterPack", Id = 0, Price = 49, Name = "Starter Pack", Text = "Jade armor set and Jade sword, once" },
	{ Key = "Vip", Id = 0, Price = 199, Name = "VIP", Text = "Golden name tag, VIP title and a golden glow" },
	{ Key = "SwordEffects", Id = 0, Price = 79, Name = "Sword Effects", Text = "A light trail behind your weapon" },
	{ Key = "PetEffects", Id = 0, Price = 79, Name = "Pet Effects", Text = "Sparkles around your farm pets" },
	{ Key = "FarmTheme", Id = 0, Price = 149, Name = "Blossom Farm Theme", Text = "Pink blossom ground for your farm" },
	{ Key = "DoubleMoney", Id = 0, Price = 299, Name = "2x Money", Text = "Twice the gold from pets and dungeon completion (not from selling gems)" },
	{ Key = "FarmSlot", Id = 0, Price = 199, Name = "+1 Pet Farm Slot", Text = "One more farm slot (6 at most)" },
	{ Key = "Incubator", Id = 0, Price = 99, Name = "+1 Egg Nest", Text = "One more nest for eggs" },
	{ Key = "Loadouts", Id = 0, Price = 79, Name = "Extra Loadouts", Text = "Three more equipment presets" },
	{ Key = "NametagEffect", Id = 0, Price = 49, Name = "Name Tag Effect", Text = "Rainbow title on your name tag" },
	{ Key = "PortalEffect", Id = 0, Price = 99, Name = "Portal Animation", Text = "A light column when you enter a portal" },
	{ Key = "FarmDecor", Id = 0, Price = 199, Name = "Farm Decorations", Text = "Four lanterns and eight flower beds for your farm" },
	{ Key = "PremiumBundle", Id = 0, Price = 399, Name = "Premium Bundle", Text = "Sword Effects + Pet Effects + Blossom Farm Theme + golden glow", Grants = { "SwordEffects", "PetEffects", "FarmTheme", "Glow" } },
	{ Key = "LegendaryBundle", Id = 0, Price = 599, Name = "Legendary Bundle", Text = "Premium Bundle + Farm Decorations + Name Tag Effect + Portal Animation", Grants = { "SwordEffects", "PetEffects", "FarmTheme", "Glow", "FarmDecor", "NametagEffect", "PortalEffect" } },
}
-- Not offered yet because the content does not exist: Custom Animations and Pet Skins.
local Store = { List = List }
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
function Store.Any(): boolean
	for _, item in List do
		if item.Id > 0 then
			return true
		end
	end
	return false
end
return Store
