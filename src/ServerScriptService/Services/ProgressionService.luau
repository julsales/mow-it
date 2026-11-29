--!strict
-- The game-action boundary. No currency, position, reward or price comes from the client.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Tuning = require(Shared.Config.Progression)
local Zones = require(Shared.Config.Zones)
local Rules = require(Shared.ProgressionRules)
local GrassBag = require(Shared.GrassBag)
local Profiles = require(script.Parent.ProfileService)
local Bases = require(script.Parent.BaseService)
local CrewSkills = require(Shared.CrewSkills)
local Boosts = require(script.Parent.BoostService)
local Summons = require(script.Parent.SummonService)
local Grass = require(script.Parent.GrassService)
local Contracts = require(script.Parent.ContractService)
local Quests = require(script.Parent.QuestService)
local Plots = require(script.Parent.PlotService)
local Lawn = require(Shared.PlantingPlots)
local ProgressionService = {}
local lastRequest = {}
local confirmUntil = {}
local remotes: Folder

local function notify(player, text)
	(remotes.Notify :: RemoteEvent):FireClient(player, text)
end

-- Pays out every tutorial step the player has reached. Runs on every
-- profile change, so cutting, selling and buying advance it directly.
local checking: { [Player]: boolean } = {}
function ProgressionService.Tutorial(player: Player)
	local profile = Profiles.Get(player)
	if not profile or not remotes or checking[player] then return end
	checking[player] = true
	local advanced = false
	while true do
		local step = Rules.TutorialStep(profile)
		if not step then break end
		local have, need = Rules.TutorialProgress(profile, step)
		if have < need then break end
		Rules.AwardCoins(profile, step.Coins)
		profile.Clovers += step.Clovers
		profile.TutorialStep += 1
		notify(player, ("%s: done! +%d Coins, +%d Clovers"):format(step.Title, step.Coins, step.Clovers))
		advanced = true
	end
	checking[player] = nil
	if advanced then Profiles.NotifyChanged(player) end
end

local function action(player: Player, name: any, id: any)
	if type(name) ~= "string" or #name > 32 or type(id) ~= "string" or #id > 64 then return end
	local now = os.clock()
	if now - (lastRequest[player] or -math.huge) < Tuning.ActionCooldown then return end
	lastRequest[player] = now
	local profile = Profiles.Get(player)
	if not profile then return end
	local message = ""
	if name == "DrinkPotion" then
		message = Boosts.Drink(player, id)
	elseif name == "ForgeGear" then
		local _, text = Rules.ForgeGear(profile, id); message = text
	elseif name == "AwakenGear" then
		local _, text = Rules.AwakenGear(profile, id); message = text
	elseif name == "EquipCrew" then
		local entry = profile.Crew[id]
		local index = table.find(profile.EquippedCrew, id)
		if index then table.remove(profile.EquippedCrew, index)
		elseif entry and #profile.EquippedCrew < Rules.CrewSlots(profile) then table.insert(profile.EquippedCrew, id)
		else message = "No free Crew slots." end
	elseif name == "MergeCrew" then
		message = if Rules.MergeCrew(profile, id) then "Crew evolved!" else "You need three copies of the same Crew and evolution."
	elseif name == "CrewMode" then
		local entry = profile.Crew[id]
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if entry and table.find(profile.EquippedCrew, id) and root then
			if entry.Mode == "Station" then entry.Mode = "Follow"; entry.Position = nil
			else
				for _, zone in Zones.List do
					local folder = workspace.Zones:FindFirstChild(zone.Id)
					if not profile.UnlockedZoneIds[zone.Id] then continue end
					if Lawn.Contains(folder, root.Position) then
						entry.Mode = "Station"; entry.ZoneId = zone.Id
						entry.Position = { root.Position.X, root.Position.Y, root.Position.Z }
						message = "Crew stationed here. Offline work needs automation or an offline upgrade."
						break
					end
				end
			end
		end
	elseif name == "Contract" then message = Contracts.Accept(player, id)
	elseif name == "AbandonContract" then message = Contracts.Abandon(player)
	elseif name == "Plant" then message = Plots.Plant(player, id)
	elseif name == "CollectOffline" then
		local average = if profile.OfflineGrass > 0 then profile.OfflineWorth / profile.OfflineGrass else 1
		local stored = GrassBag.Add(profile, "normal", profile.OfflineGrass, math.max(1, average))
		profile.OfflineGrass -= stored
		profile.OfflineWorth = if profile.OfflineGrass > 0 then profile.OfflineGrass * average else 0
		message = if stored > 0 then "Offline grass collected. Take it to your Baler to cash it in." else "No grass collected. Check your storage and offline production."
	elseif name == "DismissAway" then
		profile.AwayReport = false
	elseif name == "Daily" then
		local time = os.time()
		local ready, streak = Rules.DailyStatus(profile, time)
		if not ready then message = "Your next daily reward is not ready yet."
		else
			profile.DailyClaimAt = time; profile.DailyStreak = streak
			Rules.AwardCoins(profile, Tuning.DailyCoins[streak])
			profile.Clovers += Tuning.DailyClovers[streak]
			local potion = Tuning.DailyPotions[streak]
			if potion then Boosts.GivePotion(profile, potion, 1) end
			message = "Day " .. streak .. " reward collected!" .. (if potion then " You got a Luck Potion!" else "")
		end
	elseif name == "FranchisePreview" then
		if Rules.FranchiseAward(profile) <= 0 then message = "Unlock Mega Fields and reach the required run earnings first."
		else
			confirmUntil[player] = now + 30;
			(remotes.FranchiseOffer :: RemoteEvent):FireClient(player, Rules.FranchiseAward(profile))
		end
	elseif name == "FranchiseConfirm" then
		if (confirmUntil[player] or 0) >= now then
			confirmUntil[player] = nil
			if Rules.Franchise(profile) then
				Contracts.Abandon(player)
				Bases.SendHome(player)
				message = "New franchise started! Your Crew and permanent upgrades are safe."
			end
		end
	elseif name == "BuyNode" then message = if Rules.BuyNode(profile, id) then "Permanent upgrade purchased!" else "Not enough points, or this upgrade is maxed."
	end
	ProgressionService.Tutorial(player)
	Profiles.NotifyChanged(player)
	if message ~= "" then notify(player, message) end
