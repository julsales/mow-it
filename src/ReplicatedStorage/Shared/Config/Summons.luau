--!strict
-- Summons (spec: crew-summons; design.md D1, D4). Heroes are summoned with
-- Clovers, which are only EARNED in play (mowing, jobs, daily gift). Clovers
-- are never sold for Robux and nothing random is sold for Robux, so summons
-- stay outside Roblox's paid random items rules and Brazil's loot box ban
-- (ECA Digital, Lei 15.211/2025).
--
-- Every player sees full odds (with their Luck applied), pity counters and
-- their summon history before summoning.

export type Banner = {
	Id: string,
	DisplayName: string,
	Group: string, -- pity group: counters are per group
	Featured: { [string]: string }?, -- rarity -> featured hero id
	Egg: Egg, -- how the banner's egg looks (EggModels)
}

-- An egg: shell color, spot color, band, and an optional topper.
export type Egg = { Shell: Color3, Spots: Color3, Band: Color3, Topper: string?, Glow: Color3? }

local Rates = {
	{ Id = "Common", Chance = 0.52 },
	{ Id = "Uncommon", Chance = 0.28 },
	{ Id = "Rare", Chance = 0.135 },
	{ Id = "Epic", Chance = 0.05 },
	{ Id = "Legendary", Chance = 0.012 },
	{ Id = "Mythic", Chance = 0.0029 },
	{ Id = "Secret", Chance = 0.0001 },
}

-- Featured banners, in rotation order: one featured Legendary and one
-- featured Mythic each. Later banners add new heroes here.
local Featured: { Banner } = {
	{ Id = "featured_veil", DisplayName = "Honey Veil Egg", Group = "Featured", Featured = { Legendary = "goju", Mythic = "frierun" },
		Egg = { Shell = Color3.fromRGB(255, 214, 90), Spots = Color3.fromRGB(255, 250, 220), Band = Color3.fromRGB(120, 200, 255), Topper = "crown", Glow = Color3.fromRGB(255, 220, 120) } },
	{ Id = "featured_shadow", DisplayName = "Shadow Harvest Egg", Group = "Featured", Featured = { Legendary = "sun_jinwo", Mythic = "ichiko" },
		Egg = { Shell = Color3.fromRGB(70, 50, 110), Spots = Color3.fromRGB(170, 120, 255), Band = Color3.fromRGB(220, 40, 60), Topper = "horns", Glow = Color3.fromRGB(160, 100, 255) } },
	{ Id = "featured_crows", DisplayName = "Crow Moon Egg", Group = "Featured", Featured = { Legendary = "itashi", Mythic = "ichiko" },
		Egg = { Shell = Color3.fromRGB(60, 64, 80), Spots = Color3.fromRGB(230, 230, 250), Band = Color3.fromRGB(200, 220, 255), Topper = "moon", Glow = Color3.fromRGB(200, 220, 255) } },
}

local Standard: Banner = { Id = "standard", DisplayName = "Farm Egg", Group = "Standard",
	Egg = { Shell = Color3.fromRGB(250, 244, 226), Spots = Color3.fromRGB(127, 190, 80), Band = Color3.fromRGB(240, 170, 60), Topper = "sprout" } }

return {
	Rates = Rates,
	Standard = Standard,
	Featured = Featured,
	Cost = { [1] = 50, [10] = 450 }, -- Clovers; the 10x has "one free"
	-- Pity: a pull of this rarity or better is guaranteed on the Nth pull
	-- since the last one. Counters reset when the tier (or higher) lands.
	Pity = { Legendary = 60, Mythic = 300 },
	FeaturedChance = 0.5, -- a featured-rarity pull is the featured hero
	RotationSeconds = 3 * 86400, -- every server shows the same banner
	HistorySize = 50,
	-- Rarities that luck pushes up (Common absorbs the rest; Uncommon stays).
	LuckFixed = { Uncommon = true },
	-- What a new player starts with: one free summon (Rules.Defaults).
	StarterTickets = 1,
	-- Each old animal Crew copy turns into Spirit Shards, plus one free 10x
	-- summon per player (profile migration, Rules.MigrateCrew).
	MigrationTickets = 10,
	MigrationShardsPerCopy = 5,
	MaxPerRequest = 10,
	-- The egg hatchery (Map/Hatchery): on the home island everybody crosses,
	-- north of the spawn, its front facing the spawn. Island-local frame.
	Hatchery = { Island = "front_yard", Offset = CFrame.new(0, 0, -24) * CFrame.Angles(0, math.pi, 0) },
	RequestCooldown = 1, -- seconds between summon requests
}
