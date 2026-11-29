--!strict
-- Pure progression rules; services own timing, remotes and world interaction.
local Config = script.Parent.Config
local Tuning = require(Config.Progression)
local Franchise = require(Config.Franchise)
local Crew = require(Config.Crew)
local Zones = require(Config.Zones)
local GameConfig = require(Config.GameConfig)
local Summons = require(Config.Summons)
local SignatureGear = require(Config.SignatureGear)
local Rules = {}

function Rules.Defaults()
	return {
		Clovers = 0, RunCoins = 0, LifetimeCoins = 0, SellCount = 0, Fuel = Tuning.FuelCapacity, Franchises = 0,
		FranchisePoints = 0, FranchiseRanks = {}, Crew = {}, EquippedCrew = {},
		NextCrewId = 1, Plots = {},
		-- Summons (SummonRules): pity, featured guarantee, history; free
		-- summon tickets; Spirit Shards from every summon (Gear forge).
		Summons = {}, SummonTickets = Summons.StarterTickets, SpiritShards = 0,
		-- Luck (LuckRules): timed boosts { id -> { Stacks, ExpiresAt } } and
		-- earned potions waiting to be drunk { id -> count }.
		Boosts = {}, Potions = {},
		-- Forged Signature Gear { gearId -> { Awakened } }; kept by Franchise.
		Gear = {},
		Hatches = 0, -- heroes hatched from summons (tutorial)
		CrewVersion = 2, -- 1 = the old animal Crew (MigrateCrew)
		LastSeen = 0, OfflineGrass = 0, OfflineWorth = 0, DailyClaimAt = 0, DailyStreak = 0,
		TutorialStep = 1, KnownQuestContacts = {}, JobsCompleted = 0,
		-- What the yard and Crew did while the player was away (Hay.AwayReport),
		-- shown once in Rewards; false when there is nothing to show.
		AwayReport = false,
	}
end

-- The tutorial step the player is on, or nil once it is done.
function Rules.TutorialStep(profile)
	return Tuning.Tutorial[profile.TutorialStep]
end

-- How far the player is through a tutorial step: (have, need).
function Rules.TutorialProgress(profile, step): (number, number)
	if step.Stat then
		return math.min(profile[step.Stat] or 0, step.Target), step.Target
	end
	local set = profile[step.Field]
	return if type(set) == "table" and set[step.Key] then 1 else 0, 1
end

function Rules.CrewSlots(profile): number
	local slots = Tuning.BaseCrewSlots + (profile.FranchiseRanks.extra_crew_slot or 0)
	for _, level in Tuning.CrewSlotLevels do
		if profile.Level >= level then slots += 1 end
	end
	return slots
end

-- Daily gift by calendar day (UTC): one per day, the streak goes on when
-- yesterday's was collected. Returns (ready, day of the streak, unix time
-- the next gift unlocks).
function Rules.DailyStatus(profile, time: number): (boolean, number, number)
	local today = time // Tuning.DailySeconds
	local claimed = profile.DailyClaimAt // Tuning.DailySeconds
	local ready = today > claimed
	local nextDay = if today - claimed == 1 then profile.DailyStreak % #Tuning.DailyCoins + 1 else 1
	return ready, if ready then nextDay else math.max(1, profile.DailyStreak), (claimed + 1) * Tuning.DailySeconds
end

function Rules.CrewDef(id: string)
	return Crew.ById[id]
end

-- Index of the player's best unlocked expansion (1 = Front Yard).
function Rules.BestZoneIndex(profile): number
	local best = 1
	for id in profile.UnlockedZoneIds or {} do
		best = math.max(best, Zones.IndexById[id] or 1)
	end
	return best
end

-- One hero's strength multiplier: evolution and Shiny.
local function heroScale(entry): number
	return Tuning.EvolutionPower ^ entry.Evolution * (if entry.Shiny then Crew.Shiny.Power else 1)
end

