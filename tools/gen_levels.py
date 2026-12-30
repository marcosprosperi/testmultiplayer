# Builds the race levels with levelgen2. Usage: gen_levels.py <scenes dir> [level numbers]
import hashlib
import sys
from arenas import ARENAS
from stages import STAGES
from levelgen2 import LevelBuilder, STONE

OUT = sys.argv[1]


# How a level is put together: it has ONE idea of its own. First you meet it
# where nothing can go wrong, then it gets serious, then it comes with a twist
# (mixed with something else, over a pit...), and the last stretch is the exam.
# Hard stretches alternate with quiet ones (coins, a flag, boxes), and there is
# a high road now and then: quicker, with prizes, and easier to fall from.


def level1():
    """Pradera (easy): who's who. Hens to stomp, the snail that throws you up to the high road, and the first ram"""
    b = LevelBuilder("Level_1", "day", "grass", uid="uid://bxwdv7rjp1mf5", seed=11)
    b.run(20)
    b.item_boxes()
    # Meet the hen, alone, then two
    b.enemies_run(["hen"])
    b.gap(4)
    b.enemies_run(["hen", "hen"])
    b.run(10, coins=True)
    # Meet the snail: the coins above say what she's for
    b.high_road(["hen"], spring=True)
    b.stairs(3, up=True)
    b.checkpoint()
    b.valley(["hen", "hen"])
    b.gap(5)
    b.spikes_run(groups=2, length=2)
    b.high_road(["hen", "spiky"], spring=True)
    # Meet the ram, in his own field
    b.checkpoint()
    b.enemies_run(["ram"])
    b.gap(6)
    b.bridge(planks=3)
    b.terraces(["hen", "spiky", "hen"], up=False)
    b.high_road(["ram", "hen"])
    b.checkpoint()
    b.islands(["hen", None, "hen"])
    b.climb(levels=2)
    b.valley(["ram", "hen"], width=17)
    b.high_road(["spiky", "hen", "ram"], spring=True)
    b.checkpoint()
    b.gap(12, "mover")
    b.drop(rows=8)
    # The exam: all of them
    b.islands(["hen", "spiky"])
    b.terraces(["hen", "ram"], up=True)
    b.bridge(planks=4)
    b.enemies_run(["hen", "ram", "hen"])
    b.finish()
    return b


def level2():
    """Atardecer (medium): rams. In a field, in a hollow, on islands, coming down the hill"""
    b = LevelBuilder("Level_2", "sunset", "grass", uid="uid://cibp8iksdlty", seed=22)
    b.run(20)
    b.item_boxes()
    b.enemies_run(["ram"])
    b.gap(6)
    b.valley(["ram", "ram"], width=17)
    b.high_road(["ram", "hen"])
    b.checkpoint()
    b.islands(["hen", "ram"], width=16)
    b.terraces(["ram", "ram", "ram"], width=18)
    b.gap(7, "saw")
    b.bridge(planks=5)
    b.checkpoint()
    b.enemies_run(["hawk", "ram"])
    b.drop(rows=10)
    b.high_road(["ram", "spiky", "ram"], spring=True)
    b.crusher_hall(count=3)
    b.checkpoint()
    b.valley(["spiky", "ram", "spiky"], width=17)
    b.gap(12, "mover")
    b.islands(["ram", "ram"], width=16)
    b.climb(levels=3)
    b.cannon_run()
    b.checkpoint()
    b.terraces(["ram", "hawk", "ram"], width=18, up=False)
    b.bridge(planks=6)
    b.enemies_run(["ram", "ram", "hawk"], space=13)
    b.finish()
    return b


def level3():
    """Cielo (medium): up. Balloons, springs and hawks between islands"""
    b = LevelBuilder("Level_3", "sky", "grass", seed=33)
    b.root_extra = "camera_offset = Vector2(0, -60)\nbackground_color = Color(0.49, 0.75, 0.9, 1)\n"
    b.run(20)
    b.item_boxes()
    b.islands([None, "hen", None], width=9)
    b.high_road(["hawk"], spring=True)
    b.balloon_shaft(height_rows=40)
    b.checkpoint()
    b.islands(["hawk", "bee"], width=15)
    b.gap(12, "mover")
    b.high_road(["hawk", "spiky"])
    b.balloon_shaft(height_rows=36)
    b.checkpoint()
    b.bridge(planks=5)
    b.terraces(["hawk", "bat", "hawk"], width=17)
    b.gap(12, "mover")
    b.high_road(["bee", "hawk"], spring=True)
    b.balloon_shaft(height_rows=36)
    b.checkpoint()
    b.islands(["bat", "hawk", "bee"], width=15, gaps=(5, 6))
    b.bridge(planks=6, tiles=3)
    b.enemies_run(["hawk", "hawk"])
    b.finish()
    return b


