#!/usr/bin/env python3
"""Generate the missing Mow It UI v4 icons with the Gemini API.

Reads the key from the GEMINI_KEY environment variable (never prints it).
Sends the AGY coin and clover as style references so the set stays consistent.
Output: ~/Documents/MowItUiV4/gemini-out/<name>.png  (white background, cut out later).

  python3 gemini_icons.py --test     # one icon (lock), to check key and model
  python3 gemini_icons.py            # every icon not generated yet
"""
import base64, json, os, sys, time, urllib.request, urllib.error

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "gemini-out")
API = "https://generativelanguage.googleapis.com/v1beta"
KEY = os.environ.get("GEMINI_KEY", "").strip()

STYLE = (
    "Make ONE new game UI icon in exactly the same art style as the two reference icons: "
    "flat cartoon sticker for a low-poly lawn-mowing game, very thick dark brown outline (#2A2018) "
    "around the whole silhouette with thinner inner lines of the same color, flat solid colors with one "
    "hard-edged lighter step and one darker step, slightly faceted low-poly shapes, NO gradients, NO glossy "
    "highlights, NO soft shadows, NO 3D render look, no text or letters, centered, about 8% padding, "
    "pure white background, square. Palette: outline #2A2018, greens #8DCB45 and #4C8530, gold #F2B33A and "
    "#C97A0C, red #D9432F, blue #3F8FD9, purple #8E4FD0, cream #FBF3DF, wood brown #A9744F. Subject: "
)

ICONS = [
    ("lock", "a closed padlock, gold body, grey steel shackle, dark keyhole"),
    ("star", "a chunky five-point gold star, slightly faceted"),
    ("backpack", "a school backpack, blue with a tan front pocket and tan straps"),
    ("rain", "a white-blue cloud with three blue rain drops under it"),
    ("moon", "a crescent moon, pale purple-blue, with two small four-point stars"),
    ("storm", "a dark blue-grey storm cloud with one yellow lightning bolt"),
    ("golden_sun", "a shiny gold sun with eight chunky triangular rays, richer gold than a normal sun"),
    ("pocket", "a blue denim trouser pocket with a few green grass blades sticking out"),
    ("plastic_bag", "a white plastic shopping bag with handles, a few green grass blades sticking out"),
    ("duffel_bag", "a red duffel sports bag with tan handles"),
    ("trash_bin", "a green wheeled trash bin with a lid"),
    ("wheelbarrow", "a chunky wheelbarrow seen from the side: deep grey-blue tray, thick wooden handles, one big black wheel, same very thick dark outline as the references, no ground shadow"),
    ("boots", "a pair of brown work boots with small white speed wings"),
    ("magnet", "a red horseshoe magnet with grey tips, tilted, just the magnet alone with no frame, no border box and no background shape"),
    ("golden_blades", "one golden lawn mower blade: a long flat metal bar with a round bolt hole in the middle and sharpened angled ends, shiny gold, drawn diagonally"),
    ("auto_swing", "garden shears with a small circular arrow around them"),
    ("gardener", "the head of a friendly gardener with a straw hat and green overalls collar"),
    ("drone", "a small quadcopter drone, grey-blue, with a little cutting blade under it"),
    ("snail", "a cute garden snail with a brown spiral shell"),
    ("puppy", "a cute beige puppy head with floppy brown ears"),
    ("cat", "a cute orange tabby cat head"),
    ("rabbit", "a cute white rabbit head with a small green clover on one ear"),
    ("seed_packet", "a paper seed packet, cream with a green sprout drawn on the front"),
    ("pickup_bed", "a red pickup truck seen from the side with its open cargo bed full of green cut grass"),
    ("hay_trailer", "a wooden farm hay trailer with two wheels, loaded with green cut grass"),
    ("dump_truck", "a yellow dump truck seen from the side with its tipper bed full of green cut grass"),
    ("vacuum_silo", "a tall grey-blue grain silo with a big vacuum hose attached to its side"),
    ("auto_conveyor", "a conveyor belt machine on a steel frame carrying green grass bales upward"),
    ("auto_sell", "a short conveyor belt carrying one green grass bale toward a gold coin"),
    ("robot_crew", "a small friendly boxy robot lawn mower with two round eyes and an antenna"),
]


def call(path, body=None):
    req = urllib.request.Request(f"{API}/{path}", headers={"x-goog-api-key": KEY, "Content-Type": "application/json"},
                                 data=json.dumps(body).encode() if body is not None else None)
    try:
        with urllib.request.urlopen(req, timeout=180) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        msg = e.read().decode(errors="replace")
        try:
            msg = json.loads(msg)["error"]["message"]
        except Exception:
            pass
        raise SystemExit(f"API error {e.code}: {msg[:400]}")


def pick_model():
    models = call("models?pageSize=200").get("models", [])
    names = [m["name"].split("/", 1)[1] for m in models
             if "generateContent" in m.get("supportedGenerationMethods", []) and "image" in m["name"]]
    if not names:
        raise SystemExit("No image-capable generateContent model is available for this key.")
    # cheapest family first: flash image models, newest name last in sort order
    flash = sorted(n for n in names if "flash" in n and "preview" not in n) or sorted(n for n in names if "flash" in n)
    return (flash or sorted(names))[-1], names


def ref(path):
    with open(path, "rb") as f:
        return {"inline_data": {"mime_type": "image/jpeg", "data": base64.b64encode(f.read()).decode()}}


def main():
    if not KEY:
        raise SystemExit("GEMINI_KEY is not set in the environment.")
    os.makedirs(OUT, exist_ok=True)
    model, names = pick_model()
    model = os.environ.get('GEMINI_MODEL', model)
    print("image models:", ", ".join(names))
    print("using:", model)
    refs = [ref(os.path.join(HERE, "raw", "coin.jpg")), ref(os.path.join(HERE, "raw", "clover.jpg"))]
    todo = ICONS[:1] if "--test" in sys.argv else ICONS
    made = 0
    for name, subject in todo:
        dest = os.path.join(OUT, name + ".png")
        if os.path.exists(dest):
            continue
        body = {"contents": [{"parts": refs + [{"text": STYLE + subject + "."}]}],
                "generationConfig": {"responseModalities": ["IMAGE"]}}
        data = call(f"models/{model}:generateContent", body)
        img = None
        for cand in data.get("candidates", []):
            for part in cand.get("content", {}).get("parts", []):
                blob = part.get("inlineData") or part.get("inline_data")
                if blob:
                    img = base64.b64decode(blob["data"])
        if not img:
            print("no image for", name, "-", json.dumps(data)[:200])
            continue
        with open(dest, "wb") as f:
            f.write(img)
        made += 1
        print("ok", name)
        time.sleep(1)
    print(f"done: {made} new image(s) in {OUT}")


if __name__ == "__main__":
    main()
