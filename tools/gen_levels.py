# Builds the race levels with levelgen2. Usage: gen_levels.py <scenes dir> [level numbers]
import hashlib
import sys
from levelgen2 import LevelBuilder

OUT = sys.argv[1]


def level1():
    """Pradera (easy): runs, small gaps, stairs, slimes, climbs and drops"""
    b = LevelBuilder("Level_1", "nes_day", "nes", uid="uid://bxwdv7rjp1mf5", seed=11)
    b.root_extra = "retro = true\ncamera_offset = Vector2(0, -44)\nbackground_color = Color(0.36, 0.58, 0.99, 1)\n"
    b.run(20)
    b.item_boxes()
    b.spikes_run(groups=2, length=2)
    b.gap(5)
    b.enemies_run(["slime", "slime"], length=36)
    b.stairs(3, up=True)
    b.run(10, coins=True)
    b.gap(6)
    b.checkpoint()
    pop = b.uname("PopSpikes")
    b.button([pop])
    b.run(20, coins=True)
    b.stairs(3, up=False)
    b.retractable_run(auto=False, name=pop)
    b.gap(12, "falling")
    b.enemies_run(["slime", "spiky", "slime"], length=44)
    b.climb(levels=3)
    b.run(12, coins=True)
    b.gap(6)
    b.checkpoint()
    b.saw_run(26)
    b.drop(rows=10)
    b.enemies_run(["slime", "bat"], length=36)
    b.cannon_run()
    b.gap(7)
    door = b.uname("TrapDoor")
    b.button([door])
    b.run(24)
    b.checkpoint()
    b.spikes_run(groups=3, length=3)
    b.gap(8, "trapdoor", name=door)
    b.stairs(2, up=True)
    b.enemies_run(["spiky", "slime", "slime"], length=44)
    b.gap(12, "falling")
    b.climb(levels=2)
    b.run(16, coins=True)
    b.checkpoint()
    b.gap(6)
    b.enemies_run(["slime", "slime", "bat"], length=40)
    b.stairs(3, up=False)
    b.spikes_run(groups=2, length=2)
    b.gap(12, "mover")
    b.retractable_run(auto=True)
    b.drop(rows=8)
    b.saw_run(24)
    b.climb(levels=2)
    b.enemies_run(["spiky", "slime"], length=36)
    b.fan_run(auto=True)
    b.finish()
    return b


def level2():
    """Atardecer (medium): bats, saws, moving platforms, crushers, cannon, fans"""
    b = LevelBuilder("Level_2", "sunset", "grass", uid="uid://cibp8iksdlty", seed=22)
    b.run(20)
    b.item_boxes()
    b.retractable_run(auto=True)
    b.gap(12, "mover")
    b.enemies_run(["bat", "slime", "bat"], length=44)
    b.saw_run(26)
    crusher_button_target = b.uname("Fan")
    b.button([crusher_button_target])
    b.stairs(3, up=True)
    b.gap(7, "saw")
    b.checkpoint()
    b.crusher_hall(count=3)
    b.cannon_run()
    b.gap(14, "falling")
    b.enemies_run(["spiky", "hawk", "spiky"], length=48)
    b.drop(rows=10)
    b.fan_run(name=crusher_button_target)
    b.checkpoint()
    b.climb(levels=3)
    b.gap(12, "mover")
    b.spikes_run(groups=2, length=3)
    door = b.uname("TrapDoor")
    b.button([door])
    b.saw_run(28)
    b.gap(9, "trapdoor", name=door)
    b.enemies_run(["bat", "bat", "slime"], length=44)
    b.checkpoint()
    b.stairs(3, up=False)
    b.crusher_hall(count=4)
    b.gap(7, "saw")
    b.climb(levels=2)
    b.cannon_run()
    b.gap(14, "mover")
    b.enemies_run(["diamond", "slime", "hawk"], length=44)
    b.retractable_run(auto=True)
    b.fan_run(auto=True)
    b.finish()
    return b


