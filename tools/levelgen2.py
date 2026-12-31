# Section-based generator for long race levels that go up and down.
# A cursor walks to the right; each section adds floor, nodes and points of
# the route ("Course" Path2D, used for the race progress and by the test bot).
import base64, random, re, struct, zlib

T = 16
# Tile sources in level_tileset.tres (images by tools/gen_nes.py): the same
# ground in the light of each background, and the stone blocks
GROUND = {"day": 7, "sunset": 8, "night": 9, "forest": 10, "snow": 11, "volcano": 12, "sky": 13, "castle": 9, "cave": 9, "circus": 8}
STONE = 14
GRASSY = ("grass", "snow", "volcano")
THROWERS = ("monkey", "snowman", "skeleton", "imp")
CEILING_GAP = 9 # rows between floor and ceiling in cave levels
FLAG_EVERY = 1800  # px of route between checkpoint flags (at most, about)
# The level never seems to end: ground goes this many rows down under every
# floor (deeper than the camera ever looks, even falling into a pit), and
# past both ends there's this much more land, behind a cliff too tall to jump
FILL = 22
BORDER = 34
END_CLIFF = 12  # taller than a double jump (the Alas power-up)


class LevelBuilder:
    def __init__(self, name, background, style="grass", uid=None, seed=1, start_row=40):
        self.name = name
        self.script = "level"
        self.finish_row = None
        self.background = background
        self.style = style          # "grass", "snow", "volcano" or "stone" (stone has a ceiling)
        self.grassy = style in GRASSY
        self.src = GROUND[background]
        self.uid = uid
        self.rnd = random.Random(seed)
        self.x = 0                  # cursor column
        self.row = start_row        # cursor floor row (surface)
        self.surface = {}           # column -> floor row
        self.platforms = []         # (x0, x1, row) one-tile floating platforms
        self.ceiling_open = set()   # columns with no ceiling (balloon shafts)
        self.extra_tiles = {}       # (x, y) -> (source, ax, ay) decorations
        self.decor_nodes = []       # torches, banners (see decorate_stone)
        self.nodes = []
        self.hangers = []           # (column, row) tiles something hangs from: see hang()
        self.road_above = False     # inside high_road: things hang from the road
        self.course = []
        self.counters = {}
        self.kill_zones = []        # (x_px, y_px, w_px)
        self.last_jump_hazard = -999  # column of the last thing you must jump over
        self.root_extra = ""
        self.last_flag = 0.0        # route length at the last checkpoint flag
        self.stone_row = 7          # stone.png band: 7 grey (dungeon), 12 light (castle)
        self.margin = 1.0           # scales the flat runs between hazards (extreme levels: less)
        self.flag_every = FLAG_EVERY

    # --- helpers -------------------------------------------------------------
    def uname(self, prefix):
        self.counters[prefix] = self.counters.get(prefix, 0) + 1
        return f"{prefix}{self.counters[prefix]}"

    def px(self, col):
        return col * T

    def point(self, col, row, dy=-8):
        p = (col * T + 8, row * T + dy)
        if not self.course or self.course[-1] != p:
            self.course.append(p)

    def floor(self, x0, x1, row):
        for x in range(x0, x1 + 1):
            self.surface[x] = row

    def node(self, prefix, scene, x, y, parent="Hazards", name=None, **props):
        name = name or self.uname(prefix)
        lines = [f'[node name="{name}" parent="{parent}" instance=ExtResource("{scene}")]', f"position = Vector2({x}, {y})"]
        lines += [f"{k} = {v}" for k, v in props.items()]
        self.nodes.append("\n".join(lines))
        return name

    def coin(self, x, y):
        self.node("Coin", "coin", x, y, parent="Coins")

    def coins_row(self, col0, col1, row, step=2, lift=10):
        for c in range(col0, col1 + 1, step):
            self.coin(c * T + 8, row * T - lift)

    def kill_under(self, col0, col1, row):
        self.kill_zones.append(((col0 + col1 + 1) * T / 2, (row + 12) * T, (col1 - col0 + 3) * T))

    def hang(self, col, row):
        """Something hangs from the tile at (col, row): render_tiles makes
        sure there is one, nothing hangs from thin air"""
        self.hangers.append((col, row))

    def mark_jump(self, col):
        self.last_jump_hazard = max(self.last_jump_hazard, col)

    def decor(self, col):
        kind = self.rnd.choice([(6, 6), (5, 6), (4, 6), (3, 6)])
        if self.grassy:
            self.extra_tiles[(col, self.surface[col] - 1)] = (self.src, *kind)

    # --- sections ------------------------------------------------------------
    def run(self, n, coins=False, decor=True):
        x0 = self.x
        self.floor(x0, x0 + n - 1, self.row)
        if decor and n > 6:
            for _ in range(n // 12):
                self.decor(self.rnd.randint(x0 + 1, x0 + n - 2))
        if coins and n >= 8:
            self.coins_row(x0 + 2, x0 + min(n - 2, 8), self.row, step=2, lift=24)
        self.x += n
        self.point(self.x - 1, self.row)

    def route_length(self):
        return sum(((bx - ax) ** 2 + (by - ay) ** 2) ** 0.5 for (ax, ay), (bx, by) in zip(self.course, self.course[1:]))

    def flag(self):
        """Checkpoint flag on the floor here (losing brings you back to it)"""
        self.run(2, decor=False)
        self.node("Checkpoint", "checkpoint", self.px(self.x - 1), self.row * T)
        self.last_flag = self.route_length()

    def safe_margin(self, n=12):
        """Flat run so nothing that makes you jump is right before what comes
        next. It's also where flags go when it's been a while since the last"""
        if self.course and self.route_length() - self.last_flag > self.flag_every:
            self.flag()
        n = int(n * self.margin)
        if self.x - self.last_jump_hazard < n:
            self.run(n - (self.x - self.last_jump_hazard))

    def checkpoint(self):
        """Flag (unless there's one just behind) plus a row of power-up boxes"""
        if self.route_length() - self.last_flag > FLAG_EVERY / 3:
            self.flag()
        self.item_boxes()

    def item_boxes(self):
        """A row of power-up boxes at head height: you get one running through"""
        self.run(3, decor=False)
        for i in range(3):
            self.node("ItemBox", "item_box", self.px(self.x + i * 2) + 8, self.row * T - 12)
        self.run(7, decor=False)
        # Someone may drop a peel here: room before the next thing to jump
        self.mark_jump(self.x)

    def spikes_run(self, groups=2, length=3, space=14):
        # 16+ tiles between groups: a full jump over one never lands on the next
        for _ in range(groups):
            self.run(space)
            self.node("Spikes", "spikes", self.px(self.x), self.row * T, tiles=length)
            if self.rnd.random() < 0.6:
                self.coin(self.px(self.x) + length * 8, self.row * T - 34)
            self.mark_jump(self.x + length)
            self.run(length + 1, decor=False)
        self.run(6)

    def retractable_run(self, auto=True, name=None):
        self.safe_margin(16)
        self.run(8)
        name = self.node("PopSpikes", "retractable", self.px(self.x), self.row * T, name=name, tiles=3,
                         **({"auto_period": round(self.rnd.uniform(2.4, 3.2), 1), "active_time": 1.0} if auto else {}))
        self.mark_jump(self.x + 3)
        self.run(16)
        return name

    def gap(self, width=5, kind="jump", name=None):
        self.safe_margin()
        self.run(3, decor=False)
        x0 = self.x
        x1 = x0 + width - 1
        row = self.row
        self.kill_under(x0, x1, row)
        if self.style == "volcano":
            self.node("Lava", "lava", self.px(x0), row * T + 6, tiles=width, depth=64.0)
        if kind == "falling":
            # A falling platform in the middle
            length = min(8, width - 6)
            self.node("Falling", "falling", self.px(x0 + 3), (row - 1) * T, tiles=length)
            self.point(x0 + 3 + length // 2, row - 1)
            self.coins_row(x0 + 4, x0 + 2 + length, row - 1, step=2)
        elif kind == "mover":
            self.node("Mover", "moving", self.px(x0 + 1), (row - 1) * T, tiles=4,
                      travel=f"Vector2({(width - 6) * T}, 0)", period=round(width / 4.0, 1),
                      phase=round(self.rnd.random(), 2))
            self.point(x0 + width // 2, row - 1)
        elif kind == "trapdoor":
            name = self.node("TrapDoor", "trap_door", self.px(x0), row * T, name=name, tiles=width, active_time=2.0)
            self.point(x0 + width // 2, row)
            self.x = x1 + 1
            self.run(3, decor=False)
            return name
        elif kind == "saw":
            self.node("Saw", "saw", self.px(x0) + width * 8, row * T - 70, travel="Vector2(0, 90)",
                      period=round(self.rnd.uniform(1.6, 2.2), 1), radius=11.0)
        self.x = x1 + 1
        self.run(3, decor=False)
        self.mark_jump(self.x)
        return None

    def step(self, rise):
        """Change floor height by `rise` rows (positive = up, at most 4)"""
        self.safe_margin(8)
        self.row -= rise
        self.run(6)

    def stairs(self, steps, rise=2, width=4, up=True):
        self.safe_margin(8)
        for _ in range(steps):
            self.row += -rise if up else rise
            self.run(width, decor=False)
        self.run(4)

    def climb(self, levels=4, elevator=False):
        """Go up `levels` * 4 rows: a diagonal staircase of floating platforms
        (none right above another) or an elevator. Falling just takes you
        back to the bottom"""
        self.safe_margin(8)
        self.run(4)
        x0 = self.x
        bottom = self.row
        if elevator:
            # A shaft: the elevator comes down flush with the floor; falling
            # into the shaft while it's up loses. The way out is 2 tiles from it
            width = 10
            height = levels * 4
            self.floor(x0, x0 + 3, bottom)
            self.kill_under(x0 + 4, x0 + 9, bottom)
            self.node("Elevator", "moving", self.px(x0 + 4), bottom * T, tiles=4,
                      travel=f"Vector2(0, {-height * T})", period=round(height * 0.32, 1))
            self.point(x0 + 6, bottom)
            self.point(x0 + 6, bottom - height)
            top = bottom - height
        else:
            # The way out starts one tile after the last platform
            width = 6 * levels + 1
            self.floor(x0, x0 + width - 1, bottom)
            for k in range(1, levels + 1):
                row = bottom - 4 * k
                px0 = x0 + 2 + 6 * (k - 1)
                self.platforms.append((px0, px0 + 3, row))
                self.point(px0 + 2, row)
                if self.rnd.random() < 0.4:
                    self.coin((px0 + 2) * T, row * T - 10)
            top = bottom - 4 * levels
        self.x = x0 + width
        self.row = top
        self.run(6)

    def drop(self, rows=8):
        """The floor ends and you fall `rows` rows down to the next part"""
        self.safe_margin(8)
        self.run(2, decor=False)
        # The route goes over the edge and straight down
        self.row += rows
        self.point(self.x + 1, self.row)
        self.run(8)

    def crusher_hall(self, count=3, spacing=10, name=None, period=3.6, active=0.8, offset=1.2):
        self.safe_margin(8)
        self.run(6)
        beam = self.x + spacing - 3
        for i in range(count):
            self.run(spacing - 1, decor=False)
            self.node("Crusher", "crusher", self.px(self.x) + 8, self.row * T, height=80.0, chain_length=16.0,
                      auto_period=period, auto_offset=round(i * offset, 1), active_time=active)
            self.hang(self.x, self.row - CEILING_GAP)
            self.coin(self.px(self.x) + 8, self.row * T - 12)
            self.run(1, decor=False)
        if self.grassy:
            # One long beam holds them all
            self.platforms.append((beam, self.x + 1, self.row - CEILING_GAP))
        self.run(8)

    # --- who's who -----------------------------------------------------------
    def enemy(self, kind, col, room=6):
        """Puts one enemy on the floor at `col`, with `room` tiles to its right
        for itself. Returns how many of them it uses"""
        rnd = self.rnd
        x, y = self.px(col), self.row * T
        phase = round(rnd.random(), 2)
        tiles = min(room, rnd.randint(3, 6))
        def put(scene, dx=0, dy=0, travel=tiles * T, **props):
            self.node(scene.capitalize(), scene, x + dx, y + dy, travel=f"Vector2({travel}, 0)", phase=phase, **props)
        if kind in THROWERS:
            # Alone on the flat: throws at whoever is coming
            return self.thrower(kind, col + 2, reach=min(8, room + 3)) or 3
        if kind == "bat":
            # High enough to run under; jumping under it is what hurts
            put("bat", dy=-3 * T - 4, speed=50.0, bob=8.0)
        elif kind == "bee":
            # Flies in a circle that comes down to the floor: pass when it's up
            radius = rnd.randint(20, 28)
            put("bee", 8 + radius, -24, radius, speed=rnd.randint(70, 90))
            return 4
        elif kind == "ghost":
            # Floats at head height; goes see-through every few seconds
            put("ghost", dy=-2, speed=22.0, bob=4.0)
        elif kind == "frog":
            tiles = min(room, rnd.choice([4, 6]))
            put("frog", travel=tiles * T)
        elif kind == "penguin":
            tiles = min(room, rnd.randint(6, 9))
            put("penguin", travel=tiles * T, speed=rnd.randint(85, 100))
        elif kind == "hawk":
            # Zigzags down to head height and back up while it patrols
            tiles = min(room, rnd.randint(6, 9))
            put("hawk", dy=-10, travel=tiles * T, speed=55.0, dive=40.0, zig=40.0)
        elif kind == "mace":
            # Swings from the ceiling (stone levels), skimming the floor
            up = CEILING_GAP - (1 if self.road_above else 0)
            self.hang(col + 6, self.row - up)
            self.node("Mace", "mace", self.px(col + 6) + 8, (self.row - up + 1) * T,
                      travel=f"Vector2({(up - 1) * T - 12}, 0)", swing=round(rnd.uniform(0.8, 1.0), 2),
                      period=round(rnd.uniform(2.2, 2.8), 1), phase=phase)
            return 12
        elif kind == "ram":
            tiles = min(room, 11)
            put("ram", travel=tiles * T, speed=rnd.randint(170, 190))
        elif kind == "mole":
            tiles = min(room // 3, 3) * 3
            put("mole", 8, travel=tiles * T)
        elif kind == "spider":
            # Out on a branch (a little platform) where there's no ceiling
            if self.grassy:
                self.platforms.append((col, col + 2, self.row - 8))
            self.hang(col + 1, self.row - 8)
            self.node("Spider", "spider", self.px(col + 1) + 8, (self.row - 7) * T + 13,
                      travel=f"Vector2(0, {7 * T - 17})", phase=phase)
            return 3
        elif kind == "snail":
            put("snail", travel=min(room, 3) * T, speed=12.0)
            return 3
        elif kind == "golem":
            self.node("Golem", "golem", self.px(col + 2), y, phase=phase)
            return 5
        elif kind == "hen":
            put("hen", speed=35.0)
        else:
            put("spiky", speed=45.0)
        return tiles

    def thrower(self, who, col, reach=8, drop=0, arc=48.0, row=None, period=None, right=False):
        """A thrower whose shots land `reach` tiles before it and `drop` rows
        down (right: after it)"""
        row = self.row if row is None else row
        self.node("Thrower", "thrower", self.px(col) + 8, row * T, who=f'"{who}"',
                  aim=f"Vector2({(reach if right else -reach) * T}, {drop * T})", arc=arc,
                  period=period or round(self.rnd.uniform(2.2, 2.8), 1), air_time=1.1, phase=round(self.rnd.random(), 2))

    # --- sections with enemies -----------------------------------------------
    def enemies_run(self, kinds, space=15):
        """Enemies on the flat, `space` tiles from where one's ground ends to
        where the next one's begins (15: a jump over one never lands on the
        next)"""
        self.safe_margin(8)
        self.run(12)
        for i, kind in enumerate(kinds):
            used = self.enemy(kind, self.x, 11)
            self.run(used, decor=False)
            self.mark_jump(self.x)
            self.run(space if i < len(kinds) - 1 else 9)

    def valley(self, kinds, depth=2, width=15):
        """Dips in the ground with someone living in each: drop onto them from
        the edge, or wait for your moment"""
        self.safe_margin(8)
        self.run(4)
        for kind in kinds:
            self.row += depth
            x0 = self.x
            self.point(x0 + 1, self.row)    # the route goes over the edge, not through it
            self.run(width, decor=False)
            self.enemy(kind, x0 + 6, width - 10)
            self.row -= depth
            self.run(7)
        self.mark_jump(self.x - 6)

    def terraces(self, kinds, rise=3, width=17, up=True):
        """Big steps up (or down) a hillside, one enemy on each"""
        self.safe_margin(8)
        self.run(5)
        for kind in kinds:
            self.row += -rise if up else rise
            x0 = self.x
            self.point(x0 + 1, self.row)
            self.run(width, decor=False)
            if kind:
                self.enemy(kind, x0 + 6, width - 10)
        self.mark_jump(self.x - 3)
        self.run(5)

    def islands(self, kinds, width=13, gaps=(4, 5), rises=(-1, 0, 1)):
        """Islands over a pit, each with its owner (None: empty)"""
        self.safe_margin()
        self.run(3, decor=False)
        start = self.row
        for kind in kinds:
            self.pit(self.rnd.randint(*gaps), rise=self.rnd.choice(rises), start=start)
            x0 = self.x
            self.run(width, decor=False)
            if kind:
                self.enemy(kind, x0 + 5, width - 8)
        self.pit(4)
        self.run(6, decor=False)
        self.mark_jump(self.x)

    def pit(self, gap, rise=0, start=None):
        """Just the hole (with lava in the volcano) to a floor `rise` rows up"""
        x0, before = self.x, self.row
        self.row -= rise
        if start is not None:
            self.row = min(max(self.row, start - 3), start + 3)
        low = max(before, self.row)
        self.kill_under(x0, x0 + gap - 1, low)
        if self.style == "volcano":
            self.node("Lava", "lava", self.px(x0), low * T + 6, tiles=gap, depth=64.0)
        self.x += gap
        self.point(self.x + 1, self.row)

    def bridge(self, planks=5, tiles=4, gap=3):
        """An old bridge: every plank falls once you've stepped on it. Don't stop"""
        self.safe_margin()
        self.run(3, decor=False)
        x0 = self.x
        width = planks * tiles + (planks + 1) * gap
        self.kill_under(x0, x0 + width - 1, self.row)
        if self.style == "volcano":
            self.node("Lava", "lava", self.px(x0), self.row * T + 6, tiles=width, depth=64.0)
        for i in range(planks):
            c = x0 + gap + i * (tiles + gap)
            # (in the volcano no plank dips into the lava)
            row = self.row - [0, 1, 1, 0, 0 if self.style == "volcano" else -1][i % 5]
            self.node("Plank", "falling", self.px(c), row * T, tiles=tiles, shake_time=1.4 * self.margin ** 0.5, respawn_time=1.0)
            self.point(c + tiles // 2, row)
            self.coin(self.px(c + tiles // 2), row * T - 12)
        self.x = x0 + width
        self.run(5, decor=False)
        self.mark_jump(self.x)

    def crocs(self, count=4, gap=3):
        """A pool with crocodiles for stepping stones. They open their mouths
        one after another: go in right after the first one shuts it"""
        self.safe_margin()
        self.run(4, decor=False)
        x0 = self.x
        width = count * 3 + (count + 1) * gap
        self.node("Pool", "lava", self.px(x0), self.row * T + 6, tiles=width, depth=64.0, water="true")
        self.kill_under(x0, x0 + width - 1, self.row)
        for i in range(count):
            c = x0 + gap + i * (3 + gap)
            self.node("Croc", "croc", self.px(c), self.row * T + 2, offset=round(i * 0.8, 1))
            self.point(c + 1, self.row)
        self.x = x0 + width
        self.run(5, decor=False)
        self.mark_jump(self.x)

    def high_road(self, kinds, spring=False, box=True, space=15):
        """Two ways: the ground, with `kinds` on it, or a road of platforms
        above, faster and with a power-up, for whoever gets up there (two good
        jumps, or off a snail's shell) and doesn't miss the gaps"""
        self.safe_margin(8)
        self.run(6)
        x0, row = self.x, self.row
        if spring:
            self.run(4, decor=False)
            self.enemy("snail", self.x, 3)
            self.run(5, decor=False)
            self.mark_jump(self.x)
            self.run(5)
            first = self.x
        else:
            self.platforms.append((x0 + 3, x0 + 6, row - 4))
            self.run(12)
            first = self.x - 2
        self.run(6)
        self.road_above = True
        for i, kind in enumerate(kinds):
            used = self.enemy(kind, self.x, 9)
            self.run(used, decor=False)
            self.mark_jump(self.x)
            self.run(space if i < len(kinds) - 1 else 12)
        self.road_above = False
        # The road above, in stretches with gaps
        c, end, n = first, self.x - 4, 0
        while c + 4 < end:
            length = min(self.rnd.randint(7, 10), end - c)
            self.platforms.append((c, c + length - 1, row - 8))
            self.coins_row(c + 1, c + length - 2, row - 8, step=2)
            if box and n == 1:
                self.node("ItemBox", "item_box", self.px(c + length // 2) + 8, (row - 8) * T - 12)
            c += length + self.rnd.randint(4, 6)
            n += 1

    def hill(self, who, steps=3):
        """Up a hill with someone at the top throwing things down it"""
        self.safe_margin(8)
        self.run(12)
        for _ in range(steps):
            self.row -= 2
            self.run(6, decor=False)
        top = self.x
        self.run(12, decor=False)
        self.thrower(who, top + 5, reach=5 + steps * 6 - 2, drop=steps * 2, arc=72.0)
        self.mark_jump(top + 7)

    def across(self, who, width=7):
        """A pit with someone on the far side throwing over it"""
        self.safe_margin()
        self.run(4, decor=False)
        self.pit(width)
        x0 = self.x
        self.run(14, decor=False)
        self.thrower(who, x0 + 9, reach=width + 12, arc=56.0)
        self.mark_jump(x0 + 11)

    def perch(self, who, count=1):
        """Throwers up on ledges over the road: run through, or hop up and
        squash them"""
        self.safe_margin(8)
        self.run(10)
        for i in range(count):
            c = self.x + 5
            self.platforms.append((c, c + 3, self.row - 5))
            self.thrower(who, c + 1, reach=7, drop=5, arc=20.0, row=self.row - 5, period=2.6)
            self.coins_row(c - 4, c + 6, self.row, step=2)
            self.run(18, decor=False)
        self.mark_jump(self.x - 6)

    def golem(self, helpers=()):
        """The guardian: jump its waves, then over it (its head is a step up to
        the coins)"""
        self.safe_margin(10)
        self.run(16, decor=False)
        self.enemy("golem", self.x)
        for i in range(3):
            self.coin(self.px(self.x + 1 + i), (self.row - 6) * T)
        self.run(5, decor=False)
        self.mark_jump(self.x)
        self.run(15, decor=False)
        self.mark_jump(self.x - 3)

    def saw_run(self, length=24):
        self.safe_margin(8)
        x0 = self.x
        self.run(length)
        self.node("FloorSaw", "saw", self.px(x0 + 4), self.row * T - 10,
                  travel=f"Vector2({(length - 8) * T}, 0)", period=round(length / 8.0, 1))
        # Safe high route over it
        self.platforms.append((x0 + 5, x0 + length - 6, self.row - 5))
        self.coins_row(x0 + 6, x0 + length - 7, self.row - 5, step=2)
        self.mark_jump(x0 + length)
        self.run(6)

    def fan_run(self, name=None, auto=False):
        self.safe_margin(8)
        self.run(6)
        self.node("Spikes", "spikes", self.px(self.x + 2), self.row * T, tiles=3)
        self.run(14, decor=False)
        extra = {"auto_period": 6.0, "auto_offset": round(self.rnd.uniform(0, 3), 1)} if auto else {}
        name = self.node("Fan", "fan", self.px(self.x), self.row * T - 24, name=name, direction=-1, reach=176.0,
                         strength=200.0, active_time=2.5 if auto else 3.0, **extra)
        self.mark_jump(self.x)
        self.run(8)
        return name

    def cannon_run(self):
        self.safe_margin(10)
        self.run(26)
        self.node("Cannon", "cannon", self.px(self.x - 1), self.row * T, parent=".",
                  cannon_look_to='"Left"', fire_rate=1.8, ball_speed=200.0)
        self.mark_jump(self.x)
        self.run(14)

    def button(self, targets):
        """Plate that fires `targets` (traps further ahead) from here"""
        self.run(4, decor=False)
        paths = ", ".join(f'NodePath("../{t}")' for t in targets)
        self.node("Button", "button", self.px(self.x - 2) + 8, self.row * T, targets=f"Array[NodePath]([{paths}])")
        self.mark_jump(self.x)
        self.run(6)

    def balloon_shaft(self, height_rows=60, width=30):
        """Wide shaft with rising balloons; the way out is a ledge at the top right"""
        self.safe_margin(8)
        self.run(4)
        x0 = self.x
        bottom = self.row
        top = bottom - height_rows
        self.floor(x0, x0 + width - 1, bottom)
        for c in range(x0, x0 + width):
            self.ceiling_open.add(c)
        colors = ["Color(0.906, 0.298, 0.235, 1)", "Color(0.204, 0.596, 0.859, 1)", "Color(0.945, 0.769, 0.059, 1)",
                  "Color(0.180, 0.800, 0.443, 1)", "Color(0.608, 0.349, 0.714, 1)"]
        spacing_cols = (width - 4) // 5
        for i in range(5):
            cx = x0 + 3 + i * spacing_cols
            name = self.uname("Balloons")
            self.nodes.append(f'''[node name="{name}" type="Node2D" parent="Hazards"]
position = Vector2({cx * T}, {bottom * T - 8})
script = ExtResource("column")
top_height = {height_rows * T + 120}.0
spacing = 150.0
speed = {self.rnd.choice([40, 46, 52, 58, 62])}.0
phase = {self.rnd.randint(0, 140)}.0
color = {colors[i]}''')
        for k in range(1, 6):
            self.coin((x0 + self.rnd.randint(4, width - 5)) * T, (bottom - k * height_rows // 6) * T)
        self.point(x0 + width // 2, bottom)
        self.point(x0 + width - 4, top)
        self.x = x0 + width
        self.row = top
        self.run(8)

    def ice_run(self, length=30, enemies=()):
        """Slippery ice over a flat stretch, maybe with penguins sliding on it"""
        self.safe_margin(8)
        self.run(4)
        x0 = self.x
        # Each penguin in its own 20-tile slot (a jump over one never lands
        # where the next one slides)
        length = max(length, 8 + 20 * len(enemies))
        self.run(length, decor=False)
        self.node("Ice", "ice", self.px(x0), self.row * T, tiles=length)
        for i, kind in enumerate(enemies):
            cx = x0 + 8 + i * 20
            self.node("Penguin", "penguin", self.px(cx), self.row * T, travel=f"Vector2({6 * T}, 0)",
                      speed=round(self.rnd.uniform(80, 95)), phase=round(self.rnd.random(), 2))
        self.mark_jump(self.x)
        # Room to stop sliding before whatever comes next
        self.run(8)

    def lava_gap(self, width=5, fireball=True):
        """A pit of lava to jump over; a fireball may jump out of it"""
        self.safe_margin()
        self.run(3, decor=False)
        x0 = self.x
        row = self.row
        self.kill_under(x0, x0 + width - 1, row)
        self.node("Lava", "lava", self.px(x0), row * T + 6, tiles=width, depth=64.0)
        if fireball:
            self.node("Fireball", "fireball", self.px(x0) + width * 8, row * T + 8, travel="Vector2(0, -88)",
                      period=round(self.rnd.uniform(2.2, 3.0), 1), phase=round(self.rnd.random(), 2))
        self.x = x0 + width
        self.run(3, decor=False)
        self.mark_jump(self.x)

    def pillars(self, count=5, width=2, gaps=(4, 6), rises=(-2, -1, 0, 1, 2), lava=False):
        """Narrow islands over a pit (or lava), each at its own height: one
        exact jump after another"""
        self.safe_margin(8)
        self.run(3, decor=False)
        start = self.row
        for _ in range(count):
            gap = self.rnd.randint(*gaps)
            x0 = self.x
            before = self.row
            # Never far from where the section started
            self.row = min(max(self.row - self.rnd.choice(rises), start - 4), start + 4)
            low = max(before, self.row)
            self.kill_under(x0, x0 + gap - 1, low)
            if lava or self.style == "volcano":
                self.node("Lava", "lava", self.px(x0), low * T + 6, tiles=gap, depth=64.0)
            self.x += gap
            self.run(width, decor=False)
        self.mark_jump(self.x)
        self.run(3, decor=False)

    def lava_run(self, pits=3):
        for i in range(pits):
            self.lava_gap(self.rnd.choice([4, 5, 6]), fireball=i % 2 == 0)
            self.run(12)

    def finish(self):
        self.flag_every = float("inf")      # a flag right before the finish line is no use
        self.safe_margin(10)
        self.run(14)
        self.finish_col = self.x - 6
        self.point(self.finish_col, self.row)
        self.run(6, decor=False)

    # --- output --------------------------------------------------------------
    def render_tiles(self):
        tiles = {}
        self.depth = {}             # (x, y) -> rows below the surface (ground only)
        cols = sorted(self.surface)
        first, last = cols[0], cols[-1]
        r0 = self.surface[first]
        r1 = self.surface[last]
        if self.grassy:
            # More land past both ends (with trees too: decorate sees it)
            for i in range(1, BORDER + 1):
                self.surface[first - i] = r0 - END_CLIFF
                self.surface[last + i] = r1 - END_CLIFF
            cols = sorted(self.surface)
        for x in cols:
            r = self.surface[x]
            # Fill down out of sight, and further where the neighbour is lower
            neighbours = [self.surface.get(x - 1, r), self.surface.get(x + 1, r)]
            depth = max(FILL, max(n - r for n in neighbours) + 4)
            left_open = self.surface.get(x - 1) is None or self.surface.get(x - 1) > r
            right_open = self.surface.get(x + 1) is None or self.surface.get(x + 1) > r
            for d in range(depth + 1):
                y = r + d
                top = d == 0
                bottom = d == depth
                self.depth[(x, y)] = d
                if self.grassy:
                    col = 0 if left_open else (2 if right_open else 1)
                    tiles[(x, y)] = (self.src, col, 0 if top else (2 if bottom else 1))
                else:
                    col = 6 if left_open else (8 if right_open else 7)
                    sr = self.stone_row
                    tiles[(x, y)] = (STONE, col, sr if top else (sr + 2 if bottom else sr + 1))
        # Floating platforms
        for x0, x1, row in self.platforms:
            for x in range(x0, x1 + 1):
                if self.grassy:
                    tiles[(x, row)] = (self.src, 3 if x == x0 else (5 if x == x1 else 4), 0)
                else:
                    tiles[(x, row)] = (STONE, 6 if x == x0 else (8 if x == x1 else 7), self.stone_row - 2)
        # Ceiling for stone levels: lowest floor around minus CEILING_GAP, with
        # side walls where its height changes
        self.ceiling = {}
        if self.style == "stone":
            ceiling = {}
            for x in range(first - 2, last + 3):
                window = [self.surface[c] for c in range(x - 6, x + 7) if c in self.surface]
                if not window:
                    continue
                climb_tops = [row for (x0, x1, row) in self.platforms if x0 - 6 <= x <= x1 + 6]
                ceiling[x] = min(window + climb_tops) - CEILING_GAP
            for x, c in ceiling.items():
                if x in self.ceiling_open:
                    continue
                top = min(ceiling.get(x - 1, c), ceiling.get(x + 1, c), c) - 4
                self.ceiling[x] = c
                for y in range(top, c + 1):
                    tiles[(x, y)] = (STONE, 7, self.stone_row + (2 if y == c else 1))
        # Stone levels end in solid rock, from above the ceiling to the depths
        if not self.grassy:
            rock = (STONE, 7, self.stone_row + 1)
            for (xs, r) in ((range(first - BORDER, first), r0), (range(last + 1, last + BORDER + 1), r1)):
                for x in xs:
                    for y in range(r - 20, r + FILL + 1):
                        tiles[(x, y)] = rock
                        self.depth[(x, y)] = max(0, y - r)
        for col, row in self.hangers:
            if (col, row) in tiles:
                continue
            # A block of rock down from the ceiling, or a beam where there's
            # none near (or a road runs up there)
            up = next((r for r in range(row - 1, row - 9, -1) if (col, r) in tiles), None)
            block = not self.grassy and up is not None and not any(
                p0 - 2 <= col <= p1 + 2 and p >= up for (p0, p1, p) in self.platforms)
            for i in (-1, 0, 1):
                for r in range(up + 1 if block else row, row + 1):
                    look = (self.src, 4 + i, 0) if self.grassy else (STONE, 7 + i if not block else 7,
                        self.stone_row + (2 if r == row else 1) if block else self.stone_row - 2)
                    tiles.setdefault((col + i, r), look)
        tiles.update({k: v for k, v in self.extra_tiles.items() if k not in tiles})
        if self.grassy:
            self.decorate(tiles)
        else:
            self.decorate_stone()
        return tiles

    def decorate_stone(self):
        """Torches on the back wall and, in the castle, banners hanging from
        the ceiling (nodes, not tiles, so they flicker and sway)"""
        rnd = random.Random(zlib.crc32(self.name.encode()) + 1)
        busy = set()
        for n in self.nodes:
            if 'parent="Hazards"' in n:
                for x_px in [float(v) for v in re.findall(r"position = Vector2\(([-\d.]+),", n)]:
                    busy.update(range(int(x_px // T) - 1, int(x_px // T) + 4))
        colors = ["Color(0.66, 0.2, 0.29, 1)", "Color(0.24, 0.35, 0.68, 1)", "Color(0.45, 0.25, 0.6, 1)"]
        x = min(self.surface) + 6
        while x < max(self.surface) - 6:
            r = self.surface.get(x)
            if r is None or x in busy or self.surface.get(x + 1) != r:
                x += 1
                continue
            self.decor_nodes.append(f'''[node name="Torch{x}" parent="Decor" instance=ExtResource("torch")]
position = Vector2({x * T + 8}, {(r - 3) * T})''')
            c = self.ceiling.get(x + 4)
            if self.stone_row == 12 and c is not None and r - c > 6:
                self.decor_nodes.append(f'''[node name="Banner{x}" parent="Decor" instance=ExtResource("banner")]
position = Vector2({(x + 4) * T + 8}, {(c + 1) * T})
color = {rnd.choice(colors)}''')
            x += rnd.randint(10, 16)

    def decorate(self, tiles):
        """Trees, bushes, flowers, rocks, stumps and vines on the flat floor,
        away from hazards, platforms and the route's important spots. Uses its
        own random numbers so the level itself stays the same"""
        rnd = random.Random(zlib.crc32(self.name.encode()))
        busy = set()
        for n in self.nodes:
            if 'parent="Hazards"' not in n:
                continue
            for x_px in [float(v) for v in re.findall(r"position = Vector2\(([-\d.]+),", n)]:
                c = int(x_px // T)
                busy.update(range(c - 1, c + 4))
        platform_cols = {}
        for x0, x1, row in self.platforms:
            for c in range(x0 - 1, x1 + 2):
                platform_cols[c] = max(platform_cols.get(c, -999), row)
        src = self.src
        x = min(self.surface) + 4
        last = max(self.surface) - 4
        while x < last:
            r = self.surface.get(x)
            flat = r is not None and all(self.surface.get(c) == r for c in (x - 1, x, x + 1))
            # Row of the nearest platform above (far away if none)
            room = platform_cols.get(x, -999)
            free = flat and x not in busy and (x, r - 1) not in tiles
            if not free:
                x += 1
                continue
            roll = rnd.random()
            if roll < 0.14 and r - room > 5 and all((x, r - k) not in tiles for k in (1, 2, 3)):
                # Tall tree: trunk, then two of leaves
                tiles[(x, r - 1)] = (src, 2, 5)
                tiles[(x, r - 2)] = (src, 2, 4)
                tiles[(x, r - 3)] = (src, 2, 3)
                x += rnd.randint(4, 9)
            elif roll < 0.24 and r - room > 2:
                tiles[(x, r - 1)] = (src, 3, 5)  # small tree
                x += rnd.randint(3, 6)
            elif roll < 0.55:
                tiles[(x, r - 1)] = (src, rnd.choice([3, 3, 6, 6, 4, 5]), 6)  # flowers, bush, pebble, rock
                x += rnd.randint(2, 5)
            elif roll < 0.61:
                tiles[(x, r - 1)] = (src, 4, 5)  # stump
                x += rnd.randint(3, 6)
            else:
                x += 1
        # Vines hanging under floating platforms now and then
        for x0, x1, row in self.platforms:
            if rnd.random() < 0.35:
                vx = rnd.randint(x0, x1)
                if (vx, row + 1) not in tiles and (vx, row + 2) not in tiles:
                    tiles[(vx, row + 1)] = (src, 1, 3)
                    tiles[(vx, row + 2)] = (src, 1, 5)

    def write(self, path):
        tiles = self.render_tiles()
        # The ground gets darker the deeper it goes: deeper rows go in their
        # own (tinted) layers
        layers = {"TileMapLayer": {}, "Deep": {}, "Deeper": {}}
        for pos, tile in tiles.items():
            d = self.depth.get(pos, 0)
            layers["TileMapLayer" if d < 2 else ("Deep" if d < 5 else "Deeper")][pos] = tile
        def encode(layer_tiles):
            data = bytearray(struct.pack("<H", 0))
            for (x, y), (src, ax, ay) in sorted(layer_tiles.items()):
                data += struct.pack("<hhHHHH", x, y, src, ax, ay, 0)
            return base64.b64encode(bytes(data)).decode()
        uid = f' uid="{self.uid}"' if self.uid else ""
        scenes = {
            "background": f"res://race/backgrounds/{self.background}.tscn",
            "race_finish": "res://race/finish_line.tscn",
            "checkpoint": "res://race/checkpoint.tscn",
            "spikes": "res://race/hazards/spikes.tscn",
            "saw": "res://race/hazards/saw.tscn",
            "falling": "res://race/hazards/falling_platform.tscn",
            "moving": "res://race/hazards/moving_platform.tscn",
            "retractable": "res://race/hazards/retractable_spikes.tscn",
            "trap_door": "res://race/hazards/trap_door.tscn",
            "crusher": "res://race/hazards/crusher.tscn",
            "fan": "res://race/hazards/fan.tscn",
            "button": "res://race/hazards/trap_button.tscn",
            "spiky": "res://race/enemies/spiky.tscn",
            "bat": "res://race/enemies/bat.tscn",
            "frog": "res://race/enemies/frog.tscn",
            "ghost": "res://race/enemies/ghost.tscn",
            "bee": "res://race/enemies/bee.tscn",
            "fireball": "res://race/enemies/fireball.tscn",
            "penguin": "res://race/enemies/penguin.tscn",
            "hawk": "res://race/enemies/hawk.tscn",
            "mace": "res://race/enemies/mace.tscn",
            **{k: f"res://race/enemies/{k}.tscn" for k in ("hen", "ram", "mole", "spider", "snail", "thrower", "golem")},
            "croc": "res://race/hazards/croc.tscn",
            "ice": "res://race/hazards/ice_zone.tscn",
            "item_box": "res://race/powerups/item_box.tscn",
            "torch": "res://race/decor/torch.tscn",
            "banner": "res://race/decor/banner.tscn",
            "lava": "res://race/hazards/lava.tscn",
        }
        root_extra = self.root_extra
        if "camera_offset" not in root_extra:
            root_extra += f"camera_offset = Vector2(0, {-68 if self.script == 'level' else -44})\n"    # more sky than earth
        if self.script in ("level", "fish_river"):
            root_extra += "camera_zoom = 0.75\n"
        if self.background in ("day", "sunset", "sky", "forest", "snow"):
            root_extra += "cloud_shadows = true\n"
        ext = [
            f'[ext_resource type="Script" path="res://race/{self.script}.gd" id="race_level"]',
            f'[ext_resource type="Texture2D" path="res://resources/nes/tiles_{[k for k, v in GROUND.items() if v == self.src][0]}.png" id="platform_tex"]',
            '[ext_resource type="Script" path="res://race/kill_zone.gd" id="race_kill"]',
            '[ext_resource type="Script" path="res://race/hazards/balloon_column.gd" id="column"]',
            '[ext_resource type="TileSet" path="res://resources/level_tileset.tres" id="level_tileset"]',
            '[ext_resource type="PackedScene" uid="uid://bfsx5wh40fsn8" path="res://Enemies/Cannon/cannon.tscn" id="cannon"]',
            '[ext_resource type="PackedScene" uid="uid://d2l5myn53o5qe" path="res://collectables/coin.tscn" id="coin"]',
        ] + [f'[ext_resource type="PackedScene" path="{p}" id="{i}"]' for i, p in scenes.items()
             if i in ("background", "race_finish") or f'ExtResource("{i}")' in "".join(self.nodes + self.decor_nodes)]
        # Kill zones: one under each gap, plus a big one under everything
        lowest = max(self.surface.values())
        cols = sorted(self.surface)
        width = (cols[-1] - cols[0] + 40) * T
        kills = self.kill_zones + [((cols[0] + cols[-1]) * T / 2, (lowest + 25) * T, width)]
        subs = [f'''[sub_resource type="RectangleShape2D" id="Kill{i}"]
size = Vector2({w}, 32)''' for i, (_, _, w) in enumerate(kills)]
        kill_nodes = [f'''[node name="Kill{i}" type="Area2D" parent="KillZones"]
position = Vector2({x}, {y})
collision_layer = 0
script = ExtResource("race_kill")
pit = true

[node name="CollisionShape2D" type="CollisionShape2D" parent="KillZones/Kill{i}"]
shape = SubResource("Kill{i}")''' for i, (x, y, _) in enumerate(kills)]
        points = []
        for (x, y) in self.course:
            points += ["0", "0", "0", "0", str(x), str(y)]
        hazards = [n for n in self.nodes if 'parent="Hazards"' in n]
        coins = [n for n in self.nodes if 'parent="Coins"' in n]
        others = [n for n in self.nodes if n not in hazards and n not in coins]
        spawn = (40, self.surface[0] * T - 2)
        finish = (self.finish_col * T, (self.finish_row if self.finish_row is not None else self.surface[self.finish_col]) * T)
        out = f'''[gd_scene format=4{uid}]

{chr(10).join(ext)}

{chr(10).join(subs)}

[sub_resource type="Curve2D" id="Curve2D_course"]
_data = {{
"points": PackedVector2Array({", ".join(points)})
}}
point_count = {len(self.course)}

[node name="{self.name}" type="Node2D"]
script = ExtResource("race_level")
{root_extra}platform_texture = ExtResource("platform_tex")

[node name="Background" parent="." instance=ExtResource("background")]

[node name="Spawn" type="Marker2D" parent="." groups=["spawn"]]
position = Vector2({spawn[0]}, {spawn[1]})

[node name="Course" type="Path2D" parent="."]
visible = false
curve = SubResource("Curve2D_course")

[node name="Deeper" type="TileMapLayer" parent="."]
{"" if self.grassy else "modulate = Color(0.62, 0.6, 0.68, 1)" + chr(10)}tile_map_data = PackedByteArray("{encode(layers["Deeper"])}")
tile_set = ExtResource("level_tileset")

[node name="Deep" type="TileMapLayer" parent="."]
{"" if self.grassy else "modulate = Color(0.8, 0.78, 0.84, 1)" + chr(10)}tile_map_data = PackedByteArray("{encode(layers["Deep"])}")
tile_set = ExtResource("level_tileset")

[node name="TileMapLayer" type="TileMapLayer" parent="."]
tile_map_data = PackedByteArray("{encode(layers["TileMapLayer"])}")
tile_set = ExtResource("level_tileset")

[node name="Hazards" type="Node2D" parent="."]

[node name="Coins" type="Node2D" parent="."]

[node name="KillZones" type="Node2D" parent="."]

[node name="Decor" type="Node2D" parent="."]

{chr(10).join(n + chr(10) for n in hazards + coins + others + self.decor_nodes)}
{chr(10).join(k + chr(10) for k in kill_nodes)}
[node name="FinishLine" parent="." instance=ExtResource("race_finish")]
position = Vector2({finish[0]}, {finish[1]})
'''
        open(path, "w").write(out)
        print(path, "columns", len(self.surface), "tiles", len(tiles), "course points", len(self.course))
