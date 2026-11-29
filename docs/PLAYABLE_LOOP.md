# Playable progression slice — 2026-11-12

The branch integrates PR #7 (and its Company Level dependency #6), plus the
already-merged #8. The published LandPlaceId remains 83958278376153.

## Play

Connect Rojo to `default.project.json`, then Play Solo. The current baked map is
preserved. Cut the lawn, load it into the Baler at your base (or an island's drop-off pad),
click the bales to sell them (docs/HAY_YARD.md), and buy better tools and
storage at the tool stands. Gate purchases require both Coins and Company Level.
Grass sells at the value of the island it was cut on. Hold the click to keep
cutting. The quest card names the next tutorial step (Config/Progression.Tutorial).

The left HUD opens Crew, Passes, Quests (Jobs) and Rewards. Crew's panel has
Hatch, Crew and Forge tabs (plus Rewards, Garden, Franchise). Hatch shows the
Standard egg and the rotating Featured egg (same on every server, 3 days each):
1x / 10x paid only with earned Clovers (never sold for Robux), full odds with
your Luck, pity bars and recent hatches. Every island has a hatchery with its own
egg (locked until you unlock the island; later eggs cost more and roll
better); the home island's also has the Featured egg. New players get one free hatch.
Heroes mow with you and use their skill on a cooldown.
Equip heroes, switch equipped heroes to Station while standing on your own lawn,
or merge three matching copies. Crew and purchased automation use the same
server harvest function as the player's tool.

Jobs mark an existing expansion as the client yard. Every player runs their
own job (published as attributes on the Player); it pays about twice what its
grass sells for, and the next job waits a cooldown. Only grass cut in that
expansion advances the target. Completing late pays 40%; abandoning costs only
the cooldown. Weather changes special-variant chances, and selling prices each carried
variant independently.

Garden offers two visible beds per expansion, positioned from GrassArea
contracts. Walk to the beds before planting. Growth uses real timestamps and
continues offline. Cut mature beds to harvest; overflow remains in the bed
rather than disappearing. For this slice all special seeds yield Golden grass,
with yield and growth differences from the seed catalog.

Motorized tools consume fuel while cutting. The baler's loading deck and the drop-off pads refill it for free,
including when carrying no grass, so there is always a recovery path. Rideable
models use the existing character-mounted tool presentation and movement speed
boost; a separate physically driven vehicle system is not implemented.

Franchise requires Mega Fields and the configured run-earnings threshold. Review
and confirm the reset within 30 seconds. Coins, tools, storage, expansions,
automation, Company Level and planted beds reset. Crew/evolution, Clovers,
permanent upgrades and lifetime statistics survive. Franchise points buy the
permanent tree. Equipped Station Crew produce offline (2 h cap to start, more with
automation); collect into storage on your own land, then sell physically. While
away, the hay yard keeps pressing and customers buy the waiting bales (8 h cap);
Rewards opens with a welcome-back card on return. The admin panel's
SIMULATE AWAY button tests this in Studio, where nothing is saved.

## Automated checks

Install the official Luau CLI/compiler, then:

```sh
python3 tools/test-progression.py --luau luau --compiler luau-compile
python3 tools/test-services.py --luau luau
rojo build -o /tmp/mow-it-land.rbxl
rojo build lobby.project.json -o /tmp/mow-it-lobby.rbxl
```

The tests execute production modules with engine boundaries stubbed, covering
variant capacity/value, Crew merges, prestige/reset preservation, permanent
nodes, offline caps, deterministic stock, contract rewards, remote validation,
tutorial idempotency, and persistent profile session ownership/migration.

## Evidence and limits

### HUD/NPC revision, 2026-11-12

The latest revision replaces blurred reference crops with 14 original SVG/PNG
icons, gives Coins and Clovers their own large values below left navigation,
and stacks weather/fuel indicators on the right. The HUD Shop opens **passes**;
equipment remains at physical stalls. All pass IDs are currently zero and
checkout is explicitly disabled pending server entitlement implementation.

NPC discovery is persisted and observed by the server. Journal entries reveal
jobs as contacts are found; remote acceptance requires a living player near
the contact. Local pathfinding points toward the NPC approach pad; full-storage
selling guidance takes precedence. Menus share exclusive visibility, a backdrop
and close controls; daily rewards reflow on narrow panels.

Current automated checks: 68 Luau sources compile, 65 progression assertions,
27 service assertions and 17 persistence assertions pass; Land and Lobby build.
The editable OpenPencil document and both exported preview boards were inspected.
Five reusable chrome assets are exported and audited, but their upload is
pending (`Interface.Images.Chrome` is empty). Studio MCP returned no connected
instances during this revision, so desktop/phone Play, actual menu input,
NPC route/acceptance and the mowing loop must be checked again. The older
Studio evidence below belongs to the previous revision, not this new layout.

- Compiled all 57 source scripts; built Land and Lobby.
- 61 progression assertions, 16 service assertions, 17 persistence assertions.
- In Studio Play Solo: cut grass via client request, mixed Normal/Golden
  inventory, physical sell-pad payout, Safety Scissors purchase/equip, Backyard
  unlock with Coins + Level, daily claim and disabled repeat action, Crew buy
  and equip/station, planting and mature-plot cut (10 Golden collected, 20
  remaining with pocket storage), and Franchise confirmation/reset retaining evolved Crew.
- Late-game state was accelerated with **Studio-only** DevProfile to exercise
  Franchise; this is not a measured full grind or pacing result.
- Screenshots inspected in Play: HUD, Rewards panel, Franchise confirmation,
  player-height and wide world views. Icons verified loaded by ImageLabel.
  First-person camera inspected, but the starter tool was not visible in that
  capture; held-tool first-person visual acceptance remains open.
- iPhone 17 Pro landscape HUD inspected; overlap fixed and viewport restored.
  No four-client party/teleport test, published DataStore roundtrip, first
  purchase timing, economy pacing simulation or full touch/gamepad QA yet.
- Studio logs also contain a pre-existing asset type mismatch for 203785492
  and DevCommentJournal API-access messages from the Studio environment.

The full v2 plan remains larger than this slice. Lobby showcase lots, unique
species Crew assets, shining-tuft reveal animation, weekly featured weather,
physical vehicles, automatic fuel/pass checks, daily/weekly quest catalogs,
codes, badges, global leaderboards, paid receipts/products and cosmetics remain
open in OpenSpec. No Robux prices or offers were copied from the illustration.

Profiles now acquire a session lock with UpdateAsync, retry, reconcile defaults,
autosave and release on leave. An unavailable or already-owned live profile
rejects the join; it never saves an empty fallback over existing progress.
Studio uses memory only and never writes the production DataStore.