def level3():
    """Cielo (medium): stretches on foot and three balloon shafts up to the finish"""
    b = LevelBuilder("Level_3", "sky", "grass", seed=33)
    b.root_extra = "camera_offset = Vector2(0, -60)\nbackground_color = Color(0.49, 0.75, 0.9, 1)\n"
    b.run(20)
    b.item_boxes()
    b.enemies_run(["slime", "bat"], length=36)
    b.gap(6)
    b.balloon_shaft(height_rows=40)
    b.checkpoint()
    b.enemies_run(["bat", "bat"], length=36)
    b.gap(12, "falling")
    b.spikes_run(groups=2, length=2)
    b.balloon_shaft(height_rows=36)
    b.checkpoint()
    b.gap(12, "mover")
    b.enemies_run(["spiky", "spark", "slime"], length=40)
    b.retractable_run(auto=True)
    b.balloon_shaft(height_rows=36)
    b.checkpoint()
    b.saw_run(24)
    b.enemies_run(["bat", "bat"], length=32)
    b.gap(12, "falling")
    b.climb(levels=3)
    b.spikes_run(groups=2, length=3)
    b.gap(12, "mover")
    b.enemies_run(["hawk", "bat", "diamond"], length=40)
    b.finish()
    return b


def level4():
    """Mazmorra (hard): stone, low ceiling, crushers, spiked enemies, trap doors"""
    b = LevelBuilder("Level_4", "cave", "stone", seed=44)
    b.root_extra = "background_color = Color(0.12, 0.1, 0.11, 1)\nmusic = \"dark\"\n"
    b.run(20)
    b.item_boxes()
    b.retractable_run(auto=True)
    door = b.uname("TrapDoor")
    b.button([door])
    b.run(18)
    b.gap(8, "trapdoor", name=door)
    b.crusher_hall(count=3)
    b.enemies_run(["spiky", "spiky"], length=36)
    b.drop(rows=10)
    b.checkpoint()
    b.gap(12, "falling")
    b.enemies_run(["slime", "mace", "spiky"], length=44)
    b.climb(levels=3)
    b.crusher_hall(count=4)
    b.retractable_run(auto=True)
    b.checkpoint()
    b.gap(7, "saw")
    b.drop(rows=12)
    b.enemies_run(["spiky", "bat", "spiky"], length=44)
    fan = b.uname("Fan")
    b.button([fan])
    b.stairs(3, up=True)
    b.gap(12, "falling")
    b.fan_run(name=fan)
    b.checkpoint()
    b.climb(levels=2)
    b.crusher_hall(count=3)
    b.gap(12, "mover")
    b.drop(rows=10)
    door2 = b.uname("TrapDoor")
    b.button([door2])
    b.enemies_run(["spark", "mace", "bat"], length=44)
    b.gap(8, "trapdoor", name=door2)
    b.retractable_run(auto=True)
    b.climb(levels=3)
    b.enemies_run(["spiky", "spiky", "bat"], length=40)
    b.finish()
    return b


def level5():
    """Noche (hard): floating islands, moving platforms, elevators, bats, saws"""
    b = LevelBuilder("Level_5", "night", "grass", seed=55)
    b.root_extra = "background_color = Color(0.05, 0.06, 0.15, 1)\nmusic = \"dark\"\n"
    b.run(20)
    b.item_boxes()
    b.gap(12, "mover")
    b.enemies_run(["bat", "slime"], length=36)
    b.climb(levels=3, elevator=True)
    b.gap(7, "saw")
    b.saw_run(26)
    b.checkpoint()
    pop = b.uname("PopSpikes")
    b.button([pop])
    b.gap(14, "mover")
    b.retractable_run(auto=False, name=pop)
    b.drop(rows=12)
    b.enemies_run(["bat", "bat", "spiky"], length=44)
    b.gap(12, "falling")
    b.checkpoint()
    b.climb(levels=4, elevator=True)
    b.gap(7, "saw")
    b.enemies_run(["slime", "bat", "slime"], length=40)
    b.gap(14, "mover")
    b.crusher_hall(count=3)
    b.checkpoint()
    b.drop(rows=10)
    b.spikes_run(groups=2, length=3)
    b.gap(12, "falling")
    b.climb(levels=3)
    fan = b.uname("Fan")
    b.button([fan])
    b.enemies_run(["bat", "spark", "bat"], length=44)
    b.gap(14, "mover")
    b.fan_run(name=fan)
    b.checkpoint()
    b.saw_run(26)
    b.gap(7, "saw")
    b.enemies_run(["diamond", "spiky", "hawk"], length=44)
    b.climb(levels=3)
    b.gap(12, "falling")
    b.drop(rows=10)
    b.gap(14, "mover")
    b.enemies_run(["bat", "slime"], length=36)
    b.retractable_run(auto=True)
    b.finish()
    return b


