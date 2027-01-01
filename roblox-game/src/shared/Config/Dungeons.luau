--!strict
-- Six dungeons. Only Open = true can be entered; the others are visible placeholders until M2.
export type Enemy = { Id: string, Name: string, Count: number, Health: number, Damage: number, Gems: number, Speed: number, Reach: number, Windup: number, Pause: number, Radius: number }
export type Dungeon = { Rank: string, Name: string, Theme: string, MinLevel: number, Open: boolean, Color: Color3, Gold: number, Xp: number, Loot: { { any } }, Waves: { Enemy } }

local List: { Dungeon } = {
	{
		Rank = "E", Name = "The Forgotten Mine", Theme = "Mine", MinLevel = 1, Open = true, Color = Color3.fromRGB(70, 220, 110),
		Gold = 50, Xp = 100,
		-- 16 gems * (92% * 5 + 8% * 20) = 99 gold on average, target 100
		Loot = { { "Common", 0.92 }, { "Uncommon", 0.08 } },
		Waves = {
			{ Id = "mob_crystal_slime", Name = "Crystal Slime", Count = 6, Health = 10, Damage = 2, Gems = 1, Speed = 7, Reach = 5, Windup = 0.9, Pause = 1.6, Radius = 1.4 },
			{ Id = "mob_stone_guardian", Name = "Stone Guardian", Count = 3, Health = 30, Damage = 4, Gems = 2, Speed = 6, Reach = 6, Windup = 1.1, Pause = 1.8, Radius = 2 },
			{ Id = "mob_ancient_gem_golem", Name = "Ancient Gem Golem", Count = 1, Health = 100, Damage = 8, Gems = 4, Speed = 5, Reach = 16, Windup = 1.7, Pause = 2.2, Radius = 3.4 },
		},
	},
	{ Rank = "D", Name = "The Cursed Crypt", Theme = "Crypt", MinLevel = 10, Open = false, Color = Color3.fromRGB(150, 80, 240), Gold = 150, Xp = 300, Loot = {}, Waves = {} },
	{ Rank = "C", Name = "The Frozen Temple", Theme = "Ice", MinLevel = 25, Open = false, Color = Color3.fromRGB(70, 210, 255), Gold = 500, Xp = 700, Loot = {}, Waves = {} },
	{ Rank = "B", Name = "The Molten Cavern", Theme = "Fire", MinLevel = 40, Open = false, Color = Color3.fromRGB(255, 120, 40), Gold = 2000, Xp = 1500, Loot = {}, Waves = {} },
	{ Rank = "A", Name = "The Celestial Ruins", Theme = "Celestial", MinLevel = 60, Open = false, Color = Color3.fromRGB(255, 205, 70), Gold = 7500, Xp = 3000, Loot = {}, Waves = {} },
	{ Rank = "S", Name = "The Void Citadel", Theme = "Void", MinLevel = 80, Open = false, Color = Color3.fromRGB(110, 40, 170), Gold = 25000, Xp = 6000, Loot = {}, Waves = {} },
}
local ByRank: { [string]: Dungeon } = {}
for _, dungeon in List do
	ByRank[dungeon.Rank] = dungeon
end
return { List = List, ByRank = ByRank, SlamRadius = 9, TransitionSeconds = 3 }
