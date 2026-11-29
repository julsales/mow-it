## MODIFIED Requirements

### Requirement: Mixed Crew roster in six rarities
Crew members SHALL be original anime-parody heroes, each nodding to a common anime archetype reframed as a farmhand, and SHALL belong to one of seven rarities (Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret). Hero names MAY be near-spellings of their inspiration (genre norm) but SHALL NOT be an existing character's exact name, and no hero SHALL use a signature look, catchphrase or named technique. Higher rarities SHALL be visibly larger, flashier and stronger, and every hero SHALL have a data-driven cutting Skill.

#### Scenario: Seeing rarity at a glance
- **WHEN** a Mythic hero stands next to a Common one
- **THEN** the Mythic is obviously bigger and more decorated without reading any text

#### Scenario: Hero skill cuts grass
- **WHEN** an equipped hero in Follow or Station mode uses its Skill
- **THEN** the grass in the Skill's shape is cut through the shared server harvest path and credited to the owner

## ADDED Requirements

### Requirement: Shiny heroes
Every hero obtained from a summon or a shining tuft SHALL roll Shiny at a disclosed chance; a Shiny hero SHALL show a distinct palette and sparkle and have a small power bonus.

#### Scenario: Shiny pull
- **WHEN** a summon result rolls Shiny
- **THEN** the reveal shows the Shiny effect and the saved copy is marked Shiny

### Requirement: Hero traits
Each hero copy SHALL have one trait slot that the player can reroll with an earned Trait Seed; trait odds SHALL be shown before rerolling, and the rarest traits SHALL have per-player pity.

#### Scenario: Rerolling a trait
- **WHEN** a player spends a Trait Seed on a hero
- **THEN** the hero's trait is replaced by a roll from the disclosed trait table and the pity counters update