def level6():
    """Bosque (easy): frogs that hop, bees flying in circles, slimes"""
    b = LevelBuilder("Level_6", "forest", "grass", seed=66)
    b.wide_spacing = True
    b.root_extra = "background_color = Color(0.45, 0.68, 0.85, 1)\n"
    b.run(20)
    b.item_boxes()
    b.enemies_run(["frog", "slime"], length=36)
    b.gap(6)
    b.stairs(3, up=True)
    b.enemies_run(["bee", "frog"], length=36)
    b.run(10, coins=True)
    b.checkpoint()
    b.gap(12, "falling")
    b.spikes_run(groups=2, length=2)
    b.climb(levels=3)
    b.enemies_run(["frog", "bee", "frog"], length=44)
    b.run(12, coins=True)
    b.drop(rows=10)
    b.checkpoint()
    b.saw_run(24)
    b.gap(12, "mover")
    b.enemies_run(["bee", "slime", "bee"], length=44)
    b.stairs(3, up=False)
    pop = b.uname("PopSpikes")
    b.button([pop])
    b.run(18, coins=True)
    b.retractable_run(auto=False, name=pop)
    b.gap(7)
    b.checkpoint()
    b.climb(levels=2)
    b.enemies_run(["frog", "frog", "bee"], length=44)
    b.gap(12, "falling")
    b.spikes_run(groups=2, length=3)
    b.fan_run(auto=True)
    b.drop(rows=8)
    b.enemies_run(["slime", "bee"], length=36)
    b.checkpoint()
    b.gap(12, "mover")
    b.stairs(3, up=True)
    b.enemies_run(["frog", "hawk", "slime"], length=44)
    b.saw_run(24)
    b.gap(6)
    b.climb(levels=2)
    b.enemies_run(["bee", "frog"], length=36)
    b.finish()
    return b


def level7():
    """Nieve (medium): slippery ice with penguins sliding on it"""
    b = LevelBuilder("Level_7", "snow", "snow", seed=77)
    b.wide_spacing = True
    b.root_extra = "background_color = Color(0.75, 0.85, 0.95, 1)\n"
    b.run(20)
    b.item_boxes()
    b.ice_run(30, ["penguin"])
    b.gap(6)
    b.enemies_run(["penguin", "spiky"], length=40)
    b.stairs(3, up=True)
    b.ice_run(36, ["penguin", "penguin"])
    b.checkpoint()
    b.gap(12, "falling")
    b.retractable_run(auto=True)
    b.climb(levels=3)
    b.ice_run(28)
    b.gap(12, "mover")
    b.checkpoint()
    b.enemies_run(["bat", "penguin", "spiky"], length=44)
    b.drop(rows=10)
    b.ice_run(34, ["penguin"])
    b.crusher_hall(count=3)
    b.checkpoint()
    b.gap(7, "saw")
    b.stairs(3, up=False)
    b.ice_run(30, ["penguin", "penguin"])
    b.spikes_run(groups=2, length=3)
    b.climb(levels=2, elevator=True)
    b.enemies_run(["penguin", "bat"], length=36)
    b.gap(12, "falling")
    b.ice_run(24)
    b.checkpoint()
    b.retractable_run(auto=True)
    b.gap(12, "mover")
    b.ice_run(44, ["penguin", "penguin"])
    b.stairs(3, up=True)
    b.enemies_run(["diamond", "bat", "penguin"], length=44)
    b.drop(rows=8)
    b.ice_run(30)
    b.finish()
    return b


