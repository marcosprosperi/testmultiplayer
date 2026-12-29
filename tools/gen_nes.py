# The NES look (levels with `retro` on): ground tiles, sprites and parallax
# layers, all original pixel art in the console's colors.
# Usage: python3 gen_nes.py ../resources
import math, random, sys
from PIL import Image

OUT = sys.argv[1] + "/nes"
W = 480
K = (0, 0, 0, 255)
WHITE = (252, 252, 252, 255)
SKY, SKY_LIGHT = (92, 148, 252, 255), (164, 228, 252, 255)
GREEN, GREEN_DARK, LIME = (0, 184, 0, 255), (0, 120, 0, 255), (184, 248, 24, 255)
TAN, ORANGE, BROWN = (252, 216, 168, 255), (228, 92, 16, 255), (136, 20, 0, 255)
GOLD, RED = (248, 184, 0, 255), (248, 56, 0, 255)
GRAY, GRAY_DARK = (188, 188, 188, 255), (124, 124, 124, 255)
PURPLE, PURPLE_DARK = (152, 120, 248, 255), (104, 68, 252, 255)
PINK = (248, 164, 192, 255)
PAINT = (255, 0, 255, 255)   # the player's color, swapped in the game

LETTERS = {".": None, "K": K, "W": WHITE, "P": PAINT, "G": GOLD, "g": GREEN, "d": GREEN_DARK, "l": LIME,
    "t": TAN, "o": ORANGE, "b": BROWN, "r": RED, "s": GRAY, "x": GRAY_DARK, "v": PURPLE, "u": PURPLE_DARK, "p": PINK}


def art(rows):
    width = max(len(r) for r in rows)
    img = Image.new("RGBA", (width, len(rows)))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if LETTERS[c]:
                img.putpixel((x, y), LETTERS[c])
    return img