def level4():
    """Mazmorra (hard): spiders dropping from the ceiling, between crushers and trap doors"""
    b = LevelBuilder("Level_4", "cave", "stone", seed=44)
    b.root_extra = "background_color = Color(0.12, 0.1, 0.11, 1)\nmusic = \"dark\"\n"
    b.run(20)
    b.item_boxes()
    b.enemies_run(["spider"])
    b.enemies_run(["spider", "spider"], space=9)
    b.gap(6)
    b.crusher_hall(count=3)
    b.checkpoint()
    b.islands(["spider", "spiky", "spider"], width=13)
    door = b.uname("TrapDoor")
    b.button([door])
    b.run(16)
    b.gap(8, "trapdoor", name=door)
    b.high_road(["spider", "spiky"])
    b.drop(rows=10)
    b.checkpoint()
    b.valley(["spider", "spider", "spiky"], width=14)
    b.bridge(planks=5)
    b.crusher_hall(count=4, spacing=8)
    b.climb(levels=3)
    b.checkpoint()
    b.enemies_run(["mace", "spider"])
    b.gap(7, "saw")
    b.terraces(["spider", "bat", "spider"], width=15, up=False)
    b.retractable_run(auto=True)
    b.high_road(["spider", "mace", "spiky"])
    b.checkpoint()
    b.islands(["spider", "spider"], width=11, gaps=(5, 6))
    door2 = b.uname("TrapDoor")
    b.button([door2])
    b.run(14)
    b.gap(8, "trapdoor", name=door2)
    b.enemies_run(["spider", "spider", "spider"], space=7)
    b.bridge(planks=6, tiles=3)
    b.crusher_hall(count=3, spacing=8)
    b.finish()
    return b


def level5():
    """Noche (hard): bats and elevators. Everything hangs in the air and nothing waits for you"""
    b = LevelBuilder("Level_5", "night", "grass", seed=55)
    b.root_extra = "background_color = Color(0.05, 0.06, 0.15, 1)\nmusic = \"dark\"\n"
    b.run(20)
    b.item_boxes()
    b.enemies_run(["bat"])
    b.islands(["bat", None, "bat"], width=12)
    b.climb(levels=3, elevator=True)
    b.bridge(planks=5)
    b.checkpoint()
    b.high_road(["bat", "mole"], spring=True)
    b.gap(14, "mover")
    b.islands(["mole", "bat"], width=14)
    b.drop(rows=12)
    b.checkpoint()
    b.valley(["mole", "bat", "mole"])
    b.gap(7, "saw")
    b.climb(levels=4, elevator=True)
    b.pillars(count=5, width=3)
    b.bridge(planks=6)
    b.checkpoint()
    b.enemies_run(["ram", "bat", "mole"])
    b.gap(14, "mover")
    b.high_road(["bat", "ram"])
    b.terraces(["bat", "mole", "bat"], up=False)
    b.checkpoint()
    b.islands(["bat", "ram", "bat"], width=16, gaps=(5, 6))
    b.climb(levels=3, elevator=True)
    b.gap(7, "saw")
    b.bridge(planks=7, tiles=3)
    b.enemies_run(["mole", "bat", "ram"], space=13)
    b.finish()
    return b


def level6():
    """Bosque (easy): the moles' garden, with frogs and bees"""
    b = LevelBuilder("Level_6", "forest", "grass", seed=66)
    b.root_extra = "background_color = Color(0.45, 0.68, 0.85, 1)\n"
    b.run(20)
    b.item_boxes()
    b.enemies_run(["mole"])
    b.gap(5)
    b.enemies_run(["frog", "mole"])
    b.high_road(["frog"], spring=True)
    b.checkpoint()
    b.valley(["mole", "frog"])
    b.stairs(3, up=True)
    b.enemies_run(["bee", "mole"])
    b.run(12, coins=True)
    b.bridge(planks=3)
    b.checkpoint()
    b.terraces(["frog", "mole", "frog"])
    b.high_road(["bee", "mole"])
    b.drop(rows=10)
    b.spikes_run(groups=2, length=2)
    b.checkpoint()
    b.islands(["mole", "frog", None], width=14, gaps=(4, 4))
    b.valley(["bee", "mole", "frog"])
    b.run(12, coins=True)
    b.gap(12, "mover")
    b.high_road(["mole", "mole"], spring=True)
    b.checkpoint()
    b.climb(levels=2)
    b.islands(["frog", "mole"], width=14)
    b.terraces(["mole", "bee"], up=False)
    b.enemies_run(["mole", "frog", "mole"])
    b.finish()
    return b


