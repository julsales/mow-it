--!strict
-- One weighted-roll helper for every random table in the game (summons,
-- shining tufts, grass patches, weather variants, golden bales). Pure: no
-- Roblox services, so tests run it as is.
--
-- A table is a list of rows { Id, Chance } (any positive weights). Luck
-- moves the rare rows up (design.md D5):
--   p' = min(p * Luck ^ LuckScale, p * MaxBoost)
-- and the "absorb" row (the most common one) gives up the difference, so
-- the table still sums to 1 and luck never lowers a rare row.

local Odds = {}

export type Row = { Id: string, Chance: number }
export type Rule = { LuckScale: number, MaxBoost: number }

-- Rows scaled to sum to exactly 1 (new list; input untouched).
function Odds.Normalize(rows: { Row }): { Row }
	local total = 0
	for _, row in rows do
		total += math.max(0, row.Chance)
	end
	local out = {}
	for _, row in rows do
		table.insert(out, { Id = row.Id, Chance = if total > 0 then math.max(0, row.Chance) / total else 0 })
	end
	return out
end

-- How much luck multiplies one chance under a rule.
function Odds.Boost(luck: number, rule: Rule): number
	return math.min(math.max(1, luck) ^ rule.LuckScale, rule.MaxBoost)
end

-- One yes/no chance with luck applied (patches, variants, bales).
function Odds.Chance(p: number, luck: number, rule: Rule): number
	return math.clamp(p * Odds.Boost(luck, rule), 0, 1)
end

-- The table with luck applied. `absorb` is the row id that pays for the
-- boost (default: the most likely row). Rows listed in `fixed` keep their
-- base chance (e.g. Uncommon in summons).
function Odds.ApplyLuck(rows: { Row }, luck: number, rule: Rule, absorb: string?, fixed: { [string]: boolean }?): { Row }
	local base = Odds.Normalize(rows)
	if #base == 0 then
		return base
	end
	if not absorb then
		local best = base[1]
		for _, row in base do
			if row.Chance > best.Chance then best = row end
		end
		absorb = best.Id
	end
	local boost = Odds.Boost(luck, rule)
	local fixedSum, boosted = 0, 0
	local out = {}
	for _, row in base do
		local chance = row.Chance
		if row.Id == absorb then
			chance = 0
		elseif fixed and fixed[row.Id] then
			fixedSum += chance
		else
			chance *= boost
			boosted += chance
		end
		table.insert(out, { Id = row.Id, Chance = chance })
	end
	-- Never more than 100%: when the boosted rows would eat the absorb row,
	-- they share what is left after the fixed rows (their order stays).
	local room = 1 - fixedSum
	local scale = if boosted > room and boosted > 0 then room / boosted else 1
	for _, row in out do
		if row.Id == absorb then
			row.Chance = math.max(0, room - boosted * scale)
		elseif not (fixed and fixed[row.Id]) then
			row.Chance *= scale
		end
	end
	return out
end

-- Picks one row id. `rng` is a Random (or anything with NextNumber()).
function Odds.Roll(rows: { Row }, rng: any): string
	local roll = rng:NextNumber()
	local last = rows[#rows].Id
	for _, row in rows do
		if roll < row.Chance then
			return row.Id
		end
		roll -= row.Chance
	end
	return last
end

-- "12.5%" style text with up to 4 significant decimals, and "1 in X".
function Odds.Percent(p: number): string
	local percent = p * 100
	if percent >= 10 then
		return (("%.1f%%"):format(percent):gsub("%.0%%", "%%"))
	elseif percent >= 0.1 then
		return (("%.2f"):format(percent):gsub("0+$", ""):gsub("%.$", "")) .. "%"
	end
	return (("%.4f"):format(percent):gsub("0+$", ""):gsub("%.$", "")) .. "%"
end

function Odds.OneIn(p: number): string
	if p <= 0 then
		return "never"
	end
	local x = 1 / p
	if x < 10 then
		return ("1 in %.1f"):format(x)
	end
	local whole = tostring(math.round(x))
	whole = whole:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return "1 in " .. whole
end

-- Rows for an odds table on screen: { Id, Percent, OneIn, Chance }.
function Odds.Display(rows: { Row })
	local out = {}
	for _, row in Odds.Normalize(rows) do
		table.insert(out, { Id = row.Id, Chance = row.Chance, Percent = Odds.Percent(row.Chance), OneIn = Odds.OneIn(row.Chance) })
	end
	return out
end

return Odds
