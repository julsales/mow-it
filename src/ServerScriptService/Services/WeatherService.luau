--!strict
-- Weather changes harvest odds, without overwriting hand-edited lighting.
local Shared = game:GetService("ReplicatedStorage").Shared
local Weather = require(Shared.Config.Weather)
local Luck = require(Shared.Config.Luck)
local Odds = require(Shared.Odds)
local WeatherService = {}
local current = Weather.List[1]
-- The variant a freshly cut unit carries. Luck raises the weather's chance
-- (Config/Luck Rolls.Variant; Franchise "Golden Touch" now feeds Luck).
function WeatherService.Variant(luck: number): string
	return if math.random() < Odds.Chance(current.VariantChanceBonus, luck, Luck.Rolls.Variant) then current.VariantId else "normal"
end
function WeatherService.Init(remotes: Folder)
	task.spawn(function()
		while true do
			workspace:SetAttribute("WeatherId", current.Id)
			workspace:SetAttribute("WeatherEndsAt", workspace:GetServerTimeNow() + current.DurationSeconds);
			(remotes.Notify :: RemoteEvent):FireAllClients(current.DisplayName .. " — watch for special grass!")
			task.wait(current.DurationSeconds)
			local total = 0
			for _, def in Weather.List do total += def.Weight end
			local roll = math.random() * total
			for _, def in Weather.List do
				roll -= def.Weight
				if roll <= 0 then current = def; break end
			end
		end
	end)
end
return WeatherService