def level7():
    """Nieve (medium): a snowball fight. Snowmen on hills, across pits and on ledges, and ice under your feet"""
    b = LevelBuilder("Level_7", "snow", "snow", seed=77)
    b.root_extra = "background_color = Color(0.75, 0.85, 0.95, 1)\n"
    b.run(20)
    b.item_boxes()
    b.hill("snowman", steps=2)
    b.ice_run(26, ["penguin"])
    b.gap(6)
    b.hill("snowman", steps=3)
    b.checkpoint()
    b.across("snowman", width=6)
    b.valley(["penguin", "spiky"], width=17)
    b.ice_run(28)
    b.perch("snowman", count=2)
    b.checkpoint()
    b.drop(rows=10)
    b.high_road(["penguin", "snowman"], spring=True)
    b.bridge(planks=5)
    b.islands(["penguin", "snowman"], width=16)
    b.checkpoint()
    b.ice_run(30, ["penguin", "penguin"])
    b.hill("snowman", steps=4)
    b.gap(12, "mover")
    b.high_road(["snowman", "penguin"])
    b.drop(rows=12)
    b.checkpoint()
    b.across("snowman", width=8)
    b.ice_run(24, ["penguin"])
    b.perch("snowman", count=3)
    b.bridge(planks=5)
    b.hill("snowman", steps=3)
    b.finish()
    return b


def level8():
    """Volcan (hard): imps throwing fire over the lava, and the lava throws some of its own"""
    b = LevelBuilder("Level_8", "volcano", "volcano", seed=88)
    b.root_extra = "background_color = Color(0.2, 0.07, 0.07, 1)\nmusic = \"dark\"\n"
    b.run(20)
    b.item_boxes()
    b.lava_run(pits=2)
    b.hill("imp", steps=2)
    b.across("imp", width=6)
    b.checkpoint()
    b.lava_run(pits=3)
    b.islands(["spiky", "imp"], width=14)
    b.bridge(planks=5)
    b.crusher_hall(count=3)
    b.checkpoint()
    b.high_road(["imp", "spiky"])
    b.drop(rows=10)
    b.valley(["frog", "spiky"])
    b.pillars(count=5, width=3)
    b.hill("imp", steps=3)
    b.checkpoint()
    b.lava_run(pits=3)
    b.perch("imp", count=2)
    b.gap(14, "mover")
    b.islands(["imp", "bat", "imp"], width=14, gaps=(5, 6))
    b.checkpoint()
    b.high_road(["spiky", "imp"], spring=True)
    b.drop(rows=10)
    b.golem()
    b.checkpoint()
    b.across("imp", width=8)
    b.bridge(planks=6, tiles=3)
    b.lava_run(pits=3)
    b.finish()
    return b


def level9():
    """Castillo (hard): ghosts and skeletons, up to the hall of the golem"""
    b = LevelBuilder("Level_9", "castle", "stone", seed=99)
    b.stone_row = 12
    b.root_extra = "background_color = Color(0.1, 0.06, 0.16, 1)\nmusic = \"dark\"\n"
    b.run(20)
    b.item_boxes()
    b.enemies_run(["ghost"])
    b.hill("skeleton", steps=2)
    door = b.uname("TrapDoor")
    b.button([door])
    b.run(16)
    b.gap(8, "trapdoor", name=door)
    b.enemies_run(["ghost", "skeleton"])
    b.checkpoint()
    b.islands(["ghost", "spiky"], width=14)
    b.crusher_hall(count=3)
    b.high_road(["skeleton", "ghost"])
    b.drop(rows=10)
    b.checkpoint()
    b.across("skeleton", width=7)
    b.enemies_run(["mace", "ghost"])
    b.bridge(planks=5)
    b.valley(["ghost", "bat", "ghost"])
    b.checkpoint()
    b.climb(levels=3)
    b.hill("skeleton", steps=3)
    b.gap(12, "mover")
    b.enemies_run(["mace", "skeleton"])
    b.golem()
    b.checkpoint()
    b.drop(rows=12)
    b.retractable_run(auto=True)
    b.islands(["ghost", "skeleton", "ghost"], width=14)
    b.high_road(["mace", "ghost"])
    b.checkpoint()
    b.crusher_hall(count=4, spacing=8)
    b.bridge(planks=6, tiles=3)
    b.golem()
    b.finish()
    return b


