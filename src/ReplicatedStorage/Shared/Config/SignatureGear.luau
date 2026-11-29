--!strict
-- Signature Gear (spec: tools-and-vehicles; design.md D8): one hero-style
-- hand tool per expansion beside the 48-tool ladder. Never random, never
-- Robux: forged in the CREW menu's Forge with Coins + Spirit Shards (from
-- every summon) once the expansion is unlocked.
--
-- Normal cutting is `PowerOverBest` x the best ladder tool of its
-- expansion (Config/Tools builds the tool rows from this). The special cut
-- fires by itself while you keep cutting, every Special.Cooldown seconds,
-- as a Shared/CrewSkills shape over the shared harvest path.
--
-- Kind = ToolModels builder; Color/Accent = its paint.

export type Gear = {
	Id: string,
	DisplayName: string,
	Expansion: number, -- Zones index
	Kind: string,
	Color: Color3,
	Accent: Color3,
	Special: { Name: string, Text: string, Kind: string, Cooldown: number, Radius: number?, Length: number?, Count: number?, Arc: number?, Power: number? },
	LuckHeld: number?, -- + Luck while it is the equipped tool
	ForgeCoins: number,
	ForgeShards: number,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local List: { Gear } = {
	{ Id = "seedling_kunai", DisplayName = "Seedling Kunai", Expansion = 1, Kind = "kunai", Color = rgb(70, 74, 84), Accent = rgb(110, 200, 90),
		Special = { Name = "Throw", Text = "Throws the kunai: 3 small cuts where it lands.", Kind = "Burst", Cooldown = 6, Count = 3, Radius = 5 },
		ForgeCoins = 500, ForgeShards = 15 },
	{ Id = "petal_katana", DisplayName = "Petal Katana", Expansion = 2, Kind = "katana", Color = rgb(220, 226, 236), Accent = rgb(255, 206, 60),
		Special = { Name = "Slash Wave", Text = "A 24-stud wave cuts ahead.", Kind = "Line", Cooldown = 7, Length = 24, Radius = 6 },
		ForgeCoins = 15000, ForgeShards = 60 },
	{ Id = "thunder_sickle", DisplayName = "Thunder Sickle", Expansion = 3, Kind = "thunder", Color = rgb(250, 220, 60), Accent = rgb(110, 190, 255),
		Special = { Name = "Chain", Text = "Lightning jumps to the 5 nearest patches.", Kind = "Chain", Cooldown = 6, Count = 5, Radius = 8 },
		ForgeCoins = 150000, ForgeShards = 150 },
	{ Id = "sprinkler_gauntlet", DisplayName = "Sprinkler Gauntlet", Expansion = 4, Kind = "gauntlet", Color = rgb(70, 130, 220), Accent = rgb(140, 230, 255),
		Special = { Name = "Beam", Text = "A water beam mows a long line.", Kind = "Line", Cooldown = 6, Length = 36, Radius = 8 },
		ForgeCoins = 3000000, ForgeShards = 300 },
	{ Id = "grimoire_of_clippings", DisplayName = "Grimoire of Clippings", Expansion = 5, Kind = "grimoire", Color = rgb(120, 70, 160), Accent = rgb(255, 214, 90),
		Special = { Name = "Orbit Pages", Text = "Pages orbit you and cut. +0.2 Luck while held.", Kind = "Summon", Cooldown = 5, Count = 4, Radius = 10 },
		LuckHeld = 0.2, ForgeCoins = 60000000, ForgeShards = 600 },
	{ Id = "crescent_reaper", DisplayName = "Crescent Reaper", Expansion = 6, Kind = "crescent", Color = rgb(40, 40, 48), Accent = rgb(200, 220, 255),
		Special = { Name = "Crescent", Text = "The widest arc in the game.", Kind = "Line", Cooldown = 7, Length = 40, Radius = 10, Arc = 150 },
		ForgeCoins = 1000000000, ForgeShards = 1200 },
}

local ById: { [string]: Gear } = {}
for _, gear in List do ById[gear.Id] = gear end

local Awaken = {
	{ Shards = 100, Power = 1.2, Finish = "Golden" },
	{ Shards = 300, Power = 1.45, Finish = "Rainbow" },
	{ Shards = 800, Power = 1.75, Finish = "Void" },
}

-- The finish a player's forged gear shows, or nil.
local function Finish(profile, toolId: string): string?
	local owned = profile.Gear and profile.Gear[toolId]
	local step = owned and Awaken[owned.Awakened]
	return step and step.Finish
end

return {
	Finish = Finish,
	List = List,
	ById = ById,
	PowerOverBest = 1.1,
	SpecialPower = 3, -- x the tool's power for the special cut
	-- Awakening: more Shards, more power, and a finish everyone sees
	-- (Config/ToolArt Finishes).
	Awaken = Awaken,
}
