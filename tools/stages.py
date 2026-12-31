# The levels with rules of their own: the falling pieces, the ice tower, the
# river, the shaft, the headers and the pump (see race/block_well.gd and the
# others). Their scripts do most of the work: here goes the ground, where
# everything is and the numbers to play with. Used by gen_levels.py
import base64, random, struct

from levelgen2 import GROUND, STONE, LevelBuilder

T = 16


class Stage:
    """A level on one screen, or one screen wide: a background, tiles and nodes"""

    def __init__(self, number, script, theme, **props):
        self.number, self.script, self.theme, self.props = number, script, theme, props
        self.tiles, self.nodes, self.scenes = {}, [], {}

    def block(self, c0, c1, r0, r1):
        """Stone blocks, lighter along the top"""
        for col in range(c0, c1 + 1):
            for row in range(r0, r1 + 1):
                self.tiles[col, row] = (STONE, 7, 7 if row == r0 else 8)

    def ground(self, c0, c1, row, deep=6):
        for col in range(c0, c1 + 1):
            for r in range(row, row + deep):
                self.tiles[col, r] = (GROUND[self.theme], 1, 0 if r == row else 1)

    def node(self, name, scene, x, y, parent="Hazards", **props):
        self.scenes[scene.split("/")[-1].split(".")[0]] = scene
        key = scene.split("/")[-1].split(".")[0]
        extra = "".join(f"{k} = {v}\n" for k, v in props.items())
        self.nodes.append(f'[node name="{name}" parent="{parent}" instance=ExtResource("{key}")]\nposition = Vector2({x}, {y})\n{extra}')

    def write(self, path):
        data = bytearray(struct.pack("<H", 0))
        for (x, y), (src, ax, ay) in sorted(self.tiles.items()):
            data += struct.pack("<hhHHHH", x, y, src, ax, ay, 0)
        spawn = self.props.pop("spawn")
        props = "".join(f"{k} = {v}\n" for k, v in self.props.items())
        ext = "\n".join(f'[ext_resource type="PackedScene" path="res://{p}" id="{i}"]' for i, p in self.scenes.items())
        out = f'''[gd_scene format=4]

[ext_resource type="Script" path="res://race/{self.script}.gd" id="stage"]
[ext_resource type="TileSet" path="res://resources/level_tileset.tres" id="level_tileset"]
[ext_resource type="PackedScene" path="res://race/backgrounds/{self.theme}.tscn" id="background"]
{ext}

[node name="Level_{self.number}" type="Node2D"]
script = ExtResource("stage")
{props}
[node name="Background" parent="." instance=ExtResource("background")]

[node name="Spawn" type="Marker2D" parent="." groups=["spawn"]]
position = Vector2({spawn[0]}, {spawn[1]})

[node name="Hazards" type="Node2D" parent="."]

{chr(10).join(self.nodes)}
[node name="TileMapLayer" type="TileMapLayer" parent="."]
tile_map_data = PackedByteArray("{base64.b64encode(bytes(data)).decode()}")
tile_set = ExtResource("level_tileset")
'''
        open(path, "w", newline="\n").write(out)
        print(path, "stage")


FINISH = "race/finish_line.tscn"
COIN = "collectables/coin.tscn"
points = lambda spots: "PackedVector2Array(" + ", ".join(f"{x}, {y}" for x, y in spots) + ")"


def bloques():
    s = Stage(21, "block_well", "castle", spawn=(160, 638), floor_row=40, rim_row=16, schedule_seed=21, finish_limit=40.0,
              camera_offset="Vector2(0, -40)", music='"dark"')
    s.block(-3, 32, 40, 48)
    s.block(-3, 4, 16, 39)
    s.block(25, 32, 16, 39)
    s.node("FinishLine", FINISH, 40, 256, parent=".")
    s.node("FinishRight", FINISH, 440, 256, parent=".")
    return s


