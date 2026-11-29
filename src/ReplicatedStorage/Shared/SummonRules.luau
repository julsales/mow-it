--!strict
-- Summons, as pure rules (design.md D4). SummonService owns the remote, the
-- rate limit and the RNG; the client uses Preview / CurrentFeatured to draw
-- the same odds, pity bars and banner countdown the server rolls with.

local Config = script.Parent.Config
local Summons = require(Config.Summons)
local Crew = require(Config.Crew)
local Luck = require(Config.Luck)
local Odds = require(script.Parent.Odds)
local Rules = require(script.Parent.ProgressionRules)

local SummonRules = {}

local RANK: { [string]: number } = {}
for index, rarity in Crew.Rarities do RANK[rarity] = index end
SummonRules.Rank = RANK

-- Heroes a summon can give, by rarity (every hero, Secret included).
local POOL: { [string]: { string } } = {}
for _, def in Crew.List do
	POOL[def.Rarity] = POOL[def.Rarity] or {}
	table.insert(POOL[def.Rarity], def.Id)
end
SummonRules.Pool = POOL

-- The Featured banner on show at `now` (same on every server) and when it ends.
function SummonRules.CurrentFeatured(now: number): (Summons.Banner, number)
	local epoch = now // Summons.RotationSeconds
	local banner = Summons.Featured[epoch % #Summons.Featured + 1]
	return banner, (epoch + 1) * Summons.RotationSeconds
end

-- The banners open right now: the Featured egg, then every island egg in
-- unlock order.
function SummonRules.Banners(now: number): { Summons.Banner }
	local list = { (SummonRules.CurrentFeatured(now)) }
	for _, egg in Summons.Eggs do table.insert(list, egg) end
	return list
end

-- Whether a player can hatch this egg (its island is unlocked).
function SummonRules.Unlocked(profile, banner: Summons.Banner): boolean
	return (profile.UnlockedZoneIds or {})[banner.Island] == true
end

function SummonRules.Banner(id: string, now: number): Summons.Banner?
	for _, banner in SummonRules.Banners(now) do
		if banner.Id == id then return banner end
	end
	return nil
end

-- Summon state saved in the profile, created on first use.
function SummonRules.State(profile)
	local state = profile.Summons
	if type(state) ~= "table" then
		state = {}
		profile.Summons = state
	end
	state.Pity = state.Pity or {}
	state.FeaturedGuarantee = state.FeaturedGuarantee or {}
	state.History = state.History or {}
	state.Total = state.Total or 0
	return state
end

function SummonRules.PityCounters(profile, group: string)
	local pity = SummonRules.State(profile).Pity
	pity[group] = pity[group] or { Legendary = 0, Mythic = 0 }
	return pity[group]
end

-- Rarity odds on this banner with luck applied (what the popup shows and
-- what Pull rolls when no pity is due).
function SummonRules.RarityOdds(luck: number, banner: Summons.Banner?): { Odds.Row }
	return Odds.ApplyLuck((banner and banner.Rates) or Summons.Rates, luck, Luck.Rolls.Summon, "Common", Summons.LuckFixed)
end

-- Rows for the odds popup: rarity, chance, "1 in X", and the heroes it holds.
function SummonRules.Preview(banner: Summons.Banner, luck: number)
	local rows = {}
	for _, row in Odds.Display(SummonRules.RarityOdds(luck, banner)) do
		local featured = banner.Featured and banner.Featured[row.Id]
		table.insert(rows, { Rarity = row.Id, Percent = row.Percent, OneIn = row.OneIn, Chance = row.Chance, Heroes = POOL[row.Id] or {}, Featured = featured })
	end
	return rows
end

-- The rarity table restricted to `minimum` or better (pity pulls).
local function atLeast(rows: { Odds.Row }, minimum: string): { Odds.Row }
	local out = {}
	for _, row in rows do
		if RANK[row.Id] >= RANK[minimum] then table.insert(out, row) end
	end
	return Odds.Normalize(out)
end

-- One pull: rarity (pity first), hero, shiny. Updates pity and the
-- featured guarantee. Returns { Id, Rarity, Shiny, Featured, Pity }.
function SummonRules.Pull(profile, banner: Summons.Banner, rng: any, luck: number)
	local counters = SummonRules.PityCounters(profile, banner.Group)
	local rows = SummonRules.RarityOdds(luck, banner)
	local pity: string? = nil
	if counters.Mythic + 1 >= Summons.Pity.Mythic then
		pity = "Mythic"
	elseif counters.Legendary + 1 >= Summons.Pity.Legendary then
		pity = "Legendary"
	end
	local rarity = Odds.Roll(if pity then atLeast(rows, pity) else rows, rng)
	counters.Legendary = if RANK[rarity] >= RANK.Legendary then 0 else counters.Legendary + 1
	counters.Mythic = if RANK[rarity] >= RANK.Mythic then 0 else counters.Mythic + 1

	local pool = POOL[rarity]
	local featured = banner.Featured and banner.Featured[rarity]
	local id = pool[math.floor(rng:NextNumber() * #pool) + 1] or pool[1]
	if featured then
		local guarantees = SummonRules.State(profile).FeaturedGuarantee
		local others = {}
		for _, other in pool do if other ~= featured then table.insert(others, other) end end
		if guarantees[banner.Id] or #others == 0 or rng:NextNumber() < Summons.FeaturedChance then
			id = featured
			guarantees[banner.Id] = nil
		else
			id = others[math.floor(rng:NextNumber() * #others) + 1] or others[1]
			guarantees[banner.Id] = true
		end
	end
	local shiny = rng:NextNumber() < Crew.Shiny.Chance
	return { Id = id, Rarity = rarity, Shiny = shiny, Featured = id == featured, Pity = pity }
end

-- What a summon of `count` costs this player: tickets used, Clovers spent.
function SummonRules.Price(profile, count: number, banner: Summons.Banner?): (number, number)
	local cost = (banner and banner.Cost) or Summons.Cost
	local tickets = math.min(profile.SummonTickets or 0, count)
	local left = count - tickets
	local clovers = if left == 0 then 0 elseif left == 10 then cost[10] else left * cost[1]
	return tickets, clovers
end

-- A full summon request. Spends tickets/Clovers, rolls, adds the heroes,
-- gives Spirit Shards and writes the history. Returns (results, nil) or
-- (nil, reason).
function SummonRules.Summon(profile, bannerId: string, count: number, rng: any, luck: number, now: number)
	if count ~= 1 and count ~= 10 then return nil, "Pick 1x or 10x." end
	local banner = SummonRules.Banner(bannerId, now)
	if not banner then return nil, "That banner has ended." end
	if not SummonRules.Unlocked(profile, banner) then return nil, "Unlock this egg's island first." end
	local tickets, clovers = SummonRules.Price(profile, count, banner)
	if profile.Clovers < clovers then return nil, "Not enough Clovers. Mow, finish jobs or collect your daily gift." end
	profile.SummonTickets = (profile.SummonTickets or 0) - tickets
	profile.Clovers -= clovers
	local state = SummonRules.State(profile)
	local results = {}
	for _ = 1, count do
		local result = SummonRules.Pull(profile, banner, rng, luck)
		local shards = Crew.RarityStats[result.Rarity].Shards
		result.Uid = Rules.AddCrew(profile, result.Id, result.Shiny)
		if not result.Uid then shards *= 2 end -- roster full: all shards
		profile.SpiritShards = (profile.SpiritShards or 0) + shards
		result.Shards = shards
		state.Total += 1
		profile.Hatches = (profile.Hatches or 0) + 1
		table.insert(state.History, 1, { Id = result.Id, Rarity = result.Rarity, Shiny = result.Shiny, Banner = banner.Id, At = now })
		table.insert(results, result)
	end
	while #state.History > Summons.HistorySize do table.remove(state.History) end
	return results, nil
end

return SummonRules