def level8():
    """Volcán (hard): lava pits with fireballs jumping out, crushers, saws"""
    b = LevelBuilder("Level_8", "volcano", "volcano", seed=88)
    b.wide_spacing = True
    b.root_extra = "background_color = Color(0.2, 0.07, 0.07, 1)\nmusic = \"dark\"\n"
    b.run(20)
    b.item_boxes()
    b.lava_run(pits=3)
    b.enemies_run(["spiky", "frog"], length=36)
    b.climb(levels=3)
    b.lava_gap(6)
    b.crusher_hall(count=3)
    b.checkpoint()
    b.lava_run(pits=3)
    b.gap(12, "falling")
    b.enemies_run(["spiky", "bat", "spiky"], length=44)
    b.drop(rows=10)
    b.saw_run(26)
    b.checkpoint()
    b.lava_run(pits=4)
    b.stairs(3, up=True)
    b.gap(14, "mover")
    b.crusher_hall(count=4)
    b.checkpoint()
    b.lava_gap(5)
    b.retractable_run(auto=True)
    b.climb(levels=3)
    b.lava_run(pits=3)
    b.enemies_run(["frog", "spark", "hawk"], length=44)
    b.checkpoint()
    b.lava_run(pits=3)
    b.cannon_run()
    b.finish()
    return b


def level9():
    """Castillo (hard): ghosts that fade in and out, bats, trap doors, crushers"""
    b = LevelBuilder("Level_9", "castle", "stone", seed=99)
    b.stone_row = 12
    b.wide_spacing = True
    b.root_extra = "background_color = Color(0.1, 0.06, 0.16, 1)\nmusic = \"dark\"\n"
    b.run(20)
    b.item_boxes()
    b.enemies_run(["ghost", "bat"], length=36)
    door = b.uname("TrapDoor")
    b.button([door])
    b.run(18)
    b.gap(8, "trapdoor", name=door)
    b.crusher_hall(count=3)
    b.checkpoint()
    b.enemies_run(["ghost", "spiky", "ghost"], length=44)
    b.drop(rows=10)
    b.retractable_run(auto=True)
    b.climb(levels=3)
    b.gap(12, "mover")
    b.checkpoint()
    b.enemies_run(["bat", "ghost", "bat"], length=44)
    b.crusher_hall(count=4)
    b.gap(7, "saw")
    b.stairs(3, up=True)
    b.checkpoint()
    b.enemies_run(["ghost", "mace", "spiky"], length=44)
    b.gap(12, "falling")
    b.drop(rows=10)
    b.fan_run(auto=True)
    b.climb(levels=2)
    b.enemies_run(["ghost", "bat", "ghost"], length=44)
    b.retractable_run(auto=True)
    b.checkpoint()
    door2 = b.uname("TrapDoor")
    b.button([door2])
    b.enemies_run(["ghost", "spiky"], length=36)
    b.gap(8, "trapdoor", name=door2)
    b.crusher_hall(count=3)
    b.climb(levels=3)
    b.enemies_run(["mace", "ghost", "mace"], length=44)
    b.gap(12, "falling")
    b.finish()
    return b