def lineas():
    s = Stage(27, "line_well", "night", spawn=(160, 638), floor_row=40, rim_row=18, schedule_seed=27, finish_limit=25.0,
              camera_offset="Vector2(0, -40)", music='"dark"')
    s.block(-3, 32, 40, 48)
    s.block(-3, 4, 18, 39)
    s.block(25, 32, 18, 39)
    s.node("FinishLine", FINISH, 40, 288, parent=".")
    s.node("FinishRight", FINISH, 440, 288, parent=".")
    return s


def emboscada():
    """Through the jungle and up the falls (see race/ambush.gd)"""
    s = Stage(28, "ambush", "forest", spawn=(140, 638), finish_limit=60.0, camera_offset="Vector2(0, -60)", camera_zoom=0.75)
    # The jungle: stretches of ground, and rivers you wade across
    ground = [(0, 38, 40), (61, 78, 40), (79, 96, 37), (97, 112, 40), (141, 165, 40), (166, 176, 36), (177, 190, 38),
              (217, 240, 40), (241, 256, 37), (257, 313, 40)]
    rivers = [(39, 60), (113, 140), (191, 216)]
    for c0, c1, row in ground + [(a, b, 43) for a, b in rivers]:
        s.ground(c0, c1, row, deep=50 - row)
    s.block(-16, -1, 20, 50)
    # The cliff, with the way in, and the shaft of the falls
    top = 40 - 72
    s.block(272, 287, top - 20, 35)
    s.block(314, 350, top, 50)
    s.props["rivers"] = points([(a * T, (b + 1) * T) for a, b in rivers])
    # (never up to the far bank: that's the way out of the water)
    planks = [(39 + i * 3, 40) for i in range(6)] + [(191 + i * 3 + (i > 3) * 2, 40) for i in range(7)]
    for i, (c, row) in enumerate(planks):
        s.node(f"Plank{i}", "race/hazards/falling_platform.tscn", c * T, row * T, tiles=3, shake_time=0.45, fall_time=0.35,
               fall_distance=40.0, respawn_time=1.4, bursts="true")
    rnd = random.Random(28)
    tin = "race/enemies/tin.tscn"
    n = 0
    def soldier(c, row, travel=0, right=False, **more):
        nonlocal n
        n += 1
        s.node(f"Tin{n}", tin, c * T + 8, row * T, travel=f"Vector2({travel * T}, 0)", phase=round(rnd.random(), 2),
               right=str(right).lower(), **more)
    # (travel 0: stands there and shoots)
    for c, row, travel in [(20, 40, 9), (33, 40, 0), (66, 40, 8), (86, 37, 0), (93, 37, 0), (100, 40, 9), (145, 40, 10), (156, 40, 0),
                           (170, 36, 0), (182, 38, 6), (222, 40, 10), (231, 40, 0), (246, 37, 6), (253, 37, 0), (30, 36, 0), (107, 36, 0),
                           (126, 36, 0), (160, 35, 0), (229, 36, 0)]:
        soldier(c, row, travel)
    totem = "race/enemies/totem.tscn"
    for i, (c, row, right) in enumerate([(74, 40, 0), (111, 40, 0), (189, 38, 0), (236, 40, 0)]):
        s.node(f"Totem{i}", totem, c * T + 8, row * T, phase=round(rnd.random(), 2))
    # Up the falls: ledges every four rows, some of them drifting logs
    ledges = [(28, 36, 5), (105, 36, 5), (118, 40, 4), (124, 36, 5), (132, 39, 4), (158, 35, 5), (199, 35, 6), (227, 36, 5)]
    logs = []
    for k in range(1, 18):
        row = 40 - 4 * k
        if k in (4, 8, 13):
            logs.append((288 + 3, row, 5))
        elif k == 9:
            ledges.append((288 + 7, row, 12))
        elif k == 16:
            ledges.append((288 + 14, row, 6))
        elif k == 17:
            ledges.append((288 + 19, row, 7))
        elif k in (2, 6, 11, 15):
            ledges.append((288 + 10, row, 6))
        else:
            ledges += [(288 + 3, row, 5), (288 + 18, row, 5)]
    vectors = lambda rows: "PackedVector3Array(" + ", ".join(f"{c * T}, {r * T}, {w * T}" for c, r, w in rows) + ")"
    s.props["ledges"], s.props["logs"] = vectors(ledges), vectors(logs)
    for i, (c, row) in enumerate([(64, 40), (67, 40), (119, 35), (143, 40), (145, 40), (202, 35), (264, 40), (266, 40), (268, 40), (301, 4), (304, 4)]):
        s.node(f"ItemBox{i}", "race/powerups/item_box.tscn", c * T + 8, row * T - 12)
    for i, (k, right) in enumerate([(3, True), (7, False), (10, True), (12, False), (14, True)]):
        s.node(f"Spitter{i}", totem, (288 if right else 313) * T + 8, (40 - 4 * k) * T, right=str(right).lower(), reach=190,
               phase=round(i * 0.37 % 1, 2))
    for k, c in ((3, 288), (7, 311), (10, 288), (12, 311), (14, 288)):
        ledges.append((c, 40 - 4 * k, 3))
    s.props["ledges"] = vectors(ledges)
    for i, x in enumerate([86, 206, 328, 150, 270]):
        for half in range(2):
            s.node(f"Boulder{i}_{half}", "race/enemies/boulder.tscn", 288 * T + x, (top - 6) * T, travel=f"Vector2(0, {76 * T})",
                   speed=135.0, phase=round((i * 0.23 + half * 0.5) % 1, 2))
    for i, (c, row) in enumerate([(63, 40), (142, 40), (218, 40), (262, 40), (291, 40), (300, 4)]):
        s.node(f"Flag{i}", "race/checkpoint.tscn", c * T, row * T, parent=".")
    coins = [(c, 39) for c in (10, 12, 14, 104, 106, 148, 150, 224, 226)] + [(c, 34) for c in (118, 120, 122, 200, 201, 203)] \
        + [(301, 40 - 4 * k - 1) for k in (2, 6, 11, 15)] + [(293, 40 - 4 * k - 1) for k in (1, 5)] + [(308, 40 - 4 * k - 1) for k in (3, 7, 10)]
    for i, (c, row) in enumerate(coins):
        s.node(f"Coin{i}", COIN, c * T, row * T)
    # Trees and bushes
    for c in (3, 24, 70, 90, 109, 151, 174, 220, 249, 260):
        row = next(r for a, b, r in ground if a <= c <= b)
        for dx in range(1):
            for dy in range(3):
                s.tiles[c, row - 3 + dy] = (GROUND["forest"], 2, 3 + dy)
    for c in (6, 17, 64, 82, 99, 147, 178, 231, 243, 266, 320, 338):
        row = next((r for a, b, r in ground if a <= c <= b), top)
        s.tiles[c, row - 1] = (GROUND["forest"], (3, 6, 5)[c % 3], 6)
    s.node("FinishLine", FINISH, 328 * T, top * T, parent=".")
    return s


