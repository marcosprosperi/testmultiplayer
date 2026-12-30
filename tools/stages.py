# The levels with rules of their own: the falling pieces, the ice tower, the
# river, the shaft, the headers and the pump (see race/block_well.gd and the
# others). Their scripts do most of the work: here goes the ground, where
# everything is and the numbers to play with. Used by gen_levels.py
import base64, struct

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
points = lambda spots: "PackedVector2Array(" + ", ".join(f"{x}, {y}" for x, y in spots) + ")"


def bloques():
    s = Stage(21, "block_well", "castle", spawn=(160, 638), floor_row=40, rim_row=20, schedule_seed=21, finish_limit=40.0,
              camera_offset="Vector2(0, -40)", music='"dark"')
    s.block(-3, 32, 40, 48)
    s.block(-3, 4, 20, 39)
    s.block(25, 32, 20, 39)
    s.node("FinishLine", FINISH, 40, 320, parent=".")
    s.node("FinishRight", FINISH, 440, 320, parent=".")
    return s


def lineas():
    s = Stage(27, "line_well", "night", spawn=(160, 638), floor_row=40, rim_row=22, schedule_seed=27, finish_limit=25.0,
              camera_offset="Vector2(0, -40)", music='"dark"')
    s.block(-3, 32, 40, 48)
    s.block(-3, 4, 22, 39)
    s.block(25, 32, 22, 39)
    s.node("FinishLine", FINISH, 40, 352, parent=".")
    s.node("FinishRight", FINISH, 440, 352, parent=".")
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


STAGES = {21: bloques, 22: tempano, 23: contramano, 24: precipicio, 25: jueguitos, 26: a_inflar, 27: lineas}
