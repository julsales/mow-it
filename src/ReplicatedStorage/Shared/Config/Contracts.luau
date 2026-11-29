--!strict
-- Timed client contracts (spec: openspec/specs/contracts).
-- Every player runs their own job. Bands scale yard size, deadline and
-- rewards; Coins are worked out from the grass: a job pays PayRate times
-- what that grass sells for at the band's island, so it is a bonus on top
-- of selling, not the main income. After a job the neighbor needs a rest.

local Zones = require(script.Parent.Zones)
local GameConfig = require(script.Parent.GameConfig)

export type Band = {
	Id: string,
	DisplayName: string,
	MinExpansion: number, -- island index (Zones.luau) the job is mowed on
	GrassTarget: number,
	DeadlineSeconds: number,
	Clovers: number,
	Xp: number,
}

local Contracts = {
	Bands = {
		{ Id = "small_yard", DisplayName = "Neighbor's Yard", MinExpansion = 1, GrassTarget = 200, DeadlineSeconds = 300, Clovers = 10, Xp = 40 },
		{ Id = "family_house", DisplayName = "Family House", MinExpansion = 2, GrassTarget = 800, DeadlineSeconds = 420, Clovers = 30, Xp = 120 },
		{ Id = "farmstead", DisplayName = "Farmstead", MinExpansion = 3, GrassTarget = 3_000, DeadlineSeconds = 540, Clovers = 90, Xp = 350 },
		{ Id = "ranch_job", DisplayName = "Ranch Job", MinExpansion = 4, GrassTarget = 9_000, DeadlineSeconds = 660, Clovers = 260, Xp = 900 },
		{ Id = "estate_job", DisplayName = "Estate Grounds", MinExpansion = 5, GrassTarget = 25_000, DeadlineSeconds = 780, Clovers = 800, Xp = 2_400 },
		{ Id = "mega_contract", DisplayName = "Mega Fields Contract", MinExpansion = 6, GrassTarget = 80_000, DeadlineSeconds = 900, Clovers = 2_500, Xp = 6_000 },
	} :: { Band },
	-- A job pays this many times the value of its grass when sold.
	PayRate = 2,
	-- Missing the deadline pays this fraction instead of failing hard.
	LatePayoutFraction = 0.4,
	-- Seconds after a finished or abandoned job before the next one.
	CooldownSeconds = 180,
}

-- Coins a band pays on time.
function Contracts.Coins(band: Band): number
	return band.GrassTarget * Zones.List[band.MinExpansion].GrassValue * GameConfig.SellValuePerGrass * Contracts.PayRate
end

local byId: { [string]: Band } = {}
for _, band in Contracts.Bands do
	byId[band.Id] = band
end
Contracts.ById = byId

return Contracts
