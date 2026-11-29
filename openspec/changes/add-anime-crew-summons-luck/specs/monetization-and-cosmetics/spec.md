## ADDED Requirements

### Requirement: No paid randomness by default
No Robux offer SHALL grant, or change the odds of, a random outcome (summons, traits, luck, shiny) unless a later change adds numeric before/after odds, a per-player PolicyService `ArePaidRandomItemsRestricted` check that hides such offers, an `IsPaidItemTradingAllowed` gate on trading, and a review of regional law (Brazil Lei 15.211/2025).

#### Scenario: Restricted player
- **WHEN** a later paid luck offer exists and a player's policy restricts paid random items
- **THEN** the offer is hidden and the player keeps the full free summon path

### Requirement: Deterministic summon conveniences
Deterministic summon conveniences SHALL be the only Robux offers tied to summons, such as an Auto-Summon pass that spends the player's own earned Clovers, and direct-purchase hero cosmetics.

#### Scenario: Auto-Summon
- **WHEN** a player with the Auto-Summon pass holds Summon
- **THEN** summons repeat using their earned Clovers with the same disclosed odds