def level10():
    """Infierno (extreme, ~30 s): no floor to rest on. Imps, falling planks and the golem at the gate"""
    b = LevelBuilder("Level_10", "volcano", "volcano", seed=1010)
    b.margin = 0.5
    b.flag_every = 2400
    b.root_extra = "background_color = Color(0.2, 0.07, 0.07, 1)\nmusic = \"dark\"\n"
    b.run(14)
    b.item_boxes()
    b.lava_gap(8)
    b.pillars(count=4, width=2, gaps=(4, 6))
    b.hill("imp", steps=3)
    b.bridge(planks=6, tiles=2, gap=4)
    b.crusher_hall(count=3, spacing=6, period=2.4, active=0.6, offset=0.6)
    b.flag()
    b.across("imp", width=9)
    b.islands(["spiky", "imp", "ram"], width=14, gaps=(5, 7))
    b.lava_gap(9)
    b.pillars(count=5, width=1, gaps=(4, 6))
    b.flag()
    b.golem()
    b.bridge(planks=5, tiles=2, gap=4)
    b.finish()
    return b


def level11():
    """Glaciar (extreme, ~30 s): ice, snowballs and planks two tiles wide"""
    b = LevelBuilder("Level_11", "snow", "snow", seed=1111)
    b.margin = 0.5
    b.flag_every = 2400
    b.root_extra = "background_color = Color(0.75, 0.85, 0.95, 1)\n"
    b.run(14)
    b.item_boxes()
    b.ice_run(22, ["penguin"])
    b.gap(11)
    b.hill("snowman", steps=4)
    b.pillars(count=5, width=2, gaps=(4, 6))
    b.gap(7, "saw")
    b.ice_run(20, ["penguin"])
    b.flag()
    b.across("snowman", width=10)
    b.bridge(planks=6, tiles=2, gap=4)
    b.islands(["penguin", "snowman"], width=15, gaps=(6, 7))
    b.crusher_hall(count=3, spacing=6, period=2.4, active=0.6, offset=0.8)
    b.flag()
    b.pillars(count=5, width=1, gaps=(4, 6))
    b.golem()
    b.finish()
    return b


def level12():
    """Selva (medium): crocodiles for stepping stones and monkeys throwing coconuts"""
    b = LevelBuilder("Level_12", "forest", "grass", seed=1212)
    b.root_extra = "background_color = Color(0.45, 0.68, 0.85, 1)\n"
    b.run(20)
    b.item_boxes()
    b.crocs(count=1)
    b.enemies_run(["monkey"])
    b.crocs(count=3)
    b.hill("monkey", steps=2)
    b.checkpoint()
    b.high_road(["frog", "spider"], spring=True)
    b.crocs(count=4)
    b.valley(["frog", "mole"])
    b.perch("monkey", count=2)
    b.checkpoint()
    b.islands(["spider", "frog", "spider"], width=13)
    b.climb(levels=3)
    b.bridge(planks=5)
    b.across("monkey", width=7)
    b.checkpoint()
    b.crocs(count=5)
    b.terraces(["frog", "monkey", "mole"], up=False)
    b.high_road(["spider", "monkey"])
    b.checkpoint()
    b.crocs(count=4)
    b.hill("monkey", steps=3)
    b.islands(["monkey", "spider"], width=14)
    b.bridge(planks=5)
    b.checkpoint()
    b.crocs(count=5)
    b.enemies_run(["frog", "monkey"])
    b.finish()
    return b


def level13():
    """Cumbre (hard): a climb. Mountain rams on every ledge, hawks over the gaps, and what lives at the top"""
    b = LevelBuilder("Level_13", "snow", "snow", seed=1313)
    b.root_extra = "background_color = Color(0.75, 0.85, 0.95, 1)\n"
    b.run(20)
    b.item_boxes()
    b.terraces(["ram", None, "ram"], width=18)
    b.gap(6)
    b.climb(levels=3)
    b.islands(["hawk", "ram"], width=16)
    b.checkpoint()
    b.terraces(["ram", "snowman", "ram"], width=18)
    b.ice_run(24)
    b.gap(7, "saw")
    b.high_road(["ram", "hawk"], spring=True)
    b.climb(levels=3, elevator=True)
    b.checkpoint()
    b.islands(["ram", "hawk", "ram"], width=16, gaps=(5, 6))
    b.hill("snowman", steps=4)
    b.bridge(planks=5)
    b.terraces(["hawk", "ram", "ram"], width=18)
    b.checkpoint()
    b.valley(["ram", "ram"], width=17)
    b.gap(13, "mover")
    b.climb(levels=3)
    b.pillars(count=5, width=3)
    b.checkpoint()
    b.hill("snowman", steps=3)
    b.bridge(planks=6, tiles=3)
    b.golem()
    b.finish()
    return b


