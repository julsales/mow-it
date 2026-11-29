--!strict
-- Luck (spec: openspec/changes/add-anime-crew-summons-luck, design.md D5).
-- One number, Luck >= 1, worked out on the server by Shared/LuckRules:
--   Luck = min(MaxLuck, (1 + sum(additive)) * product(multipliers))
-- Every random roll says how much luck moves it (`Rolls`), so luck is
-- strong where it is fun and gentle where it would break the economy:
--   p' = min(p * Luck ^ LuckScale, p * MaxBoost)   (Shared/Odds)
-- Nothing here is sold for Robux (design.md D1).

export type Boost = {
	Id: string,
	DisplayName: string,
	Add: number?, -- additive luck per stack
	Multiply: number?, -- luck multiplier (does not stack)
	Seconds: number, -- how long one use lasts; using it again extends it
	MaxStacks: number,
	Extends: boolean?, -- true: a new use adds Seconds; false: refreshes stacks
}

local Boosts: { Boost } = {
	-- Cutting a Lucky Clover patch.
	{ Id = "clover_rush", DisplayName = "Clover Rush", Add = 0.25, Seconds = 45, MaxStacks = 3 },
	-- Earned potions (daily gift, jobs). Same tier again extends the timer.
	{ Id = "luck_potion_1", DisplayName = "Luck Potion I", Add = 0.5, Seconds = 600, MaxStacks = 1, Extends = true },
	{ Id = "luck_potion_2", DisplayName = "Luck Potion II", Add = 1, Seconds = 600, MaxStacks = 1, Extends = true },
	{ Id = "luck_potion_3", DisplayName = "Luck Potion III", Add = 2, Seconds = 600, MaxStacks = 1, Extends = true },
}

local BoostsById: { [string]: Boost } = {}
for _, boost in Boosts do BoostsById[boost.Id] = boost end

return {
	MaxLuck = 10,
	Boosts = Boosts,
	BoostsById = BoostsById,
	-- Potions a player can own and drink (profile.Potions[id] = count).
	Potions = { "luck_potion_1", "luck_potion_2", "luck_potion_3" },
	FriendBonus = 0.1, -- per friend in the server
	MaxFriendBonus = 0.4,
	GoldenTouchPerRank = 0.05, -- Franchise node "golden_touch"
	-- Server-wide luck event (admin or timed live event): workspace
	-- attribute "ServerLuck" holds the multiplier, "ServerLuckEndsAt" its end.
	ServerEventMultiplier = 2,
	ServerEventSeconds = 900,
	-- How much luck moves each roll.
	Rolls = {
		Summon = { LuckScale = 1, MaxBoost = 10 }, -- Rare and above; Common absorbs
		Tuft = { LuckScale = 1, MaxBoost = 5 }, -- shining tuft (free hero)
		GoldenPatch = { LuckScale = 0.5, MaxBoost = 3 },
		RainbowPatch = { LuckScale = 0.5, MaxBoost = 3 },
		Variant = { LuckScale = 0.5, MaxBoost = 3 }, -- weather variant on cut grass
		GoldenBale = { LuckScale = 0.5, MaxBoost = 3 },
	},
}
