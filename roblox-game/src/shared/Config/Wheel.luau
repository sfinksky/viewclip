--!strict
-- The Lucky Wheel in the village. Free, can never be bought. Chances add up to 100 and are shown in the menu.
return {
	First = 3600, -- seconds of playing until the very first spin
	Again = 3 * 3600, -- after a spin: real time, also while you are offline
	Studio = 60, -- both times in Roblox Studio, so that it can be tested
	BoostSeconds = 30,
	TurnSeconds = 6, -- the wheel turns this long; a boost lasts that much longer
	FarmFactor = 10,
	SpeedFactor = 1.8,
	Gems = 5,
	GoldPerLevel = 100,
	GoldAgain = 1000, -- per level, if the statue is already there
	List = {
		{ Key = "Gems", Chance = 35, Name = "5 Gems", Sign = "💎", Text = "Five gems from your best dungeon", Color = Color3.fromRGB(64, 150, 255) },
		{ Key = "Gold", Chance = 30, Name = "Gold", Sign = "💰", Text = "100 gold for each of your levels", Color = Color3.fromRGB(255, 176, 32) },
		{ Key = "Farm", Chance = 20, Name = "Pets x10", Sign = "🐶", Text = "Your pets earn 10 times as much gold for 30 seconds", Color = Color3.fromRGB(72, 200, 62) },
		{ Key = "Speed", Chance = 14, Name = "Speed", Sign = "⚡", Text = "You run super fast for 30 seconds", Color = Color3.fromRGB(255, 84, 132) },
		{ Key = "Statue", Chance = 1, Name = "1% Dragon", Sign = "🐲", Text = "Golden Dragon statue, a decoration for your farm", Color = Color3.fromRGB(158, 84, 255) },
	},
}