def level14():
    """Fortaleza (hard): the golems' home. One, one with company, two in a row"""
    b = LevelBuilder("Level_14", "cave", "stone", seed=1414)
    b.root_extra = "background_color = Color(0.12, 0.1, 0.12, 1)\nmusic = \"dark\"\n"
    b.run(20)
    b.item_boxes()
    b.golem()
    b.gap(6)
    b.enemies_run(["mace", "skeleton"])
    b.crusher_hall(count=3)
    b.checkpoint()
    b.islands(["skeleton", "spider"], width=14)
    b.golem()
    b.bridge(planks=5)
    b.drop(rows=10)
    b.checkpoint()
    b.high_road(["mace", "spiky"])
    door = b.uname("TrapDoor")
    b.button([door])
    b.run(16)
    b.gap(8, "trapdoor", name=door)
    b.hill("skeleton", steps=3)
    b.enemies_run(["spider", "mace", "spider"])
    b.checkpoint()
    b.gap(7, "saw")
    b.golem()
    b.climb(levels=3)
    b.across("skeleton", width=7)
    b.crusher_hall(count=4, spacing=8, period=3.0)
    b.checkpoint()
    b.islands(["spider", "skeleton", "spider"], width=14, gaps=(5, 6))
    b.high_road(["mace", "skeleton"])
    b.bridge(planks=6, tiles=3)
    b.checkpoint()
    b.golem()
    b.golem()
    b.finish()
    return b


