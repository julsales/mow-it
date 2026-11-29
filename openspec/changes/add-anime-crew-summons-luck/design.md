# Design: Anime Crew, Summons, Luck, Signature Gear and Rainbow Grass

Research behind these decisions (sources, rates of current games, policy
text) is in the published report linked from the project thread. Numbers
below are starting values; they live in `Shared/Config/*` and get tuned
there (AGENTS.md rule 9).

## D1. Summons are paid with earned Clovers only (no Robux gacha)

Roblox's paid random items policy covers anything random bought with Robux
**or with currency bought with Robux**, including luck potions and pity
systems. It requires full numeric odds before purchase and per-player
gating via `PolicyService:GetPolicyInfoForPlayerAsync()`
(`ArePaidRandomItemsRestricted`, `IsPaidItemTradingAllowed`).

Brazil's ECA Digital (Lei 15.211/2025, in force since 2026-03-17, Decreto
12.880/2026) bans loot boxes, defined as random items bought directly or
with real-money currency, in games aimed at or likely used by minors.
Fines go up to 10% of Brazilian revenue. Most of Mow It!'s audience is
expected to be young and Brazilian.

Decision: **Clovers are never sold for Robux** and nothing random is sold
for Robux in v1. Summons, trait rerolls and luck potions are all earned.
Robux buys only deterministic things (passes, direct-purchase cosmetics,
convenience). This keeps the game outside both the Roblox paid-random
rules and the Brazilian ban, while keeping the genre's best hooks.

We still show full odds, pity counters and summon history to everyone,
because it is honest, it is what players expect from the genre, and it
makes a later paid tier (D9) a config switch rather than a rewrite.

## D2. Original anime-parody roster, IP safety rules

Each hero is an **original character** that nods to a common anime
**archetype** and is reframed as a farmhand. Rules for every hero and gear
row (checked in review, like the asset gate):

1. Never an existing character's name, nickname, near-spelling or
   anagram; never a series name, clan, organization or place name.
2. Never a signature outfit, color scheme, hair + accessory combo,
   emblem, eye design or weapon that identifies a specific character.
   Change at least two of: silhouette, palette, signature accessory.
3. Never a famous catchphrase or named technique, translated or not.
4. The farm twist carries the joke (a beekeeper veil, a rake, sunflower
   petals), so the reference reads as a genre wink, not a copy.
