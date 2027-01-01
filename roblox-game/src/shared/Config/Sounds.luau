--!strict
-- Only sound files that ship with Roblox itself (rbxasset://). If a file is missing in a
-- Roblox version, the game stays silent for that moment. Replace them with your own later.
return {
	Swing = { "rbxasset://sounds/swordslash.wav", 0.35, 1 },
	Staff = { "rbxasset://sounds/swoosh.wav", 0.4, 1.2 },
	Hit = { "rbxasset://sounds/hit.wav", 0.35, 1.1 },
	Hurt = { "rbxasset://sounds/bump.wav", 0.5, 0.9 },
	Drop = { "rbxasset://sounds/electronicpingshort.wav", 0.25, 1.4 },
	Coin = { "rbxasset://sounds/electronicpingshort.wav", 0.35, 1 },
	Click = { "rbxasset://sounds/clickfast.wav", 0.3, 1 },
	Craft = { "rbxasset://sounds/unsheath.wav", 0.5, 1 },
	Victory = { "rbxasset://sounds/victory.wav", 0.5, 1 },
	Slam = { "rbxasset://sounds/collide.wav", 0.6, 0.7 },
	LevelUp = { "rbxasset://sounds/bell.wav", 0.5, 1.2 },
} :: { [string]: { any } }