def level15():
    level = LevelBuilder("Level_15", "night")
    level.root_extra = "camera_offset = Vector2(0, -44)\nbackground_color = Color(0.07, 0.09, 0.23, 1)\n"
    level.run(18)
    roof = {}
    for i, heights in enumerate([[0,0,0,0], [0,-24,-48,-24,0], [0,24,0,-24,-48,-24,0], [0,-32,0,24,0,-32,-48,-24,0]]):
        start = level.x
        for j, dy in enumerate(heights):
            x = start * 16 + 64 + j * 160
            y = 500 + dy
            for col in range(x // 16 - 5, x // 16 + 5):
                roof[col] = round(y / 16)
            level.coin(x,y+84)
            level.course.append((x,y+84))
        level.x = x // 16 + 4
        level.kill_under(start, level.x-1, 35)
        if i < 3:
            level.run(14, decor=False)
            level.flag()
            level.run(6)
    level.run(7)
    level.finish()

    level.script = "rope_course"
    for col in range(level.x):
        bottom = roof.get(col, 31)
        for row in range(22, bottom):
            level.extra_tiles[col, row] = (STONE, 7, 9 if row == bottom - 1 else 8)
    return level


def level16():
    b = LevelBuilder("Level_16", "volcano", style="volcano", seed=16)
    b.script = "rope_course"
    b.root_extra = 'camera_offset = Vector2(0, -48)\nbackground_color = Color(0.28, 0.08, 0.09, 1)\nmusic = "dark"\n'
    b.run(20, decor=False)
    roof = {}
    for stage, spans in enumerate([5, 6, 6, 7, 7, 8, 8, 9]):
        start = b.x
        for j in range(spans):
            col = start + j * 10
            x = col * 16 + 80
            row = 31 if j in (0, spans - 1) else [30, 29, 30, 31, 30][(stage + j) % 5]
            for c in range(col, col + 10):
                roof[c] = row
            b.course.append((x, row * 16 + 96))
            if j % 2 == 0:
                b.coin(x, row * 16 + 90)
            else:
                high = (stage + j // 2) % 2 == 0
                y = row * 16 + 8 if high else 655
                travel = 24 + stage if high else -36 - stage
                if stage >= 3 and j == 3:
                    # One deeper stroke per late stretch, alternating sides.
                    travel = 48 if high else -62
                b.node("Blade", "saw", x, y, radius=13, travel=f"Vector2(0, {travel})",
                       period=round(3.0 - stage * 0.12, 2))
                b.coin(x, row * 16 + (102 if high else 76))
        b.x += spans * 10
        b.kill_under(start, b.x - 1, 34)
        b.run(8, decor=False)
        if stage < 7:
            b.flag()
            b.run(5, decor=False)
            b.node("Teeth", "retractable", b.x * 16, 640, tiles=6, auto_period=3.1,
                   active_time=1.3, auto_offset=stage * 0.4)
            b.run(12, decor=False)
    b.finish()
    for col in range(b.x):
        bottom = roof.get(col, 30)
        for row in range(21, bottom):
            b.extra_tiles[col, row] = (STONE, 7, 9 if row == bottom - 1 else 8)
    return b


def level17():
    b = LevelBuilder("Level_17", "castle", seed=17)
    b.script = "rope_course"
    b.root_extra = "tower = true\ncamera_offset = Vector2(0, -68)\nbackground_color = Color(0.14, 0.08, 0.24, 1)\n"
    width, floors, rise = 116, 8, 12
    b.floor(0, width - 1, 40)
    b.course.append((40, 632))
    for floor in range(floors):
        row = 40 - floor * rise
        y = row * 16
        right = floor % 2 == 0

        def mirror(col):
            return col if right else width - col

        # Each ceiling doubles as the next floor. Some have a second shortcut.
        for c in range(width):
            if floor < floors - 1 and (c >= 104 or (floor in (1, 3, 6) and 82 <= c < 90)):
                continue
            b.extra_tiles[c if right else width - c - 1, row - rise] = (STONE, 7, 9)
        above_fork = floor in (2, 4, 7)
        if floor:
            b.node("Flag", "checkpoint", mirror(36 if above_fork else 18) * 16, y)
        for c in ((52, 68) if above_fork else (24, 52, 68)):
            b.node("Thorns", "spikes", mirror(c if right else c + 12) * 16, y, tiles=12)
            for j in (3, 8):
                b.coin(mirror(c + j) * 16, y - 80)
        # A high gallery branches off the main passage. Two end at a
        # treasure alcove, the others reconnect above the next spike bed.
        if floor in (0, 1, 3, 6):
            blind = floor in (1, 6)
            end = 49 if blind else 51
            for c in range(40, end):
                b.extra_tiles[mirror(c), row - 8] = (STONE, 7, 9)
            if blind:
                for depth in (9, 10, 11):
                    b.extra_tiles[mirror(end - 1), row - depth] = (STONE, 7, 8)
            for c in range(42, end - 1, 2):
                b.coin(mirror(c) * 16, y - 146)
        if floor in (2, 4, 5):
            for c in range(39, 49):
                for r in range(1, 4):
                    b.extra_tiles[mirror(c), row - rise + r] = (STONE, 7, 9 if r == 3 else 8)
            b.node("Blade", "saw", mirror(45) * 16, y - 10, travel="Vector2(0, -12)", radius=11)
        if floor < floors - 1:
            b.course.extend([(mirror(110) * 16, y - 56), (mirror(110) * 16, y - 248)])
            for dy in (72, 124, 176):
                b.coin(mirror(110) * 16, y - dy)
    for row in range(40 - rise * floors - 4, 40):
        for col in (-2, -1, width, width + 1):
            b.extra_tiles[col, row] = (STONE, 7, 8)
    b.finish_col = 8
    b.finish_row = 40 - (floors - 1) * rise
    b.course.append((128, b.finish_row * 16 - 56))
    return b


LEVELS = {1: level1, 2: level2, 3: level3, 4: level4, 5: level5, 6: level6, 7: level7, 8: level8, 9: level9,
          10: level10, 11: level11, 12: level12, 13: level13, 14: level14, 15: level15, 16: level16, 17: level17, **ARENAS, **STAGES}
for n in [int(a) for a in sys.argv[2:]] or list(LEVELS):
    LEVELS[n]().write(f"{OUT}/level_{n}.tscn")

# Fingerprint of all the levels: builds with different levels can't play
# together, and this is how they notice (see NetworkManager.version)
digest = hashlib.md5()
for n in sorted(LEVELS):
    with open(f"{OUT}/level_{n}.tscn", "rb") as level_file:
        digest.update(level_file.read())
with open(f"{OUT}/../race/levels_version.gd", "w", newline="\n") as stamp:
    stamp.write("class_name LevelsVersion\n\n## Written by tools/gen_levels.py: changes whenever a level does\n"
                f'const HASH = "{digest.hexdigest()[:8]}"\n')
