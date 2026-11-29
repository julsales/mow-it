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
	Island: string, -- Zones id: the egg's hatchery stands there; hatching needs it unlocked
	Cost: { [number]: number }?, -- Clovers for 1x / 10x (default: Cost below)
	Rates: { { Id: string, Chance: number } }?, -- rarity odds (default: Rates below)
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
	{ Id = "featured_veil", DisplayName = "Honey Veil Egg", Group = "Featured", Island = "front_yard", Featured = { Legendary = "goju", Mythic = "frierun" },
		Egg = { Shell = Color3.fromRGB(255, 214, 90), Spots = Color3.fromRGB(255, 250, 220), Band = Color3.fromRGB(120, 200, 255), Topper = "crown", Glow = Color3.fromRGB(255, 220, 120) } },
	{ Id = "featured_shadow", DisplayName = "Shadow Harvest Egg", Group = "Featured", Island = "front_yard", Featured = { Legendary = "sun_jinwo", Mythic = "ichiko" },
		Egg = { Shell = Color3.fromRGB(70, 50, 110), Spots = Color3.fromRGB(170, 120, 255), Band = Color3.fromRGB(220, 40, 60), Topper = "horns", Glow = Color3.fromRGB(160, 100, 255) } },
	{ Id = "featured_crows", DisplayName = "Crow Moon Egg", Group = "Featured", Island = "front_yard", Featured = { Legendary = "itashi", Mythic = "ichiko" },
		Egg = { Shell = Color3.fromRGB(60, 64, 80), Spots = Color3.fromRGB(230, 230, 250), Band = Color3.fromRGB(200, 220, 255), Topper = "moon", Glow = Color3.fromRGB(200, 220, 255) } },
}

-- Odds with every rarity above Common given; Common takes what is left.
local function rates(uncommon: number, rare: number, epic: number, legendary: number, mythic: number, secret: number)
	return {
		{ Id = "Common", Chance = 1 - uncommon - rare - epic - legendary - mythic - secret },
		{ Id = "Uncommon", Chance = uncommon }, { Id = "Rare", Chance = rare }, { Id = "Epic", Chance = epic },
		{ Id = "Legendary", Chance = legendary }, { Id = "Mythic", Chance = mythic }, { Id = "Secret", Chance = secret },
	}
end

local function egg(shell: Color3, spots: Color3, band: Color3, topper: string?, glow: Color3?): Egg
	return { Shell = shell, Spots = spots, Band = band, Topper = topper, Glow = glow }
end
local rgb = Color3.fromRGB

-- Island eggs, in unlock order: one hatchery per island. Each is locked
-- until the island is unlocked, costs more, and has better odds.
local Eggs: { Banner } = {
	{ Id = "standard", DisplayName = "Farm Egg", Group = "Standard", Island = "front_yard",
		Egg = egg(rgb(250, 244, 226), rgb(127, 190, 80), rgb(240, 170, 60), "sprout") },
	{ Id = "garden", DisplayName = "Garden Egg", Group = "garden", Island = "backyard", Cost = { [1] = 150, [10] = 1350 },
		Rates = rates(0.32, 0.19, 0.07, 0.016, 0.0038, 0.0002),
		Egg = egg(rgb(255, 214, 226), rgb(255, 240, 110), rgb(90, 170, 90), "sprout") },
	{ Id = "harvest", DisplayName = "Harvest Egg", Group = "harvest", Island = "sunny_farm", Cost = { [1] = 400, [10] = 3600 },
		Rates = rates(0.32, 0.24, 0.11, 0.024, 0.0055, 0.0005),
		Egg = egg(rgb(246, 206, 110), rgb(196, 120, 50), rgb(200, 60, 50), "sprout") },
	{ Id = "ranch", DisplayName = "Ranch Egg", Group = "ranch", Island = "big_ranch", Cost = { [1] = 1000, [10] = 9000 },
		Rates = rates(0.30, 0.30, 0.155, 0.036, 0.008, 0.001),
		Egg = egg(rgb(196, 140, 90), rgb(250, 240, 220), rgb(80, 120, 190), "horns", rgb(255, 210, 150)) },
	{ Id = "royal", DisplayName = "Royal Egg", Group = "royal", Island = "golf_estate", Cost = { [1] = 2500, [10] = 22500 },
		Rates = rates(0.28, 0.35, 0.21, 0.05, 0.0115, 0.0015),
		Egg = egg(rgb(60, 170, 140), rgb(255, 255, 255), rgb(255, 205, 60), "crown", rgb(150, 255, 220)) },
	{ Id = "mega", DisplayName = "Mega Egg", Group = "mega", Island = "mega_fields", Cost = { [1] = 6000, [10] = 54000 },
		Rates = rates(0.22, 0.38, 0.30, 0.065, 0.016, 0.004),
		Egg = egg(rgb(120, 110, 220), rgb(110, 255, 230), rgb(255, 255, 255), "moon", rgb(170, 150, 255)) },
}
local Standard = Eggs[1]

return {
	Rates = Rates,
	Standard = Standard,
	Eggs = Eggs,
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
	-- Hatcheries (Map/Hatchery): one per island with an egg. The home
	-- island's (Farm Egg + the Featured egg) stands north of the spawn,
	-- facing it (island-local frame); the others find a clear spot of lawn
	-- near their island's drop-off pad, facing it.
	HatcheryOffsets = { front_yard = CFrame.new(0, 0, -24) * CFrame.Angles(0, math.pi, 0) },
	RequestCooldown = 1, -- seconds between summon requests
}
