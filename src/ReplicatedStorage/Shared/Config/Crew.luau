--!strict
-- Crew heroes (spec: crew-system, crew-summons; design.md D2-D3 of
-- openspec/changes/add-anime-crew-summons-luck). Original farmhand heroes
-- that wink at common anime archetypes. Heroes come from Summons
-- (Config/Summons) and shining tufts in the grass.
--
-- IP rule (design.md D2): names, looks and skills here are original. Never
-- put a real character, series, technique or catchphrase in this file, in
-- asset names or in image prompts.
--
-- Stats come from the rarity (`RarityStats`) and grow with the player's
-- best unlocked expansion (`ZoneScale`), so a Common still helps late and an
-- early Mythic does not break the first island:
--   Power = RarityStats[r].Power * ZoneScale[best expansion index]
-- MultiplierPercent adds to the owner's earnings while equipped;
-- OfflineRate = grass per minute while stationed and offline.
--
-- Skill = what the hero does on its own on a cooldown, as a cut shape over
-- the shared harvest path (Shared/CrewSkills). Look = how the hero looks: a
-- normal R15 player avatar (HeroRigService builds it from a HumanoidDescription:
-- skin and clothes colors, catalog hair) wearing its hat, prop and back piece
-- from HeroModels.

export type Skill = {
	Name: string,
	Text: string,
	Kind: string, -- CrewSkills kind: Line, Circle, Burst, Chain, Dome, Summon
	Cooldown: number, -- seconds
	Radius: number?, -- studs (Circle, Dome, Burst piece, Summon helper)
	Length: number?, -- studs (Line)
	Count: number?, -- pieces (Burst, Chain, Summon)
	Power: number?, -- x the hero's power for this cut (default 2)
	Duration: number?, -- seconds (Dome, Summon)
	Arc: number?, -- degrees: Line spreads into a fan (wave, crescent)
	Variant: string?, -- cut grass becomes this variant (Secret hero)
	Nap: number?, -- seconds the hero rests after the skill
}

export type Look = {
	Skin: Color3,
	Hair: Color3,
	HairStyle: string, -- spiky, short, bald, long, messy, bob, hood
	Outfit: Color3, -- shirt / robe
	Pants: Color3,
	Accent: Color3, -- scarf, trim, glow
	Hat: string?, -- HeroModels hat kind
	HatColor: Color3?,
	Prop: string?, -- HeroModels prop kind (held in the right hand)
	PropColor: Color3?,
	Back: string?, -- HeroModels back piece
	Cape: Color3?,
	Glow: Color3?, -- aura while the skill charges
	Scale: number?, -- body size (default 1)
	HairId: number?, -- avatar catalog hair (HairAccessory asset id); nil = bald
	FaceId: number?, -- avatar face (catalog id); nil = Roblox "Smile"
}