def strip(name, frames):
    """Frames side by side, feet on the bottom row"""
    w = max(f.width for f in frames)
    h = max(f.height for f in frames)
    out = Image.new("RGBA", (w * len(frames), h))
    for i, f in enumerate(frames):
        out.paste(f, (i * w + (w - f.width) // 2, h - f.height))
    out.save(f"{OUT}/{name}.png")


# --- Sprites -----------------------------------------------------------------

HEAD = """
....PPP.........
..PPPPPP........
...PPKKKKKK.....
....KWWWWWWK....
...KWWWWWWWWK...
...KWWsKKKKKKK..
...KWsKKWKKWKK..
...KWsKKWKKWKK..
...KssKKKKKKKK..
....KsssssssK...""".split()
BODY = """
.PP..KKKKKKK....
PPPPKPPPPPPK....
..PPKPPPPPPPK...
...KWKPPPPKWK...
...KWKPPPPKWK...
....KKGGGGKK....""".split()
LEGS = {
    "idle": """
....KPPKPPK.....
....KPPKPPK.....
...KKKK.KKKK....
...KKKKKKKKKK...""",
    "run1": """
...KPPPPPPPK....
..KPPKK.KPPPKK..
.KKPK....KKPKKK.
.KKK.......KKK..""",
    "run2": """
....KPPPPPK.....
....KKPPPKK.....
.....KKPPKK.....
.....KKKKKKK....""",
    "run3": """
....KPPPPPPK....
..KKKPPKKPPK....
..KKKKK..KKKK...
..........KKKK..""",
    "jump": """
...KPPPPPPPPKK..
..KPPKKKKKPPKKK.
.KKKK......KKKK.
.KKK............"""}
RUN_ARMS = """
.PPP.KKKKKKK....
PPPPKPPPPPPK....
..PPKPPPPPPKWK..
..KWKPPPPPKWWK..
..KWWKPPPPKKK...
...KKGGGGGK.....""".split()
JUMP_ARMS = """
PP...KKKKKKKWK..
PPPPKPPPPPPKWK..
.PPPKPPPPPPPK...
..KWKPPPPPPK....
..KWWKPPPPK.....
...KKGGGGGK.....""".split()
def outlined(img):
    """A black edge around everything (the plume and the scarf have none)"""
    out = Image.new("RGBA", (img.width + 2, img.height + 1))
    for y in range(img.height):
        for x in range(img.width):
            if img.getpixel((x, y))[3]:
                for dx, dy in ((0, 1), (2, 1), (1, 0), (1, 2)):
                    if y + dy < out.height and img.getpixel((x, y)) != K:
                        out.putpixel((x + dx, y + dy), K)
    out.alpha_composite(img, (1, 1))
    return out

runner = ([art(HEAD + BODY + LEGS["idle"].split())]
      + [art(HEAD + RUN_ARMS + LEGS[k].split()) for k in ("run1", "run2", "run3")]
      + [art(HEAD + JUMP_ARMS + LEGS["jump"].split())])
strip("runner", [outlined(f) for f in runner])

strip("slime", [art(r.split()) for r in ("""
.....KKKKKK.....
...KKllggggKK...
..KllgggggggdK..
..KlggWWgWWgdK..
.KlgggWKgWKggdK.
.KggggWKgWKggdK.
.KgggggggggggdK.
KgggggKKKKggggdK
KgggggggggggdddK
.KKKKKKKKKKKKKK.""", """
................
....KKKKKKKK....
..KKllggggggKK..
.KllgggggggggdK.
KllgggWWgWWgggdK
KlggggWKgWKgggdK
KgggggWKgWKgggdK
KggggggggggggddK
KgggggKKKKgggddK
.KKKKKKKKKKKKKK.""", """
.KKKKKKKKKKKKKK.
KKllggggggggddKK
KKKKKKKKKKKKKKKK""")])

strip("spiky", [art(r.split()) for r in ("""
.....K...K......
..K.KsK.KsK.K...
.KsKKWKKKWKKsK..
.KWWKoooooKWWK..
K.KKoooooooKK.K.
WKKoooooooooKKW.
.KoooooooKKKtK..
KKooooooKWKtttK.
KoooooooKWKttKK.
Kooooooottttttr.
.KbooooottttKK..
..KKKKKKKKKK....
..KtK....KtK....""", """
.....K...K......
..K.KsK.KsK.K...
.KsKKWKKKWKKsK..
.KWWKoooooKWWK..
K.KKoooooooKK.K.
WKKoooooooooKKW.
.KoooooooKKKtK..
KKooooooKWKtttK.
KoooooooKWKttKK.
Kooooooottttttr.
.KbooooottttKK..
..KKKKKKKKKK....
....KtK.KtK.....""")])

strip("bat", [art(r.split()) for r in ("""
KK............KK
KvKK..K..K..KKvK
KvvvKKvKKvKKvvvK
.KvvvKvvvvKvvvK.
..KuvKrvvrKvuK..
...KKKvvvvKKK...
.....KvWWvK.....
......KKKK......""", """
......K..K......
.....KvKKvK.....
..KKKKvvvvKKKK..
.KvvvKrvvrKvvvK.
KvvuKKvvvvKKuvvK
KvuK.KvWWvK.KuvK
KuK...KKKK...KuK
KK............KK""", """
..KKKKKKKKKKKK..
.KvvvvvvvvvvvvK.
..KKKKKKKKKKKK..""")])

strip("coin", [art(r.split()) for r in ("""
...KKKKKK...
..KGGGGGGK..
.KGWWGGGGoK.
KGWGGooGGGoK
KGWGoGGoGGoK
KGGGoGGoGGoK
KGGGoGGoGGoK
KGGGoGGoGGoK
KGGGGooGGGoK
.KGGGGGGGoK.
..KGooooGK..
...KKKKKK...""", """
...KKKK...
..KGGGoK..
.KGWGGGoK.
.KGWGoGoK.
.KGGGoGoK.
.KGGGoGoK.
.KGGGoGoK.
.KGGGoGoK.
.KGGGGGoK.
.KGGGGGoK.
..KGGGoK..
...KKKK...""", """
..KK..
.KWGK.
.KWGK.
.KGGK.
.KGGK.
.KGGK.
.KGGK.
.KGGK.
.KGGK.
.KGGK.
.KGoK.
..KK..""")])

QUESTION = """
.KKKKKKKKKKKKKK.
KttttttttttttooK
KtKGGGGGGGGGGKoK
KtGGGooooooGGGoK
KtGGooKKKKooKGoK
KtGGooKGGGooKGoK
KtGGGKKGGGooKGoK
KtGGGGGooooKKGoK
KtGGGGGooKKKGGoK
KtGGGGGooKGGGGoK
KtGGGGGGKKGGGGoK
KtGGGGGooKGGGGoK
KtGGGGGooKGGGGoK
KtKGGGGGKKGGGKoK
KoooooooooooooooK
.KKKKKKKKKKKKKK.""".split()
box = art([r[:16] for r in QUESTION])
def swap(img, pairs):
    out = img.copy()
    for y in range(out.height):
        for x in range(out.width):
            out.putpixel((x, y), pairs.get(out.getpixel((x, y)), out.getpixel((x, y))))
    return out
# The old palette trick: the block glows through its colors
strip("box", [box, swap(box, {GOLD: ORANGE, ORANGE: BROWN}), swap(box, {GOLD: BROWN, ORANGE: K, TAN: ORANGE}),
              swap(box, {GOLD: ORANGE, ORANGE: BROWN})])

strip("spikes", [art("""
...KK......KK...
...KWK.....KWK..
..KWsK....KWsK..
..KWsK....KWsK..
..KWssK...KWssK.
.KWsssK..KWsssK.
.KWsssxK.KWsssxK
KWssssxKKWssssxK
KWsssxxKKWsssxxK
KKKKKKKKKKKKKKKK""".split())])

# Flag: a pole and a cloth that waves (white cloth = not reached yet)
def flag(shift, cloth, mark):
    img = Image.new("RGBA", (24, 42))
    for y in range(6, 42):
        for x, c in ((2, K), (3, WHITE), (4, GRAY), (5, K)):
            img.putpixel((x, y), c)
    ball = art(".KKKK. KGGGGK KWGGoK KGGGoK KGGooK .KKKK.".split())
    img.alpha_composite(ball, (1, 0))
    for x in range(17):
        dy = [0, 1, 1, 0][(x // 4 + shift) % 4]
        for y in range(12):
            edge = y in (0, 11) or x == 16
            img.putpixel((6 + x, 8 + y + dy), K if edge else (mark if 4 <= x <= 11 and 3 <= y <= 8 and (x // 2 + y // 2) % 2 else cloth))
    return img
strip("flag", [flag(0, WHITE, GRAY), flag(1, WHITE, GRAY), flag(0, GREEN, LIME), flag(1, GREEN, LIME)])

def finish(shift):
    img = Image.new("RGBA", (40, 64))
    for y in range(4, 64):
        for x, c in ((2, K), (3, LIME), (4, GREEN), (5, GREEN_DARK), (6, K)):
            img.putpixel((x, y), c)
    img.alpha_composite(art(".KKKKK. KGGGGGK KWGGGoK KWGGGoK KGGGooK KGGoooK .KKKKK.".split()), (1, 0))
    for x in range(32):
        dy = [0, 1, 2, 1][(x // 5 + shift) % 4]
        for y in range(22):
            edge = y in (0, 21) or x == 31
            img.putpixel((7 + x, 8 + y + dy), K if edge or (x // 5 + y // 5) % 2 else WHITE)
    return img
strip("finish", [finish(0), finish(1), finish(2), finish(3)])

def saw(turn):
    n = 26
    img = Image.new("RGBA", (n, n))
    c = (n - 1) / 2
    for y in range(n):
        for x in range(n):
            dx, dy = x - c, y - c
            r = math.hypot(dx, dy)
            a = (math.atan2(dy, dx) / math.tau * 10 + turn) % 1.0
            rim = 12.8 - 4.2 * a
            if r > rim:
                continue
            col = WHITE if r < rim - 1.6 and a < 0.35 else GRAY
            if r > rim - 1.4:
                col = K
            elif r < 7.5:
                col = GRAY_DARK
            if r < 4.6:
                col = K
            if r < 3.4:
                col = RED
            img.putpixel((x, y), col)
    return img
strip("saw", [saw(0), saw(0.33), saw(0.66)])


# --- Ground tiles (same places as in the nature tileset) ---------------------

T = 16
tiles = Image.new("RGBA", (112, 176))
SPOTS = {(3, 4): 1, (4, 4): 1, (3, 5): 2, (4, 5): 2, (11, 12): 1, (12, 12): 1, (11, 13): 2, (12, 13): 2, (9, 7): 1}
# How far the grass hangs, by column (repeats every tile)
HANG = [7, 8, 9, 9, 8, 7, 6, 7, 8, 8, 7, 6, 6, 7, 8, 7]

def ground(col, row, left, right, top, bottom):
    for y in range(T):
        for x in range(T):
            spot = SPOTS.get((x, y))
            c = ORANGE if spot == 1 else (BROWN if spot == 2 else TAN)
            if left and x == 1 or right and x == T - 2:
                c = ORANGE
            if bottom and y == T - 2:
                c = ORANGE
            if top:
                hang = HANG[x]
                if y == 0:
                    c = K
                elif y == 1:
                    c = LIME
                elif y < hang:
                    c = GREEN if y < hang - 2 or x % 3 else GREEN_DARK
                elif y <= hang + 1:
                    c = K
                elif y == hang + 2 and x % 2:
                    c = K
            if left and x == 0 or right and x == T - 1 or bottom and y == T - 1:
                c = K
            tiles.putpixel((col * T + x, row * T + y), c)

for row in range(3):
    for col in range(3):
        ground(col, row, col == 0, col == 2, row == 0, row == 2)
# Floating platforms: a slab of bolted wood-orange blocks
def slab(col, left, right):
    for y in range(T):
        for x in range(T):
            c = ORANGE
            if y in (1, 2):
                c = TAN
            if y == 13:
                c = BROWN
            if (x, y) in ((3, 6), (12, 6), (3, 7), (12, 7), (4, 6), (13, 6)):
                c = K if x in (3, 12) else TAN
            if x == 8 and 3 <= y <= 12:
                c = BROWN
            if left and x == 1 and y < 13:
                c = TAN
            if y in (0, 14) or left and x == 0 or right and x == T - 1:
                c = K
            if y == 15:
                continue
            tiles.putpixel((col * T + x, y), c)
slab(3, True, False), slab(4, False, False), slab(5, False, True)
for y in range(T):       # plain brick
    for x in range(T):
        joint = y % 8 == 7 or (x + (8 if y >= 8 else 0)) % 16 == 15
        tiles.putpixel((6 * T + x, T + y), K if joint else (TAN if y % 8 == 0 else ORANGE))

def put(col, row, rows):
    img = art(rows.split())
    tiles.alpha_composite(img, (col * T + (T - img.width) // 2, row * T + T - img.height))

put(2, 3, """
......KKKK......
....KKllggKK....
...KllggggggK...
..KlggggggggdK..
.KllgggllggggdK.
.KlggglggggggdK.
KllgggggggggggdK
KlgggggggggllgdK
KlgggllggglgggdK
KgggglggggggggdK
KlggggggggggggdK
KggggggggllgggdK
KllgggggglggggdK
KgggllggggggggdK
KggglgggggggggdK
KlggggggggggggdK""")
put(2, 4, """
KggggggggggllgdK
KlgggggggglggddK
KggllgggggggggdK
KgglgggggggggddK
.KgggggggggggdK.
.KgggggllgggddK.
..KggggggggddK..
...KKgggdddKK...
.....KKKKKK.....
......KotK......
......KotK......
......KotK......
......KobK......
......KotK......
......KotK......
......KobK......""")
put(2, 5, """
......KotK......
......KotK......
......KobK......
......KotK......
......KotK......
......KobK......
......KotK......
......KotK......
......KobK......
......KotK......
......KotK......
......KobK......
......KotK......
.....KootK......
....KooottK.....
...KKKKKKKKK....""")
put(3, 5, """
.....KKKKKK.....
...KKllggggKK...
..KllgggggggdK..
.KlggggllggggdK.
.KlggglggggggdK.
KlggggggggggggdK
KgggllggggggggdK
KggglgggggllgddK
.KggggggglgggdK.
..KKgggggggdKK..
....KKKKKKKK....
......KotK......
......KotK......
......KobK......
.....KootK......
....KKKKKKK.....""")
put(4, 5, """
...KKKKKKKKK....
..KttttttttoK...
..KtooooootoK...
..KtotttotoooK..
...KtoooootoK...
...KooooooobK...
...KotooboobK...
...KotooboobK...
..KoooooooobbK..
.KKKKKKKKKKKKKK.""")
put(3, 6, """
.....KKK........
....KrWrK.......
....KWGWK.KKK...
....KrWrKKWrWK..
.....KgK.KrGrK..
.KKK.KgK.KWrWK..
KgggKKgK..KgK...
.KgggKgKKKgK....
..KKKKKKKKKK....""")
put(4, 6, """
.....KKKKK......
...KKWWsssK.....
..KWWsssssxK....
.KWssssssxxxK...
.KKKKKKKKKKKKK..""")
put(5, 6, """
....KKKK........
..KKWWssKK......
.KWWsssssxKKK...
KWssssssxKWsxK..
KsssssxxxKssxxK.
KKKKKKKKKKKKKKKK""")
put(6, 6, """
.....KKKK.......
...KKllggKKK....
..KllggggKllKK..
.KlggWggglggggK.
.KlgggggggWgggdK
KlgggggWgggggddK
KggWggggggggWgdK
KgggggggWgggggdK
KKKKKKKKKKKKKKKK""")
for row in (3, 4, 5):    # vines
    put(1, row, """
......KgK.......
..KKK.KgK.......
.KllgKKgK.......
..KggggK........
...KKKgK........
......KgKKKK....
......KgKllgK...
......KgggggK...
......KgKKKK....
......KgK.......
..KKKKKgK.......
.KllgggK........
..KKKKgK........
......KgK.......
......KgK.......
......KgK.......""")
tiles.save(f"{OUT}/tiles.png")


# --- Parallax layers ---------------------------------------------------------

def dome_layer(name, height, domes, fill, dark, light, dots, edge=None):
    """Round hills or bushes with an outline, over a body that goes down to
    the bottom. domes: (x, y of the top, radius, stretch). Only what you play
    with is outlined in black: back here it's a darker tone, to stand apart"""
    inside = [[False] * W for _ in range(height)]
    for (cx, top, r, tall) in domes:
        for y in range(max(top, 0), height):
            t = (y - top) / (r * tall)
            half = r * math.sqrt(max(0.0, 1 - (1 - min(t, 1.0)) ** 2))
            for x in range(int(cx - half), int(cx + half) + 1):
                inside[y][x % W] = True
    img = Image.new("RGBA", (W, height))
    for y in range(height):
        for x in range(W):
            if not inside[y][x]:
                continue
            near = [y > 0 and inside[y - 1][x], inside[y][(x - 1) % W], inside[y][(x + 1) % W]]
            c = fill
            if not all(near):
                c = edge or fill
            elif not (y > 2 and inside[y - 2][x] and inside[y][(x - 2) % W]):
                c = light
            elif dark is not None and not inside[y][(x + 3) % W]:
                c = dark
            img.putpixel((x, y), c)
    rnd = random.Random(name)
    for _ in range(dots):
        x, y = rnd.randrange(W), rnd.randrange(12, height - 4)
        spots = [(x, y), ((x + 1) % W, y), ((x + 1) % W, y + 1), ((x + 2) % W, y + 1)]
        if all(inside[b - 5][a] and img.getpixel((a, b)) == fill for a, b in spots):
            for p in spots[:2]:
                img.putpixel(p, light)
            if dark:
                for p in spots[2:]:
                    img.putpixel(p, dark)
    img.save(f"{OUT}/{name}.png")

# Far away, no outline: paler and bluer the further back
dome_layer("hills_far", 220, [(40, 30, 90, 1.0), (165, 8, 70, 1.5), (270, 40, 90, 0.9), (390, 0, 80, 1.6), (460, 45, 80, .8)],
           (120, 188, 252, 255), None, (148, 208, 252, 255), 0)
dome_layer("hills_mid", 220, [(90, 36, 100, .8), (230, 10, 74, 1.3), (330, 44, 80, .7), (440, 24, 86, 1.0)],
           (104, 204, 220, 255), (72, 172, 204, 255), (152, 228, 236, 255), 40, (56, 148, 188, 255))
rnd = random.Random(4)
dome_layer("hills_near", 200, [(60, 6, 46, 1.6), (120, 40, 60, .7), (215, 26, 60, 1.0), (300, 0, 40, 2.0), (350, 44, 70, .6), (440, 28, 56, 1.0)],
           (88, 208, 156, 255), (48, 172, 132, 255), (152, 236, 184, 255), 46, (24, 128, 112, 255))
bushes = []
x = 0
while x < W:
    r = rnd.randint(12, 24)
    bushes.append((x, rnd.randint(4, 20), r, 1.0))
    x += int(r * 1.35)
dome_layer("bushes", 190, bushes, (36, 160, 120, 255), (16, 124, 100, 255), (84, 200, 148, 255), 50, (8, 88, 80, 255))
# Leaves right in front of the camera, along the bottom of the screen
front = []
x = 0
while x < W:
    r = rnd.randint(9, 20)
    if rnd.random() < .72:
        front.append((x, 34 - r - rnd.randint(0, 6), r, 1.0))
    x += int(r * 1.3)
dome_layer("front", 34, front, (0, 64, 40, 255), None, (0, 96, 56, 255), 0)

def clouds(name, spots, height, body, shade, outline):
    puff = Image.new("RGBA", (W, height))
    for (cx, cy, s) in spots:
        blobs = [(0, 0, 11), (-13, 4, 8), (13, 4, 8), (-23, 7, 5), (23, 7, 5), (6, -4, 8)]
        def hit(x, y):
            return y <= cy + 9 * s and any((x - cx - bx * s) ** 2 + (y - cy - by * s) ** 2 <= (br * s) ** 2 for bx, by, br in blobs)
        for y in range(height):
            for x in range(int(cx - 34 * s), int(cx + 34 * s)):
                if not hit(x, y):
                    continue
                edge = not (hit(x - 1, y) and hit(x + 1, y) and hit(x, y - 1) and hit(x, y + 1))
                low = not hit(x + 1, y + 4) or (y > cy + 5 * s and (x // 6) % 2 == 0)
                puff.putpixel((x % W, y), outline if edge and outline else (shade if low else body))
    puff.save(f"{OUT}/{name}.png")
clouds("clouds_far", [(70, 26, .6), (190, 50, .5), (300, 18, .7), (420, 44, .55)], 70, (188, 228, 252, 255), (164, 212, 252, 255), None)
clouds("clouds_near", [(110, 30, 1.0), (275, 62, .8), (400, 24, 1.15)], 90, WHITE, SKY_LIGHT, K)

Image.new("RGBA", (W, 270), SKY).save(f"{OUT}/sky.png")
strip("leaf", [art("....KK .KKlgK KlggdK KggdK. .KKK..".split()), art("...... .KKKK. KlgggK KgdddK .KKKK.".split())])
print("ok")
