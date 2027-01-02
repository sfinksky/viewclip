--!strict
-- name = { sound, volume, speed, repeat }. The build puts them into SoundService.LevelUpAudio,
-- where you can listen to them in Studio and paste your own number into SoundId.
-- Music_...: songs from Roblox's own tutorials (create.roblox.com/docs). Our own songs are in audio/.
-- rbxasset://: files that ship with Roblox. If one is missing, the game stays silent for that moment.
return {
	Music_Hub = { "rbxassetid://1841461968", 0.3, 1, true },
	Music_Dungeon = { "rbxassetid://1838673350", 0.3, 1, true },
	Music_Boss = { "rbxassetid://1835405646", 0.38, 1, true },
	Swing = { "rbxasset://sounds/swordslash.wav", 0.35, 1 },
	Staff = { "rbxasset://sounds/swoosh.wav", 0.4, 1.2 },
	Jump = { "rbxasset://sounds/swoosh.wav", 0.6, 0.7 },
	Hit = { "rbxasset://sounds/hit.wav", 0.22, 1.2 },
	Hurt = { "rbxasset://sounds/collide.wav", 0.2, 1.5 },
	Drop = { "rbxasset://sounds/electronicpingshort.wav", 0.25, 1.4 },
	Coin = { "rbxasset://sounds/electronicpingshort.wav", 0.35, 1 },
	Click = { "rbxasset://sounds/clickfast.wav", 0.3, 1 },
	Craft = { "rbxasset://sounds/unsheath.wav", 0.25, 1.1 },
	Hatch = { "rbxasset://sounds/electronicpingshort.wav", 0.26, 0.6 },
	Tick = { "rbxasset://sounds/electronicpingshort.wav", 0.07, 1.5 },
	Victory = { "rbxasset://sounds/victory.wav", 0.28, 1 },
	Slam = { "rbxasset://sounds/collide.wav", 0.24, 0.9 },
	LevelUp = { "rbxasset://sounds/electronicpingshort.wav", 0.4, 0.7 },
} :: { [string]: { any } }
