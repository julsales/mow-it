## ADDED Requirements

### Requirement: One Luck stat with visible sources
Each player SHALL have a server-computed Luck value of at least 1, built from additive sources and multipliers and capped, and the HUD SHALL show the value and every active source with its remaining time.

#### Scenario: Luck breakdown
- **WHEN** a player has a Luck Potion and a friend in the server
- **THEN** the Luck chip shows the total and lists both sources

### Requirement: Luck scales rare outcomes per roll rule
Luck SHALL raise only the rare outcomes of a roll, by a per-roll scale and cap from config, and MUST NOT lower the chance of any rare outcome. Summon tiers, shining tufts, special grass patches, weather variants and golden bales SHALL use Luck; trait rerolls SHALL NOT.

#### Scenario: Luck on a summon
- **WHEN** a player with Luck 2 summons
- **THEN** each tier from Rare up has its chance multiplied by 2 (within its cap) and Common absorbs the difference

### Requirement: Earned luck boosts
Luck Potions SHALL be earned from play (quests, dailies, contracts) and SHALL NOT be sold for Robux unless a later change adds paid-random compliance.

#### Scenario: Drinking a potion
- **WHEN** a player uses a Luck Potion II
- **THEN** their Luck gains the potion's amount for its duration, and using another of the same tier extends the time