# From the ground up: o = ice (breaks), X = stone (doesn't)
TEMPANO = """
oooooooooooooooooooooooooo
XXooooooooooooooooooooooXX
ooooooXXXXooooooXXXXoooooo
XXXXooooooooXXooooooooXXXX
ooooooooXXXXXXXXXXoooooooo
XXooooXXooooXXooooXXooooXX
XXXXXXooooooooooooooXXXXXX
ooooXXXXXXooooooXXXXXXoooo
XXooooooXXXXXXXXXXooooooXX
XXXXXXXXooooXXooooXXXXXXXX
ooooXXXXXXXXooXXXXXXXXoooo
XXXXXXXXXXooooooXXXXXXXXXX
ooooXXXXXXXXXXXXXXXXXXoooo
XXooooooXXXXooooXXXXXXXXXX
XXXXXXXXXXXXXXooooXXXXXXXX
XXXXooooXXXXXXXXXXXXooooXX
ooXXXXXXXXXXooXXXXXXXXXXoo
XXXXXXoooo....ooooXXXXXXXX
XXooXXXXXX....XXXXXXXXooXX
XXXXXXXXooooXXXXXXXXXXXXXX
XXXXXXXXXXXXXXXXXXXXooooXX
ooooXXXXXXXXXXXXXXXXXXXXXX
XXXXXXXXXXXXooXXXXXXXXXXXX
XXXXooXXXXXXXXXXXXXXooXXXX""".split()


