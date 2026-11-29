# Design

Everything visual about Mow It! that is not game code: the UI design files,
art references, QA screenshots and Julia's reference images.

| Folder | What is in it |
| --- | --- |
| `art/` | UI design source (moved here from `docs/art/`). See [art/README.md](art/README.md). |
| `art/generated-v3/mow-it-ui-v3.fig` | Previous UI design (v3, OpenPencil/Figma file, PR #9). Replaced by the v4 canvas linked below. |
| `art/ui-v4/` | **Current UI art (v4)**: flat thick-outline icons and the 48 tool icons, with `ids.json` for the uploaded image ids. See [art/ui-v4/README.md](art/ui-v4/README.md). |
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

- UI design (v4, current): https://claude.ai/artifact/HWJmgZ4JRiWU22EAMd86hb
- UI field study (what v4 fixes): https://claude.ai/artifact/QcgLUSH4xeXJgdvB9bxq8a
- UI design (v3): https://claude.ai/artifact/47ecXNNswFQcdtT6dfGFwT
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
