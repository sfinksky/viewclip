--!strict
-- name = { sound, volume, speed, repeat }. The build puts them into SoundService.LevelUpAudio,
-- where you can listen to them in Studio and paste your own number into SoundId.
-- Music_...: songs from Roblox's own tutorials (create.roblox.com/docs). Our own songs are in audio/.
-- rbxasset://: files that ship with Roblox. If one is missing, the game stays silent for that moment.
-- Three steps of loudness: always there (0.06 - 0.1), something happens (0.1 - 0.16), big moment (0.16 - 0.22).
return {
	Music_Hub = { "rbxassetid://1841461968", 0.2, 1, true },
	Music_Dungeon = { "rbxassetid://1838673350", 0.2, 1, true },
	Music_Boss = { "rbxassetid://1835405646", 0.24, 1, true },
	-- always there: short and soft
	Click = { "rbxasset://sounds/clickfast.wav", 0.1, 1.15 },
	Tick = { "rbxasset://sounds/clickfast.wav", 0.06, 1.7 },
	Swing = { "rbxasset://sounds/swoosh.wav", 0.1, 1.5 },
	Staff = { "rbxasset://sounds/swoosh.wav", 0.1, 1.05 },
	Hit = { "rbxasset://sounds/action_jump_land.mp3", 0.14, 1.5 },
	-- something happens
	Coin = { "rbxasset://sounds/electronicpingshort.wav", 0.07, 1.5 },
	Ping = { "rbxasset://sounds/electronicpingshort.wav", 0.06, 1 },
	Jump = { "rbxasset://sounds/action_jump.mp3", 0.14, 1 },
	Air = { "rbxasset://sounds/swoosh.wav", 0.12, 0.65 },
	Hurt = { "rbxasset://sounds/action_jump_land.mp3", 0.16, 0.8 },
	Craft = { "rbxasset://sounds/unsheath.wav", 0.1, 1.15 },
	-- big moments: low and round instead of loud
	Slam = { "rbxasset://sounds/action_jump_land.mp3", 0.22, 0.5 },
	Charge = { "rbxasset://sounds/swoosh.wav", 0.14, 0.4 },
	Victory = { "rbxasset://sounds/victory.wav", 0.13, 1 },
} :: { [string]: { any } }
