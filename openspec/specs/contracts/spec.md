## Purpose


Contracts are timed client jobs discovered through local NPC contacts: mow a client's yard to a target before the deadline for Coins, Clovers and Company experience. Islands are shared, so every player runs their own job.

**Phase:** Phase 3 (v1.2)

## Requirements

### Requirement: NPC contacts with timed client contracts
Local NPC contacts SHALL offer contracts naming their expansion, a grass target, rewards and a time limit. Each player SHALL have at most one job of their own; another player's job SHALL never block, advance, pay or end it. A job SHALL pay about twice what its grass sells for (Contracts.PayRate) and, once finished or abandoned, the next job SHALL wait a cooldown (Contracts.CooldownSeconds) shown in the quest card and journal. The journal SHALL show only contacts in expansions unlocked both by the player and the land owner. Unmet contacts SHALL appear as invitations to talk; their full job details SHALL be revealed after server-observed discovery.

#### Scenario: Taking a contract
- **WHEN** a player accepts a contract while alive and within conversation distance of its discovered NPC
- **THEN** their own job becomes active with its target and countdown on their HUD

#### Scenario: Two players on one island
- **WHEN** one player's job is running and another player talks to the same NPC
- **THEN** the second player can take their own job, and each is paid only for their own cuts

### Requirement: Gentle failure
Missing a deadline SHALL reduce the payout rather than punish the players, and the contract SHALL be abandonable without penalty beyond losing progress on it.

#### Scenario: Late delivery
- **WHEN** a party reaches the target after the deadline
- **THEN** they receive a reduced payout and can take another contract after the cooldown

### Requirement: Playable-slice marked-yard jobs
The playable slice SHALL follow this implementation contract: Jobs mark the existing named expansion instead of teleporting to a separate yard. The job belongs to the player who accepted it and they must qualify by their own expansion progression. Only their cuts within that expansion advance the job; completion pays once and clears the active job.

#### Scenario: Playable-slice acceptance
- **WHEN** this slice is tested
- **THEN** its documented behavior and exclusions match `docs/PLAYABLE_LOOP.md`, and broader v2 requirements remain tracked until independently verified

### Requirement: Persistent NPC discovery and guided conversation
The server SHALL persist discovered contact IDs when a living player approaches an NPC in an eligible expansion. Acceptance SHALL independently recheck the player's discovery, expansion eligibility and current physical distance to that NPC. A conversation prompt SHALL open the journal; a remote request alone SHALL NOT discover a distant contact or start a job remotely.

#### Scenario: First contact
- **WHEN** a new player enters their land
- **THEN** once their guided first loop reaches the job step, the HUD invites them to meet the first eligible contact and offers a route to the NPC; approaching discovers that contact once, and talking opens its job offer

#### Scenario: Remote acceptance attempt
- **WHEN** a player requests a known job while far from its NPC or dead
- **THEN** no job starts and no reward or discovery is granted

### Requirement: Local route to quest contacts
The client SHALL offer a pathfinding trail to the selected contact's physical approach pad and a named marker above that NPC. It SHALL discard stale path results, refresh after movement or respawn, and clear destinations that become locked or missing. Full-storage selling guidance SHALL take priority. If no route is found, the NPC marker SHALL remain without a line through obstacles.

#### Scenario: Quest navigation
- **WHEN** the player chooses to talk to a contact in the journal
- **THEN** the journal closes and the golden route leads toward that contact; accepting a job clears that route and displays the job's progress and remaining time
