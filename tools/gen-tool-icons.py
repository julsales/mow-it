#!/usr/bin/env python3
"""Generate one 2D icon per tool (48) in the UI v4 style with the Gemini API.

Reads tools, base models and colours from the repo's Config (path as argv[1]).
Output: ~/Documents/MowItUiV4/tools-out/<tool_id>.png. Key: GEMINI_KEY env var.
"""
import base64, json, os, re, sys, time
import gemini_icons as g

MODELS = {
    "clipper": "a small nail clipper",
    "scissors_safety": "a pair of round-tipped kids safety scissors with chunky plastic handles",
    "scissors_kitchen": "a pair of kitchen scissors with long steel blades",
    "shears": "a pair of garden hedge shears with two long handles",
    "sickle": "a hand sickle with a curved steel blade and a short handle",
    "grass_whip": "a grass whip: a long wooden handle with a serrated steel blade at the end",
    "reel": "a manual reel push mower with a spiral blade cylinder, two big wheels and a T handle",
    "hedge": "an electric hedge trimmer with a long toothed blade bar and a chunky motor body",
    "string_trimmer": "a string trimmer (weed whacker) with a long shaft, a motor at the top and a round guard at the bottom",
    "push": "a walk-behind push lawn mower with four wheels, an engine on the deck and a handle",
    "mega_push": "a huge industrial walk-behind lawn mower with a very wide deck, a big engine and a grass bag",
    "rider": "a riding lawn mower with a seat, a steering wheel and a mowing deck between the wheels",
    "zeroturn": "a zero-turn riding mower with two control levers, a seat and big rear wheels",
    "tractor": "a compact farm tractor with big rear wheels and a mowing deck underneath",
    "combine": "a combine harvester with a wide front cutting header and a cab",
    "fortress": "an armored fortress-like harvester with a wide spiked cutting header",
    "swarm": "a swarm of four small mowing drones flying together",
    "void": "a giant dark futuristic harvester with a glowing purple core",
    "airship": "a flying airship mower: a blimp with propellers and a cutting deck hanging below",
    "drill": "a tunnel-boring drill mower: a tracked vehicle with a huge cone drill at the front",
    "mowzilla": "a monster-truck sized dinosaur-like mower machine with teeth-like blades and spikes on its back",
}
EXTRAS = {"Turbo": "a small turbo exhaust pipe", "Bag": "a grass catcher bag at the back", "Deluxe": "chrome trim",
          "Rops": "a roll bar", "Horns": "bull horns on the hood", "Canopy": "a sun canopy roof", "Crown": "a small gold crown on top"}
FINISH = {"Golden": "the whole machine painted shiny gold", "Rainbow": "rainbow striped paint", "Void": "dark purple-black paint with glowing purple accents"}


def main():
    repo = sys.argv[1]
    art = open(os.path.join(repo, "src/ReplicatedStorage/Shared/Config/ToolArt.luau")).read()
    tools = open(os.path.join(repo, "src/ReplicatedStorage/Shared/Config/Tools.luau")).read()
    names = dict(re.findall(r'Id = "(\w+)", DisplayName = "([^"]*)"', tools))
    rows = re.findall(r'\n\t(\w+) = \{ Model = "(\w+)", Color = rgb\((\d+), (\d+), (\d+)\), Color2 = rgb\((\d+), (\d+), (\d+)\)(.*?)\},', art)
    out = os.path.join(g.HERE, "tools-out")
    os.makedirs(out, exist_ok=True)
    model, _ = g.pick_model()
    model = os.environ.get("GEMINI_MODEL", model)
    print("using:", model, "tools:", len(rows))
    refs = [g.ref(os.path.join(g.HERE, "raw", "coin.jpg")), g.ref(os.path.join(g.HERE, "raw", "mower.jpg"))]
    only = set(sys.argv[2:])
    made = 0
    for tid, mdl, r, gg, b, r2, g2, b2, rest in rows:
        if only and tid not in only:
            continue
        dest = os.path.join(out, tid + ".png")
        if os.path.exists(dest):
            continue
        extras = [EXTRAS[e] for e in re.findall(r'"(\w+)"', rest.split("Finish")[0]) if e in EXTRAS]
        fin = re.search(r'Finish = "(\w+)"', rest)
        colour = FINISH[fin.group(1)] if fin else "main body colour #%02X%02X%02X with #%02X%02X%02X trim" % (int(r), int(gg), int(b), int(r2), int(g2), int(b2))
        subject = "%s, the game item called '%s' (do not write the name): %s%s. Three-quarter side view, the whole object visible, one single object" % (
            MODELS[mdl], names.get(tid, tid), colour, (", with " + " and ".join(extras)) if extras else "")
        body = {"contents": [{"parts": refs + [{"text": g.STYLE + subject + "."}]}], "generationConfig": {"responseModalities": ["IMAGE"]}}
        try:
            data = g.call(f"models/{model}:generateContent", body)
        except SystemExit as e:
            print("fail", tid, str(e)[:160]); time.sleep(5); continue
        img = None
        for cand in data.get("candidates", []):
            for part in cand.get("content", {}).get("parts", []):
                blob = part.get("inlineData") or part.get("inline_data")
                if blob:
                    img = base64.b64decode(blob["data"])
        if not img:
            print("no image", tid); continue
        open(dest, "wb").write(img)
        made += 1
        print("ok", tid, flush=True)
        time.sleep(1)
    print("done:", made)


if __name__ == "__main__":
    main()
