--!strict
-- All six dungeons and the world boss. Health follows the specification; speed, reach,
-- loot weights and damage are TEST values. tests/run.luau checks the average loot value.
export type Enemy = { Id: string, Name: string, Count: number, Health: number, Damage: number, Gems: number, Speed: number, Reach: number, Windup: number, Pause: number, Radius: number, Height: number, Scale: number?, Boss: boolean?, Attacks: { string }? }
export type Dungeon = { Rank: string, Name: string, Theme: string, MinLevel: number, GearScore: number, Color: Color3, Gold: number, Xp: number, GemTarget: number, Loot: { { any } }, Waves: { Enemy } }

local function mob(id: string, name: string, count: number, health: number, damage: number, speed: number, radius: number, height: number, extra: any?): Enemy
	local boss = count == 1
	local enemy = {
		Id = id, Name = name, Count = count, Health = health, Damage = damage, Speed = speed, Radius = radius, Height = height, Boss = boss,
		Gems = if boss then 4 elseif count == 3 then 2 else 1,
		Reach = if boss then 18 elseif count == 3 then 6.5 else 5.5,
		Windup = if boss then 1.6 elseif count == 3 then 1 else 0.85,
		Pause = if boss then 1.9 elseif count == 3 then 1.6 else 1.4,
	} :: any
	for key, value in extra or {} do
		enemy[key] = value
	end
	return enemy
end

local List: { Dungeon } = {
	{
		Rank = "E", Name = "The Forgotten Mine", Theme = "Mine", MinLevel = 1, GearScore = 10, Color = Color3.fromRGB(70, 220, 110), Gold = 50, Xp = 100, GemTarget = 100,
		Loot = { { "Common", 0.92 }, { "Uncommon", 0.08 } },
		Waves = {
			mob("mob_crystal_slime", "Crystal Slime", 6, 10, 2, 7, 1.4, 2.6, { Windup = 0.9, Pause = 1.6, Reach = 5 }),
			mob("mob_stone_guardian", "Stone Guardian", 3, 30, 4, 6, 2, 4.7, { Windup = 1.1, Pause = 1.8, Reach = 6 }),
			mob("mob_ancient_gem_golem", "Ancient Gem Golem", 1, 100, 8, 5, 3.4, 7.5, { Windup = 1.8, Pause = 2.2, Reach = 16, Attacks = { "Slam" } }),
		},
	},
	{
		Rank = "D", Name = "The Cursed Crypt", Theme = "Crypt", MinLevel = 10, GearScore = 25, Color = Color3.fromRGB(150, 80, 240), Gold = 150, Xp = 300, GemTarget = 400,
		Loot = { { "Common", 0.4 }, { "Uncommon", 0.4 }, { "Rare", 0.2 } },
		Waves = {
			mob("mob_skeleton_guard", "Skeleton Guard", 6, 67, 4, 8, 1.4, 3.6),
			mob("mob_crypt_knight", "Crypt Knight", 3, 171, 8, 7.5, 2, 5),
			mob("mob_cursed_king", "Cursed King", 1, 570, 15, 7, 3, 7.3, { Attacks = { "Shockwave", "Slam" } }),
		},
	},
	{
		Rank = "C", Name = "The Frozen Temple", Theme = "Ice", MinLevel = 25, GearScore = 55, Color = Color3.fromRGB(70, 210, 255), Gold = 500, Xp = 700, GemTarget = 1500,
		Loot = { { "Uncommon", 0.48 }, { "Rare", 0.36 }, { "Epic", 0.16 } },
		Waves = {
			mob("mob_frost_sprite", "Frost Sprite", 6, 171, 7, 9, 1.4, 3.6),
			mob("mob_frozen_sentinel", "Frozen Sentinel", 3, 428, 13, 8, 2.1, 5.3),
			mob("mob_glacier_titan", "Glacier Titan", 1, 1330, 24, 6, 4, 8.3, { Attacks = { "Crystals", "Shockwave" } }),
		},
	},
	{
		Rank = "B", Name = "The Molten Cavern", Theme = "Fire", MinLevel = 40, GearScore = 100, Color = Color3.fromRGB(255, 120, 40), Gold = 2000, Xp = 1500, GemTarget = 6000,
		Loot = { { "Rare", 0.66 }, { "Epic", 0.28 }, { "Legendary", 0.06 } },
		Waves = {
			mob("mob_magma_crawler", "Magma Crawler", 6, 428, 12, 10, 1.4, 2.8),
			mob("mob_inferno_brute", "Inferno Brute", 3, 1045, 22, 8.5, 2.3, 5.1),
			mob("mob_volcanic_wyrm", "Volcanic Wyrm", 1, 3325, 35, 8, 4, 7.1, { Reach = 24, Scale = 1.25, Attacks = { "Breath", "Slam", "Breath", "Crystals" } }),
		},
	},
	{
		Rank = "A", Name = "The Celestial Ruins", Theme = "Celestial", MinLevel = 60, GearScore = 165, Color = Color3.fromRGB(255, 205, 70), Gold = 7500, Xp = 3000, GemTarget = 22500,
		Loot = { { "Epic", 0.743 }, { "Legendary", 0.235 }, { "Mythical", 0.022 } },
		Waves = {
			mob("mob_sun_sprite", "Sun Sprite", 6, 1045, 20, 10.5, 1.4, 3.3),
			mob("mob_celestial_guard", "Celestial Guard", 3, 2660, 32, 9, 2.1, 5.5),
			mob("mob_seraphic_sentinel", "Seraphic Sentinel", 1, 8075, 50, 8, 3.4, 8.8, { Reach = 30, Attacks = { "Beams", "Shockwave", "Beams", "Slam" } }),
		},
	},
	{
		Rank = "S", Name = "The Void Citadel", Theme = "Void", MinLevel = 80, GearScore = 240, Color = Color3.fromRGB(130, 60, 220), Gold = 25000, Xp = 6000, GemTarget = 75000,
		Loot = { { "Legendary", 0.97 }, { "Mythical", 0.03 } }, -- plus the separate 2% Secret check
		Waves = {
			mob("mob_void_wisp", "Void Wisp", 6, 2375, 30, 11, 1.4, 3.8),
			mob("mob_rift_reaver", "Rift Reaver", 3, 6175, 45, 9.5, 2.4, 5.6),
			mob("mob_the_null_emperor", "The Null Emperor", 1, 19000, 70, 8, 3.8, 10.4, { Gems = 6, Reach = 30, Attacks = { "Crystals", "Pulse", "Beams", "Core" } }),
		},
	},
}
local ByRank: { [string]: Dungeon } = {}
for _, dungeon in List do
	ByRank[dungeon.Rank] = dungeon
end

-- Optional shared fight in the hub, always open.
local WorldBoss: Dungeon = {
	Rank = "WORLD", Name = "Crystal Colossus", Theme = "World", MinLevel = 1, GearScore = 0, Color = Color3.fromRGB(90, 220, 230), Gold = 0, Xp = 0, GemTarget = 0, Loot = {},
	Waves = { mob("mob_crystal_colossus", "Crystal Colossus", 1, 1, 0, 6, 6, 13, { Gems = 0, Reach = 34, Windup = 1.9, Pause = 1.6, Attacks = { "Slam", "Crystals", "Pulse", "Beams", "Shockwave" } }) },
}

return { List = List, ByRank = ByRank, WorldBoss = WorldBoss, Order = "EDCBAS", TransitionSeconds = 3 }
