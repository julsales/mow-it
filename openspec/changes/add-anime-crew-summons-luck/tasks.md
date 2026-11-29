# Tasks: Anime Crew, Summons, Luck, Signature Gear and Rainbow Grass

Always playable: each phase must Play Solo end-to-end (cut -> bale ->
sell -> buy -> unlock) before the next starts. Design refs are to
`design.md`.

## 1. Decisions
- [x] 1.1 Julia answers Q1-Q3 (design.md "Open questions"): 2026-11-29, Clovers only and never sold (Q1 = stay deterministic), fully anime (Q2), 3-day rotation kept (Q3)
- [ ] 1.2 IP review of roster and gear names/looks against D2

## 2. Phase A: Luck + Rainbow grass (no new currency, no UI panels)
- [x] 2.1 `Shared/Odds.luau` (normalize, ApplyLuck, Roll, Display) + tests: sums to 100, luck never lowers rare tiers, caps hold
- [x] 2.2 `Config/Luck.luau` + `Shared/LuckRules.luau` + tests
- [x] 2.3 `BoostService`: timed boosts (Clover Rush, potions, server event), saved `Boosts`
- [x] 2.4 `GrassTypes` rainbow row + look; `MapLayout.Patches.rainbow`; patch cells yield their variant; retune Golden yield
- [x] 2.5 `GrassService`, `WeatherService.Variant`, `HayService` golden bale read Luck via Odds; Weather `PatchBoost`
- [x] 2.6 Client: LuckChip + rainbow blade recolour + rainbow cut moment
- [ ] 2.7 Screenshot check of rainbow patch and HUD chip (AGENTS.md visual rule)

## 3. Phase B: Summons with the first 6 heroes
- [x] 3.1 `Config/Crew.luau` hero rows (Archetype, Skill, ModelKey) for 6 heroes, rarity Secret added
- [x] 3.2 `Shared/CrewSkills.luau` (Line, Circle, Dome) over the shared harvest path
- [x] 3.3 `HeroModels` shared chibi rig + per-hero accessories from config; AGY portraits
- [x] 3.4 `Config/Summons.luau` + `Shared/SummonRules.luau` + tests: pity exact, featured 50/50 guarantee, epoch banner same on all servers
- [x] 3.5 `SummonService` (remote, rate limit, spend, persist, analytics); retire `ProgressionRules.Shelf` and the market UI
- [x] 3.6 Profile migration: old Crew -> Spirit Shards + one 10x ticket
- [x] 3.7 Client: SummonPanel (Hatch/Odds/Forge pages), HatchScreen (egg + roulette hatch, 10x grid), EggStands + Hatchery on the home island; shining tuft uses the same reveal
- [x] 3.8 Clover income retune (first summon within 5 min)

## 4. Phase C: Full roster, Shiny, Traits, Featured rotation
- [x] 4.1 Remaining 13 heroes + skills (Chain, Summon, Aura)
- [x] 4.2 Shiny roll + look
- [ ] 4.3 `Config/Traits.luau`, Trait Seeds, reroll UI with odds, trait pity
- [x] 4.4 Featured banner list + 3-day rotation + countdown

## 5. Phase D: Signature Gear
- [x] 5.1 `Config/SignatureGear.luau`; ToolModels kinds for kunai, katana, sickle, gauntlet, grimoire, crescent
- [x] 5.2 Special cuts via `CrewSkills`; forge in the CREW menu (Forge tab) instead of a Dojo stand; awakening finishes

## 6. Phase E: Monetization (deterministic)
- [ ] 6.1 Auto-Summon pass, hero cosmetics; Passes config rows
- [x] 6.2 (not needed: Q1 = no) Only if Q1 = yes: paid luck tier with PolicyService gating, odds before/after, legal review

## 7. Docs
- [ ] 7.1 Sync specs on archive; update `docs/PLAYABLE_LOOP.md` and README Crew section

## 8. Added on 2026-11-29 (Julia)
- [x] 8.1 Summons as eggs with a classic roulette hatch; first hatches fast; skip on tap
- [x] 8.2 `EggModels` (one builder, per-banner paint) and `HeroModels` (shared chibi rig, per-hero look, limb swing)
- [x] 8.3 Heroes play their skill on the lawn (dash and slash, jump and shockwave, spin, lightning, dome, shadow helpers)
- [x] 8.4 Upload hero portraits (Interface.Images.Heroes) when the art is approved; cards fall back to 3D / initials
- [x] 8.5 Heroes are normal R15 player avatars (HeroRigService: HumanoidDescription, catalog hair, hat/prop/back from HeroModels.Dress), default walk/idle/tool animations
