--!strict
-- Timed jobs, one per player (spec: contracts). Shared islands host several
-- players, so nobody's job blocks, pays or ends another's. State is
-- published as attributes on the Player (QuestClient reads its own):
-- ContractId, ContractProgress, ContractTarget, ContractEndsAt,
-- ContractZone and ContractReadyAt (when the next job can be taken).
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config.Contracts)
local Zones = require(Shared.Config.Zones)
local Rules = require(Shared.ProgressionRules)
local Profiles = require(script.Parent.ProfileService)
local Levels = require(script.Parent.LevelService)
local Quests = require(script.Parent.QuestService)
local ContractService = {}

type Job = { Def: Config.Band, ZoneId: string, Progress: number, Target: number, EndsAt: number }
local active: { [Player]: Job } = {}
local readyAt: { [Player]: number } = {}
local remotes: Folder

local function publish(player: Player)
	local job = active[player]
	player:SetAttribute("ContractId", if job then job.Def.Id else "")
	player:SetAttribute("ContractProgress", if job then job.Progress else 0)
	player:SetAttribute("ContractTarget", if job then job.Target else 0)
	player:SetAttribute("ContractEndsAt", if job then job.EndsAt else 0)
	player:SetAttribute("ContractZone", if job then job.ZoneId else "")
	player:SetAttribute("ContractReadyAt", readyAt[player] or 0)
end

local function finish(player: Player)
	active[player] = nil
	readyAt[player] = workspace:GetServerTimeNow() + Config.CooldownSeconds
	publish(player)
end

function ContractService.Accept(player: Player, id: string): string
	if active[player] then return "Finish or abandon your current job first." end
	local wait = math.ceil((readyAt[player] or 0) - workspace:GetServerTimeNow())
	if wait > 0 then return ("Your neighbor needs a rest. Next job in %d:%02d."):format(wait // 60, wait % 60) end
	if not Quests.CanAccept(player, id) then return "Talk to this job's NPC nearby first." end
	local profile = Profiles.Get(player)
	if not profile then return "Profile is loading." end
	local def = Config.ById[id]
	if not def then return "Unknown job." end
	local zone = Zones.List[def.MinExpansion]
	if not profile.UnlockedZoneIds[zone.Id] then return "Unlock that expansion first." end
	active[player] = { Def = def, ZoneId = zone.Id, Progress = 0, Target = def.GrassTarget,
		EndsAt = workspace:GetServerTimeNow() + def.DeadlineSeconds }
	publish(player)
	return "Job started: mow in " .. zone.DisplayName .. "."
end

function ContractService.Abandon(player: Player): string
	if not active[player] then return "" end
	finish(player)
	return "Job abandoned."
end

function ContractService.OnCut(player: Player, zoneId: string, amount: number)
	local job = active[player]
	if not job or job.ZoneId ~= zoneId then return end
	job.Progress += amount
	if job.Progress < job.Target then publish(player); return end
	finish(player)
	local profile = Profiles.Get(player)
	if not profile then return end
	local fraction = if workspace:GetServerTimeNow() <= job.EndsAt then 1 else Config.LatePayoutFraction
	Rules.AwardCoins(profile, Config.Coins(job.Def) * fraction)
	profile.Clovers += math.floor(job.Def.Clovers * fraction)
	profile.JobsCompleted += 1
	Levels.AddXp(player, job.Def.Xp * fraction)
	Profiles.NotifyChanged(player);
	(remotes.Notify :: RemoteEvent):FireClient(player, if fraction == 1 then "Job complete! Rewards delivered." else "Job complete: late delivery rewards collected.")
end

function ContractService.Init(folder: Folder)
	remotes = folder
	Players.PlayerAdded:Connect(publish)
	for _, player in Players:GetPlayers() do publish(player) end
	Players.PlayerRemoving:Connect(function(player) active[player] = nil; readyAt[player] = nil end)
end
return ContractService
