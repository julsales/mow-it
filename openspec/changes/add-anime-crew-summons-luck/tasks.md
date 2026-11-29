# Tasks: Anime Crew, Summons, Luck, Signature Gear and Rainbow Grass

Always playable: each phase must Play Solo end-to-end (cut -> bale ->
sell -> buy -> unlock) before the next starts. Design refs are to
`design.md`.

## 1. Decisions
- [ ] 1.1 Julia answers Q1-Q3 (design.md "Open questions")
- [ ] 1.2 IP review of roster and gear names/looks against D2

## 2. Phase A: Luck + Rainbow grass (no new currency, no UI panels)
- [ ] 2.1 `Shared/Odds.luau` (normalize, ApplyLuck, Roll, Display) + tests: sums to 100, luck never lowers rare tiers, caps hold
- [ ] 2.2 `Config/Luck.luau` + `Shared/LuckRules.luau` + tests
- [ ] 2.3 `BoostService`: timed boosts (Clover Rush, potions, server event), saved `Boosts`
- [ ] 2.4 `GrassTypes` rainbow row + look; `MapLayout.Patches.rainbow`; patch cells yield their variant; retune Golden yield
- [ ] 2.5 `GrassService`, `WeatherService.Variant`, `HayService` golden bale read Luck via Odds; Weather `PatchBoost`
- [ ] 2.6 Client: LuckChip + rainbow blade recolour + rainbow cut moment
- [ ] 2.7 Screenshot check of rainbow patch and HUD chip (AGENTS.md visual rule)

## 3. Phase B: Summons with the first 6 heroes
- [ ] 3.1 `Config/Crew.luau` hero rows (Archetype, Skill, ModelKey) for 6 heroes, rarity Secret added
- [ ] 3.2 `Shared/CrewSkills.luau` (Line, Circle, Dome) over the shared harvest path
- [ ] 3.3 `HeroModels` shared chibi rig + per-hero accessories from config; AGY portraits
- [ ] 3.4 `Config/Summons.luau` + `Shared/SummonRules.luau` + tests: pity exact, featured 50/50 guarantee, epoch banner same on all servers
- [ ] 3.5 `SummonService` (remote, rate limit, spend, persist, analytics); retire `ProgressionRules.Shelf` and the market UI
- [ ] 3.6 Profile migration: old Crew -> Spirit Shards + one 10x ticket
- [ ] 3.7 Client: SummonPanel, OddsPopup, SummonReveal; shining tuft uses the same reveal
- [ ] 3.8 Clover income retune (first summon within 5 min)

## 4. Phase C: Full roster, Shiny, Traits, Featured rotation
- [ ] 4.1 Remaining 13 heroes + skills (Chain, Summon, Aura)
- [ ] 4.2 Shiny roll + look
- [ ] 4.3 `Config/Traits.luau`, Trait Seeds, reroll UI with odds, trait pity
- [ ] 4.4 Featured banner list + 3-day rotation + countdown

## 5. Phase D: Signature Gear
- [ ] 5.1 `Config/SignatureGear.luau`; ToolModels kinds for kunai, katana, sickle, gauntlet, grimoire, crescent
- [ ] 5.2 Special cuts via `CrewSkills`; Dojo forge stand on the home island; awakening finishes

## 6. Phase E: Monetization (deterministic)
- [ ] 6.1 Auto-Summon pass, hero cosmetics; Passes config rows
- [ ] 6.2 Only if Q1 = yes: paid luck tier with PolicyService gating, odds before/after, legal review

## 7. Docs
- [ ] 7.1 Sync specs on archive; update `docs/PLAYABLE_LOOP.md` and README Crew section
