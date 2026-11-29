#!/usr/bin/env python3
"""Write Shared/Config/UiImages.luau from design/art/ui-v4/ids.json.

ids.json maps an uploaded file name to its Roblox image id, for example
{"ic_coin.png": "rbxassetid://123"}. Keys without an id keep the previous
(v3) image when one exists, else "" (the widget then draws without art, and
tools fall back to their 3D preview).

  python3 tools/write-ui-images.py                 # from ids.json
  python3 tools/write-ui-images.py --local mowit   # Studio-only test: rbxasset://mowit/<file>
"""
import json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "design/art/ui-v4")
OUT = os.path.join(ROOT, "src/ReplicatedStorage/Shared/Config/UiImages.luau")

ICONS = {
    "Coin": "coin", "Coins": "coin", "Clover": "clover", "Grass": "grass", "Crew": "paw", "Passes": "chest",
    "Quests": "scroll", "Rewards": "gift", "Fuel": "fuel", "Equipment": "mower", "Garden": "pot",
    "Franchise": "trophy", "Automation": "gear", "Lock": "lock", "Level": "star", "Backpack": "backpack",
    "Seed": "seed_packet",
}
WEATHER = {"clear": "sun", "rain": "rain", "golden_sun": "golden_sun", "moon_night": "moon", "storm": "storm"}
STORAGE = {"pocket": "pocket", "plastic_bag": "plastic_bag", "school_backpack": "backpack", "duffel_bag": "duffel_bag",
           "trash_bin": "trash_bin", "wheelbarrow": "wheelbarrow", "pickup_bed": "pickup_bed", "hay_trailer": "hay_trailer",
           "dump_truck": "dump_truck", "vacuum_silo": "vacuum_silo", "auto_conveyor": "auto_conveyor"}
BUFFS = {"swift_boots": "boots", "grass_magnet": "magnet", "golden_blades": "golden_blades", "auto_swing": "auto_swing",
         "gardener_helper": "gardener", "mower_drone": "drone", "auto_sell": "auto_sell", "robot_crew": "robot_crew"}
# The v3 uploads: used until the v4 file has an id.
OLD = {
    "Coin": "rbxassetid://99987696561531", "Coins": "rbxassetid://73230043456833", "Clover": "rbxassetid://123117278274813",
    "Grass": "rbxassetid://133405609113529", "Crew": "rbxassetid://138386967057872", "Passes": "rbxassetid://136221907144285",
    "Quests": "rbxassetid://130600195925880", "Rewards": "rbxassetid://89118763452353", "Fuel": "rbxassetid://134662035752654",
    "clear": "rbxassetid://135255857476832", "rain": "rbxassetid://70764296626372", "golden_sun": "rbxassetid://117623343175900",
    "moon_night": "rbxassetid://134336277305826", "storm": "rbxassetid://73862892989147",
}


def main():
    local = sys.argv[sys.argv.index("--local") + 1] if "--local" in sys.argv else None
    ids = json.load(open(os.path.join(ART, "ids.json")))

    def image(file, key=None):
        if local:
            return f"rbxasset://{local}/{file}"
        return ids.get(file) or OLD.get(key or "", "")

    def block(name, mapping):
        rows = [f'\t\t{key} = "{image("ic_" + stem + ".png", key)}",' for key, stem in mapping.items()]
        return f"\t{name} = {{\n" + "\n".join(rows) + "\n\t},"

    tools = sorted(f[5:-4] for f in os.listdir(os.path.join(ART, "tools")) if f.startswith("tool_"))
    lines = [
        "--!strict",
        "-- Image ids of the UI v4 art (design/art/ui-v4). Written by",
        "-- tools/write-ui-images.py from ids.json: never type an id by hand.",
        "local CrewImages = require(script.Parent.CrewImages)",
        "",
        "return {",
    ]
    lines += [f'\t{key} = "{image("ic_" + stem + ".png", key)}",' for key, stem in ICONS.items()]
    lines.append(block("Weather", WEATHER))
    lines.append(block("Storage", STORAGE))
    lines.append(block("Buffs", BUFFS))
    lines.append("\tTools = {\n" + "\n".join(f'\t\t{tool} = "{image("tool_" + tool + ".png")}",' for tool in tools) + "\n\t},")
    lines.append("\t-- Crew art (hero portraits, gear, eggs, hatch rays) is kept in CrewImages.")
    lines.append("\tRays = CrewImages.Rays, Heroes = CrewImages.Heroes, Gear = CrewImages.Gear, Eggs = CrewImages.Eggs,")
    lines.append("}")
    open(OUT, "w").write("\n".join(lines) + "\n")
    missing = 0 if local else "\n".join(lines).count(chr(61) + " " + chr(34) * 2)
    print(f"wrote {os.path.relpath(OUT, ROOT)}; {missing} image(s) still without an id")


if __name__ == "__main__":
    main()