-- Cutting power of an owned hero for this player (design.md D3).
function Rules.CrewPower(profile, entry): number
	local def = Crew.ById[entry.Id]
	if not def then return 0 end
	local zone = Crew.ZoneScale[Rules.BestZoneIndex(profile)] or Crew.ZoneScale[#Crew.ZoneScale]
	return Crew.RarityStats[def.Rarity].Power * zone * heroScale(entry)
		* (1 + (profile.FranchiseRanks.crew_engine or 0) * Tuning.CrewPowerPerRank)
end

-- Old saves had animal Crew that no longer exist: each copy becomes Spirit
-- Shards and the player gets free summons (design.md D10).
function Rules.MigrateCrew(profile): boolean
	if (profile.CrewVersion or 1) >= 2 then return false end
	local copies = 0
	for uid, entry in profile.Crew do
		if not Crew.ById[entry.Id] then
			profile.Crew[uid] = nil
			copies += 1
		end
	end
	profile.EquippedCrew = {}
	profile.SpiritShards = (profile.SpiritShards or 0) + copies * Summons.MigrationShardsPerCopy
	profile.SummonTickets = (profile.SummonTickets or 0) + Summons.MigrationTickets
	profile.MarketEpoch, profile.MarketBought = nil, nil
	profile.CrewVersion = 2
	return true
end

function Rules.CrewCount(profile): number
	local count = 0
	for _ in profile.Crew do count += 1 end
	return count
end

function Rules.AddCrew(profile, id: string, shiny: boolean?): string?
	if not Rules.CrewDef(id) or Rules.CrewCount(profile) >= Tuning.MaxCrew then return nil end
	local uid = tostring(profile.NextCrewId)
	profile.NextCrewId += 1
	profile.Crew[uid] = { Id = id, Evolution = 0, Mode = "Follow", ZoneId = "front_yard", Shiny = shiny == true }
	return uid
end

function Rules.MergeCrew(profile, uid: string): boolean
	local chosen = profile.Crew[uid]
	if not chosen or chosen.Evolution >= Tuning.MaxEvolution then return false end
	local copies = { uid }
	for key, entry in profile.Crew do
		if key ~= uid and entry.Id == chosen.Id and entry.Evolution == chosen.Evolution then
			table.insert(copies, key)
			if #copies == Tuning.MergeCopies then break end
		end
	end
	if #copies < Tuning.MergeCopies then return false end
	for _, key in copies do
		if key ~= uid then
			profile.Crew[key] = nil
			local equipped = table.find(profile.EquippedCrew, key)
			if equipped then table.remove(profile.EquippedCrew, equipped) end
		end
	end
	chosen.Evolution += 1
	return true
end

function Rules.CoinMultiplier(profile): number
	local multiplier = 1 + (profile.FranchiseRanks.company_multiplier or 0) * Tuning.CoinMultiplierPerRank
	for _, uid in profile.EquippedCrew do
		local entry = profile.Crew[uid]
		local def = entry and Rules.CrewDef(entry.Id)
		if def then multiplier += Crew.RarityStats[def.Rarity].MultiplierPercent / 100 * heroScale(entry) end
	end
	return multiplier
end

function Rules.AwardCoins(profile, amount: number): number
	local earned = math.floor(amount * Rules.CoinMultiplier(profile))
	profile.Coins += earned
	profile.RunCoins += earned
	profile.LifetimeCoins += earned
	return earned
end

function Rules.FranchiseAward(profile): number
	if not profile.UnlockedZoneIds[Zones.List[#Zones.List].Id] then return 0 end
	if profile.RunCoins < Franchise.FirstPointAtLifetimeCoins then return 0 end
	return 1 + math.floor(math.log(profile.RunCoins / Franchise.FirstPointAtLifetimeCoins) / math.log(Franchise.PointCostGrowth))
end

function Rules.Franchise(profile): boolean
	local points = Rules.FranchiseAward(profile)
	if points == 0 then return false end
	profile.FranchisePoints += points
	profile.Franchises += 1
	profile.Coins = GameConfig.StartingCoins
	profile.RunCoins = 0
	profile.GrassByVariant = {}
	profile.GrassWorth = 0
	profile.EquippedToolId = GameConfig.StartingToolId
	profile.OwnedToolIds = { [GameConfig.StartingToolId] = true }
	for gearId in profile.Gear or {} do profile.OwnedToolIds[gearId] = true end -- forged gear stays
	profile.EquippedBackpackId = GameConfig.StartingBackpackId
	profile.OwnedBackpackIds = { [GameConfig.StartingBackpackId] = true }
	profile.UnlockedZoneIds = { front_yard = true }
	profile.BuffStacks = {}
	profile.Fuel = Tuning.FuelCapacity
	profile.Level = 1
	profile.Xp = 0
	profile.Plots = {}
	for index = 2, 1 + (profile.FranchiseRanks.head_start or 0) do
		profile.UnlockedZoneIds[Zones.List[index].Id] = true
	end
	for _, entry in profile.Crew do entry.Mode = "Follow"; entry.Position = nil end
	while #profile.EquippedCrew > Rules.CrewSlots(profile) do table.remove(profile.EquippedCrew) end
	return true
end

-- Signature Gear forge (design.md D8): Coins + Spirit Shards, expansion
-- unlocked. Returns (ok, message).
function Rules.ForgeGear(profile, id: string): (boolean, string)
	local gear = SignatureGear.ById[id]
	if not gear then return false, "" end
	if profile.Gear[id] then return false, "Already forged." end
	if not profile.UnlockedZoneIds[Zones.List[gear.Expansion].Id] then return false, "Unlock " .. Zones.List[gear.Expansion].DisplayName .. " first." end
	if profile.Coins < gear.ForgeCoins or (profile.SpiritShards or 0) < gear.ForgeShards then return false, "You need more Coins or Spirit Shards. Every summon gives Shards." end
	profile.Coins -= gear.ForgeCoins
	profile.SpiritShards -= gear.ForgeShards
	profile.Gear[id] = { Awakened = 0 }
	profile.OwnedToolIds[id] = true
	profile.EquippedToolId = id
	return true, gear.DisplayName .. " forged!"
end

function Rules.AwakenGear(profile, id: string): (boolean, string)
	local owned = profile.Gear[id]
	local gear = SignatureGear.ById[id]
	if not owned or not gear then return false, "" end
	local step = SignatureGear.Awaken[owned.Awakened + 1]
	if not step then return false, "Fully awakened." end
	if (profile.SpiritShards or 0) < step.Shards then return false, "Not enough Spirit Shards." end
	profile.SpiritShards -= step.Shards
	owned.Awakened += 1
	return true, gear.DisplayName .. " awakened!"
end

-- x power of a tool from awakening (1 for ladder tools).
function Rules.GearPower(profile, toolId: string): number
	local owned = profile.Gear and profile.Gear[toolId]
	local step = owned and SignatureGear.Awaken[owned.Awakened]
	return if step then step.Power else 1
end

function Rules.BuyNode(profile, id: string): boolean
	for _, node in Franchise.Nodes do
		if node.Id == id then
			local rank = profile.FranchiseRanks[id] or 0
			if rank >= node.MaxRank or profile.FranchisePoints < node.CostPerRank then return false end
			profile.FranchisePoints -= node.CostPerRank
			profile.FranchiseRanks[id] = rank + 1
			return true
		end
	end
	return false
end

function Rules.OfflineHours(profile): number
	local automation = 0
	for _, id in { "gardener_helper", "mower_drone", "robot_crew" } do automation += profile.BuffStacks[id] or 0 end
	return math.min(Tuning.MaxOfflineHours, Tuning.BaseOfflineHours + automation * Tuning.OfflineHoursPerAutomation + (profile.FranchiseRanks.offline_cap or 0) * Tuning.OfflineHoursPerRank)
end

-- Stationed Crew's offline harvest. Returns the grass gathered.
function Rules.AccrueOffline(profile, now: number): number
	if profile.LastSeen <= 0 then return 0 end
	local minutes = math.clamp(now - profile.LastSeen, 0, Rules.OfflineHours(profile) * 3600) / 60
	local amount, worth = 0, 0
	for _, uid in profile.EquippedCrew do
		local entry = profile.Crew[uid]
		local def = entry and Rules.CrewDef(entry.Id)
		if def and entry.Mode == "Station" and profile.UnlockedZoneIds[entry.ZoneId] then
			local grass = Crew.RarityStats[def.Rarity].OfflineRate * heroScale(entry) * minutes
			amount += grass
			worth += grass * Zones.ById[entry.ZoneId].GrassValue
		end
	end
	profile.OfflineGrass += math.floor(amount)
	profile.OfflineWorth += if amount > 0 then worth * math.floor(amount) / amount else 0
	return math.floor(amount)
end

return Rules