def level10():
    """Infierno (extreme, ~30 s): islands over lava, fast crushers, wide jumps"""
    b = LevelBuilder("Level_10", "volcano", "volcano", seed=1010)
    b.margin = 0.5
    b.flag_every = 2400
    b.root_extra = "background_color = Color(0.2, 0.07, 0.07, 1)\nmusic = \"dark\"\n"
    b.run(14)
    b.item_boxes()
    b.lava_gap(8)
    b.pillars(count=5, width=2, gaps=(4, 6))
    b.crusher_hall(count=4, spacing=6, period=2.4, active=0.6, offset=0.6)
    b.lava_gap(9)
    b.gap(13, "mover")
    b.spikes_run(groups=3, length=4, space=9)
    b.flag()
    b.pillars(count=6, width=1, gaps=(4, 7))
    b.enemies_run(["spark", "diamond", "spiky"], length=30)
    b.gap(12, "falling")
    b.lava_gap(9)
    b.pillars(count=4, width=1, gaps=(5, 7), rises=(-3, 3))
    b.finish()
    return b


def level11():
    """Glaciar (extreme, ~30 s): ice, tiny islands, saws, crushers, penguins"""
    b = LevelBuilder("Level_11", "snow", "snow", seed=1111)
    b.margin = 0.5
    b.flag_every = 2400
    b.root_extra = "background_color = Color(0.75, 0.85, 0.95, 1)\n"
    b.run(14)
    b.item_boxes()
    b.ice_run(24, ["penguin"])
    b.gap(12)
    b.pillars(count=5, width=2, gaps=(4, 6))
    b.gap(7, "saw")
    b.retractable_run(auto=True)
    b.ice_run(20, ["penguin"])
    b.flag()
    b.gap(13, "falling")
    b.pillars(count=6, width=1, gaps=(4, 6))
    b.crusher_hall(count=3, spacing=6, period=2.4, active=0.6, offset=0.8)
    b.enemies_run(["hawk", "diamond", "spark"], length=30)
    b.gap(12, "mover")
    b.saw_run(20)
    b.finish()
    return b


def level12():
    """Selva (medium): frogs, hawks and bees between islands and falling platforms"""
    b = LevelBuilder("Level_12", "forest", "grass", seed=1212)
    b.wide_spacing = True
    b.root_extra = "background_color = Color(0.45, 0.68, 0.85, 1)\n"
    b.run(20)
    b.item_boxes()
    b.enemies_run(["frog", "hawk"], length=36)
    b.pillars(count=4, width=3, gaps=(3, 5), rises=(-1, 0, 1))
    b.stairs(3, up=True)
    b.enemies_run(["bee", "diamond", "frog"], length=44)
    b.checkpoint()
    b.gap(12, "falling")
    b.saw_run(24)
    b.climb(levels=3)
    b.enemies_run(["hawk", "bee"], length=36)
    b.drop(rows=10)
    b.checkpoint()
    b.pillars(count=5, width=3, gaps=(4, 5), rises=(-2, -1, 1, 2))
    b.spikes_run(groups=2, length=3)
    b.gap(12, "mover")
    b.enemies_run(["frog", "spark", "hawk"], length=44)
    b.checkpoint()
    b.fan_run(auto=True)
    b.stairs(3, up=False)
    b.gap(12, "falling")
    b.enemies_run(["diamond", "frog", "bee"], length=44)
    b.climb(levels=2)
    b.checkpoint()
    b.pillars(count=4, width=2, gaps=(4, 5))
    b.retractable_run(auto=True)
    b.enemies_run(["hawk", "slime", "hawk"], length=44)
    b.finish()
    return b


def level13():
    """Cumbre (hard): ice between islands, penguins, hawks diving, crushers"""
    b = LevelBuilder("Level_13", "snow", "snow", seed=1313)
    b.wide_spacing = True
    b.root_extra = "background_color = Color(0.75, 0.85, 0.95, 1)\n"
    b.run(20)
    b.item_boxes()
    b.ice_run(28, ["penguin"])
    b.pillars(count=4, width=3, gaps=(4, 5), rises=(0, 1, 2))
    b.enemies_run(["hawk", "spiky"], length=36)
    b.climb(levels=3)
    b.checkpoint()
    b.ice_run(24)
    b.gap(7, "saw")
    b.crusher_hall(count=3)
    b.enemies_run(["diamond", "penguin", "hawk"], length=44)
    b.checkpoint()
    b.pillars(count=5, width=2, gaps=(4, 6), rises=(-1, 1, 2))
    b.ice_run(30, ["penguin", "penguin"])
    b.gap(12, "falling")
    b.climb(levels=2, elevator=True)
    b.checkpoint()
    b.enemies_run(["spark", "bat", "spiky"], length=44)
    b.retractable_run(auto=True)
    b.gap(13, "mover")
    b.ice_run(24, ["penguin"])
    b.drop(rows=10)
    b.checkpoint()
    b.spikes_run(groups=3, length=3)
    b.pillars(count=4, width=2, gaps=(5, 6))
    b.enemies_run(["hawk", "diamond", "penguin"], length=44)
    b.ice_run(24)
    b.finish()
    return b


