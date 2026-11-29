--!strict
-- Luck, as pure rules (design.md D5). The server owns the timers
-- (BoostService) and asks here for the number; the client asks here too to
-- draw the HUD chip and the odds popup from the replicated profile.
--
--   Luck = min(MaxLuck, (1 + sum(additive)) * product(multipliers))

local Config = script.Parent.Config
local Luck = require(Config.Luck)
local Crew = require(Config.Crew)
local SignatureGear = require(Config.SignatureGear)

local LuckRules = {}

export type Context = {
	Now: number, -- os.time()
	Friends: number?, -- friends of this player in the server
	ServerMultiplier: number?, -- server luck event (1 = none)
	ServerEndsAt: number?,
}

export type Source = { Name: string, Add: number?, Multiply: number?, EndsAt: number? }

-- Active boosts of a profile: { id -> { Stacks, ExpiresAt } }, expired ones skipped.
function LuckRules.ActiveBoosts(profile, now: number)
	local active = {}
	for id, state in profile.Boosts or {} do
		if Luck.BoostsById[id] and state.ExpiresAt > now and state.Stacks > 0 then
			active[id] = state
		end
	end
	return active
end

-- Starts (or stacks / extends) a timed boost. Returns the new state.
function LuckRules.AddBoost(profile, id: string, now: number)
	local def = Luck.BoostsById[id]
	if not def then return nil end
	profile.Boosts = profile.Boosts or {}
	local state = profile.Boosts[id]
	if not state or state.ExpiresAt <= now then
		state = { Stacks = 1, ExpiresAt = now + def.Seconds }
	elseif def.Extends then
		state.ExpiresAt += def.Seconds
	else
		state.Stacks = math.min(def.MaxStacks, state.Stacks + 1)
		state.ExpiresAt = now + def.Seconds
	end
	profile.Boosts[id] = state
	return state
end

-- Drops expired boosts (keeps saves small).
function LuckRules.Prune(profile, now: number)
	for id, state in profile.Boosts or {} do
		if state.ExpiresAt <= now then profile.Boosts[id] = nil end
	end
end

-- Total luck and the list of sources behind it (for the HUD tooltip).
function LuckRules.Total(profile, ctx: Context): (number, { Source })
	local sources: { Source } = {}
	local add, multiply = 0, 1
	for id, state in LuckRules.ActiveBoosts(profile, ctx.Now) do
		local def = Luck.BoostsById[id]
		if def.Add then
			add += def.Add * state.Stacks
			table.insert(sources, { Name = def.DisplayName .. (if state.Stacks > 1 then " x" .. state.Stacks else ""), Add = def.Add * state.Stacks, EndsAt = state.ExpiresAt })
		end
		if def.Multiply then
			multiply *= def.Multiply
			table.insert(sources, { Name = def.DisplayName, Multiply = def.Multiply, EndsAt = state.ExpiresAt })
		end
	end
	local friends = math.min(Luck.MaxFriendBonus, (ctx.Friends or 0) * Luck.FriendBonus)
	if friends > 0 then
		add += friends
		table.insert(sources, { Name = "Friends here", Add = friends })
	end
	for _, uid in profile.EquippedCrew or {} do
		local entry = profile.Crew[uid]
		local def = entry and Crew.ById[entry.Id]
		if def and def.LuckAura then
			add += def.LuckAura
			table.insert(sources, { Name = def.DisplayName, Add = def.LuckAura })
		end
	end
	local gear = SignatureGear.ById[profile.EquippedToolId or ""]
	if gear and gear.LuckHeld and profile.Gear and profile.Gear[gear.Id] then
		add += gear.LuckHeld
		table.insert(sources, { Name = gear.DisplayName, Add = gear.LuckHeld })
	end
	local touch = ((profile.FranchiseRanks or {}).golden_touch or 0) * Luck.GoldenTouchPerRank
	if touch > 0 then
		add += touch
		table.insert(sources, { Name = "Golden Touch", Add = touch })
	end
	if ctx.ServerMultiplier and ctx.ServerMultiplier > 1 then
		multiply *= ctx.ServerMultiplier
		table.insert(sources, { Name = "Server Luck event", Multiply = ctx.ServerMultiplier, EndsAt = ctx.ServerEndsAt })
	end
	return math.min(Luck.MaxLuck, (1 + add) * multiply), sources
end

-- "x2.35" style text for the chip.
function LuckRules.Text(luck: number): string
	local text = ("x%.2f"):format(luck):gsub("0+$", ""):gsub("%.$", "")
	return text
end

return LuckRules