export type CrewDef = {
	Id: string,
	DisplayName: string,
	Rarity: string,
	Archetype: string, -- shown in game: the farm job, never a source
	Blurb: string,
	Skill: Skill,
	Look: Look,
	LuckAura: number?, -- + Luck while equipped (Config/Luck)
	SummonOnly: boolean?, -- never from shining tufts
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local SKIN_LIGHT, SKIN_TAN, SKIN_PALE = rgb(255, 216, 180), rgb(222, 170, 124), rgb(250, 228, 210)

local Crew: { CrewDef } = {
	-- Common
	{ Id = "dekku", DisplayName = "Dekku", Rarity = "Common", Archetype = "Rookie Groundskeeper",
		Blurb = "Takes notes on every lawn and never gives up on a patch.",
		Skill = { Name = "Rake Dash", Text = "Dashes forward and cuts a short line.", Kind = "Line", Cooldown = 8, Length = 14, Radius = 4 },
		Look = { HairId = 98827146781496, Skin = SKIN_LIGHT, Hair = rgb(92, 62, 40), HairStyle = "spiky", Outfit = rgb(70, 140, 90), Pants = rgb(60, 60, 70), Accent = rgb(230, 70, 60), Hat = "sweatband", HatColor = rgb(230, 70, 60), Prop = "rake", PropColor = rgb(150, 110, 70) } },
	{ Id = "narito", DisplayName = "Narito", Rarity = "Common", Archetype = "Seed Scout",
		Blurb = "Loud, loyal and always one seed pouch away from a plan.",
		Skill = { Name = "Seed Scatter", Text = "Throws seeds that pop three small cuts nearby.", Kind = "Burst", Cooldown = 9, Count = 3, Radius = 4 },
		Look = { HairId = 376524487, Skin = SKIN_LIGHT, Hair = rgb(240, 214, 120), HairStyle = "spiky", Outfit = rgb(90, 170, 70), Pants = rgb(46, 74, 52), Accent = rgb(46, 74, 52), Hat = "hood", HatColor = rgb(90, 170, 70), Prop = "pouch", PropColor = rgb(170, 130, 80) } },
	{ Id = "megumon", DisplayName = "Megumon", Rarity = "Common", Archetype = "Tiny Weed Mage",
		Blurb = "Knows exactly one spell. It is a very big spell.",
		Skill = { Name = "Big Boom", Text = "One huge circle cut, then a 20 second nap.", Kind = "Circle", Cooldown = 30, Radius = 13, Power = 4, Nap = 20 },
		Look = { HairId = 140532173811651, Skin = SKIN_PALE, Hair = rgb(60, 40, 40), HairStyle = "bob", Outfit = rgb(120, 60, 130), Pants = rgb(60, 40, 60), Accent = rgb(255, 120, 150), Hat = "witch_straw", HatColor = rgb(226, 196, 120), Prop = "flower_staff", PropColor = rgb(120, 80, 50), Scale = 0.85 } },
	-- Uncommon
	{ Id = "zolo", DisplayName = "Zolo", Rarity = "Uncommon", Archetype = "Hedge Swordsman",
		Blurb = "The fastest trim on the farm, if he can find the farm.",
		Skill = { Name = "Quick Draw Trim", Text = "A fast, long line cut. Sometimes wanders off.", Kind = "Line", Cooldown = 7, Length = 20, Radius = 4 },
		Look = { HairId = 106038771722079, Skin = SKIN_TAN, Hair = rgb(40, 50, 44), HairStyle = "short", Outfit = rgb(150, 70, 60), Pants = rgb(60, 50, 44), Accent = rgb(220, 200, 160), Hat = "kasa", HatColor = rgb(200, 170, 110), Prop = "hedge_blade", PropColor = rgb(190, 196, 204) } },
	{ Id = "loofy", DisplayName = "Loofy", Rarity = "Uncommon", Archetype = "Hungry Farmhand",
		Blurb = "Mows faster after lunch. Lunch is always.",
		Skill = { Name = "Combo Flurry", Text = "Four rapid hits around him.", Kind = "Burst", Cooldown = 8, Count = 4, Radius = 4.5 },
		Look = { HairId = 87162439108054, Skin = SKIN_LIGHT, Hair = rgb(30, 30, 34), HairStyle = "messy", Outfit = rgb(240, 236, 220), Pants = rgb(60, 90, 160), Accent = rgb(220, 50, 50), Hat = "bandana", HatColor = rgb(220, 50, 50), Prop = "spoon", PropColor = rgb(170, 120, 70) } },
	{ Id = "levo", DisplayName = "Levo", Rarity = "Uncommon", Archetype = "Neat Lawn Captain",
		Blurb = "Short, spotless and mows in perfect stripes.",
		Skill = { Name = "Hose Leap", Text = "Leaps to uncut grass and mows a neat strip.", Kind = "Chain", Cooldown = 10, Count = 4, Radius = 4 },
		Look = { HairId = 84229316630724, Skin = SKIN_PALE, Hair = rgb(34, 30, 30), HairStyle = "short", Outfit = rgb(240, 240, 236), Pants = rgb(90, 80, 70), Accent = rgb(80, 120, 90), Back = "apron", Prop = "hose", PropColor = rgb(70, 160, 80), Scale = 0.85 } },
	-- Rare
	{ Id = "goko", DisplayName = "Goko", Rarity = "Rare", Archetype = "Cheerful Field Fighter",
		Blurb = "Charges up with a big grin, then mows everything at once.",
		Skill = { Name = "Charge Up", Text = "Charges, then cuts a big circle.", Kind = "Circle", Cooldown = 14, Radius = 11, Power = 3 },
		Look = { HairId = 73146410386157, Skin = SKIN_LIGHT, Hair = rgb(30, 30, 30), HairStyle = "spiky", Outfit = rgb(70, 110, 190), Pants = rgb(70, 110, 190), Accent = rgb(250, 250, 240), Hat = nil, Prop = nil, Glow = rgb(110, 255, 140) } },
	{ Id = "kakashe", DisplayName = "Kakashe", Rarity = "Rare", Archetype = "Relaxed Foreman",
		Blurb = "Never looks up from his seed catalog. Never misses a blade.",
		Skill = { Name = "Lazy Sweep", Text = "A wide half-circle sweep without looking.", Kind = "Line", Cooldown = 10, Length = 12, Radius = 5, Arc = 180 },
		Look = { HairId = 103489397166238, Skin = SKIN_LIGHT, Hair = rgb(226, 206, 140), HairStyle = "messy", Outfit = rgb(80, 100, 80), Pants = rgb(60, 70, 60), Accent = rgb(140, 130, 110), Hat = "cap", HatColor = rgb(80, 100, 80), Prop = "book", PropColor = rgb(200, 90, 60) } },
	{ Id = "tanjiru", DisplayName = "Tanjiru", Rarity = "Rare", Archetype = "Kind Hoe Keeper",
		Blurb = "Carries the seed basket for everyone and hoes in flowing waves.",
		Skill = { Name = "Flowing Hoe", Text = "A wavy line of cuts.", Kind = "Line", Cooldown = 9, Length = 18, Radius = 4, Arc = 40 },
		Look = { HairId = 109183292163511, Skin = SKIN_LIGHT, Hair = rgb(110, 50, 40), HairStyle = "short", Outfit = rgb(60, 110, 80), Pants = rgb(50, 50, 56), Accent = rgb(90, 170, 230), Back = "basket", Prop = "hoe", PropColor = rgb(140, 100, 60), Glow = rgb(90, 170, 230) } },
	{ Id = "eron", DisplayName = "Eron", Rarity = "Rare", Archetype = "Scarecrow Shifter",
		Blurb = "A stubborn farm boy who sometimes becomes a giant, friendly scarecrow.",
		Skill = { Name = "Giant Stomp", Text = "Grows huge for a moment and stomps a big circle.", Kind = "Circle", Cooldown = 16, Radius = 12, Power = 3 },
		Look = { HairId = 129699439829422, Skin = SKIN_LIGHT, Hair = rgb(80, 56, 40), HairStyle = "messy", Outfit = rgb(180, 150, 100), Pants = rgb(90, 70, 50), Accent = rgb(120, 160, 80), Hat = nil, Prop = "pitchfork", PropColor = rgb(150, 110, 70) } },
	-- Epic
	{ Id = "rengoko", DisplayName = "Rengoko", Rarity = "Epic", Archetype = "Sunflower Champion",
		Blurb = "Loud, warm and always cheering for the harvest.",
		Skill = { Name = "Sunflower Form", Text = "A wide wave of petals cuts an arc.", Kind = "Line", Cooldown = 11, Length = 22, Radius = 5, Arc = 90, Power = 3 },
		Look = { HairId = 376524487, Skin = SKIN_LIGHT, Hair = rgb(250, 200, 60), HairStyle = "spiky", Outfit = rgb(240, 236, 220), Pants = rgb(60, 60, 66), Accent = rgb(140, 200, 60), Back = "petal_cape", Cape = rgb(255, 210, 60), Prop = "hedge_blade", PropColor = rgb(250, 210, 80), Glow = rgb(255, 220, 80) } },
	{ Id = "saitamo", DisplayName = "Saitamo", Rarity = "Epic", Archetype = "Bored Gardener",
		Blurb = "Just a gardener. One snip clears a whole patch. He would rather be shopping.",
		Skill = { Name = "One Snip", Text = "Clears a whole patch around him. Long cooldown.", Kind = "Circle", Cooldown = 40, Radius = 18, Power = 50 },
		Look = { Skin = SKIN_LIGHT, Hair = SKIN_LIGHT, HairStyle = "bald", Outfit = rgb(110, 140, 170), Pants = rgb(110, 140, 170), Accent = rgb(240, 240, 240), Back = "overalls", Prop = "snips", PropColor = rgb(200, 60, 60) } },
	{ Id = "kilua", DisplayName = "Kilua", Rarity = "Epic", Archetype = "Skater Spark",
		Blurb = "Rides a skateboard through the rows, sparks flying.",
		Skill = { Name = "Zap Chain", Text = "Sparks jump to the 6 nearest patches of grass.", Kind = "Chain", Cooldown = 9, Count = 6, Radius = 4, Power = 3 },
		Look = { HairId = 129004228134715, Skin = SKIN_PALE, Hair = rgb(236, 236, 244), HairStyle = "messy", Outfit = rgb(40, 44, 60), Pants = rgb(80, 80, 96), Accent = rgb(110, 190, 255), Hat = "beanie", HatColor = rgb(90, 110, 150), Prop = "skateboard", PropColor = rgb(240, 140, 60), Glow = rgb(110, 190, 255) } },
	-- Legendary
	{ Id = "goju", DisplayName = "Gojū", Rarity = "Legendary", Archetype = "Beekeeper Prodigy",
		Blurb = "Strongest beekeeper around. The veil hides his eyes and his grin.",
		Skill = { Name = "Endless Lawn", Text = "Raises a dome where the grass cuts itself for 6 seconds.", Kind = "Dome", Cooldown = 18, Radius = 12, Duration = 6, Power = 3 },
		Look = { HairId = 129004228134715, Skin = SKIN_PALE, Hair = rgb(246, 246, 250), HairStyle = "messy", Outfit = rgb(244, 236, 214), Pants = rgb(214, 170, 70), Accent = rgb(250, 190, 60), Hat = "beekeeper", HatColor = rgb(240, 236, 220), Prop = nil, Glow = rgb(120, 200, 255) } },
	{ Id = "sun_jinwo", DisplayName = "Sun Jinwo", Rarity = "Legendary", Archetype = "Shadow Gnome Master",
		Blurb = "Quiet, hooded, and followed by a legion of shadow gnomes.",
		Skill = { Name = "Gnome Legion", Text = "Calls 3 shadow gnomes that mow for 8 seconds.", Kind = "Summon", Cooldown = 20, Count = 3, Radius = 6, Duration = 8 },
		Look = { HairId = 91863676683138, Skin = SKIN_LIGHT, Hair = rgb(30, 30, 40), HairStyle = "hood", Outfit = rgb(70, 90, 60), Pants = rgb(30, 30, 40), Accent = rgb(150, 90, 255), Hat = "hood", HatColor = rgb(50, 66, 44), Prop = "dagger", PropColor = rgb(150, 90, 255), Glow = rgb(150, 90, 255) } },
	{ Id = "itashi", DisplayName = "Itashi", Rarity = "Legendary", Archetype = "Calm Scarecrow Keeper",
		Blurb = "Says little. His crows say the rest.",
		Skill = { Name = "Crow Flock", Text = "A flock of crows cuts a moving cloud ahead.", Kind = "Line", Cooldown = 12, Length = 26, Radius = 6, Power = 3 },
		Look = { HairId = 119536091841658, Skin = SKIN_PALE, Hair = rgb(26, 26, 30), HairStyle = "long", Outfit = rgb(120, 124, 130), Pants = rgb(40, 40, 46), Accent = rgb(60, 60, 70), Back = "cloak", Cape = rgb(120, 124, 130), Hat = "straw_cone", HatColor = rgb(170, 160, 130), Prop = nil } },
	-- Mythic
	{ Id = "frierun", DisplayName = "Frierun", Rarity = "Mythic", Archetype = "Ancient Elf Gardener",
		Blurb = "Has gardened for a thousand years and still collects four-leaf clovers.",
		Skill = { Name = "Lucky Pages", Text = "Pressed-clover pages fly out and cut. +0.5 Luck while equipped.", Kind = "Burst", Cooldown = 10, Count = 6, Radius = 5, Power = 3 },
		Look = { HairId = 83129671907498, Skin = SKIN_PALE, Hair = rgb(236, 236, 240), HairStyle = "long", Outfit = rgb(240, 240, 232), Pants = rgb(60, 60, 70), Accent = rgb(80, 200, 120), Hat = "elf_ears", Prop = "tall_staff", PropColor = rgb(150, 110, 70), Glow = rgb(110, 255, 140) },
		LuckAura = 0.5 },
	{ Id = "ichiko", DisplayName = "Ichiko", Rarity = "Mythic", Archetype = "Moon Reaper",
		Blurb = "A grumpy night-shift harvester with a giant crescent cleaver.",
		Skill = { Name = "Moon Cleave", Text = "A huge crescent cut in front of him.", Kind = "Line", Cooldown = 12, Length = 30, Radius = 6, Arc = 120, Power = 4 },
		Look = { HairId = 93113036317620, Skin = SKIN_LIGHT, Hair = rgb(150, 90, 50), HairStyle = "spiky", Outfit = rgb(26, 26, 30), Pants = rgb(26, 26, 30), Accent = rgb(200, 40, 40), Back = "scarf", Cape = rgb(200, 40, 40), Prop = "cleaver", PropColor = rgb(220, 224, 232), Glow = rgb(200, 220, 255) } },
	-- Secret
	{ Id = "leloosh", DisplayName = "Leloosh", Rarity = "Secret", Archetype = "Strategist King of the Fields",
		Blurb = "Plans every harvest ten moves ahead. His word is law in the fields.",
		Skill = { Name = "Royal Decree", Text = "A huge circle cut whose grass turns Rainbow.", Kind = "Circle", Cooldown = 25, Radius = 14, Power = 5, Variant = "rainbow" },
		Look = { HairId = 74031363900983, Skin = SKIN_PALE, Hair = rgb(30, 28, 40), HairStyle = "short", Outfit = rgb(80, 50, 120), Pants = rgb(40, 30, 60), Accent = rgb(230, 190, 80), Back = "cloak", Cape = rgb(110, 60, 160), Hat = "straw_crown", HatColor = rgb(230, 190, 80), Prop = "lantern", PropColor = rgb(230, 190, 80), Glow = rgb(200, 120, 255) },
		SummonOnly = true },
}

local byId: { [string]: CrewDef } = {}
for _, c in Crew do byId[c.Id] = c end

local Rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" }

-- Per-rarity stats (power at the first expansion) and Spirit Shards a
-- summon of that rarity gives.
local RarityStats = {
	Common = { Power = 6, MultiplierPercent = 2, OfflineRate = 1.2, Shards = 1 },
	Uncommon = { Power = 12, MultiplierPercent = 4, OfflineRate = 2.4, Shards = 2 },
	Rare = { Power = 18, MultiplierPercent = 7, OfflineRate = 3.6, Shards = 5 },
	Epic = { Power = 24, MultiplierPercent = 12, OfflineRate = 4.8, Shards = 12 },
	Legendary = { Power = 30, MultiplierPercent = 20, OfflineRate = 5.4, Shards = 30 },
	Mythic = { Power = 36, MultiplierPercent = 35, OfflineRate = 6.0, Shards = 80 },
	Secret = { Power = 45, MultiplierPercent = 50, OfflineRate = 7.0, Shards = 200 },
}

return {
	List = Crew,
	ById = byId,
	Rarities = Rarities,
	RarityStats = RarityStats,
	-- x power by the player's best unlocked expansion (Zones order).
	ZoneScale = { 1, 5, 10, 15, 20, 26 },
	Shiny = { Chance = 0.01, Power = 1.25 },
	-- Hard cap on skill cuts per hero per tick, so a Dome never floods.
	MaxSkillCircles = 12,
}
