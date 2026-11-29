-- Assert-based unit coverage for the actual shared rules, also runnable in Studio.
return function(M)
	local Rules, Bag, Tuning, Zones = M.ProgressionRules, M.GrassBag, M.Progression, M.Zones
	local checks = 0
	local function check(value, message)
		assert(value, message)
		checks += 1
	end
	local function profile()
		local p = Rules.Defaults()
		p.Coins = 0; p.GrassByVariant = {}; p.LifetimeGrass = 0
		p.Level = 1; p.Xp = 0; p.BuffStacks = {}
		p.EquippedBackpackId = "pocket"; p.UnlockedZoneIds = { front_yard = true }
		p.OwnedToolIds = { nail_clipper = true }; p.OwnedBackpackIds = { pocket = true }
		return p
	end
	local p = profile()
	check(Rules.CrewSlots(p) == 1, "starts with one crew slot")
	local a = Rules.AddCrew(p, "dekku")
	check(a ~= nil, "adds catalog crew")
	check(Rules.AddCrew(p, "not_real") == nil, "rejects unknown crew")
	p.EquippedCrew = { a }
	check(Rules.AwardCoins(p, 100) == 102 and p.RunCoins == 102 and p.LifetimeCoins == 102, "crew earnings feed all coin counters once")
	check(not Rules.MergeCrew(p, a), "merge cannot invent copies")
	local b, c = Rules.AddCrew(p, "dekku"), Rules.AddCrew(p, "dekku")
	p.EquippedCrew = { a, b, c }
	check(Rules.MergeCrew(p, a), "merges three equal copies")
	check(Rules.CrewCount(p) == 1 and p.Crew[a].Evolution == 1 and #p.EquippedCrew == 1, "merge consumes copies and removes consumed equip references")
	check(not Rules.MergeCrew(p, a), "repeated merge has no extra payout")
	p.Crew[a].Evolution = Tuning.MaxEvolution
	check(not Rules.MergeCrew(p, a), "caps evolution")
	p.Level = 20; p.FranchiseRanks.extra_crew_slot = 2
	check(Rules.CrewSlots(p) == 7, "level and permanent crew slots stack")
	check(Bag.Add(p, "golden", 8, 3) == 8 and Bag.Add(p, "wet", 20, 1) == 17, "mixed variants respect total capacity")
	check(Bag.Total(p) == 25 and Bag.SellValue(p) == 8 * 20 * 3 + 17 * 2, "each unit sells at its variant and its own island's value")
	check(Bag.Add(p, "normal", 10, 1) == 0, "full backpack rejects overflow")
	check(Bag.Add(p, "normal", -10, 1) == 0, "negative grass cannot remove inventory")
	Bag.Clear(p); check(Bag.Total(p) == 0, "selling clears all variants")
	local q = profile(); q.RunCoins = 100000000
	check(Rules.FranchiseAward(q) == 0, "earnings alone do not skip late-game expansion gate")
	q.UnlockedZoneIds.mega_fields = true
	check(Rules.FranchiseAward(q) > 0, "late-game run awards franchise points")
	local crew = Rules.AddCrew(q, "dekku")
	q.EquippedCrew = { crew }; q.Plots = { yard = { ReadyAt = 100 } }; q.Clovers = 85
	q.FranchiseRanks.company_multiplier = 2; q.Crew[crew].Mode = "Station"
	q.Crew[crew].Position = { 1, 2, 3 }; q.BuffStacks.auto_sell = 1
	check(Rules.Franchise(q), "qualified franchise resets the run")
	check(q.Coins == 0 and q.RunCoins == 0 and q.Level == 1 and q.Xp == 0, "run money and XP reset")
	check(q.EquippedToolId == "nail_clipper" and q.EquippedBackpackId == "pocket", "starter equipment restored")
	check(not q.UnlockedZoneIds.mega_fields and next(q.Plots) == nil and next(q.BuffStacks) == nil, "land, plots and automation reset")
	check(q.Crew[crew] ~= nil and q.Clovers == 85 and q.FranchiseRanks.company_multiplier == 2, "collection and permanent progression survive")
	check(q.Crew[crew].Mode == "Follow" and q.Crew[crew].Position == nil, "station references reset with land")
	check(not Rules.Franchise(q), "franchise cannot be replayed for duplicate points")
	q.FranchisePoints = 1
	check(Rules.BuyNode(q, "extra_crew_slot") and q.FranchisePoints == 0, "node consumes exact points")
	check(not Rules.BuyNode(q, "extra_crew_slot") and not Rules.BuyNode(q, "missing"), "unaffordable/unknown nodes rejected")
	q.FranchisePoints = 100
	for _ = 1, 20 do Rules.BuyNode(q, "extra_crew_slot") end
	check(q.FranchiseRanks.extra_crew_slot == 3, "node cannot exceed max rank")
	local offline = profile(); local uid = Rules.AddCrew(offline, "dekku")
	offline.EquippedCrew = { uid }; offline.Crew[uid].Mode = "Station"; offline.LastSeen = 1000
	Rules.AccrueOffline(offline, 100000)
	check(offline.OfflineGrass == 144, "offline cap starts at two hours")
	offline.OfflineGrass = 0; offline.FranchiseRanks.offline_cap = 1
	Rules.AccrueOffline(offline, 100000)
	check(offline.OfflineGrass == 288, "an offline rank adds two more hours")
	offline.OfflineGrass = 0; offline.Crew[uid].Mode = "Follow"
	Rules.AccrueOffline(offline, 100000)
	check(offline.OfflineGrass == 0, "follow crew do not produce offline")
	offline.Crew[uid].Mode = "Station"; offline.Crew[uid].ZoneId = "mega_fields"
	Rules.AccrueOffline(offline, 100000)
	check(offline.OfflineGrass == 0, "locked expansion cannot produce offline")
	-- Odds, Luck and Summons (openspec change add-anime-crew-summons-luck).
	local Odds, LuckRules, SummonRules, Summons, Luck, Crew = M.Odds, M.LuckRules, M.SummonRules, M.Summons, M.Luck, M.Crew
	local function total(rows) local sum = 0; for _, row in rows do sum += row.Chance end; return sum end
	local function chanceOf(rows, id) for _, row in rows do if row.Id == id then return row.Chance end end; return 0 end
	check(math.abs(total(Summons.Rates) - 1) < 1e-9, "summon rates sum to exactly 100%")
	for _, luck in { 1, 2, 5, 10, 50 } do
		local rows = SummonRules.RarityOdds(luck)
		check(math.abs(total(rows) - 1) < 1e-9, "odds with luck still sum to 100%")
		for _, rarity in { "Rare", "Epic", "Legendary", "Mythic", "Secret" } do
			check(chanceOf(rows, rarity) >= chanceOf(Summons.Rates, rarity) - 1e-12, "luck never lowers a rare tier")
			check(chanceOf(rows, rarity) <= chanceOf(Summons.Rates, rarity) * Luck.Rolls.Summon.MaxBoost + 1e-12, "luck boost is capped")
		end
		check(math.abs(chanceOf(rows, "Uncommon") - 0.28) < 1e-9, "Uncommon is not moved by luck")
	end
	check(Odds.Chance(0.5, 100, { LuckScale = 1, MaxBoost = 10 }) == 1, "a single chance never passes 100%")
	check(Odds.Chance(0.01, 4, Luck.Rolls.GoldenPatch) == 0.02, "patch luck uses its scale (sqrt)")
	check(Odds.Percent(0.0001) == "0.01%" and Odds.OneIn(0.0001) == "1 in 10,000", "odds display")
	local lucky = profile(); lucky.Crew = {}; lucky.EquippedCrew = {}; lucky.Gear = {}
	check(LuckRules.Total(lucky, { Now = 100 }) == 1, "base luck is 1")
	LuckRules.AddBoost(lucky, "clover_rush", 100); LuckRules.AddBoost(lucky, "clover_rush", 101)
	LuckRules.AddBoost(lucky, "clover_rush", 102); LuckRules.AddBoost(lucky, "clover_rush", 103)
	check(lucky.Boosts.clover_rush.Stacks == 3, "clover rush stacks to 3")
	check(math.abs(LuckRules.Total(lucky, { Now = 110 }) - 1.75) < 1e-9, "stacks add up")
	check(LuckRules.Total(lucky, { Now = 1000 }) == 1, "boosts expire")
	LuckRules.AddBoost(lucky, "luck_potion_3", 0); LuckRules.AddBoost(lucky, "luck_potion_3", 0)
	check(lucky.Boosts.luck_potion_3.ExpiresAt == 1200, "a second potion of the same tier extends it")
	check(LuckRules.Total(lucky, { Now = 10, Friends = 9, ServerMultiplier = 3 }) == Luck.MaxLuck, "luck is capped at x10")
	local frierun = Rules.AddCrew(lucky, "frierun"); lucky.EquippedCrew = { frierun }
	check(math.abs(LuckRules.Total(lucky, { Now = 5000 }) - 1.5) < 1e-9, "a lucky hero's aura adds luck")
	-- Summons: cost, tickets, pity, featured guarantee.
	local s = profile(); s.Crew = {}; s.EquippedCrew = {}; s.Clovers = 0; s.SummonTickets = 1; s.SpiritShards = 0; s.Summons = {}
	local results, reason = SummonRules.Summon(s, "standard", 1, M.Random or Random.new(7), 1, 1700000000)
	check(results and #results == 1 and s.SummonTickets == 0 and s.Clovers == 0, "the starter ticket pays the first hatch")
	check(s.Hatches == 1 and s.SpiritShards > 0 and #s.Summons.History == 1, "a hatch counts, gives shards and is logged")
	results, reason = SummonRules.Summon(s, "standard", 1, Random.new(8), 1, 1700000000)
	check(results == nil and reason ~= nil, "no Clovers, no summon")
	check(SummonRules.Summon(s, "made_up", 1, Random.new(8), 1, 1700000000) == nil, "unknown banner rejected")
	check(SummonRules.Summon(s, "standard", 3, Random.new(8), 1, 1700000000) == nil, "only 1x or 10x")
	s.Clovers = 100000
	check(SummonRules.Summon(s, "garden", 1, Random.new(8), 1, 1700000000) == nil and s.Clovers == 100000, "an island egg stays locked until its island is unlocked")
	s.UnlockedZoneIds.backyard = true
	check(SummonRules.Summon(s, "garden", 1, Random.new(8), 1, 1700000000) ~= nil and s.Clovers == 100000 - 150, "the Garden Egg costs its own price once unlocked")
	for index, eggDef in Summons.Eggs do
		check(math.abs(total(eggDef.Rates or Summons.Rates) - 1) < 1e-9, "every egg's odds sum to 100%")
		if index > 1 then
			local before = Summons.Eggs[index - 1]
			check(chanceOf(eggDef.Rates, "Legendary") > chanceOf(before.Rates or Summons.Rates, "Legendary"), "each island's egg is luckier than the last")
		end
	end
	s.Clovers = 0
	s.Clovers = 450
	results = SummonRules.Summon(s, "standard", 10, Random.new(9), 1, 1700000000)
	check(results and #results == 10 and s.Clovers == 0, "10x costs 450")
	-- Pity: an RNG that always rolls the most common row.
	local low = { NextNumber = function() return 0 end }
	local p2 = profile(); p2.Crew = {}; p2.EquippedCrew = {}; p2.Summons = {}
	local banner = Summons.Standard
	local best = 0
	for pull = 1, Summons.Pity.Legendary do
		local result = SummonRules.Pull(p2, banner, low, 1)
		if pull < Summons.Pity.Legendary then check(result.Rarity == "Common", "unlucky pulls stay Common") end
		best = SummonRules.Rank[result.Rarity]
	end
	check(best >= SummonRules.Rank.Legendary, "Legendary pity lands exactly on pull 60")
	check(SummonRules.PityCounters(p2, "Standard").Legendary == 0, "pity resets after a Legendary")
	local featured = SummonRules.CurrentFeatured(1700000000)
	check(SummonRules.CurrentFeatured(1700000000 + 1) == featured, "every server shows the same banner")
	local p3 = profile(); p3.Crew = {}; p3.EquippedCrew = {}; p3.Summons = {}
	SummonRules.PityCounters(p3, "Featured").Legendary = Summons.Pity.Legendary - 1
	-- Rolls in Pull: rarity, hero, 50/50, other hero, shiny. 0.99 loses the 50/50.
	local function seq(values) local i = 0; return { NextNumber = function() i += 1; return values[i] or 0.5 end } end
	local miss = SummonRules.Pull(p3, featured, seq({ 0, 0, 0.99, 0, 0.5 }), 1)
	if #SummonRules.Pool.Legendary > 1 then
		check(miss.Rarity == "Legendary" and miss.Id ~= featured.Featured.Legendary, "a lost 50/50 gives another hero")
		check(p3.Summons.FeaturedGuarantee[featured.Id] == true, "a lost 50/50 sets the guarantee")
		SummonRules.PityCounters(p3, "Featured").Legendary = Summons.Pity.Legendary - 1
		check(SummonRules.Pull(p3, featured, seq({ 0, 0, 0.5 }), 1).Id == featured.Featured.Legendary, "the next featured-rarity pull is the featured hero")
	end
	-- Migration of old animal Crew.
	local old = profile(); old.Crew = { ["1"] = { Id = "garden_snail", Evolution = 0, Mode = "Follow" } }; old.EquippedCrew = { "1" }
	old.CrewVersion = 1; old.SummonTickets = 0; old.SpiritShards = 0
	check(Rules.MigrateCrew(old) and next(old.Crew) == nil and old.SummonTickets == Summons.MigrationTickets and old.SpiritShards == Summons.MigrationShardsPerCopy, "old Crew become shards and free hatches")
	check(not Rules.MigrateCrew(old), "migration runs once")
	-- Forge.
	local f = profile(); f.Gear = {}; f.SpiritShards = 100; f.Coins = 1000
	check(Rules.ForgeGear(f, "seedling_kunai") and f.OwnedToolIds.seedling_kunai and f.Coins == 500, "forging spends Coins and Shards")
	check(not Rules.ForgeGear(f, "petal_katana"), "locked expansion gear cannot be forged")
	check(not Rules.ForgeGear(f, "seedling_kunai"), "gear is forged once")
	check(Rules.AwakenGear(f, "seedling_kunai") == false, "awakening needs shards")
	f.SpiritShards = 100
	check(Rules.AwakenGear(f, "seedling_kunai") and Rules.GearPower(f, "seedling_kunai") == 1.2, "awakening adds power")
	f.UnlockedZoneIds.mega_fields = true; f.RunCoins = 1e12
	check(Rules.Franchise(f) and f.OwnedToolIds.seedling_kunai, "forged gear survives Franchise")
	for _, def in Crew.List do check(Crew.RarityStats[def.Rarity] ~= nil and def.Skill and def.Look, "every hero has stats, a skill and a look") end
	check(#Crew.List == 19, "19 heroes")
	local daily = profile()
	local ready, day = Rules.DailyStatus(daily, 1700000000)
	check(ready and day == 1, "first daily gift matches the day-one tile")
	daily.DailyClaimAt = 1700000000; daily.DailyStreak = 7
	ready, day = Rules.DailyStatus(daily, daily.DailyClaimAt + 100)
	check(not ready and day == 7, "claimed seventh gift stays selected during cooldown")
	ready, day = Rules.DailyStatus(daily, daily.DailyClaimAt + Tuning.DailySeconds)
	check(ready and day == 1, "seventh gift wraps to a new calendar cycle")
	daily.DailyStreak = 2
	local midnight = (daily.DailyClaimAt // Tuning.DailySeconds + 1) * Tuning.DailySeconds
	ready, day = Rules.DailyStatus(daily, midnight + 60)
	check(ready and day == 3, "a new gift unlocks at the calendar day, not 24 hours later")
	daily.DailyStreak = 4
	ready, day = Rules.DailyStatus(daily, daily.DailyClaimAt + Tuning.DailySeconds * 2)
	check(ready and day == 1, "missing a day restarts calendar consistently with server reward")
	print("Progression assertions passed:", checks)
end