def tempano():
    rise = 4
    s = Stage(22, "ice_tower", "snow", spawn=(112, 638), ground_row=40, rise=rise, finish_limit=60.0,
              floors="PackedStringArray(" + ", ".join(f'"{f}"' for f in TEMPANO) + ")", camera_offset="Vector2(0, -44)")
    s.block(-3, 32, 40, 48)
    top = 40 - rise * len(TEMPANO)
    s.block(-3, 1, top - 8, 39)
    s.block(28, 32, top - 8, 39)
    y = lambda f: (40 - (f + 1) * rise) * T
    for i, (f, x, travel, speed) in enumerate([(1, 60, 150, 50), (3, 420, -170, 58), (4, 70, 120, 60), (6, 260, 160, 66),
                                               (7, 200, -130, 66), (9, 60, 200, 74), (10, 420, -180, 74), (12, 120, 200, 80), (13, 400, -200, 80),
                                               (15, 60, 240, 84), (16, 300, -200, 84), (19, 80, 260, 90), (20, 420, -260, 90), (21, 60, 300, 96), (22, 420, -300, 96)]):
        s.node(f"Penguin{i}", "race/enemies/penguin.tscn", x, y(f), travel=f"Vector2({travel}, 0)", speed=speed, phase=round(i * .23 % 1, 2))
    s.node("FinishLine", FINISH, 408, top * T, parent=".")
    return s


def contramano():
    b = LevelBuilder("Level_23", "day", seed=23)
    b.script = "fish_river"
    b.run(16, decor=False)
    banks = []
    for i, wide in enumerate((26, 34, 40, 44, 48, 40, 52, 56)):
        b.run(4, decor=False)
        x0 = b.x
        b.node("River", "lava", b.px(x0), b.row * T + 6, tiles=wide, depth=64.0, water="true")
        b.kill_under(x0, x0 + wide - 1, b.row)
        banks.append((x0 * T, (x0 + wide) * T))
        for c in range(x0 + 5, x0 + wide - 3, 6):
            b.coin(b.px(c), b.row * T - 44)
        b.x += wide
        b.run(4, decor=False)
        if i < 7:
            b.flag()
            b.run(8)
            if i in (1, 3, 5):
                b.item_boxes()
    b.run(6)
    b.finish()
    b.root_extra = f"rivers = {points(banks)}\nwater_y = {b.row * T + 6}.0\nschedule_seed = 23\n"
    return b


def precipicio():
    s = Stage(24, "deep_fall", "cave", spawn=(120, 640), start_y=640.0, depth=7600.0, schedule_seed=24, finish_limit=30.0,
              camera_offset="Vector2(0, 74)", music='"dark"')
    return s


def jueguitos():
    s = Stage(25, "headers", "sunset", spawn=(30, 236), duration=60.0,
              starts=points([(30 + i * 60, 237) for i in range(8)]))
    s.ground(-3, 32, 15)
    for r in range(2, 5):
        for c in range(-1, 31):
            s.tiles[c, r - 1] = (STONE, 7, 9 if r == 4 else 8)
    s.tiles = {k: ((v[0], v[1], v[2])) for k, v in s.tiles.items()}
    return s


def a_inflar():
    s = Stage(26, "pump_up", "day", spawn=(16, 144), duration=45.0, finish_limit=12.0,
              starts=points([(20 + i % 4 * 120, 134 if i < 4 else 253) for i in range(8)]))
    s.ground(-3, 32, 16, 4)
    for c in range(-1, 31):
        s.tiles[c, 8] = (GROUND["day"], 4, 0)
    return s