def level14():
    """Fortaleza (hard): a dungeon of maces, sparks, crushers and trap doors"""
    b = LevelBuilder("Level_14", "cave", "stone", seed=1414)
    b.wide_spacing = True
    b.root_extra = "background_color = Color(0.12, 0.1, 0.12, 1)\nmusic = \"dark\"\n"
    b.run(20)
    b.item_boxes()
    b.enemies_run(["mace", "spiky"], length=36)
    b.crusher_hall(count=3)
    b.gap(7, "saw")
    b.checkpoint()
    door = b.uname("TrapDoor")
    b.button([door])
    b.enemies_run(["spark", "mace"], length=40)
    b.gap(8, "trapdoor", name=door)
    b.stairs(3, up=True)
    b.retractable_run(auto=True)
    b.checkpoint()
    b.enemies_run(["mace", "bat", "mace"], length=44)
    b.gap(12, "mover")
    b.drop(rows=10)
    b.crusher_hall(count=4, spacing=8, period=3.0)
    b.checkpoint()
    b.spikes_run(groups=3, length=3)
    b.enemies_run(["ghost", "spark", "spiky"], length=44)
    b.climb(levels=3)
    b.gap(12, "falling")
    b.checkpoint()
    b.fan_run(auto=True)
    b.enemies_run(["mace", "ghost", "mace"], length=44)
    b.gap(7, "saw")
    b.crusher_hall(count=3)
    b.enemies_run(["spark", "bat"], length=36)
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
            level.extra_tiles[col, row] = (0, 7, 9 if row == bottom - 1 else 8)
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
            b.extra_tiles[col, row] = (0, 7, 9 if row == bottom - 1 else 8)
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
            b.extra_tiles[c if right else width - c - 1, row - rise] = (0, 7, 9)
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
                b.extra_tiles[mirror(c), row - 8] = (0, 7, 9)
            if blind:
                for depth in (9, 10, 11):
                    b.extra_tiles[mirror(end - 1), row - depth] = (0, 7, 8)
            for c in range(42, end - 1, 2):
                b.coin(mirror(c) * 16, y - 146)
        if floor in (2, 4, 5):
            for c in range(39, 49):
                for r in range(1, 4):
                    b.extra_tiles[mirror(c), row - rise + r] = (0, 7, 9 if r == 3 else 8)
            b.node("Blade", "saw", mirror(45) * 16, y - 10, travel="Vector2(0, -12)", radius=11)
        if floor < floors - 1:
            b.course.extend([(mirror(110) * 16, y - 56), (mirror(110) * 16, y - 248)])
            for dy in (72, 124, 176):
                b.coin(mirror(110) * 16, y - dy)
    for row in range(40 - rise * floors - 4, 40):
        for col in (-2, -1, width, width + 1):
            b.extra_tiles[col, row] = (0, 7, 8)
    b.finish_col = 8
    b.finish_row = 40 - (floors - 1) * rise
    b.course.append((128, b.finish_row * 16 - 56))
    return b


LEVELS = {1: level1, 2: level2, 3: level3, 4: level4, 5: level5, 6: level6, 7: level7, 8: level8, 9: level9,
          10: level10, 11: level11, 12: level12, 13: level13, 14: level14, 15: level15, 16: level16, 17: level17}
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
