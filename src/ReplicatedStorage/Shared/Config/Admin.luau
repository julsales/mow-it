--!strict
-- Who gets the admin test panel (AdminService / AdminPanel.client).
-- In Studio everyone is an admin (playtests); on live servers only these
-- user ids and members of the game's group at MinGroupRank or above.

return {
	UserIds = {
		4304640820, -- julsales
		49156076, -- Drakonbr90
	},
	GroupId = 152627407, -- owner of the experience
	MinGroupRank = 254,
	Coins = { 1_000, 1_000_000, 1_000_000_000, 1_000_000_000_000 }, -- the coin buttons
	Xp = 100_000, -- per "+XP" press
	FastWalkSpeed = 48,
	Clovers = 5_000, -- per "+CLOVERS" press (summon testing)
	Shards = 1_000,
	AwayHours = 4, -- "SIMULATE 4H AWAY" pretends the player left this long ago
}
