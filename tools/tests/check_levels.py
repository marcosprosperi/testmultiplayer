# Things that would look wrong in a level: something hanging from nothing, a
# flag right before the finish line, or a coin nobody can get.  Usage: python3 tools/tests/check_levels.py
import base64, glob, re, struct, sys

HANG = {"crusher": lambda y, p: y - 80 - 32 - float(p.get("chain_length", 200)), "mace": lambda y, p: y,
        "spider": lambda y, p: y - 13}      # y in pixels where the chain or thread starts
JUMP = 100           # px from the floor to the highest coin a jump gets (the body helps)
bad = hanging = coins = 0
for path in sorted(glob.glob("scenes/level_*.tscn")):
    text = open(path).read()
    if "balloon_arena.gd" in text:      # one screen, no finish line
        continue
    tiles = set()
    for data in re.findall(r'tile_map_data = PackedByteArray\("([^"]*)"\)', text):
        raw = base64.b64decode(data)
        for i in range(2, len(raw), 12):
            x, y, source, _, row, _ = struct.unpack_from("<hhHHHH", raw, i)
            if source == 14 or row < 3:     # (trees, flowers and vines aren't solid)
                tiles.add((x, y))
    flags, finish = [], None
    rope, movers, found = "rope_course.gd" in text, [], []
    for banks, water in re.findall(r"rivers = PackedVector2Array\((.*)\)\nwater_y = ([\d.]+)", text):     # the fish's backs
        banks = [float(v) for v in banks.split(",")]
        movers += [(x0, x1, float(water) - 7 - JUMP, float(water) - 7) for x0, x1 in zip(banks[::2], banks[1::2])]
    for spots in re.findall(r"(?:ledges|logs) = PackedVector3Array\((.*)\)", text):     # ledges you jump up through
        spots = [float(v) for v in spots.split(",")]
        movers += [(x - 80, x + w + 80, y - JUMP, y) for x, y, w in zip(spots[::3], spots[1::3], spots[2::3])]
    for spots in re.findall(r"trapezes = PackedVector3Array\((.*)\)", text):     # you fly from one to the next
        spots = [float(v) for v in spots.split(",")]
        movers += [(x - 230, x + 230, 360, 470) for x in spots[::3]]
    for spots in re.findall(r"trampolines = PackedVector2Array\((.*)\)", text):
        spots = [float(v) for v in spots.split(",")]
        movers += [(x - 130, x + 130, 400, 576) for x in spots[::2]]
    for x, y, height in re.findall(r'position = Vector2\(([-\d.]+), ([-\d.]+)\)\nscript = ExtResource\("column"\)\ntop_height = ([\d.]+)', text):
        movers.append((float(x) - 130, float(x) + 130, float(y) - float(height), float(y)))
    for scene, x, y, rest in re.findall(r'instance=ExtResource\("(\w+)"\)\]\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)\n((?:\w+ = .*\n?)*)', text):
        x, y = float(x), float(y)
        if scene == "checkpoint":
            flags.append((x, y))
        elif scene in ("race_finish", "finish_line"):
            finish = (x, y)
        elif scene == "coin":
            found.append((x, y))
        elif scene in ("falling", "moving", "croc"):
            props = dict(re.findall(r"(\w+) = (.*)", rest))
            dx, dy = (float(v) for v in re.findall(r"[-\d.]+", props.get("travel", "Vector2(0, 0)")[7:]))
            movers.append((x + min(dx, 0) - 90, x + max(dx, 0) + 150, y + min(dy, 0) - JUMP, y + max(dy, 0)))
        elif scene in HANG:
            hanging += 1
            top = HANG[scene](y, dict(re.findall(r"(\w+) = (.*)", rest)))
            if (int(x // 16), int(top // 16) - 1) not in tiles:
                bad += 1
                print(f"{path}: {scene} at {x:.0f}, {y:.0f} hangs from nothing")
    for x, y in found:
        coins += 1
        col = int(x // 16)
        buried = any((int((x + dx) // 16), int((y + dy) // 16)) in tiles for dx in (-4, 4) for dy in (-5, 4))
        # Somewhere to jump from: a floor under it or a bit to the side
        near = any((c, r) in tiles and (c, r - 1) not in tiles for c in range(col - 5, col + 6)
                   for r in range(int(y // 16), int((y + JUMP) // 16) + 1) if 0 <= r * 16 - y <= JUMP)
        ride = any(x0 <= x <= x1 and y0 <= y <= y1 for x0, x1, y0, y1 in movers)
        if buried or not (rope or near or ride):
            bad += 1
            print(f"{path}: coin at {x:.0f}, {y:.0f} {'inside the rock' if buried else 'out of reach'}")
    for x, y in flags:
        if abs(x - finish[0]) < 500 and abs(y - finish[1]) < 100:
            bad += 1
            print(f"{path}: flag {finish[0] - x:.0f} px from the finish line")
print(f"{hanging} hanging things, {coins} coins, {bad} problems")
sys.exit(bool(bad))
