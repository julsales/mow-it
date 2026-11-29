--!strict
-- Tuning for the playable progression slice. No paid items are required.
return {
	ActionCooldown = 0.2,
	FuelCapacity = 100,
	FuelPerSwing = { Battery = 0.15, Gas = 0.25 },
	BaseWalkSpeed = 16,
	WalkSpeedPerBoot = 0.1,
	RideSpeedMultiplier = 1.4,
	CrewTickSeconds = 2,
	CrewRadius = 9,
	CrewFollowSpacing = 5,
	BaseCrewSlots = 1,
	CrewSlotLevels = { 5, 10, 15, 20 },
	MergeCopies = 3,
	MaxEvolution = 2,
	EvolutionPower = 2,
	DiscoveryChance = 0.002,
	MaxCrew = 200,
	RestockSeconds = 300,
	Market = {
		Common = { Price = 10, Chance = 1, Stock = 5 },
		Uncommon = { Price = 35, Chance = 0.6, Stock = 3 },
		Rare = { Price = 100, Chance = 0.3, Stock = 2 },
		Epic = { Price = 300, Chance = 0.1, Stock = 1 },
		Legendary = { Price = 900, Chance = 0.025, Stock = 1 },
		Mythic = { Price = 2500, Chance = 0.005, Stock = 1 },
	},
	CloversPerGrass = 0.01,
	BaseOfflineHours = 2, -- stationed Crew work this long offline from the start
	OfflineHoursPerAutomation = 1,
	MaxOfflineHours = 12,
	OfflineHoursPerRank = 2,
	CrewPowerPerRank = 0.15,
	CoinMultiplierPerRank = 0.25,
	VariantBonusPerRank = 0.05,
	PlotsPerZone = 2,
	PlotRadius = 8,
	PlotYield = 20,
	SeedPricePerZone = 25,
	DailySeconds = 86400, -- one calendar day (UTC): the daily gift resets at midnight UTC
	DailyCoins = { 50, 100, 200, 350, 500, 750, 1000 },
	DailyClovers = { 5, 10, 15, 20, 30, 40, 60 },
	-- First-session objectives, shown one at a time in the quest card
	-- (QuestTracker). A step is done when profile[Stat] reaches Target, or
	-- when profile[Field][Key] is set. Contact = the card offers the route
	-- to the first neighbor (Farmer Joe) for this step.
	Tutorial = {
		{ Id = "cut", Title = "Cut your lawn", Text = "Click or tap the grass by your base. Hold to keep cutting.", Stat = "LifetimeGrass", Target = 10, Coins = 20, Clovers = 2 },
		{ Id = "sell", Title = "Sell your first bale", Text = "Step onto the baler's glowing deck, then click a bale to sell it.", Stat = "SellCount", Target = 1, Coins = 20, Clovers = 3 },
		{ Id = "bag", Title = "Carry more grass", Text = "Buy the Plastic Bag at the tool stand on the center island.", Field = "OwnedBackpackIds", Key = "plastic_bag", Coins = 50, Clovers = 5 },
		{ Id = "job", Title = "Help Farmer Joe", Text = "Talk to Farmer Joe and finish his mowing job.", Stat = "JobsCompleted", Target = 1, Contact = true, Coins = 50, Clovers = 5 },
		{ Id = "expansion", Title = "Open the Backyard", Text = "Reach Company Level 2, then unlock the Backyard gate.", Field = "UnlockedZoneIds", Key = "backyard", Coins = 150, Clovers = 10 },
	},
	PlotRailHeight = 1.6,
	PlotSize = 3.2,
	SessionLockSeconds = 300,
	SaveAttempts = 3,
}
