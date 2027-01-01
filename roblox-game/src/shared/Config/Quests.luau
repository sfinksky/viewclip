--!strict
-- One-time quests without any time limit. Value(profile) is the progress, Need the goal.
-- Rewards are fixed. Some quests unlock a title for the name tag. All rewards are TEST values.
export type Quest = { Id: string, Name: string, Need: number, Gold: number, Title: string?, Value: (any) -> number }
local Gems = require(script.Parent.Gems)
local Balance = require(script.Parent.Balance)

local function size(t: any): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
local function counter(name: string): (any) -> number
	return function(p)
		return p.Counters[name] or 0
	end
end
local function clears(rank: string): (any) -> number
	return function(p)
		return p.Progress.Clears[rank] or 0
	end
end
local function gems(p: any): number
	return size(p.Index.Gems)
end
local function pets(p: any): number
	return size(p.Index.Pets)
end
local function fullSets(p: any): number
	local sets: { [string]: { [string]: boolean } } = {}
	for _, gear in p.Gear do
		if Balance.ArmorShare[gear.Kind] and Gems.ById[gear.Gem] then
			sets[gear.Gem] = sets[gear.Gem] or {}
			sets[gear.Gem][gear.Kind] = true
		end
	end
	local best = 0
	for _, kinds in sets do
		best = math.max(best, size(kinds))
	end
	return best
end
local function bestPlus(p: any): number
	local best = 0
	for _, gear in p.Gear do
		best = math.max(best, gear.Plus)
	end
	return best
end
local function bestMastery(p: any): number
	local best = 0
	for _, points in p.Mastery do
		best = math.max(best, math.min(Balance.MaxMastery, math.floor(math.sqrt(points / Balance.MasteryStep))))
	end
	return best
end

local List: { Quest } = {
	{ Id = "clear_e", Name = "Defeat the Ancient Gem Golem", Need = 1, Gold = 50, Value = clears("E") },
	{ Id = "clear_e5", Name = "Clear the Forgotten Mine 5 times", Need = 5, Gold = 150, Value = clears("E") },
	{ Id = "set_any", Name = "Own all 4 armor pieces of one gem", Need = 4, Gold = 200, Value = fullSets },
	{ Id = "gems_10", Name = "Discover 10 gems", Need = 10, Gold = 100, Title = "Gem Finder", Value = gems },
	{ Id = "hatch_3", Name = "Hatch 3 eggs", Need = 3, Gold = 150, Value = counter("Hatched") },
	{ Id = "plus_5", Name = "Upgrade something to +5", Need = 5, Gold = 300, Title = "Apprentice Smith", Value = bestPlus },
	{ Id = "kills_100", Name = "Defeat 100 monsters", Need = 100, Gold = 300, Value = counter("Kills") },
	{ Id = "clear_d", Name = "Defeat the Cursed King", Need = 1, Gold = 300, Title = "Crypt Breaker", Value = clears("D") },
	{ Id = "world_1", Name = "Defeat the Crystal Colossus together", Need = 1, Gold = 400, Title = "Colossus Hunter", Value = counter("WorldBoss") },
	{ Id = "pets_10", Name = "Discover 10 pets", Need = 10, Gold = 1000, Title = "Pet Friend", Value = pets },
	{ Id = "clear_c", Name = "Defeat the Glacier Titan", Need = 1, Gold = 1000, Title = "Ice Breaker", Value = clears("C") },
	{ Id = "gems_40", Name = "Discover 40 gems", Need = 40, Gold = 3000, Title = "Crystal Master", Value = gems },
	{ Id = "mastery_5", Name = "Reach mastery 5 with one weapon", Need = 5, Gold = 2000, Title = "Weapon Expert", Value = bestMastery },
	{ Id = "clear_b", Name = "Defeat the Volcanic Wyrm", Need = 1, Gold = 4000, Title = "Dragon Slayer", Value = clears("B") },
	{ Id = "hard_5", Name = "Clear 5 dungeons on Hard", Need = 5, Gold = 5000, Title = "Fearless", Value = counter("HardRuns") },
	{ Id = "pets_25", Name = "Discover 25 pets", Need = 25, Gold = 20000, Title = "Pet Keeper", Value = pets },
	{ Id = "clear_a", Name = "Defeat the Seraphic Sentinel", Need = 1, Gold = 15000, Title = "Sky Guardian", Value = clears("A") },
	{ Id = "kills_2000", Name = "Defeat 2,000 monsters", Need = 2000, Gold = 20000, Title = "Monster Hunter", Value = counter("Kills") },
	{ Id = "clear_s", Name = "Defeat The Null Emperor", Need = 1, Gold = 50000, Title = "Void Conqueror", Value = clears("S") },
	{ Id = "mastery_10", Name = "Reach mastery 10 with one weapon", Need = 10, Gold = 25000, Title = "Grandmaster", Value = bestMastery },
	{ Id = "pets_45", Name = "Discover all 45 pets", Need = 45, Gold = 250000, Title = "Pet Legend", Value = pets },
	{ Id = "gems_80", Name = "Discover all 80 gems", Need = 80, Gold = 250000, Title = "Gem Legend", Value = gems },
}
local ById: { [string]: Quest } = {}
for _, quest in List do
	ById[quest.Id] = quest
end
return { List = List, ById = ById }
