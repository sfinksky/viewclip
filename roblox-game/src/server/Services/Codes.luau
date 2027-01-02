--!strict
-- Codes the players can type in: Shop > Codes. This file stays on the server, so nobody can read the codes in the game.
-- Every code works once per player. These three are EXAMPLES: change the names and the rewards as you like.
-- Write the names in capital letters. To switch a code off, delete its line.
export type Reward = { Gold: number?, Gems: { [string]: number }? }
return {
	LEVELUP = { Gold = 500 },
	PUPPY = { Gold = 250, Gems = { common_jade = 2 } },
	GEMS = { Gems = { common_jade = 3, common_aquamarine = 3 } },
} :: { [string]: Reward }
