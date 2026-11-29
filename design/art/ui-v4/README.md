# UI v4 art

Flat cartoon icons with a thick ink outline (#2A2018), the look of the
"Mow It UI v4" design canvas: https://claude.ai/artifact/HWJmgZ4JRiWU22EAMd86hb

- `icons/` (43): HUD, window, weather, storage, automation and pet icons.
- `tools/` (48): one drawn icon per tool. Tools show these in the shop,
  the hotbar and the backpack; 3D previews are kept for Crew heroes only.
- `ids.json`: uploaded file name → Roblox image id. Fill it after uploading
  and run `python3 tools/write-ui-images.py`, which writes
  `src/ReplicatedStorage/Shared/Config/UiImages.luau`. Until a file has an
  id the game keeps the v3 image (or, for tools, the 3D preview).

The first 13 icons came from AGY (Antigravity); the rest were generated
with the Gemini image API using the AGY coin, clover and mower as style
references (`tools/gen-ui-icons.py`, `tools/gen-tool-icons.py`), then cut
out to transparent 384 px PNGs. Captures of the UI running in Studio are
in `design/qa/ui-v4/` (taken with local image paths, before the upload).