def trapecios():
    """The big top (see race/circus.gd): stands, and what's between them"""
    s = Stage(29, "circus", "circus", spawn=(120, 462), finish_limit=60.0, camera_zoom=0.75, music='"circus"')
    top, ground = 29, 37
    stands, trapezes, tramps, rings, coins = [], [], [], [], []
    rnd = random.Random(29)
    x = 0
    def stand(tiles):
        nonlocal x
        c0 = round(x / T)
        s.block(c0, c0 + tiles - 1, top, ground - 1)
        stands.append((c0 * T, (c0 + tiles) * T, top * T))
        x = (c0 + tiles) * T
        return c0
    def swings(gaps, rope=(112, 124), wide=(.8, .92), under=(), fire=()):
        """A row of trapezes: px between them, which ones have a trampoline below and which a ring of fire after"""
        nonlocal x
        x += 105
        for i in range(len(gaps) + 1):
            trapezes.append((x, rnd.randint(*rope), round(rnd.uniform(*wide), 2)))
            if i in under:
                tramps.append((x + (gaps[i] // 2 if i < len(gaps) else 40), 64))
            if i < len(gaps):
                if i in fire:
                    rings.append((x + gaps[i] // 2 + 4, 412, 12 + 3 * len(rings)))
                else:
                    coins.extend([(x + gaps[i] // 2 + d, 400 + abs(d) // 3) for d in (-18, 0, 18)])
                x += gaps[i]
        x += 125
    c = stand(24)
    swings([185, 190], under=(0, 1, 2))
    c = stand(10)
    s.node("Flag0", "race/checkpoint.tscn", (c + 2) * T, top * T, parent=".")
    s.node("Box0", "race/powerups/item_box.tscn", (c + 6) * T, top * T - 12)
    swings([195, 205, 200], wide=(.85, .98), under=(1, 3))
    c = stand(10)
    s.node("Flag1", "race/checkpoint.tscn", (c + 2) * T, top * T, parent=".")
    # From trampoline to trampoline
    x += 105
    for i in range(4):
        tramps.append((x, 64))
        coins += [(x + 95 + d, 440 + abs(d) // 3) for d in (-18, 0, 18)] if i < 3 else []
        x += 190
    x -= 100
    c = stand(10)
    s.node("Flag2", "race/checkpoint.tscn", (c + 2) * T, top * T, parent=".")
    s.node("Box1", "race/powerups/item_box.tscn", (c + 6) * T, top * T - 12)
    s.node("Box2", "race/powerups/item_box.tscn", (c + 7) * T + 8, top * T - 12)
    swings([205, 210, 205], wide=(.9, 1.0), under=(1,), fire=(0, 2))
    c = stand(9)
    s.node("Flag3", "race/checkpoint.tscn", (c + 2) * T, top * T, parent=".")
    swings([190, 210, 195, 205], rope=(92, 128), wide=(.9, 1.05), under=(2,))
    c = stand(9)
    s.node("Flag4", "race/checkpoint.tscn", (c + 2) * T, top * T, parent=".")
    s.node("Box3", "race/powerups/item_box.tscn", (c + 6) * T, top * T - 12)
    swings([205, 215, 200], rope=(100, 128), wide=(.95, 1.05), fire=(0, 2))
    c = stand(44)
    s.node("FinishLine", FINISH, (c + 14) * T, top * T, parent=".")
    s.ground(-4, c + 60, ground, 4)
    s.block(c + 24, c + 60, 14, ground + 2)
    for i, (cx, cy) in enumerate(coins):
        s.node(f"Coin{i}", COIN, cx, cy)
    v3 = lambda rows: "PackedVector3Array(" + ", ".join(", ".join(str(v) for v in r) for r in rows) + ")"
    s.props["trapezes"], s.props["rings"], s.props["stands"] = v3(trapezes), v3(rings), v3(stands)
    s.props["trampolines"] = points(tramps)
    return s


STAGES = {21: bloques, 22: tempano, 23: contramano, 24: precipicio, 25: jueguitos, 26: a_inflar, 27: lineas, 28: emboscada, 29: trapecios}
