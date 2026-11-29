## ADDED Requirements

### Requirement: Summon banners paid with earned Clovers
Players SHALL obtain heroes by summoning on a permanent Standard banner or a rotating Featured banner, one or ten at a time, paying Clovers. Clovers MUST NOT be sold for Robux, and no summon SHALL be purchasable with Robux.

#### Scenario: Ten summons
- **WHEN** a player with enough Clovers presses Summon x10
- **THEN** the ten-summon price is deducted once and ten heroes are rolled, saved and revealed

### Requirement: Odds always disclosed
Every banner SHALL show an "Odds & Details" view listing every possible rarity and hero with numeric percentages that sum to 100% (or are rounded with a disclaimer), including the player's current Luck and pity, before any summon.

#### Scenario: Odds with luck
- **WHEN** a player with active Luck opens the odds view
- **THEN** the odds shown are the odds that the next summon will actually use

### Requirement: Pity
Each banner group SHALL guarantee a Legendary-or-better and a Mythic-or-better within a configured number of summons; counters SHALL persist, reset when that tier or higher is pulled, and be visible.

#### Scenario: Pity reached
- **WHEN** a player's Legendary counter reaches the configured limit
- **THEN** that summon is Legendary or better and the counter resets

### Requirement: Featured guarantee
On the Featured banner, a pull of the featured rarity SHALL be the featured hero at a disclosed chance, and a miss SHALL guarantee the featured hero on the next pull of that rarity.

#### Scenario: Losing then winning the featured roll
- **WHEN** a player pulls a Legendary that is not the featured one
- **THEN** their next Legendary on that banner is the featured hero

### Requirement: Same banner everywhere
The Featured banner and its countdown SHALL be the same on every server at the same time.

#### Scenario: Two servers
- **WHEN** two players on different servers open the Summon panel at the same time
- **THEN** they see the same Featured banner and countdown

### Requirement: Free discovery and shards
Shining tufts in the grass SHALL still grant a free hero, and every summon SHALL grant Spirit Shards by rarity.

#### Scenario: Shining tuft
- **WHEN** a player cuts a shining tuft
- **THEN** a hero reveal plays and the hero joins their roster without any purchase

### Requirement: Summons hatch from eggs
Each banner SHALL be shown as an egg. A 1x summon SHALL play a hatch animation: the egg wobbles over a roulette strip of hero cards that slows down onto the result, then cracks with a burst in the rarity's color and reveals the hero turning round with its name, rarity, skill and NEW / SHINY / FEATURED tags. A 10x summon SHALL hatch a grid of ten eggs one after another. A player's first hatches SHALL be fast, and a tap SHALL skip to the result.

#### Scenario: First hatch
- **WHEN** a new player hatches their free starter egg
- **THEN** the short version of the roulette plays and the hero joins them on the lawn

### Requirement: A hatchery per island, locked by progression
Every island SHALL have its own egg in its own hatchery: the home island has the Farm Egg and the current Featured egg; each later island's egg costs more and has better odds. An island's egg MUST NOT be hatchable until that island is unlocked, and the CREW menu SHALL show locked eggs with what unlocks them. Pedestal prompts SHALL open the eggs in the CREW menu.

#### Scenario: Prompt
- **WHEN** a player presses Hatch at a pedestal
- **THEN** the CREW menu opens on the eggs