end

function ProgressionService.OnCut(player: Player, zoneId: string, amount: number)
	local profile = Profiles.Get(player)
	if not profile or amount <= 0 then return end
	profile.Clovers += amount * Tuning.CloversPerGrass
	Contracts.OnCut(player, zoneId, amount)
	-- A shining tuft: a free hero, hatched on screen (SummonService.Tuft).
	if math.random() < Tuning.DiscoveryChance then
		task.spawn(Summons.Tuft, player)
	end
end

-- Hero skills (Config/Crew Skill, Shared/CrewSkills): each equipped hero
-- uses its skill on its own cooldown; Dome / Summon skills keep cutting
-- for their Duration. Everything is cut through economy.Harvest.
type SkillState = { Next: number, Until: number, Started: number, NapUntil: number, Origin: Vector3, Facing: Vector3 }
local skills: { [Player]: { [string]: SkillState } } = {}
local skillRng = Random.new()

local function castSkill(player: Player, economy, profile, uid: string, def, state: SkillState, power: number, now: number)
	local skill = def.Skill
	local circles = CrewSkills.Circles(skill, state.Origin, state.Facing, skillRng, now - state.Started, function(origin, count)
		return Grass.Nearest(player, origin, count, Tuning.ChainReach, function(zoneId) return profile.UnlockedZoneIds[zoneId] == true end)
	end)
	local positions, radii = {}, {}
	for _, circle in circles do
		economy.Harvest(player, circle.Position, circle.Radius, power * (skill.Power or 2), 0, false, skill.Variant)
		table.insert(positions, circle.Position)
		table.insert(radii, circle.Radius)
	end
	if #positions > 0 or skill.Kind == "Dome" or skill.Kind == "Summon" then
		(remotes.CrewSkill :: RemoteEvent):FireAllClients(player, uid, skill.Kind, positions, radii)
	end
end

local function heroTick(player: Player, economy, profile, root: BasePart, index: number, uid: string, now: number)
	local entry = profile.Crew[uid]
	local def = entry and Rules.CrewDef(entry.Id)
	if not def then return end
	local position = root.Position + Vector3.new(math.cos(index * 2) * Tuning.CrewFollowSpacing, 0, math.sin(index * 2) * Tuning.CrewFollowSpacing)
	if entry.Mode == "Station" then
		if not entry.Position or not profile.UnlockedZoneIds[entry.ZoneId] then return end
		position = Vector3.new(table.unpack(entry.Position))
	end
	local power = Rules.CrewPower(profile, entry)
	skills[player] = skills[player] or {}
	local state = skills[player][uid]
	if not state then
		-- First skill a few seconds after the hero shows up.
		state = { Next = now + Tuning.FirstSkillDelay, Until = 0, Started = 0, NapUntil = 0, Origin = position, Facing = Vector3.new(0, 0, -1) }
		skills[player][uid] = state
	end
	if now < state.NapUntil then return end
	economy.Harvest(player, position, Tuning.CrewRadius, power, 0, false)
	if now >= state.Next then
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		state.Origin, state.Facing = position, if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
		state.Started = now
		state.Until = now + CrewSkills.Lasts(def.Skill)
		state.Next = now + def.Skill.Cooldown
		state.NapUntil = now + (def.Skill.Nap or 0)
		castSkill(player, economy, profile, uid, def, state, power, now)
	elseif now < state.Until then
		castSkill(player, economy, profile, uid, def, state, power, now)
	end
end

function ProgressionService.Init(folder: Folder, economy)
	remotes = folder
	Contracts.Init(folder);
	Quests.Init(folder);
	(folder.GameAction :: RemoteEvent).OnServerEvent:Connect(action)
	Profiles.OnChanged(function(player) ProgressionService.Tutorial(player) end)
	Players.PlayerRemoving:Connect(function(player) lastRequest[player] = nil; confirmUntil[player] = nil; checking[player] = nil; skills[player] = nil end)
	task.spawn(function()
		while true do
			task.wait(Tuning.CrewTickSeconds)
			for _, player in Players:GetPlayers() do
				local profile = Profiles.Get(player)
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if not profile or not root or not humanoid or humanoid.Health <= 0 then continue end
				local now = os.clock()
				for index, uid in profile.EquippedCrew do
					heroTick(player, economy, profile, root, index, uid, now)
				end
				local automation = (profile.BuffStacks.gardener_helper or 0) + (profile.BuffStacks.mower_drone or 0) + (profile.BuffStacks.robot_crew or 0)
				if automation > 0 then
					local tool, radius = economy.GetSwingStats(profile)
					economy.Harvest(player, root.Position, radius, tool.Power * automation, 0, false)
				end
			end
		end
	end)
end
return ProgressionService
