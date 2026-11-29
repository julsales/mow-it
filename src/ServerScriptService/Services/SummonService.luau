--!strict
-- Summons on the server (spec: crew-summons; design.md D4): the remote,
-- the rate limit, the RNG, spending and saving. All rules are in
-- Shared/SummonRules; the client hatches what this sends back
-- (SummonResult) with the egg animation.

local Players = game:GetService("Players")
local AnalyticsService = game:GetService("AnalyticsService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Summons = require(Shared.Config.Summons)
local Crew = require(Shared.Config.Crew)
local SummonRules = require(Shared.SummonRules)
local Rules = require(Shared.ProgressionRules)
local Profiles = require(script.Parent.ProfileService)
local Boosts = require(script.Parent.BoostService)

local SummonService = {}

local rng = Random.new()
local lastRequest: { [Player]: number } = {}
local remotes: Folder

local function notify(player: Player, text: string)
	(remotes.Notify :: RemoteEvent):FireClient(player, text)
end

-- A hatched hero goes straight to work when a Crew slot is free.
local function autoEquip(profile, uid: string?)
	if uid and #profile.EquippedCrew < Rules.CrewSlots(profile) then
		table.insert(profile.EquippedCrew, uid)
		return true
	end
	return false
end

-- Sends heroes to the client's hatch animation. `source` = "Summon" | "Tuft".
function SummonService.Reveal(player: Player, results, source: string, bannerId: string?)
	(remotes.SummonResult :: RemoteEvent):FireClient(player, results, source, bannerId)
end

local function summon(player: Player, bannerId: any, count: any)
	if type(bannerId) ~= "string" or #bannerId > 40 or (count ~= 1 and count ~= 10) then return end
	local now = os.clock()
	if now - (lastRequest[player] or -math.huge) < Summons.RequestCooldown then return end
	lastRequest[player] = now
	local profile = Profiles.Get(player)
	if not profile then return end
	local clovers = profile.Clovers
	local results, reason = SummonRules.Summon(profile, bannerId, count, rng, Boosts.Luck(player), os.time())
	if not results then
		notify(player, reason or "Summon failed.")
		return
	end
	for _, result in results do
		result.Equipped = autoEquip(profile, result.Uid)
	end
	pcall(function()
		local spent = clovers - profile.Clovers
		if spent > 0 then
			AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Sink, "Clovers", spent, profile.Clovers, Enum.AnalyticsEconomyTransactionType.Gameplay.Name, "Summon_" .. count)
		end
	end)
	Profiles.NotifyChanged(player)
	SummonService.Reveal(player, results, "Summon", bannerId)
end

-- A shining tuft in the grass: one free hero (never Secret), rolled with
-- the tuft's luck rule. Called by ProgressionService.OnCut.
function SummonService.Tuft(player: Player)
	local profile = Profiles.Get(player)
	if not profile then return end
	local Odds = require(Shared.Odds)
	local Luck = require(Shared.Config.Luck)
	local rows = {}
	for _, row in Summons.Rates do
		if row.Id ~= "Secret" then table.insert(rows, row) end
	end
	local rarity = Odds.Roll(Odds.ApplyLuck(rows, Boosts.Luck(player), Luck.Rolls.Tuft, "Common", Summons.LuckFixed), rng)
	local pool = {}
	for _, def in Crew.List do
		if def.Rarity == rarity and not def.SummonOnly then table.insert(pool, def.Id) end
	end
	local id = pool[rng:NextInteger(1, math.max(1, #pool))]
	if not id then return end
	local shiny = rng:NextNumber() < Crew.Shiny.Chance
	local uid = Rules.AddCrew(profile, id, shiny)
	if not uid then return end
	local result = { Id = id, Rarity = rarity, Shiny = shiny, Uid = uid, Shards = 0, Equipped = autoEquip(profile, uid) }
	Profiles.NotifyChanged(player)
	SummonService.Reveal(player, { result }, "Tuft", nil)
end

function SummonService.Init(folder: Folder, _economy)
	remotes = folder;
	(folder.Summon :: RemoteEvent).OnServerEvent:Connect(summon)
	Players.PlayerRemoving:Connect(function(player) lastRequest[player] = nil end)
end

return SummonService
