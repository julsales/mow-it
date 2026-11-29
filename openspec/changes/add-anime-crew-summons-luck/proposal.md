# Proposal: Anime Crew, Summons, Luck, Signature Gear and Rainbow Grass

## Why

Julia (2026-11-29) wants three things on top of the v2 loop:

1. A **Luck** stat, like the luck-boost systems that top Roblox simulators and
   RNG games use (potions, luck passes, "1 in X" rarity, luck auras).
2. The **Crew** themed as **anime-inspired heroes** obtained from a
   **gacha ("Summon")**, instead of pets: a parody hero mowing your lot.
3. **Anime-inspired cutting tools** and **Golden / Rainbow grass**.

Anime tower-defense games (Anime Vanguards, Anime Defenders, Anime Last
Stand) made summon banners, pity, shiny units and trait rerolls standard on
Roblox, and RNG games (Sol's RNG) made luck a stat players chase. Mow It!
already has the hooks: six rarities, Clovers, a weather variant system with
Golden/Rainbow multipliers, Golden grass patches and Golden/Rainbow tool
finishes. This change connects them.

Research and sources: the published report
"Mow It anime summons": https://claude.ai/artifact/9CrdHhcSvNK1PQRnuyg5ZR

## What Changes

- **BREAKING (content)** — the 60 animal/fantasy/machine Crew rows are
  replaced by an **original anime-parody roster** (starter: 16 heroes in 7
  rarities). Crew mechanics (equip slots, copies, merge evolution,
  Follow/Station, offline work, never reset by Franchise) stay.
- New rarity **Secret** above Mythic (summon-only), and a **Shiny** roll on
  every summoned hero.
- **BREAKING (acquisition)** — the global Clover restock market is replaced
  by **Summons**: a permanent Standard banner and a rotating Featured
  banner, paid in Clovers, with visible odds, pity and a summon history.
  Shining tufts in the grass still grant a free hero.
- New **Luck** stat (one number, with a visible breakdown) that scales
  rare outcomes: summon rarity, special grass patches, weather variants,
  shining tufts, golden bales.
- New **Rainbow Grass** patch (rarer than Golden) and patch grass that
  yields its own variant (Golden patch -> golden units, Rainbow -> rainbow).
- New **Signature Gear**: an anime-inspired tool family beside the normal
  ladder, each with a special cut (line slash, dome, chain, beam), forged
  with Coins + Spirit Shards (from duplicate heroes), never sold for Robux.
- New **Traits** on heroes, rerolled with earnable Trait Seeds.
- Monetization (later phase, behind `CheckoutEnabled`): Clover packs,
  timed Luck Potions, 2x Luck pass, Shiny Hunter pass, Auto-Summon pass,
  all compliant with the Roblox paid random items policy (odds shown,
  PolicyService gating, paid-item trading gating).

## Out of scope

- Trading heroes (designed in `crew-system`, still later).
- Real anime IP: no names, logos, signature outfits, catchphrases or
  techniques of existing characters. Parody stays at the archetype level
  (see design.md D2 "IP safety rules").

## Impact

- Config: `Crew.luau` (rows + fields), new `Summons.luau`, `Luck.luau`,
  `Traits.luau`, `SignatureGear.luau`; `GrassTypes.luau`, `MapLayout.luau`
  (rainbow patch), `Weather.luau`, `Buffs.luau` (timed potions),
  `Passes.luau`.
- Shared: new `LuckRules`, `SummonRules`, `OddsTable` (pure, testable);
  `ProgressionRules.Shelf` retired.
- Server: new `SummonService`; `GrassService`, `WeatherService`,
  `HayService`, `EconomyService`, `ProfileService` (schema migration),
  `ShopService` (receipts later).
- Client: Summon panel, odds popup, reveal animation, luck HUD chip, gear
  special-cut VFX.
- Art: hero rigs and portraits, gear models, rainbow grass look.
- Specs: `crew-system` (modified), `crew-restock-market` (removed),
  `crew-summons` (new), `luck` (new), `weather-and-grass-variants`,
  `tools-and-vehicles`, `monetization-and-cosmetics` (added requirements).
