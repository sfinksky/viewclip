--!strict
-- Free weather with a fixed plan, the same on every server (counted from UTC).
-- A mutation is never luck: pick a weather task, finish dungeons, choose a pet.
export type Kind = { Id: string, Name: string, Mutation: string, Factor: number, Clears: number, Color: Color3 }
local List: { Kind } = {
	{ Id = "Rain", Name = "Rain", Mutation = "Rainborn", Factor = 1.5, Clears = 5, Color = Color3.fromRGB(90, 160, 255) },
	{ Id = "Blossom", Name = "Blossom Wind", Mutation = "Blossom", Factor = 1.75, Clears = 7, Color = Color3.fromRGB(255, 150, 200) },
	{ Id = "Snow", Name = "Snow", Mutation = "Frozen", Factor = 2, Clears = 10, Color = Color3.fromRGB(190, 235, 255) },
	{ Id = "Sand", Name = "Sandstorm", Mutation = "Sandy", Factor = 2.5, Clears = 15, Color = Color3.fromRGB(232, 186, 104) },
	{ Id = "Storm", Name = "Thunderstorm", Mutation = "Electrified", Factor = 3, Clears = 20, Color = Color3.fromRGB(255, 235, 90) },
	{ Id = "Rainbow", Name = "Rainbow", Mutation = "Rainbow", Factor = 4, Clears = 30, Color = Color3.fromRGB(255, 92, 160) },
	{ Id = "Meteor", Name = "Meteor Shower", Mutation = "Cosmic", Factor = 5, Clears = 40, Color = Color3.fromRGB(190, 110, 255) },
	{ Id = "Aurora", Name = "Northern Lights", Mutation = "Aurora", Factor = 6, Clears = 50, Color = Color3.fromRGB(70, 240, 180) },
	{ Id = "Eclipse", Name = "Solar Eclipse", Mutation = "Eclipse", Factor = 8, Clears = 80, Color = Color3.fromRGB(255, 120, 60) },
	{ Id = "Ember", Name = "Fire Rain", Mutation = "Blazing", Factor = 10, Clears = 100, Color = Color3.fromRGB(255, 64, 30) },
}
local ById: { [string]: Kind }, ByMutation: { [string]: Kind } = {}, {}
for _, kind in List do
	ById[kind.Id] = kind
	ByMutation[kind.Mutation] = kind
end
local PLAN = { "Rain", "Blossom", "Rainbow", "Snow", "Sand", "Storm", "Blossom", "Meteor", "Rain", "Snow", "Aurora", "Sand", "Eclipse", "Blossom", "Storm", "Ember" }
local CYCLE, LENGTH = 600, 240 -- every ten minutes, four minutes long

local Weather = { List = List, ById = ById, ByMutation = ByMutation, MatchBonus = 2 }
-- current weather (or nil) and seconds until it changes
function Weather.At(now: number): (string?, number)
	local t = now % CYCLE
	if t < LENGTH then
		return PLAN[math.floor(now / CYCLE) % #PLAN + 1], LENGTH - t
	end
	return nil, CYCLE - t
end
-- the next weathers: { { Id, In } }
function Weather.Forecast(now: number, count: number): { { Id: string, In: number } }
	local list, slot = {}, math.floor(now / CYCLE)
	for i = 1, count do
		table.insert(list, { Id = PLAN[(slot + i) % #PLAN + 1], In = (slot + i) * CYCLE - now })
	end
	return list
end
return Weather
