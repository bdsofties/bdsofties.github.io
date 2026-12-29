"""Turns the raw PNGs from make_shots.sh into the website's shots/*.webp.
   python3 finish.py <game> <raw_dir> <shots_dir>"""
import os
import sys
from PIL import Image

# game -> [(raw png name, website file name)], plus the output size.
SHOTS = {
    "wk": ((720, 405), [
        ("menu", "warring-kingdoms-01-main-menu"),
        ("event_map", "warring-kingdoms-02-adventure-map"),
        ("battle", "warring-kingdoms-03-battle"),
        ("town", "warring-kingdoms-04-town"),
    ]),
    "idle": ((540, 960), [
        ("home", "idle-01-kingdom-home"),
        ("spells", "idle-02-event-spell"),
        ("event_shop", "idle-03-event-shop"),
        ("night", "idle-04-gravenmoor-night"),
    ]),
    "darkstep": ((540, 960), [
        ("menu", "darkstep_01_menu"),
        ("run", "darkstep_02_run"),
        ("boss", "darkstep_03_boss"),
        ("perk_choice", "darkstep_04_perk_choice"),
    ]),
    "rpg": ((720, 405), [
        ("map", "rpg-01-map"),
        ("village", "rpg-02-village"),
        ("fight", "rpg-03-fight"),
        ("night", "rpg-04-night"),
        ("winter", "rpg-05-winter"),
    ]),
}
# Warring Kingdoms saves a series of battle frames; this one has the Fire Fiends' hit and the burn.
WK_BATTLE_PREFERRED = "battle_06_"


def battle_frame(raw_dir):
    frames = sorted(f for f in os.listdir(raw_dir) if f.startswith("battle_"))
    if not frames:
        sys.exit("no battle frames in " + raw_dir)
    for f in frames:
        if f.startswith(WK_BATTLE_PREFERRED):
            return os.path.join(raw_dir, f)
    return os.path.join(raw_dir, frames[len(frames) * 2 // 3])


def main():
    game, raw_dir, shots_dir = sys.argv[1:4]
    size, pairs = SHOTS[game]
    for raw, name in pairs:
        src = battle_frame(raw_dir) if (game == "wk" and raw == "battle") else os.path.join(raw_dir, raw + ".png")
        img = Image.open(src).convert("RGB").resize(size, Image.LANCZOS)
        dst = os.path.join(shots_dir, name + ".webp")
        img.save(dst, "WEBP", quality=82, method=6)
        print("wrote", os.path.relpath(dst, os.path.dirname(shots_dir)), os.path.getsize(dst) // 1024, "KB")


if __name__ == "__main__":
    main()