5. Original art only: portraits from AGY (Julia's image tool) with
   prompts that name the archetype, never a character or series.
6. If any one detail would make a stranger say "that's X from Y", change
   it before merging.

## D3. Rarities and starter roster (17 heroes)

Rarities: Common, Uncommon, Rare, Epic, Legendary, Mythic, **Secret**
(new, summon-only, no hard pity). Every summon also rolls **Shiny**
(1%): sparkle trail, alternate palette, x1.25 power.

| # | Hero | Rarity | Archetype nod | Look (original) | Skill |
|---|---|---|---|---|---|
| 1 | Rookie Ren | Common | hot-headed shonen rookie | spiky brown hair, sweatband, giant rake | Rake Dash: short line cut ahead |
| 2 | Sprout Shinobi | Common | kid ninja | leaf-green hood, scarf mask, seed pouches | Seed Scatter: 3 small cuts nearby |
| 3 | Petal Pop | Common | magical girl | pastel overalls, watering-can wand | Bloom Burst: small circle |
| 4 | Ronin Kaze | Uncommon | wandering swordsman | conical kasa, farm-plaid haori, hedge-shear blade | Quick Draw Trim: fast line |
| 5 | Bento Brawler Mako | Uncommon | food-loving martial artist | chef bandana, wooden-spoon nunchaku | Combo Flurry: 4 rapid hits |
| 6 | Scout Lark | Uncommon | grapple-gear scout | harness with garden-hose grapples | Hose Leap: jumps to uncut grass, cuts on landing |
| 7 | Spark Tama | Rare | power-up fighter | hair glows clover-green while charging | Charge Up: builds, then a big circle |
| 8 | Captain Compost | Rare | grumpy veteran captain | eye patch, straw cape, long scythe | Wide Sweep: 180° arc |
| 9 | Lumen the Lantern Monk | Rare | calm warrior monk | farm lantern staff, orange sash | Lantern Ring: slow ring, +variant chance |
| 10 | Hoshi of the Sunflower Pillar | Epic | flame-sword "pillar" | sunflower-petal cape, petal arcs (yellow-green, not fire) | Sunflower Form: wide arc wave |
| 11 | One-Snip Sensei | Epic | bored bald hero | bald, plain overalls, tiny pruning snips | One Snip: clears a whole patch, long cooldown |
| 12 | Bramble Hex | Epic | gothic witch | thorn crown, purple apron, spellbook | Thorn Field: area cuts over time |
| 13 | The Veiled Beekeeper | Legendary | laid-back overpowered sorcerer-teacher | white hair, beekeeper hat whose veil hides the eyes, honey-gold accents | Endless Lawn: dome where grass cuts itself |
| 14 | Mulch Monarch | Legendary | lone hunter with a shadow army | hooded moss coat, violet glow | Gnome Legion: 3 shadow gnomes mow |
| 15 | Clover Sage Clove | Mythic | underdog grimoire mage | book of pressed four-leaf clovers | Lucky Pages: flying pages cut, +0.5 Luck aura |
| 16 | Harvest Reaper Kuro | Mythic | soul reaper with giant blade | black farm robe, red scarf, crescent cleaver-scythe | Moon Cleave: huge crescent line |
| 17 | Saint of the Last Lawn | Secret | serene final-boss god | white-gold robes, halo of grass blades | Rainbow Field: huge circle, cut cells roll Rainbow |

Starter roster is not per expansion any more; later banners add heroes
(two per Featured banner). Power, MultiplierPercent and OfflineRate keep
the current rarity curve (Crew.luau today) and scale with the player's
best unlocked expansion, so a Common is never useless late and early
Mythics do not break the early game: `Power = RarityBase * ZoneScale[bestZone]`.

## D4. Summon rules

Config `Summons.luau`. Odds (Standard banner, base Luck 1):

| Rarity | Chance | 1 in |
|---|---|---|
| Common | 52% | 1.9 |
| Uncommon | 28% | 3.6 |
| Rare | 13.5% | 7.4 |
| Epic | 5% | 20 |
| Legendary | 1.2% | 83 |
| Mythic | 0.29% | 345 |
| Secret | 0.01% | 10,000 |

- Cost: 50 Clovers per summon, 10x for 450 (the genre's "10th free").
- Pity per banner group (Standard and Featured share none): Legendary or
  better guaranteed at summon 60, Mythic or better at 300. A counter
  resets when its tier (or higher) drops. Counters are saved and shown.
- Featured banner: one featured Legendary and one featured Mythic. When a
  pull lands that rarity, 50% it is the featured hero; a miss guarantees
  the featured hero next time (saved flag). Featured banner rotates every
  3 days from a config list, using the same epoch-seeded pattern as the
  old market shelf, so every server shows the same banner and countdown.
- Shiny: 1% on every hero (Shiny Hunter pass: 2%, D9).
- Spirit Shards from every summon (by rarity), used for the Gear forge,
  so bad luck always progresses something.
- Free sources keep the old "surprise" feeling: shining tufts (free hero
  of the player's rarity band), daily quest summon ticket, contract
  rewards in Clovers.
- Duplicates: unchanged merge evolution (3 equal copies -> next
  evolution, max 2), extra copies can be equipped or turned into Shards.

## D5. Luck

One number, `Luck >= 1`, computed on the server by `LuckRules.Total`:

```
Luck = min(MaxLuck, (1 + sum(additive)) * product(multipliers))
```

Starting sources (config `Luck.luau`):

| Source | Effect | Notes |
|---|---|---|
| Clover Rush | +0.25 for 45 s, stacks 3 | cutting a Lucky Clover patch |
| Friends in server | +0.1 each, max +0.4 | genre standard |
| Clover Sage Clove equipped | +0.5 | hero aura |
| Clover-Sense / Prism traits | +0.1 / +0.3 | D6 |
| Franchise "Golden Touch" | +0.05 per rank | replaces the current +5% variant bonus |
| Luck Potion I / II / III | +0.5 / +1 / +2 for 10 min | earned (quests, dailies, contracts); same tier extends time |
| Server Luck event | x2 | admin / timed live event |
| Lucky Farmer pass (later, D9) | x1.5 | |
| MaxLuck | 10 | |

Each random roll declares how much luck moves it (`LuckScale` 0..1) and a
cap, so luck is strong where it is fun and gentle where it would break
the economy:

```
p' = min(p * Luck ^ LuckScale, p * MaxBoost)
```

| Roll | LuckScale | MaxBoost |
|---|---|---|
| Summon tiers Rare and above (Common absorbs the rest) | 1.0 | 10 |
| Shining tuft (free hero) | 1.0 | 5 |
| Golden patch spawn | 0.5 | 3 |
| Rainbow patch spawn | 0.5 | 3 |
| Weather variant on cut grass | 0.5 | 3 |
| Golden bale | 0.5 | 3 |
| Trait reroll | 0 (luck does not touch traits) | 1 |

HUD shows a Luck chip ("x2.35 Luck") whose tooltip lists each active
source and its timer. The summon odds popup always shows the odds with the
player's current luck applied.

## D6. Traits

Each hero has one trait slot, rolled with a **Trait Seed** (earned only:
quests, contracts, merge leftovers). Odds in `Traits.luau`:

| Trait | Chance | Pity | Effect |
|---|---|---|---|
| Sharp I/II/III | 25% (13/8/4) | | +5/10/15% power |
| Swift I/II/III | 25% (13/8/4) | | -5/-8/-12% skill cooldown |
| Reach I/II/III | 25% (13/8/4) | | +5/10/15% radius |
| Haggler | 9% | | +10% sell value of grass it cuts |
| Green Thumb | 9% | | +20% offline rate |
| Clover-Sense | 4.4% | | +0.1 Luck |
| Harvest Moon | 1.5% | | +25% variant chance in weather |
| Gilded | 0.7% | 250 | +50% Golden patch yield |
| Prism | 0.3% | 500 | +0.3 Luck, Rainbow patch x1.5 near it |
| Sovereign | 0.1% | 1500 | +100% power, only 1 equipped |

Sum is exactly 100%. Trait pity counters are per player.

## D7. Golden and Rainbow grass

Two layers exist today and stay separate:

- **Patch**: what grows in the lawn (`GrassTypes`, `MapLayout.Patches`):
  Lucky Clover, Golden, "next".
- **Variant**: a tag on cut units in the bag (`Weather.VariantMultipliers`):
  normal, wet, golden (x20), lunar (x35), rainbow (x100), crystal.

Changes:

- New **Rainbow** patch: `GrassTypes` row `rainbow` (HealthMultiplier 4,
  PatchRadius 0.8), its own `Looks.rainbow` (tall blades, Glow, sparkle),
  blades tagged `RainbowPiece` so the existing rainbow recolour loop
  (used by Rainbow tool finishes) animates them. Base chance about 1/8 of
  Golden per area (`Patches.rainbow`).
- Patch cells **yield their variant**: Golden patch units are tagged
  `golden`, Rainbow patch units `rainbow`. Yields drop to keep value sane
  (Golden Yield 15 normal today ~= Yield 1 golden x20; Rainbow Yield 1 x100).
- Weather boosts matching patches: Golden Sun x3 Golden patch chance,
  Storm x3 Rainbow patch chance (`Weather` row field `PatchBoost`).
- Luck scales both patch chances (D5). The Secret hero and Prism trait
  push Rainbow further.
- Rainbow cut moment: a short rainbow burst + sound + toast, visible to
  nearby players (a shareable moment, like RNG games' rare rolls).
- Interaction with the unmerged `grass-pickup-rarity-stars` branch: star
  rarity is per tool family, variants are per unit; they combine (stars
  decide blades per cut, variant decides value per blade).

## D8. Signature Gear (anime-inspired tools)

A tool family beside the 48-tool ladder, one per expansion, in
`SignatureGear.luau`, built by `ToolModels` like every other tool (new
model kinds only where the silhouette needs it). Each has normal cutting
at about 1.1x the best ladder tool of its expansion, plus a **special
cut** on a cooldown (activated by the same hold-to-cut input, charging).

| Gear | Expansion | Nod | Special cut |
|---|---|---|---|
| Seedling Kunai | front_yard | ninja kunai | Throw: 3 small cuts where it lands |
| Petal Katana | backyard | swordsman katana with a sunflower guard | Slash Wave: 24-stud line |
| Thunder Sickle | sunny_farm | lightning blade | Chain: arcs to 5 nearest uncut cells |
| Sprinkler Gauntlet | big_ranch | hand-beam fighter | Beam: hold to mow a line |
| Grimoire of Clippings | golf_estate | spellbook mage | Orbit pages cut around you, +0.2 Luck while held |
| Crescent Reaper | mega_fields | giant reaper blade | Crescent: the widest arc in the game |

Obtained only by **forging** at a new Dojo stand on the home island:
Coins (about the top ladder price of that expansion) + Spirit Shards, after
unlocking the expansion. Never random, never Robux. **Awakening** with
more Shards adds the existing Golden / Rainbow / Void tool finishes.

## D9. Monetization (later phase, deterministic first)

v1, all deterministic, behind `Passes.CheckoutEnabled` like today:

- Existing passes (2x Coins, +2 Crew slots, Auto-Sell, Infinite Fuel).
- **Auto-Summon** pass: hold to keep summoning with your own Clovers,
  auto-shard chosen rarities.
- **Hero showcase cosmetics**: auras, poses, name colors, direct purchase.
- **Featured hero direct purchase**? No: it would undercut the banner.
  Instead, a direct-purchase **Hero Skin** for already-owned heroes.

Later, only if Julia decides to (open question Q1), a paid-random tier:
Lucky Farmer pass (x1.5 Luck), Shiny Hunter pass, Luck Potion products.
Requirements before shipping it: odds popup with numeric before/after
odds, `PolicyService` check per player (`ArePaidRandomItemsRestricted`
hides the offers; restricted players keep the full free path),
`IsPaidItemTradingAllowed` gate on any future trading, and a legal check
of the Brazilian rule (a probability modifier sold for Robux can count
as "random advantage"). Default answer for Brazil: keep it off.

## D10. Architecture (reusable modules)

```
Shared/Config/Summons.luau        banners, rates, pity, costs, shard yields
Shared/Config/Luck.luau           sources, MaxLuck, per-roll LuckScale/MaxBoost
Shared/Config/Traits.luau         trait rows, odds, pity
Shared/Config/SignatureGear.luau  gear rows (stats, special cut, forge cost)
Shared/Config/Crew.luau           hero rows (+ Archetype, Skill, ModelKey, Banner)

Shared/Odds.luau          one weighted-roll helper for every random table:
                          Normalize, ApplyLuck(table, luck, rule), Roll(rng),
                          Display (percent with 4 significant decimals,
                          sums to 100, "1 in X"); used by summons, traits,
                          patches, tufts, bales.
Shared/LuckRules.luau     Total(profile, ctx, now) -> luck, breakdown
Shared/SummonRules.luau   Roll(profile, banner, rng, luck) -> results, pity
                          delta; Preview(profile, banner, luck) -> odds rows
Shared/CrewSkills.luau    skill kinds (Line, Circle, Dome, Chain, Summon,
                          Aura) as data-driven cut shapes over the shared
                          harvest path; also drives Signature Gear specials

Services/SummonService    remote Summon(bannerId, count 1|10): rate limit,
                          validate, spend Clovers, roll, persist, reply;
                          AnalyticsService economy events
Services/BoostService     timed boosts (potions, Clover Rush, server events);
                          the one owner of "what is active until when"
GrassService / WeatherService / HayService
                          read Luck through LuckRules + Odds, never their
                          own math.random thresholds

Client/SummonPanel        UiKit panel: banner art, 1x / 10x, pity bars,
                          history, "Odds & Details" button
Client/OddsPopup          reusable odds table widget (any random table)
Client/SummonReveal       rarity-colored beam, Shiny sparkle, Secret cutscene
Client/LuckChip           HUD chip with breakdown tooltip
```

Profile schema (versioned migration in `ProfileService`):

```
Crew[uid] = { Id, Evolution, Mode, ZoneId, Shiny, Trait }
Summons   = { Pity = { [group] = { Legendary = n, Mythic = n } },
              FeaturedGuarantee = { [bannerId] = bool },
              History = ring of last 50, Total = n }
SpiritShards, TraitSeeds, TraitPity = { [traitId] = n }
Boosts    = { [boostId] = { Stacks, ExpiresAt } }
Gear      = { [gearId] = { Awakened = n } }
```

Migration of existing saves: each old Crew copy becomes Spirit Shards by
rarity plus one free 10x summon ticket per player; evolution history is
not carried over (old species no longer exist).

## Risks

- **Art load**: 17 rigged heroes in the flat thick-outline cartoon style
  is the biggest cost. Plan: one shared chibi rig built by code
  (`HeroModels`, like `ToolModels`) with per-hero accessories from config,
  portraits from AGY. Start with 6 heroes (one per rarity up to Mythic).
- **Economy**: Clover income decides summon pace. Target: first summon in
  the first 5 minutes, then one summon every 4 to 6 minutes of play early.
- **IP takedown**: enforced by D2 checklist in review.
- **Policy drift**: Roblox and Brazil rules change; D1 keeps us safe by
  not selling randomness.

## Open questions for Julia

- Q1. Ever sell luck/shiny for Robux (D9 later tier), or stay fully
  deterministic? Recommendation: stay deterministic, at least in Brazil.
- Q2. Keep a few of the current animals as Common "farm helpers" in the
  Standard banner, or go fully anime? Recommendation: fully anime.
- Q3. Banner rotation every 3 days, or weekly to match the weather week?
