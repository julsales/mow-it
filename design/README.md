# Design

Everything visual about Mow It! that is not game code: the UI design files,
art references, QA screenshots and Julia's reference images.

| Folder | What is in it |
| --- | --- |
| `art/` | UI design source (moved here from `docs/art/`). See [art/README.md](art/README.md). |
| `art/generated-v3/mow-it-ui-v3.fig` | **Current UI design** (OpenPencil/Figma file, PR #9). `Config/Interface` and `UiKit` follow it. |
| `art/openpencil/` | Earlier OpenPencil UI file (`mow-it-ui.fig`) and its SVG/PNG exports, used by `tools/build-ui-design.py` and `tools/render-ui-chrome.py`. |
| `art/references/`, `art/studies/` | Icon references cropped from the owner's reference, and interface studies. |
| `qa/` | QA screenshots that docs point to (moved here from `docs/qa/`). |
| `screenshots/ui/` | HUD, backpack, passes and admin panel captures (v3 iterations). |
| `screenshots/tools/` | Tool model checks: catalog, combine cab, drill, rider seat, Mowzilla, spikes, play tests. |
| `screenshots/map/` | Map captures (mega platform). More map shots are in `qa/bases/`. |
| `screenshots/studio/` | Studio captures taken through the Studio MCP (named by capture id). |
| `sheets/` | Turnaround sheets of the baler and silo models. |
| `map/` | Map sketches: provisional top view and "today vs road" layout. |
| `references/chat-uploads/` | Images Julia attached in the project chat, named `date_time_id.png` (UTC). |
| `references/grass-shop-prints/` | Prints of the grass shop/stall reference (front, corner, interior, counter, window). |

Files that were already in the repo with identical bytes were not copied again.

## Online design references

- UI design: https://claude.ai/artifact/47ecXNNswFQcdtT6dfGFwT
- Assets: https://claude.ai/artifact/22yLdUuTqpxu3PwcCqBYsP
- Icons: https://claude.ai/artifact/YKAGDGpWJyW2HDhWxtoquR
- Game audit (2026-11-15): https://claude.ai/artifact/P6cfp4CKwy5SXW1RQ2gC6a

Asset rules (what may be imported into the game) stay in
[docs/ASSETS.md](../docs/ASSETS.md). Images here are references, not game assets;
runtime UI images live in `assets/UI/`.

## Size

The folder is about 90 MB (the v3 `.fig` alone is 22 MB). No file is near
GitHub's 100 MB limit, so plain git is fine. If big design files keep coming,
move `*.fig` and large PNGs to Git LFS.
