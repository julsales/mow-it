--!strict
-- Luck on the server (design.md D5): the one owner of "what boost is active
-- until when". Timed boosts live in profile.Boosts (Shared/LuckRules);
-- friends in the server and the server-wide luck event are read here.
-- Every random roll that luck moves asks BoostService.Luck(player).
--
-- The player's luck is also written as attributes so the HUD chip can show
-- it: "Luck" (number). The breakdown is rebuilt on the client with the same
-- LuckRules from the replicated profile.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Luck = require(Shared.Config.Luck)
local LuckRules = require(Shared.LuckRules)
local Profiles = require(script.Parent.ProfileService)

local BoostService = {}

local friendCount: { [Player]: number } = {}

-- Friends of `player` in this server (refreshed on joins/leaves; cached
-- because IsFriendsWith is a web call).
local function refreshFriends()
	local list = Players:GetPlayers()
	for _, player in list do
		local count = 0
		for _, other in list do
			if other ~= player then
				local ok, yes = pcall(function() return player:IsFriendsWith(other.UserId) end)
				if ok and yes then count += 1 end
			end
		end
		friendCount[player] = count
	end
end

function BoostService.Context(player: Player): LuckRules.Context
	local endsAt = workspace:GetAttribute("ServerLuckEndsAt") :: number?
	local active = endsAt ~= nil and endsAt > os.time()
	return {
		Now = os.time(),
		Friends = friendCount[player] or 0,
		ServerMultiplier = if active then workspace:GetAttribute("ServerLuck") :: number? else nil,
		ServerEndsAt = if active then endsAt else nil,
	}
end

function BoostService.Luck(player: Player): number
	local profile = Profiles.Get(player)
	if not profile then return 1 end
	return (LuckRules.Total(profile, BoostService.Context(player)))
end

-- Starts / stacks a timed boost (Clover Rush, a drunk potion).
function BoostService.Add(player: Player, boostId: string)
	local profile = Profiles.Get(player)
	if not profile then return end
	LuckRules.AddBoost(profile, boostId, os.time())
	Profiles.NotifyChanged(player)
end

-- Drinks one owned potion. Returns the message for the player.
function BoostService.Drink(player: Player, potionId: string): string
	local profile = Profiles.Get(player)
	local def = Luck.BoostsById[potionId]
	if not profile or not def or not table.find(Luck.Potions, potionId) then return "" end
	local owned = profile.Potions[potionId] or 0
	if owned <= 0 then return "You have no " .. def.DisplayName .. "." end
	profile.Potions[potionId] = if owned > 1 then owned - 1 else nil
	LuckRules.AddBoost(profile, potionId, os.time())
	return def.DisplayName .. " active! Luck is up for " .. math.floor(def.Seconds / 60) .. " minutes."
end

-- Gives potions (daily gift, jobs).
function BoostService.GivePotion(profile, potionId: string, count: number)
	profile.Potions[potionId] = (profile.Potions[potionId] or 0) + count
end

-- Server luck event (admin panel / live event).
function BoostService.StartServerEvent(multiplier: number?, seconds: number?)
	workspace:SetAttribute("ServerLuck", multiplier or Luck.ServerEventMultiplier)
	workspace:SetAttribute("ServerLuckEndsAt", os.time() + (seconds or Luck.ServerEventSeconds))
end

function BoostService.Init()
	local GrassService = require(script.Parent.GrassService)
	GrassService.LuckOf = BoostService.Luck
	Players.PlayerAdded:Connect(function() task.defer(refreshFriends) end)
	Players.PlayerRemoving:Connect(function(player)
		friendCount[player] = nil
		task.defer(refreshFriends)
	end)
	task.defer(refreshFriends)
	-- Keep the HUD number fresh and drop expired boosts.
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				local profile = Profiles.Get(player)
				if profile then
					LuckRules.Prune(profile, os.time())
					player:SetAttribute("Luck", BoostService.Luck(player))
				end
			end
			task.wait(1)
		end
	end)
end

return BoostService
