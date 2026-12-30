# The balloon levels (see race/balloon_arena.gd): a single screen of 30 x 17
# tiles, drawn here as a map. Used by gen_levels.py
#
#   #  ground        =  floating platform     |  pillar
#   C  thundercloud  F  fireball coming out of the lava
#   1-8  where each racer starts (standing on what's right below)
#
# The first 3 rows are left free: the board with the balloons goes there.
import base64, struct

from levelgen2 import GROUND

T = 16
WATER = 250     # y of the water or the lava


class Arena:
    def __init__(self, number, theme, rows, **props):
        self.number, self.theme, self.props = number, theme, props
        self.rows = [r.ljust(30, ".") for r in rows.split()]
        assert len(self.rows) == 17 and all(len(r) == 30 for r in self.rows), number

    def at(self, col, row):
        # The sides go on out of the screen: you come back on the other side
        return self.rows[min(row, 16)][min(max(col, 0), 29)] if row >= 0 else "."

    def tiles(self):
        src, out = GROUND[self.theme], {}
        for row in range(18):
            for col in range(-3, 33):
                c = self.at(col, row)
                if c == "#":
                    side = 0 if self.at(col - 1, row) != "#" else (2 if self.at(col + 1, row) != "#" else 1)
                    out[col, row] = (src, side, 0 if self.at(col, row - 1) != "#" else 1)
                elif c == "=":
                    solid = lambda x: self.at(x, row) in "="
                    out[col, row] = (src, 3 if not solid(col - 1) else (5 if not solid(col + 1) else 4), 0)
                elif c == "|":
                    out[col, row] = (src, 6, 1)
        return out

    def spots(self, chars):
        return [(col * T + 8, row * T) for ch in chars for row in range(17) for col in range(30) if self.rows[row][col] == ch]

    def write(self, path):
        data = bytearray(struct.pack("<H", 0))
        for (x, y), (src, ax, ay) in sorted(self.tiles().items()):
            data += struct.pack("<hhHHHH", x, y, src, ax, ay, 0)
        vectors = lambda points: "PackedVector2Array(" + ", ".join(f"{x}, {y}" for x, y in points) + ")"
        starts = [(x, y + T) for x, y in self.spots("12345678")]
        assert len(starts) == 8
        clouds = [(x, y + T) for x, y in self.spots("C")]
        lava = self.theme == "volcano"
        fire = "\n".join(f'''[node name="Fireball{i}" parent="Hazards" instance=ExtResource("fireball")]
position = Vector2({x}, {WATER + 6})
travel = Vector2(0, -{self.props.get("fire_height", 100)})
period = 4.4
phase = {round(i * 0.37 % 1, 2)}
''' for i, (x, _) in enumerate(self.spots("F")))
        extra = "".join(f"{k} = {v}\n" for k, v in self.props.items() if k != "fire_height")
        out = f'''[gd_scene format=4]

[ext_resource type="Script" path="res://race/balloon_arena.gd" id="arena"]
[ext_resource type="TileSet" path="res://resources/level_tileset.tres" id="level_tileset"]
[ext_resource type="PackedScene" path="res://race/backgrounds/{self.theme}.tscn" id="background"]
[ext_resource type="PackedScene" path="res://race/hazards/lava.tscn" id="lava"]
[ext_resource type="PackedScene" path="res://race/enemies/fireball.tscn" id="fireball"]

[node name="Level_{self.number}" type="Node2D"]
script = ExtResource("arena")
starts = {vectors(starts)}
duration = 75.0
clouds = {vectors(clouds)}
{extra}
[node name="Background" parent="." instance=ExtResource("background")]

[node name="Spawn" type="Marker2D" parent="." groups=["spawn"]]
position = Vector2({starts[0][0]}, {starts[0][1]})

[node name="Hazards" type="Node2D" parent="."]

{fire}
[node name="Water" parent="." instance=ExtResource("lava")]
position = Vector2(-48, {WATER})
tiles = 36
water = {"false" if lava else "true"}

[node name="TileMapLayer" type="TileMapLayer" parent="."]
tile_map_data = PackedByteArray("{base64.b64encode(bytes(data)).decode()}")
tile_set = ExtResource("level_tileset")
'''
        open(path, "w").write(out)
        print(path, "arena")


# Open air and calm water: learn to fly, mind the fish
laguna = lambda: Arena(18, "day", """
..............................
..............................
..............................
..............................
..............................
......====..........====......
..............................
.............7..8.............
............======............
..............................
..............................
=====....................=====
..............................
..............................
.1..2..3..............4..5..6.
########..............########
########..............########""", schedule_seed=18, hen_every=14.0, fish_every=7.0)

# Steps going up to where the thunder is: the best ones are up there too
tormenta = lambda: Arena(19, "night", """
..............................
..............................
..............................
.........C..........C.........
..............................
====......................====
..............................
..........==......==..........
....5.6................7.8....
....====..............====....
..............................
.............====.............
..............................
..............................
.1..2....................3..4.
######..................######
######..................######""", schedule_seed=19, hen_every=11.0, fish_every=8.0, spark_every=8.0)

# Tight corners between hanging pillars, with the lava alive below
caldera = lambda: Arena(20, "volcano", """
..............................
..............................
..............................
..............C...............
..............................
.....=====..........=====.....
.......|..............|.......
.......|..............|.......
.......|...5.....6....|.......
==........===...===.........==
..............................
..............................
....7.....................8...
...====................====...
.1..2...F............F...3..4.
#####....................#####
#####....................#####""", schedule_seed=20, hen_every=8.0, fish_every=0.0, spark_every=8.0,
                         fire_height=105, music='"dark"')

ARENAS = {18: laguna, 19: tormenta, 20: caldera}
