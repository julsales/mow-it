--!strict
-- The hay yard's state and rules, shared by server and client (numbers in
-- Config/HayYard.luau). A profile carries:
--   profile.Hay = {
--     Level,          baler upgrade level (Config Levels)
--     Units, Value,   grass waiting in the hopper and what it is worth
--     Bales,          { { Id, Value, Golden } } pressed, waiting on the stack
--     NextId,         next bale id
--     Stock, StockValue  bales in the silo for customers, and their worth
--   }

local Config = require(script.Parent.Config.HayYard)
local Rules = require(script.Parent.ProgressionRules)
local GrassBag = require(script.Parent.GrassBag)
local Zones = require(script.Parent.Config.Zones)

export type Bale = { Id: number, Value: number, Golden: boolean }
export type State = {
	Level: number,
	Units: number,
	Value: number,
	Bales: { Bale },
	NextId: number,
	Stock: number,
	StockValue: number,
}

local Hay = {}

function Hay.Defaults(): State
	return { Level = 1, Units = 0, Value = 0, Bales = {}, NextId = 1, Stock = 0, StockValue = 0 }
end

-- The profile's hay state, with anything missing filled in (old saves).
function Hay.State(profile: any): State
	local state = profile.Hay
	if type(state) ~= "table" then
		state = Hay.Defaults()
		profile.Hay = state
	end
	for key, value in Hay.Defaults() :: any do
		if typeof(state[key]) ~= typeof(value) then
			state[key] = value
		end
	end
	return state
end

function Hay.Level(profile: any): Config.Level
	local levels = Config.Levels
	return levels[math.clamp(Hay.State(profile).Level, 1, #levels)]
end

-- The level the baler can be upgraded to next and its number, or nil at
-- the top of the ladder.
function Hay.NextLevel(profile: any): (Config.Level?, number)
	local index = math.clamp(Hay.State(profile).Level, 1, #Config.Levels) + 1
	return Config.Levels[index], index
end

-- Whether the next level can be bought now; when not, why (player-facing).
function Hay.CanUpgrade(profile: any): (boolean, string)
	local nextLevel = Hay.NextLevel(profile)
	if not nextLevel then
		return false, "Max level"
	end
	if Zones.HighestUnlockedIndex(profile.UnlockedZoneIds) < nextLevel.RequiredZone then
		return false, ("Unlock %s first"):format(Zones.List[nextLevel.RequiredZone].DisplayName)
	end
	if profile.Coins < nextLevel.Price then
		return false, "Not enough Coins"
	end
	return true, ""
end

-- Bales the stack holds before the baler has to wait.
function Hay.MaxStack(profile: any): number
	return Hay.Level(profile).Layers * #Config.Stack.Columns
end

-- Grass units pressed into one bale: bigger storage, richer bales.
function Hay.BaleUnits(profile: any): number
	return math.max(Config.GrassPerBale, math.ceil(GrassBag.Capacity(profile) / Config.BalesPerFullBag))
end

function Hay.IsStackFull(profile: any): boolean
	return #Hay.State(profile).Bales >= Hay.MaxStack(profile)
end

-- The baler runs while it has grass and room on the stack.
function Hay.IsWorking(profile: any): boolean
	return Hay.State(profile).Units > 0 and not Hay.IsStackFull(profile)
end

-- 0..1, how full the hopper looks (a full storage load fills it).
function Hay.HopperRatio(profile: any): number
	return math.clamp(Hay.State(profile).Units / math.max(GrassBag.Capacity(profile), 1), 0, 1)
end

export type AwayReport = { Seconds: number, Pressed: number, Sold: number, Coins: number, Grass: number }

-- The yard's work while the player was away `seconds` (profile load,
-- ProfileService). Pays the Coins and returns what happened, or nil when
-- nothing did. Same rates as the live yard (HayService), averaged.
function Hay.AccrueOffline(profile: any, seconds: number): AwayReport?
	seconds = math.clamp(seconds, 0, Config.Offline.MaxHours * 3600)
	local state = Hay.State(profile)
	local level = Hay.Level(profile)
	local every = (Config.CustomerEvery.Min + Config.CustomerEvery.Max) / 2
	local perCustomer = (Config.CustomerBales.Min + Config.CustomerBales.Max) / 2
	local presses = math.floor(seconds / level.BaleSeconds)
	local wanted = math.floor(seconds / every * perCustomer)
	local pressed, sold, coins = 0, 0, 0
	-- Pressing and buying go on side by side: the baler fills the stack,
	-- customers empty it, the baler fills it again, until the time (press
	-- budget), the grass or the customers run out.
	while true do
		local before = pressed + sold
		while presses > 0 and state.Units > 0 and not Hay.IsStackFull(profile) do
			presses -= 1
			for _ = 1, level.Batch do
				if state.Units <= 0 or Hay.IsStackFull(profile) then
					break
				end
				local take = math.min(state.Units, Hay.BaleUnits(profile))
				local value = state.Value * take / state.Units
				state.Units -= take
				state.Value -= value
				if state.Units <= 0 then
					state.Units, state.Value = 0, 0
				end
				table.insert(state.Bales, { Id = state.NextId, Value = value, Golden = false })
				state.NextId += 1
				pressed += 1
			end
		end
		while sold < wanted and #state.Bales > 0 do
			local bale = table.remove(state.Bales, 1) :: Bale
			coins += Rules.AwardCoins(profile, bale.Value)
			sold += 1
		end
		if pressed + sold == before then
			break
		end
	end
	local tipped = math.min(state.Stock, wanted - sold)
	if tipped > 0 then
		local share = state.StockValue * tipped / state.Stock
		state.Stock -= tipped
		state.StockValue = if state.Stock > 0 then state.StockValue - share else 0
		coins += Rules.AwardCoins(profile, share * Config.TipRate)
	end
	if pressed == 0 and sold == 0 and coins == 0 then
		return nil
	end
	return { Seconds = seconds, Pressed = pressed, Sold = sold, Coins = coins, Grass = 0 }
end

return Hay
