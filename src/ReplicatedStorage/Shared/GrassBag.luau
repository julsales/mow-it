--!strict
-- Carried grass, in one place for server and client (spec: core-mowing-loop,
-- "Tagged-variant inventory"). Grass is carried as a count per variant
-- (profile.GrassByVariant: normal, wet, golden, ...); storage capacity
-- counts the total across variants. What the load is worth is kept beside
-- it (profile.GrassWorth): each unit adds its variant's multiplier
-- (Weather.luau: VariantMultipliers) times the GrassValue of the island it
-- was cut on, so grass from a richer island sells for more.

local Config = script.Parent:WaitForChild("Config")
local Backpacks = require(Config.Backpacks)
local Weather = require(Config.Weather)
local GameConfig = require(Config.GameConfig)

local GrassBag = {}

GrassBag.DefaultVariant = "normal"

type Carrier = { GrassByVariant: { [string]: number }, GrassWorth: number?, EquippedBackpackId: string }

-- Total units carried, all variants.
function GrassBag.Total(profile: Carrier): number
	local total = 0
	for _, count in profile.GrassByVariant do
		total += count
	end
	return total
end

function GrassBag.Capacity(profile: Carrier): number
	local pack = Backpacks.ById[profile.EquippedBackpackId]
	return pack and pack.Capacity or Backpacks.List[1].Capacity
end

function GrassBag.IsFull(profile: Carrier): boolean
	return GrassBag.Total(profile) >= GrassBag.Capacity(profile)
end

-- 0..1, how full storage is.
function GrassBag.FillRatio(profile: Carrier): number
	return math.clamp(GrassBag.Total(profile) / math.max(GrassBag.Capacity(profile), 1), 0, 1)
end

-- Worth of what is carried. Loads saved before GrassWorth existed count
-- as Front Yard grass (area value 1).
local function worth(profile: Carrier): number
	if profile.GrassWorth ~= nil then
		return profile.GrassWorth
	end
	local value = 0
	for variantId, count in profile.GrassByVariant do
		value += count * (Weather.VariantMultipliers[variantId] or 1)
	end
	return value
end

-- Adds up to `amount` units of a variant cut on an island worth
-- `areaValue` (Zones.GrassValue), respecting capacity. Returns how many
-- units fit.
function GrassBag.Add(profile: Carrier, variantId: string, amount: number, areaValue: number): number
	local room = GrassBag.Capacity(profile) - GrassBag.Total(profile)
	local stored = math.clamp(amount, 0, math.max(room, 0))
	if stored > 0 then
		profile.GrassWorth = worth(profile) + stored * (Weather.VariantMultipliers[variantId] or 1) * areaValue
		profile.GrassByVariant[variantId] = (profile.GrassByVariant[variantId] or 0) + stored
	end
	return stored
end

-- Coins for everything carried, at the islands it was cut on.
function GrassBag.SellValue(profile: Carrier): number
	return worth(profile) * GameConfig.SellValuePerGrass
end

function GrassBag.Clear(profile: Carrier)
	table.clear(profile.GrassByVariant)
	profile.GrassWorth = 0
end

return GrassBag
