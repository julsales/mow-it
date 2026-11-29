## ADDED Requirements

### Requirement: Rainbow grass patches
Lawns SHALL rarely grow Rainbow grass patches, rarer than Golden, with an animated rainbow look; their chance SHALL rise with Luck and during Storms.

#### Scenario: Storm rainbow
- **WHEN** a Storm is active
- **THEN** Rainbow patches appear at the Storm's boosted chance

### Requirement: Patches yield their variant
Cutting a Golden patch SHALL yield units tagged golden, and cutting a Rainbow patch SHALL yield units tagged rainbow, each paid at its variant multiplier.

#### Scenario: Rainbow payday
- **WHEN** a player sells a load containing units cut from a Rainbow patch
- **THEN** those units pay the rainbow multiplier

### Requirement: Rare cut moment
Cutting a Rainbow patch SHALL play a short effect, sound and message that nearby players can see.

#### Scenario: Shared moment
- **WHEN** a player cuts a Rainbow patch near another player
- **THEN** both see the rainbow burst
