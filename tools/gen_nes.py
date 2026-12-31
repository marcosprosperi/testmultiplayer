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
    "t": TAN, "o": ORANGE, "b": BROWN, "r": RED, "s": GRAY, "x": GRAY_DARK, "v": PURPLE, "u": PURPLE_DARK, "p": PINK,
    "a": (60, 188, 252, 255), "A": (0, 88, 248, 255), "y": (252, 224, 120, 255), "e": (72, 56, 48, 255)}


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
# More poses: the arms (6 rows) and the legs (4) of each one. The order is the
# one of POSES in ui/sprint_runner.gd
UP_ARMS = """
.PP.KKKKKKKKKK..
PPPPKWPPPPPPWK..
..PPKWPPPPPPWK..
....KKPPPPPPK...
.....KPPPPPPK...
.....KKGGGGK....""".split()
CLIMB_ARMS = """
.PP.KKKKKKKKKK..
PPPPKWPPPPPPKWK.
..PPKWPPPPPPKWK.
....KKPPPPPPKK..
.....KPPPPPPK...
.....KKGGGGK....""".split()
WIDE_ARMS = """
.PP..KKKKKKK....
PPKKKPPPPPPKKK..
.KWWPPPPPPPPWWK.
..KKKPPPPPPKKK..
....KPPPPPPK....
....KKGGGGKK....""".split()
DOWN_ARMS = """
.PP..KKKKKKK....
PPPPKPPPPPPK....
..PKPPPPPPPPK...
.KWPKPPPPPKPWK..
.KWWKPPPPPKWWK..
..KKKGGGGGKKK...""".split()
FALL_ARMS = """
PKKK.KKKKKKKKKK.
KWWPKPPPPPPPWWK.
.KKPPPPPPPPPKK..
..PPKPPPPPPK....
.PP.KPPPPPPK....
.P..KKGGGGKK....""".split()
CHEER_ARMS = """
.PP..KKKKKKKKWK.
PPPPKPPPPPPPPWK.
..PPKPPPPPPPKK..
...KWKPPPPPK....
...KWKPPPPPK....
....KKGGGGKK....""".split()
PUSH_ARMS = """
.PP..KKKKKKK....
PPPPKPPPPPPKKKK.
..PPKPPPPPPPPWWK
....KPPPPPPKKWWK
....KPPPPPPK.KK.
....KKGGGGKK....""".split()
POSE_LEGS = {
    "hang": """
.....KPPKPPK....
.....KPPKPPK....
.....KKKKKKK....
.....KKK.KKK....""",
    "front": """
.....KPPPPPPKKK.
.....KKPPPPPPKKK
.......KKKKKKKKK
................""",
    "back": """
..KKKPPPPPPK....
.KKKPPPPPPKK....
.KKKKKKKKK......
..KK............""",
    "tuck": """
.....KPPPPPPKK..
.....KPPKKPPPKK.
....KKKK..KKKKK.
....KKK.........""",
    "open": """
...KPPPPPPPPK...
..KPPKK..KPPKK..
.KKKK.....KKKK..
.KKK.......KKK..""",
    "squat": """
...KPPPPPPPPK...
..KPPPKKKKPPPK..
..KKKKK..KKKKKK.
................""",
    "brake": """
....KPPPPPPKKKK.
...KPPKKKPPPPKKK
..KKKK..KKKKKKK.
..KKKK..........""",
    "sit": """
....KPPPPPPPKKK.
....KPPPPPPPPKKK
....KKKKKKKKKKKK
................"""}
BLINK = [r.replace("KKWKKWKK", "KKKKKKKK") for r in HEAD]
DIZZY = HEAD[:6] + ["...KWsKWKWWKWK..", "...KWsKKWKKWKK..", "...KssKWKWWKWK.."] + HEAD[9:]
def pose(head, arms, legs):
    return art(head + arms + (POSE_LEGS.get(legs) or LEGS[legs]).split())
runner += [pose(HEAD, UP_ARMS, "hang"), pose(HEAD, UP_ARMS, "front"), pose(HEAD, UP_ARMS, "back"), pose(HEAD, CLIMB_ARMS, "tuck"),
           pose(HEAD, FALL_ARMS, "hang"), pose(HEAD, DOWN_ARMS, "tuck"), pose(HEAD, FALL_ARMS, "open"), pose(HEAD, DOWN_ARMS, "squat"),
           pose(HEAD, WIDE_ARMS, "brake"), pose(DIZZY, WIDE_ARMS, "idle"), pose(HEAD, CHEER_ARMS, "idle"), pose(BLINK, BODY, "idle"),
           pose(HEAD, PUSH_ARMS, "idle"), pose(HEAD, PUSH_ARMS, "squat"), pose(HEAD, WIDE_ARMS, "back"), pose(HEAD, WIDE_ARMS, "front")]
strip("runner", [outlined(f) for f in runner])

# Facing the camera, closer: [standing, step left, step right, header, knees
# bent, sad, cheering]
FRONT_HEAD = """
..........PPPP..........
........PPPPPPPP........
.......PPPPPPPPPP.......
.......KKKPPPPKKK.......
.....KKWWWKPPKWWWKK.....
....KWWWWWWPPWWWWWWK....
...KWWWWWWWPPWWWWWWWK...
...KWWWWWWWWWWWWWWWWK...
...KWsKKKKKKKKKKKKsWK...
...KWKKKKKKKKKKKKKKWK...
...KWKKKWWKKKKWWKKKWK...
...KWKKKWWKKKKWWKKKWK...
...KsKKKWWKKKKWWKKKsK...
...KssKKKKKKKKKKKKssK...
....KsssssssssssssssK...
.....KKKKKKKKKKKKKKK....""".split()
FRONT_BODY = """
....KKKPPPPPPPPPPKKK....
...KPPPKPPPPPPPPKPPPK...
...KPPPKPPPPPPPPKPPPK...
...KWWWKPPPPPPPPKWWWK...
...KWWWKGGGGGGGGKWWWK...
....KKKKPPPPPPPPKKKK....""".split()
FRONT_WIDE = """
.KKKKKKPPPPPPPPPPKKKKKK.
KWWWPPPPPPPPPPPPPPPPWWWK
KWWWPPPPPPPPPPPPPPPPWWWK
.KKKKKKPPPPPPPPPPKKKKKK.
......KKGGGGGGGGKK......
......KKPPPPPPPPKK......""".split()
FRONT_CHEER = """
KWWKKKKPPPPPPPPPPKKKKWWK
KWWPPPPPPPPPPPPPPPPPPWWK
.KKPPPPPPPPPPPPPPPPPPKK.
...KKKKPPPPPPPPPPKKKK...
......KKGGGGGGGGKK......
......KKPPPPPPPPKK......""".split()
FRONT_LEGS = """
.......KPPPKKPPPK.......
.......KPPPKKPPPK.......
......KKKKKKKKKKKK......
.....KKKKKK..KKKKKK.....""".split()
FRONT_LEFT = """
......KPPPKKPPPK........
.....KPPPK.KKPPPK.......
....KKKKK...KKKKKK......
....KKKKK...............""".split()
FRONT_BENT = """
.....KPPPPPKKPPPPPK.....
.....KPPPKK..KKPPPK.....
....KKKKKK....KKKKKK....""".split()
FRONT_SAD = [r.replace("KKKWWKKKKWWKKK", "KKKKKKKKKKKKKK") for r in FRONT_HEAD[:12]] + ["...KsKKKWWKKKKWWKKKsK..."] + FRONT_HEAD[13:]
# Looking up, to the ball: the eyes and the visor a bit higher
FRONT_UP = FRONT_HEAD[:7] + FRONT_HEAD[8:13] + ["...KsKKKKKKKKKKKKKKsK...", "...KssssssssssssssssK..."] + FRONT_HEAD[14:]
mirrored = lambda rows: [r[::-1] for r in rows]
front = [art(h + b + l) for h, b, l in ((FRONT_UP, FRONT_BODY, FRONT_LEGS), (FRONT_UP, FRONT_WIDE, FRONT_LEFT),
         (FRONT_UP, FRONT_WIDE, mirrored(FRONT_LEFT)), (FRONT_UP, FRONT_WIDE, FRONT_LEGS), (FRONT_UP, FRONT_BODY, FRONT_BENT),
         (FRONT_SAD, FRONT_BODY, FRONT_LEGS), (FRONT_HEAD, FRONT_CHEER, FRONT_LEGS))]
strip("front", [outlined(f) for f in front])

# The balloon with the shape of the racer: the front drawing, swollen more and
# more (magenta where the color goes, like in the racers)
def swollen(size):
    source = front[6]
    fat = 0.35 + 0.65 * size
    w, h = 78, 84
    out = Image.new("RGBA", (w, h))
    rx, ry = 12 + 24 * size, 13 + 26 * size
    cx, cy = w / 2, h - 3 - ry
    get = lambda u, v: source.getpixel((min(max(int(u), 0), 23), min(max(int(v), 0), source.height - 1)))
    inside = {}
    for y in range(h):
        for x in range(w):
            u, v = (x + .5 - cx) / rx, (y + .5 - cy) / ry
            r = math.hypot(u, v)
            if r >= 1.25:
                continue
            # The middle bulges, the ends get squeezed
            k = 1 - .3 * fat * (1 - min(r, 1.0) ** 2)
            c = get(12 + u * k * 12, source.height / 2 + v * k * source.height / 2) if abs(u) < 1 and abs(v) < 1 else (0, 0, 0, 0)
            if c[3]:
                inside[x, y] = c
    for (x, y), c in inside.items():
        edge = any((x + a, y + b) not in inside for a in (-1, 0, 1) for b in (-1, 0, 1))
        out.putpixel((x, y), K if edge else c)
    # Shine
    s = max(2, round(rx * .22))
    for i in range(s):
        for j in range(2 + round(size * 2)):
            p = (round(cx - rx * .55) + j + i // 2, round(cy - ry * .42) + s - i)
            if p in inside and out.getpixel(p) == PAINT:
                out.putpixel(p, WHITE)
    # The knot, where the hose goes
    for x, y in ((0, 0), (-1, 1), (0, 1), (1, 1), (-2, 2), (-1, 2), (0, 2), (1, 2), (2, 2)):
        out.putpixel((w // 2 + x, h - 3 + y), PAINT if y == 1 and x == 0 else K)
    return out
strip("doll", [swollen(i / 9) for i in range(10)])

# The pump: its body, and the handle that goes up and down
strip("pump", [art(r.split()) for r in ("""
.....KKKK.....
....KsWWsK....
...KKKKKKKK...
...KrrrrrrK...
...KrWrrrrK...
...KrWrrrrK...
...KrWrrrrK...
...KrWrrrrK...
...KrrrrrrK...
...KrrrrrrK...
...KKKKKKKK...
.KKsssssssxKK.
KWsssssssssxxK
KKKKKKKKKKKKKK""",)])
strip("handle", [art("""
KKKKKKKKKKKKKK
KttttooooottbK
KKKKKKKKKKKKKK
.....KWsK.....
.....KWsK.....
.....KWsK.....
.....KWsK.....
.....KWsK.....
.....KWsK.....
.....KWsK.....
.....KWsK.....
.....KWsK.....
.....KWsK.....""".split())])
# The ball: the player's color with white patches, two turns
def footbag(patches):
    out = Image.new("RGBA", (15, 15))
    for x in range(15):
        for y in range(15):
            far = ((x - 7) ** 2 + (y - 7) ** 2) ** .5
            if far < 7.6:
                out.putpixel((x, y), K if far > 6.3 else WHITE if any((x - a) ** 2 + (y - b) ** 2 < r for a, b, r in patches) else PAINT)
    return out
strip("ball", [footbag([(7, 7, 6), (7, 0, 9), (0, 9, 9), (14, 9, 9)]), footbag([(4, 4, 6), (12, 4, 8), (4, 13, 9), (11, 11, 5)])])

# --- Falling pieces, blocks of ice and what swims in the river ----------------

def piece_block(light, mid, dark):
    out = Image.new("RGBA", (16, 16), mid)
    for i in range(16):
        for x, y in ((i, 0), (0, i), (i, 15), (15, i)):
            out.putpixel((x, y), K)
    for i in range(1, 15):
        for x, y in ((i, 1), (1, i)):
            out.putpixel((x, y), light)
        for x, y in ((i, 14), (14, i)):
            out.putpixel((x, y), dark)
    for x, y in ((3, 3), (4, 3), (5, 3), (3, 4), (3, 5)):
        out.putpixel((x, y), WHITE)
    return out
strip("pieces", [piece_block(*(t + (255,) for t in c)) for c in (
    ((164, 228, 252), (60, 188, 252), (0, 88, 200)), ((252, 224, 120), (248, 184, 0), (172, 124, 0)),
    ((216, 184, 248), (152, 120, 248), (104, 68, 252)), ((184, 248, 184), (0, 184, 0), (0, 104, 0)),
    ((248, 164, 192), (248, 56, 0), (168, 16, 0)), ((104, 136, 252), (0, 88, 248), (0, 0, 188)),
    ((252, 216, 168), (252, 120, 32), (172, 72, 0)))])
strip("iceblock", [art(r.split()) for r in ("""
KKKKKKKKKKKKKKKK
KWWWWWWWWWWWWWWK
KWaaaaaaaaaaaaAK
KWaaWWaaaaaaaaAK
KWaWWaaaaaaaaaAK
KWaWaaaaaaaaaaAK
KWaaaaaaaaaWaaAK
KWaaaaaaaaWWaaAK
KWaaaaaaaWWaaaAK
KWaaaaaaaWaaaaAK
KWaaaaaaaaaaaaAK
KWaWaaaaaaaaaaAK
KWaaaaaaaaaaaaAK
KWaaaaaaaaaaaaAK
KAAAAAAAAAAAAAAK
KKKKKKKKKKKKKKKK""", """
KKKKKKKKKKKKKKKK
KsssssssssssssxK
KsxxxxxxxxxxxxxK
KsxsxxxxKxxxxxxK
KsxxxxxxKxxxsxxK
KsxxxxxxKxxxxxxK
KsxxxxxxKxxxxxxK
KKKKKKKKKKKKKKKK
KssssKsssssssssK
KsxxxKxxxxxxxxxK
KsxxxKxxxxsxxxxK
KsxsxKxxxxxxxxxK
KsxxxKxxxxxxxxxK
KsxxxKxxxxxxsxxK
KxxxxKxxxxxxxxxK
KKKKKKKKKKKKKKKK""")])
strip("swimmer", [art(r.split()) for r in ("""
..........KKKKK...........
.......KKKooooKK......KK..
.....KKooooooooooKK..KoK..
...KKttooooKoooKoooKKooK..
..KtWWKtoooKoooKoooooooK..
.KttWKKttooKoooKooooooK...
.KtttKKtttoKoooKoooKKooK..
..KttttttttttttttKK..KoK..
...KKttttttttKKKK.....KK..
.....KKKKKKKK.............""", """
..........KKKKK...........
.......KKKooooKK.....KK...
.....KKooooooooooKK.KoK...
...KKttooooKoooKoooKooK...
..KtWWKtoooKoooKooooooK...
.KttWKKttooKoooKoooooK....
.KtttKKtttoKoooKoooKooK...
..KttttttttttttttKK.KoK...
...KKttttttttKKKK....KK...
.....KKKKKKKK.............""")])
strip("whale", [art(r.split()) for r in ("""
............KKKKKKKKKKKKKKKKKKK.................
.........KKKaaaaaaaaaaaaaaaaaaaKKKK.........KKK.
.......KKaaaAAAAAAAAAAAAAAAAAAAAaaaKKK....KKaaK.
.....KKaAAAAAAAAAAAAAAAAAAAAAAAAAAAAaaKKKKaAAK..
....KaAAAAWWAAAAAAAAAAAAAAAAAAAAAAAAAAaaaAAAK...
...KaAAAAAWKAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAK....
..KaAAAAAAKKAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAK...
..KAAAAAAAAAAAAAAAKKAAAAAAAAAAAAAAAAAAAKKAAAAK..
..KWWWWWWWWWWWWWAAAAKKAAAAAAAAAAAAAAKKK..KKAAAK.
...KWsWsWsWsWsWWWWAAAAAAAAAAAAAAKKKK......KKKKK.
....KKWsWsWsWsWWWWWWWWWWWWWKKKKK................
......KKKKKKKKKKKKKKKKKKKKK.....................""", """
............KKKKKKKKKKKKKKKKKKK..........KKK....
.........KKKaaaaaaaaaaaaaaaaaaaKKKK.....KaaK....
.......KKaaaAAAAAAAAAAAAAAAAAAAAaaaKKK.KaAAK....
.....KKaAAAAAAAAAAAAAAAAAAAAAAAAAAAAaaKKaAK.....
....KaAAAAWWAAAAAAAAAAAAAAAAAAAAAAAAAAaaAAK.....
...KaAAAAAWKAAAAAAAAAAAAAAAAAAAAAAAAAAAAAK......
..KaAAAAAAKKAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAK.....
..KAAAAAAAAAAAAAAAKKAAAAAAAAAAAAAAAAAAKKAAAK....
..KWWWWWWWWWWWWWAAAAKKAAAAAAAAAAAAAAKKK.KAAAK...
...KWsWsWsWsWsWWWWAAAAAAAAAAAAAAKKKK.....KKKK...
....KKWsWsWsWsWWWWWWWWWWWWWKKKKK................
......KKKKKKKKKKKKKKKKKKKKK.....................""")])
strip("puffer", [art(r.split()) for r in ("""
...K....K....K....
..KWK..KWK..KWK...
...KKKKKWKKKKK....
..KKyyyyyyyyyKK...
KKKyyyyyyyyyyyKK..
WKyWWKyyyyyyyyyKK.
KKyWKKyyKyyKyyyyKK
.KyyyyyyyyyyyyKyyK
KKrrryyyyyyyyyyKyK
WKKyyttttttttyKKKK
KKKKtttttttttKK...
..KWKKKKKKKKKWK...
...K...KWK...K....
........K.........""", """
..................
...K....K....K....
...WKKKKWKKKKW....
..KKyyyyyyyyyKK...
.KKyyyyyyyyyyyKK..
WKyWWKyyyyyyyyyK..
.KyWKKyyKyyKyyyKKK
.KyyyyyyyyyyyyKyyK
.KrrryyyyyyyyyKyyK
WKKyyttttttttyKKK.
..KKtttttttttKK...
...WKKKKKKKKKW....
...K....W....K....
..................""")])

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


def ball(size, tones, spikes=0, inner=0.0):
    """A shaded sphere with an outline; spikes: how many stick out"""
    img = Image.new("RGBA", (size, size))
    c = (size - 1) / 2
    r = c - (3.5 if spikes else 0)
    for y in range(size):
        for x in range(size):
            dx, dy = x - c, y - c
            d = math.hypot(dx, dy)
            if spikes:
                a = (math.atan2(dy, dx) / math.tau * spikes) % 1.0
                w = abs(a - .5) * 2      # 0 on the spike, 1 between two
                if r - .5 < d <= c + .4 - w * 5.5:
                    img.putpixel((x, y), WHITE if d < c - 1.4 - w * 5.5 else K)
                    continue
            if d > r + .3:
                continue
            light = math.hypot(dx + r * .35, dy + r * .4) / r
            img.putpixel((x, y), K if d > r - .8 else tones[0 if light < .4 else (1 if light < 1.0 else 2)])
    return img

IRON = [GRAY, GRAY_DARK, (60, 60, 60, 255)]
strip("mace", [ball(26, IRON, 10)])
strip("cannonball", [ball(14, [GRAY, GRAY_DARK, (40, 40, 40, 255)])])

strip("bee", [art(r.split()) for r in ("""
...KKK.KK.......
..KWWWKWWK......
...KWWKWK.......
....KKKKKKK.....
...KGKKGGKGGK...
KKKGGKKGGKGWKK..
.KKGGKKGGKGWKGK.
...KGKKGGKGGGK..
....KKKKKKKKK...""", """
................
................
.....KKKKKK.....
...KKGKKGGKKK...
..KKGGKKGGKGGK..
KKWWWKWWGGKGWKK.
.KWWKWWKGGKGWKGK
..KKGKKGGGKGGGK.
....KKKKKKKKKK..""", """
..KKKKKKKKKKKK..
.KGGKKGGKKGGGGK.
..KKKKKKKKKKKK..""")])

strip("frog", [art(r.split()) for r in ("""
...KKK..KKK.....
..KWWWKKWWWK....
..KWKWggWKWK....
.KKWWWggWWWKK...
.KlggggggggggK..
KllgggggggggggK.
KlgKKKKKKKKKggK.
KgggttttttttggK.
KgKggttttttggKgK
KgKKggggggggKKgK
KggKggKKKKggKggK
KKKKKKK..KKKKKKK""", """
.....KKK..KKK...
....KWWWKKWWWK..
....KWKWggWKWK..
...KKWWWggWWWKK.
...KlggggggggggK
..KllggggggggggK
..KlgKKKKKKKKggK
..KggttttttttgK.
.KggKgttttttgK..
KggKKgggggggKK..
KgK.KgK..KKgK...
KgK.KgK....KgK..
KgK..KgK....KKK.
KK....KKK.......""", """
.KKKKKKKKKKKKKK.
KllggggggggggddK
KKKKKKKKKKKKKKKK""")])

strip("ghost", [art(r.split()) for r in ("""
.....KKKKKK.....
...KKWWWWWWKK...
..KWWWWWWWWWWK..
.KWWWWWWWWWWWsK.
.KWWWWKKWWKKWsK.
.KWWWWKKWWKKWsK.
KKWWWWKKWWKKWsKK
KWWWWWWWWWWWWWsK
KKKWWWKKKKKKWsKK
.KWWWWKrrrrKWsK.
.KWWWWWKKKKWWsK.
.KWWWWWWWWWWWsK.
.KWWWWWWWWWWssK.
.KWWsKWWsKWWssK.
.KWsK.KsK.KWsK..
..KK...K...KK...""", """
.....KKKKKK.....
...KKWWWWWWKK...
..KWWWWWWWWWWK..
.KWWWWWWWWWWWsK.
.KWWWWKKWWKKWsK.
.KWWWWKKWWKKWsK.
KKWWWWKKWWKKWsKK
KWWWWWWWWWWWWWsK
KKKWWWKKKKKKWsKK
.KWWWWKrrrrKWsK.
.KWWWWWKKKKWWsK.
.KWWWWWWWWWWWsK.
.KWWWWWWWWWWssK.
.KsWWWsKWWWsKsK.
..KWsK..KsK.KWK.
...KK....K...K..""")])

strip("fireball", [art(r.split()) for r in ("""
......K.........
.....KrK..K.....
..K..KrrKKrK....
..KrKKrorKrK....
..KrrroorrrK....
.KrroooGoorrK...
.KroGGGGGGorK...
KrroGKGGKGoorK..
KroGGKGGKGGorK..
KroGWWGGWWGorK..
KrooGGWWGGoorK..
.KrooGGGGoorK...
..KrrooooorK....
...KKKKKKKK.....""", """
.........K......
...K....KrK.....
..KrK..KrrK.K...
..KrrKKrorKKrK..
..KrroroorrrrK..
.KrrooGoooorK...
.KroGGGGGGorrK..
KrooGKGGKGoorK..
KroGGKGGKGGorK..
KroGWWGGWWGorK..
KrooGGWWGGoorK..
.KrooGGGGoorK...
..KrrooooorK....
...KKKKKKKK.....""")])

strip("penguin", [art(r.split()) for r in ("""
.............KKKK...
...........KKAAAAK..
..KKK...KKKAAAWWAK..
.KAAAKKKAAAAAAWKAKK.
KKAAAAAAAAAAAAAAKooK
.KKKAAAAAAAAAAWWWKKK
KooKKWWWWWWWWWWWWK..
.KKKKWWWWWWWWWWWK...
....KKKKKKKKKKKK....""", """
.............KKKK...
.KKK.......KKAAAAK..
KAAAKK..KKKAAAWWAK..
.KKAAAKKAAAAAAWKAKK.
..KAAAAAAAAAAAAAKooK
.KKKAAAAAAAAAAWWWKKK
KooKKWWWWWWWWWWWWK..
KKKKKWWWWWWWWWWWK...
....KKKKKKKKKKKK....""", """
.KKKKKKKKKKKKKKKKKK.
KAAAAAAAAAAAAAAAAAAK
KKKKKKKKKKKKKKKKKKKK""")])

strip("hawk", [art(r.split()) for r in ("""
.....KKK............
....KbbbKK..........
.....KbbbbK..KKK....
......KbbbbKKoooK...
KKK....KbbbooooKoKK.
KbbKKKKKooooooooKGGK
.KbboooooootttooKKGK
..KKKoooottttttK..K.
.....KKKKKKKKKK.....
.......KGK.KGK......""", """
.............KKK....
KKK.......KKKoooK...
KbbKKKKKKKooooooKKK.
.KbboooooooooooKoGGK
..KKooKbbbooottooKGK
.....KKbbbbKtttttKK.
......KbbbKKKKKKK...
.....KbbbK..........
.....KKKK...........""", """
.KKKKKKKKKKKKKKKKKK.
KooooooooooooooooooK
KKKKKKKKKKKKKKKKKKKK""")])

# --- Characters: each one is somebody, and its drawing says what it does ------

# Hen: walks about, minding her own business
HEN = """
..........KrK...
.........KrrrK..
.........KWWWWK.
KKK.....KWWWKWK.
KWWK...KKWWWKWoK
KWWWKKKWWWWWWWoK
KWWWWWWWWWWWWKrK
KWWWssssWWWWWKK.
.KWWWssWWWWWWK..
.KsWWWWWWWWWsK..
..KssWWWWWssK...
...KKKKKKKKK....""".split()
strip("hen", [art(HEN + "....KoK.KoK..... ...KooK.KooK....".split()),
              art(HEN + ".....KoKoK...... .....KooKoK.....".split()),
              art("""
.KKKKKKKKKKKKKK.
KWWWWsssssWWWroK
KKKKKKKKKKKKKKKK""".split())])

# Ram: paws the ground, then charges head down; sees stars when it's done
RAM = """
.................KKKK...
......KKKKKKK...KttttK..
...KKKWWsWWWWKKKtKKKttK.
..KWWWWWWWWsWWWKtKttKtK.
.KWWsWWWWWWWWWWKtKKtKtKK
KKWWWWWWsWWWWWWWKtttKbbK
KWWWWWWWWWWsWWWWWKKKbKbK
KsWWWsWWWWWWWWWWWKbbbbbK
KssWWWWWWWsWWWWsWKbbbbbK
.KssssWWWWWWWWsssKKbbKK.
..KKsssssssssssKK..KK...""".split()
strip("ram", [
    art(RAM + "....KbK.KbK.KbKKbK...... ....KbK.KbK.KbKKbK...... ....KKK.KKK.KKKKKK......".split()),
    art(RAM + "...KbK..KbKKbK..KbK..... ..KbK...KKKKbK...KbK.... ..KK......KKK....KK.....".split()),
    art(["." * 24, "." * 24] + RAM[:-1] + "..KKsssssssssssKK..KK... .KbKKbK.....KbKKbK...... KKK.KK......KK..KKK.....".split()),
    art(["." * 24, "." * 24] + RAM[:-1] + "..KKsssssssssssKK..KK... ....KbKbK..KbKbK........ .....KKKK...KKKK........".split()),
    art("""
.KKKKKKKKKKKKKKKKKKKKKK.
KWWWWWsWWWWWsWWWWttttbbK
KKKKKKKKKKKKKKKKKKKKKKKK""".split())])

# Mole: a travelling mound of earth, then a head with a miner's helmet
strip("mole", [art(r.split()) for r in ("""
......KKKK......
....KKoobbKK....
..KKobboobboKK..
KKoobbbbobbbooKK""", """
.......KK.......
....KKKobKKK....
.KKKboobbbooKKK.
KobbobbbobbbobbK""", """
......KKKK......
....KKGGGGKK....
...KGGGWWGGGK...
..KGGGKWWKGGGK..
..KKKKKKKKKKKK..
..KbKKbbbbKKbK..
..KbKWKbbKWKbK..
.KbbbbKppKbbbbK.
.KbbttKppKttbbK.
.KbbtttKKtttbbK.
KtKbbKWWWWKbbKtK
KtKbbbKKKKbbbKtK
KtKbbbbbbbbbbKtK
.KKbbbbbbbbbbKK.
KKoobbbbobbbooKK""", """
......KKKK......
....KKGGGGKK....
...KGGGWWGGGK...
..KGGGKWWKGGGK..
..KKKKKKKKKKKK..
.KKbKKbbbbKKbKK.
KtKbKWKbbKWKbKtK
KtKbbbKppKbbbKtK
KtKbttKppKttbKtK
.KbbtttKKtttbbK.
..KbbKWWWWKbbK..
..KbbbKKKKbbbK..
..KbbbbbbbbbbK..
..KbbbbbbbbbbK..
KKoobbbbobbbooKK""", """
.KKKKKKKKKKKKKK.
KGGGGWWGGbbbbttK
KKKKKKKKKKKKKKKK""")])

# Spider: comes down its thread, and back up
strip("spider", [art(r.split()) for r in ("""
.......KK.......
..KK..KuuK..KK..
.KuuKKvvvvKKuuK.
KuKKuvvvvvvuKKuK
KK.KvvuvvuvvK.KK
.KKuvvvvvvvvuKK.
KuKKvWWvvWWvKKuK
KuKKvWKvvKWvKKuK
KKuuvvvvvvvvuuKK
.KKKKvKWWKvKKKK.
KuK..KWKKWK..KuK
KuK...KKKK...KuK
KK............KK""", """
.......KK.......
......KuuK......
.KKKKKvvvvKKKKK.
KuuuuvvvvvvuuuuK
KuKKvvuvvuvvKKuK
KuKuvvvvvvvvuKuK
KKuKvWWvvWWvKuKK
KuKKvWKvvKWvKKuK
KuKuvvvvvvvvuKuK
KKKuKvKWWKvKuKKK
.KuKKKWKKWKKKuK.
.KuK..KKKK..KuK.
..KK........KK..""", """
.KKKKKKKKKKKKKK.
KuvvuvvWWvvuvvuK
KKKKKKKKKKKKKKKK""")])

# Snail: her shell is a spring
strip("snail", [art(r.split()) for r in ("""
......KKKKKKK...........
....KKaaaaaaaKK....KK.KK
...KaaaWWWWaaaaK..KyKKyK
..KaaWWaaaaWaaaaK.KyKKyK
..KaWaaaKKaaWaaAK.KKKKKK
..KaWaaKWaKaWaaAKKyyKyyK
..KaWaaKaaKaWaaAKyyyKyyK
..KaaWaaKKaaWaAAKyyyyyyK
..KAaaWWWWWWaaAAKyyyyKyK
.KKAAaaaaaaaaAAKyyyyyKK.
KyyKAAAAAAAAAAKyyyyyyK..
KyyyKKKKKKKKKKyyyyyoK...
.KKKKKKKKKKKKKKKKKKK....""", """
......KKKKKKK...........
....KKaaaaaaaKK.........
...KaaaWWWWaaaaK...KK.KK
..KaaWWaaaaWaaaaK.KyKKyK
..KaWaaaKKaaWaaAK.KyKKyK
..KaWaaKWaKaWaaAK.KKKKKK
..KaWaaKaaKaWaaAKKyyKyyK
..KaaWaaKKaaWaAAKyyyKyyK
..KAaaWWWWWWaaAAKyyyyyyK
..KAAaaaaaaaaAAKyyyyyKyK
.KyKAAAAAAAAAAKyyyyyyKK.
.KyyKKKKKKKKKKyyyyyoK...
..KKKKKKKKKKKKKKKKKK....""", """
...KKKKKKKKKKKKKK.......
..KaaWWWWWWWWaaaAK......
..KAaaaaaaaaaaaAAK.KK.KK
.KKAAAAAAAAAAAAAKKKyKKyK
KyyKKKKKKKKKKKKKyyyyyyyK
.KKKKKKKKKKKKKKKKKKKKKK.""")])

# The throwers: [resting, arm back, let go, flat]
strip("monkey", [art(r.split()) for r in ("""
.....KKKKKK.......
....KbbbbbbK......
..KKbbttttbbKK....
.KttbtKttKtbttK...
.KttbtKttKtbttK...
..KKbttttttbKK....
....KtKKKKtK......
KK...KttttK.......
KbK..KKKKKK.......
.KbKKbbbbbbK......
.KbKbbttttbbK.....
..KKbbttttbbK.....
..KbKbttttbKbK....
...KKbbbbbbKK.....
...KbbK..KbbK.....
..KttKK..KKttK....
..KKKK....KKKK....""", """
KKKK.KKKKKK.......
KbbKKbbbbbbK......
KooKbbttttbbKK....
.KbKbtKttKtbttK...
.KbKbtKttKtbttK...
.KbKbttttttbKK....
..KbKtKrrKtK......
KKKbbKttttK.......
KbKKbKKKKKK.......
.KbKKbbbbbbK......
.KbKbbttttbbK.....
..KKbbttttbbK.....
...KKbttttbKbK....
...KKbbbbbbKK.....
...KbbK..KbbK.....
..KttKK..KKttK....
..KKKK....KKKK....""", """
.....KKKKKK.......
....KbbbbbbK......
..KKbbttttbbKK....
.KttbtKttKtbttK...
.KttbtKttKtbttK...
..KKbttttttbKK....
....KtKrrKtK.KKKK.
KK...KttttKKKbbttK
KbK..KKKKKKbbbKKK.
.KbKKbbbbbbbKK....
.KbKbbttttbbK.....
..KKbbttttbbK.....
..KbKbttttbK......
...KKbbbbbbKK.....
...KbbK..KbbK.....
..KttKK..KKttK....
..KKKK....KKKK....""", """
.KKKKKKKKKKKKKKKK.
KbbbttKttKttbbbbbK
KKKKKKKKKKKKKKKKKK""")])

SNOW_TOP = """
......KKKKKK......
......KAAAAK......
......KrrrrK......
....KKKKKKKKKK....
.....KWWWWWWK.....
....KWKWWWKWWK....
....KWKWWWKWWK....
....KWWWooooooK...
....KWWWWWWWsK....
""".split()
SNOW_BODY = """
...KrrrrrrrrrrK...
...KWWWWWWWrrKK...
..KWWWWKWWWWrKsK..
..KWWWWWWWWWWWsK..
..KWWWWKWWWWWssK..
..KsWWWWWWWWsssK..
...KKKKKKKKKKKK...
""".split()
def snowman(sticks):
    img = art(SNOW_TOP + SNOW_BODY)
    for x, y in sticks:
        img.putpixel((x, y), LETTERS["b"])
    return img
strip("snowman", [snowman([(2, 10), (1, 9), (0, 8), (15, 10), (16, 9), (17, 8)]),
                  snowman([(2, 8), (2, 7), (1, 6), (1, 5), (0, 4), (2, 4), (15, 10), (16, 9), (17, 8)]),
                  snowman([(2, 10), (1, 11), (0, 12), (15, 9), (16, 9), (17, 9), (17, 8)]),
                  art("""
.KKKKKKKKKKKKKKKK.
KWWWKWKWoorrWWAAsK
KKKKKKKKKKKKKKKKKK""".split())])

SKULL = """
.....KKKKKKK......
....KWWWWWWWK.....
....KWWWWWWWsK....
....KWKKWKKWsK....
....KWKKWKKWsK....
....KWWWKWWWsK....
.....KWWWWWsK.....
.....KKWKWKK......""".split()
RIBS = """
....KKKKKKKK......
...KWKWWWWKWK.....
..KWKKKWWKKKWK....
..KWKKWWWWKKWK....
...KKKKWWKKKK.....
....KWWWWWWK......
....KWKKKKWK......
....KWK..KWK......
...KWWK..KWWK.....
...KKKK..KKKK.....""".split()
strip("skeleton", [art(SKULL + RIBS),
                   art(["KKK" + SKULL[0][3:], "KWWK" + SKULL[1][4:], "KWWK" + SKULL[2][4:], ".KWK" + SKULL[3][4:], ".KWK" + SKULL[4][4:],
                        ".KWK" + SKULL[5][4:], ".KWKK" + SKULL[6][5:], "..KWWK" + SKULL[7][6:]] + RIBS),
                   art(SKULL[:-1] + [".....KKWKWKKKKKK..", "....KKKKKKKWWWWWK.", "...KWKWWWWWKKKKK.."] + RIBS[2:]),
                   art("""
.KKKKKKKKKKKKKKKK.
KWWKWWKKWWKWWKWWWK
KKKKKKKKKKKKKKKKKK""".split())])

IMP = """
..KK......KK......
..KGK....KGK......
..KGrKKKKrGK......
...KrrrrrrK.......
..KrKKrrKKrK......
..KrGKrrKGrK......
..KrrrrrrrrK......
..KrKWKWKWrK......
...KrKKKKrK.......""".split()
IMP_BODY = """
K...KKKKKK........
KK.KrrrrrrKK......
KrKKrtttrrKrK.....
.KrKrtttrrKrK.....
..KKrrrrrrKKK.....
...KrrKKrrK.......
...KrK..KrK.......
..KKKK..KKKK......""".split()
strip("imp", [art(IMP + IMP_BODY),
              art(["KKK" + IMP[0][3:].replace("K", "K"), "KrKGK" + IMP[1][5:], "KrKGr" + IMP[2][5:], "KrrKr" + IMP[3][5:]] + ["K" + r[1:] for r in IMP[4:]] + IMP_BODY),
              art(IMP + ["K...KKKKKKKKKK....", "KK.KrrrrrrrrrrK...", "KrKKrtttrrKKKK...."] + IMP_BODY[3:]),
              art("""
.KKKKKKKKKKKKKKKK.
KGrrrKGrrGKrrrrrrK
KKKKKKKKKKKKKKKKKK""".split())])

# The ambush in the jungle. Wind-up tin soldiers: [step, step, aiming, flat]
TIN = """
....KKKKK....
...KrrrrrK...
...KrrorrK...
...KrrrrrK...
...KKGGGKK...
...KttKtKK...
...KttttK....
KKKKKaaKKKKKK
KGKKaaGaKxxxK
KKGKaaGaKKKKK
KGKKAaGaK....
KKKKKKKKK....
"""
strip("tin", [art((TIN + legs).split()) for legs in ("""
...KAAKAAK...
..KAAK.KAAK..
..KKK...KKKK.""", """
...KAAAAK....
....KAAK.....
....KKKKK....""", """
...KAAKAAK...
...KAAKAAK...
...KKKKKKKK..""")] + [art("""
...KKKKKKKKK...
.KKrrrGttaaAKK.
KKKKKKKKKKKKKKK""".split())])


def totem_face(w, h, angry):
    """A carved trunk with a face: eyes, nose and the mouth it spits from"""
    img = Image.new("RGBA", (w, h), K)
    wood, dark, light = (172, 124, 0, 255), (80, 48, 0, 255), (240, 188, 60, 255)
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            img.putpixel((x, y), light if x < 3 else (dark if x > w - 4 or (y * 7 + x * 3) % 23 == 0 else wood))
    def box(x0, y0, x1, y1, c):
        for y in range(round(y0 * h), round(y1 * h)):
            for x in range(round(x0 * w), round(x1 * w)):
                img.putpixel((x, y), c)
    for y in (0.02, 0.16):          # feathers
        for i in range(4):
            box(0.08 + i * 0.22, y, 0.08 + i * 0.22 + 0.17, y + 0.12, (GREEN, RED, GOLD, GREEN)[(i + round(y * 10)) % 4])
    for x in (0.12, 0.6):
        box(x, 0.36, x + 0.28, 0.52, K)
        box(x + 0.06, 0.39, x + 0.22, 0.49, RED if angry else WHITE)
    box(0.42, 0.44, 0.58, 0.62, light)
    box(0.14, 0.66 if angry else 0.72, 0.86, 0.92 if angry else 0.82, K)
    if angry:
        box(0.3, 0.72, 0.7, 0.86, ORANGE)
    else:
        for i in range(3):
            box(0.2 + i * 0.22, 0.74, 0.32 + i * 0.22, 0.8, WHITE)
    return img


strip("totem", [totem_face(18, 28, False), totem_face(18, 28, True)])
strip("pellet", [ball(8, [GOLD, ORANGE, RED]), ball(8, [WHITE, GOLD, ORANGE])])
strip("boulder", [ball(18, [GRAY, GRAY_DARK, (76, 76, 96, 255)]), ball(18, [GRAY, GRAY_DARK, (76, 76, 96, 255)]).rotate(180)])

# What they throw
strip("coconut", [ball(11, [ORANGE, BROWN, (72, 20, 0, 255)])])
strip("snowball", [ball(11, [WHITE, WHITE, (164, 228, 252, 255)])])
strip("bone", [art(r.split()) for r in ("""
.KK......KK.
KWWK....KWWK
KWWWKKKKWWWK
.KWWWWWWWWK.
KWWWKKKKWWsK
KWWK....KWsK
.KK......KK.""", """
...KKKK...
..KWWWWK..
..KWWWWK..
...KWWK...
...KWWK...
...KWWK...
...KWWK...
..KWWWWK..
..KWssWK..
...KKKK...""")])
strip("flare", [art(r.split()) for r in ("""
....KK......
..KKrrKKK...
.KrroorrrKK.
KrooGGoorrrK
KroGWWGoorK.
KroGWWGorrrK
KrooGGoorKK.
.KrroorrK...
..KKKKKK....""", """
.....KKK....
...KKrrrK...
.KKrroorrKK.
.KrooGGoorrK
KroGWWGorrK.
KroGWWGoorrK
.KrooGGorKK.
..KrroorK...
...KKKKK....""")])

# Golem: arms up means the floor is about to shake
def golem(pose):
    img = Image.new("RGBA", (48, 44))
    light, mid, dark, moss = GRAY, GRAY_DARK, (76, 76, 88, 255), GREEN
    def block(x0, y0, w, h):
        for y in range(h):
            for x in range(w):
                if (x in (0, w - 1)) and (y in (0, h - 1)):
                    continue
                c = K if x in (0, w - 1) or y in (0, h - 1) else (light if x < 3 or y < 3 else (dark if x > w - 4 or y > h - 4 else mid))
                img.putpixel((x0 + x, y0 + y), c)
    drop = 3 if pose == 2 else 0
    block(13, 36, 10, 8); block(25, 36, 10, 8)                  # feet
    block(9, 17 + drop, 30, 21 - drop)                          # chest
    if pose == 1:
        block(1, 0, 11, 13); block(36, 0, 11, 13)               # fists up
        block(3, 11, 8, 12); block(37, 11, 8, 12)
    elif pose == 2:
        block(2, 20, 8, 14); block(38, 20, 8, 14)
        block(0, 31, 12, 13); block(36, 31, 12, 13)             # fists down
    else:
        block(2, 18, 9, 12); block(37, 18, 9, 12)
        block(1, 27, 11, 11); block(36, 27, 11, 11)
    block(14, 6 + drop, 20, 14)                                 # head
    for ex in (18, 26):                                         # eyes that glow
        for y in range(3):
            for x in range(4):
                img.putpixel((ex + x, 11 + drop + y), K if (x, y) == (0, 0) and ex == 26 or (x, y) == (3, 0) and ex == 18 else (RED if pose else GOLD))
    for x in range(19, 29):
        img.putpixel((x, 16 + drop), K)
    for x, y in ((14, 8), (15, 7), (16, 7), (17, 7), (18, 8), (16, 8), (11, 19), (12, 19), (13, 20), (12, 20), (33, 19), (34, 19), (35, 20)):
        img.putpixel((x, y + drop), moss)
    for x, y in ((22, 25), (23, 26), (22, 27), (23, 28), (24, 29), (24, 30)):
        img.putpixel((x, y + drop), K)
    return img
strip("golem", [golem(0), golem(1), golem(2)])
strip("wave", [art(r.split()) for r in ("""
.......KK...
.....KKWsK..
....KWWsxK..
...KWWsxK...
..KWWssxK.K.
.KWWsssxKKsK
KWWssssxxxxK
KKKKKKKKKKKK""", """
......KKK...
....KKWWsK..
...KWWWsxK..
..KWWssxK...
..KWsssxK...
.KWWsssxxKK.
KWWssssxxsxK
KKKKKKKKKKKK""")])

# Crocodile: his back is a step... while his mouth is shut
def croc(pose):
    img = Image.new("RGBA", (52, 34))
    def put(rows, x, y):
        img.alpha_composite(art(rows.split()), (x, y))
    put("""
.KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK.
KdgglgggglgggglgggglgggglgggglgggglgggglgggglggggdK
KdggggggggggggggggggggggggggggggggggggggggggggggggdK
KddddttttttttttttttttttttttttttttttttttttttttttdddK
.KKddttttttttttttttttttttttttttttttttttttttttddKKK.
...KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK....""", 0, 24)
    if pose == 2:      # open wide
        put("""
......KKKK........................
....KKggggKKKK....................
...KgggKKKggggKKKK................
...KggKWWKgggglgggKKKK............
...KggKWKKgggggggglgggKKKK........
...KgggKKggggggggggggglgggKKK.....
...KgKWKKWKKKWKKKWKKKWKKKWggK.....
...KgKWK.KWK.KWK.KWK.KWK.KWK......
...KgrKKrrKrrrKrrrKrrrKrrKK.......
...KgrrrrrrrrrrrrrrrrrrrrK........
...KgrrrrrrrrrrrrrrrrrrrrK........
...KgrrKrrrKrrrKrrrKrrrKrrK.......
...KgrKWKrKWKrKWKrKWKrKWKrK.......""", 9, 12)
    else:
        put("""
.KKKK..
KggggKK
KgKKKgK
KgKWKgK
KgKKKgK""" if pose == 0 else """
.KKKK..
KggggKK
KgWWWgK
KgWrWgK
KgWWWgK""", 6, 20)
        put(".KWK.KWK.KWK.KWK.KWK. ..K...K...K...K...K..", 24, 29)
    return img
strip("croc", [croc(0), croc(1), croc(2)])

def crusher(angry):
    body = [(252, 116, 96, 255), RED, BROWN] if angry else [GRAY, GRAY_DARK, (76, 76, 88, 255)]
    img = Image.new("RGBA", (32, 38))
    for y in range(32):
        for x in range(32):
            c = body[1]
            if x < 3 or y < 3:
                c = body[0]
            if x > 28 or y > 28:
                c = body[2]
            if x in (0, 31) or y in (0, 31):
                c = K
            img.putpixel((x, y), c)
    face = art("""
KKK..............KKK
KWWKKK........KKKWWK
.KWWWWKK....KKWWWWK.
.KWWWKWWK..KWWKWWWK.
..KWWKKWK..KWKKWWK..
...KKKKK....KKKKK...
....................
..KKKKKKKKKKKKKKKK..
..KWKKWKKWKKWKKWKK..
..KKKKKKKKKKKKKKKK..""".split())
    img.alpha_composite(face, (6, 9))
    for bx, by in ((4, 4), (25, 4), (4, 25), (25, 25)):
        for dx, dy, c in ((0, 0, WHITE), (1, 0, K), (0, 1, K), (1, 1, K)):
            img.putpixel((bx + dx, by + dy), c)
    for t in range(4):
        for y in range(6):
            for x in range(8 - y):
                xx = t * 8 + x + y // 2
                img.putpixel((xx, 32 + y), K if x in (0, 7 - y) or y == 5 else (WHITE if x < 3 else GRAY))
    return img
strip("crusher", [crusher(False), crusher(True)])

def link():
    return art(".KKKK. KGrrrK KrKKrK KrKKrK KrrrrK .KKKK.".replace("G", "W").replace("r", "s").split())
strip("chain", [link()])

def plank(warn):
    img = Image.new("RGBA", (T_ := 16, 12))
    a, b, c = (RED, (252, 116, 96, 255), BROWN) if warn else (ORANGE, TAN, BROWN)
    for y in range(12):
        for x in range(16):
            col = b if y in (1, 2) else (c if y == 10 or x == 14 else a)
            if y == 6 and 3 < x < 11:
                col = c
            if (x, y) in ((2, 5), (12, 5)):
                col = K
            if y in (0, 11) or x == 15:
                col = K
            img.putpixel((x, y), col)
    return img
strip("plank", [plank(False), plank(True)])

def fan(k, warn):
    img = Image.new("RGBA", (20, 56))
    a, b, c = ((252, 116, 96, 255), RED, BROWN) if warn else (GRAY, GRAY_DARK, (76, 76, 88, 255))
    for y in range(56):
        for x in range(20):
            col = a if x < 3 or y < 3 else (c if x > 16 or y > 52 else b)
            if 5 <= x <= 14 and 6 <= y <= 49:
                col = K if x in (5, 14) or y in (6, 49) else (20, 24, 60, 255)
                blade = (y + k * 5) % 15
                if 6 < x < 13 and 8 < y < 47 and blade < 6:
                    col = WHITE if blade < 2 else (GRAY if blade < 5 else GRAY_DARK)
            if x in (0, 19) or y in (0, 55):
                col = K
            img.putpixel((x, y), col)
    return img
strip("fan", [fan(0, False), fan(1, False), fan(2, False), fan(0, True)])

strip("button", [art(r.split()) for r in ("""
....KKKKKKKKKKKKKKKK....
...KpprrrrrrrrrrrrrbK...
...KrrrrrrrrrrrrrrrbK...
KKKKKKKKKKKKKKKKKKKKKKKK
KsssxxxxxxxxxxxxxxxxxxxK
KKKKKKKKKKKKKKKKKKKKKKKK""", """
........................
........................
....KKKKKKKKKKKKKKKK....
KKKKxxxxxxxxxxxxxxxxKKKK
KsssxxxxxxxxxxxxxxxxxxxK
KKKKKKKKKKKKKKKKKKKKKKKK""")])
strip("sign", [art("""
.......KK.......
......KGGK......
......KGGK......
.....KGKKGK.....
.....KGKKGK.....
....KGGKKGGK....
....KGGKKGGK....
...KGGGGGGGGK...
...KGGGKKGGGK...
..KoGGGKKGGGoK..
..KKKKKKKKKKKK..
......KobK......
......KobK......
......KobK......
......KobK......
......KobK......""".split())])

strip("torch", [art(r.split()) for r in ("""
.....K......
....KrK.....
...KrrK.K...
...KroKKrK..
..KrrorrrK..
..KroGGorK..
.KroGGGGorK.
.KroGWWGorK.
.KroGWWGorK.
..KroGGorK..
...KKKKKK...
..KxxxxxxK..
...KobooK...
....KobK....
....KobK....
....KKKK....""", """
......K.....
.....KrK....
..K.KrrK....
..KrKKorK...
..KrrrorrK..
..KroGGorK..
.KroGGGGorK.
.KroGWWGorK.
.KroGWWGorK.
..KroGGorK..
...KKKKKK...
..KxxxxxxK..
...KobooK...
....KobK....
....KobK....
....KKKK....""")])

# White cloth and rubber: painted with the color they get in the game
def banner(shift):
    img = Image.new("RGBA", (18, 38))
    for x in range(18):
        for y in range(3):
            img.putpixel((x, y), K if y in (0, 2) or x in (0, 17) else GOLD)
    for y in range(3, 38):
        dx = [0, 0, 1, 1][(y // 7 + shift) % 4] if y > 12 else 0
        for x in range(12):
            end = 37 - (5 - abs(x - 5)) if x < 6 else 37 - (5 - abs(x - 6))
            end = 32 + abs(x * 2 - 11) // 2
            if y > end:
                continue
            c = K if x in (0, 11) or y == end else (WHITE if x < 9 else GRAY)
            if y in (5, 6) and c != K:
                c = GOLD
            if 14 <= y <= 21 and abs(x * 2 - 11) + abs(y * 2 - 35) <= 7 and c != K:
                c = GOLD
            img.putpixel((3 + x + dx, y), c)
    return img
strip("banner", [banner(0), banner(1), banner(2), banner(3)])

def balloon():
    img = Image.new("RGBA", (32, 62))
    for y in range(36):
        for x in range(32):
            d = math.hypot((x - 15.5) / 15.2, (y - 17) / 17.2)
            if d <= 1:
                inner = math.hypot((x - 15.5) / 13.9, (y - 17) / 15.9) <= 1
                c = K if not inner else (GRAY if math.hypot((x - 12) / 15, (y - 13) / 17) > .92 else WHITE)
                img.putpixel((x, y), c)
    for y in range(3):
        for x in range(-1 - y, 3 + y):
            img.putpixel((15 + x, 34 + y), K)
    for y in range(37, 62):
        img.putpixel((15 + [0, 1, 1, 0, -1, -1][(y // 2) % 6], y), WHITE)
    return img
strip("balloon", [balloon()])
strip("shine", [art("..KK KWWK KWWK .KK.".replace("K", "W").split())])

# --- Balloon levels ------------------------------------------------------------

def globe(w, h, tones, string):
    """A balloon with a white glint and its string"""
    out = Image.new("RGBA", (w, h + 2 + string))
    for y in range(h):
        for x in range(w):
            d = math.hypot((x - (w - 1) / 2) / (w / 2), (y - (h - 1) / 2) / (h / 2))
            if d <= 1:
                shade = math.hypot((x - w * .38) / (w * .5), (y - h * .36) / (h * .5)) > .95
                out.putpixel((x, y), K if d > 1 - 2.2 / w else tones[1 if shade else 0])
    for x, y in ((0, 0), (1, 0), (0, 1), (0, 2)):
        out.putpixel((int(w * .3) + x, int(h * .22) + y), WHITE)
    for x in (-1, 0, 1):
        out.putpixel((w // 2 + x, h), K)
    for y in range(string):
        out.putpixel((w // 2 + [0, 0, 1, 1][y % 4], h + 1 + y), WHITE if y % 4 else GRAY)
    return out

# The racers' (white and gray: tinted with their color), the ones to grab
# (red, gold) and a hen that hangs from hers
strip("globe", [globe(13, 14, (WHITE, GRAY), 5)])
strip("float", [globe(15, 17, (RED, BROWN), 9), globe(15, 17, (GOLD, ORANGE), 9)])
def flying_hen(legs, lift):
    out = Image.new("RGBA", (20, 42))
    out.alpha_composite(globe(17, 18, ((60, 188, 252, 255), (0, 88, 248, 255)), 9), (1, 0))
    bird = art(HEN + legs.split())
    out.alpha_composite(bird, (2, 42 - bird.height - lift))
    return out
strip("flying_hen", [flying_hen("....KoK.KoK..... ...KooK.KooK....", 0), flying_hen(".....KoKoK...... .....KooKoK.....", 1)])

# What lives in the water: jumps out mouth first
FISH = """
...KKKKKK....
..KWKWKWKK...
.KrrrrrrrWK..
.KWrrrrrrrK..
KvKWKWKWKvvK.
KvWKvvvvvWKK.
KvKKvvvvKWWK.
KttvvvvvvKKK.
KtttvvvvvvK..
.KttvvvvvKvK.
.KttvvvvvKvvK
..KttvvvKKKK.
...KtvvK.....
..KvKKvvK....
.KvvK.KvvK...
.KKK...KKK...""".split()
strip("fish", [art(FISH)])
strip("spark", [art(r.split()) for r in ("""
.....K.....
....KyK....
.K.KyyK.K..
KyKKyWKKyK.
.KyyWWyyK..
..KyWWWyKK.
.KyWWWWWyyK
..KyWWyyKK.
.KyyKyyK...
KyKK.KyyK..
.K....KK...""", """
..K....K...
.KyK..KyK..
.KyyKKyyK..
..KyyWyK...
KKyWWWWyKK.
KyyWWWWWyyK
.KKyWWWyKK.
..KyWWyyK..
.KyyKKyyK..
.KyK..KyK..
..K....K...""")])

def thundercloud(lit):
    out = Image.new("RGBA", (56, 34))
    puffs = [(10, 20, 9), (20, 12, 11), (33, 11, 11), (45, 18, 10), (28, 22, 11), (16, 24, 8), (40, 25, 8)]
    light, mid, dark = ((252, 252, 252, 255), (252, 224, 120, 255), (248, 184, 0, 255)) if lit else (GRAY, GRAY_DARK, (72, 72, 88, 255))
    inside = lambda x, y: any(math.hypot(x - a, y - b) <= r for a, b, r in puffs)
    for y in range(34):
        for x in range(56):
            if inside(x, y):
                edge = not all(inside(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                near = min(((math.hypot(x - a, y - b) / r, y - b) for a, b, r in puffs))
                c = K if edge else (dark if near[1] > 3 else (light if near[1] < -3 else mid))
                out.putpixel((x, y), c)
    return out
strip("thundercloud", [thundercloud(False), thundercloud(True)])

strip("lava", [art(r.split()) for r in ("""
....yyyy....yyyy
yyyyGGGGyyyyGGGG
GGGGooooGGGGoooo
ooooooooooooooro
oorooooooooooooo
rrrorrrrrrorrrrr
rrrrrrrrrrrrrrrr
rrrrrGGrrrrrrrrr
rrrrrGrrrrrrrrrr
rrrrrrrrrrrrbrrr
rrrrrrrrrrrbbrrr
rbrrrrrrrrrrrrrr
bbrrrrrrrGrrrrrr
rrrrrrrrrrrrrrrr
rrrrrbrrrrrrrrrr
rrrrbbrrrrrrrrrr""", """
yyyy....yyyy....
GGGGyyyyGGGGyyyy
ooooGGGGooooGGGG
ooroooooooooooor
oooooooorooooooo
rrrrrorrrrrrorrr
rrrrrrrrrrrrrrrr
rrrrrrrrrrGGrrrr
rrGrrrrrrrGrrrrr
rrrrrrrrrrrrbrrr
rrrrrrrrrrrbbrrr
rbrrrrrGrrrrrrrr
bbrrrrrrrrrrrrrr
rrrrrrrrrrrrrrrr
rrrrrbrrrrrrrrrr
rrrrbbrrrrrrrrrr""")])
_lava = Image.open(f"{OUT}/lava.png").convert("RGBA")
_blue = lambda c: c if c in (K, WHITE) or not c[3] else ((164, 228, 252, 255) if c[1] > 180 else ((60, 188, 252, 255) if c[1] > 80 else (0, 88, 248, 255) if c[0] > 200 else (0, 0, 168, 255)))
_lava.putdata([_blue(c) for c in _lava.getdata()])
_lava.save(f"{OUT}/water.png")

strip("ice", [art("""
KKKKKKKKKKKKKKKK
WWWWWWWWWWWWWWWW
aaaWWaaaaaaaWaaa
aaWWaaaaaaaWaaaa
AAAAAAAAAAAAAAAA""".split())])

# --- Power-ups (16 x 16), the bubble and what floats around the racers

ICONS = {"peel": """
......KKK.......
......KbbK......
......KGGK......
.....KGGGK......
.....KGyGK......
....KGGyGGK.....
...KGGyyyGGK....
..KGGKyyyKGGK...
.KGGK.KyyK.KGGK.
KGGK..KyyK..KGGK
KGK...KyyK...KGK
KK....KyyyK...KK
.......KyyK.....
.......KyK......
........K.......""", "shield": """
................
.KKKKKKKKKKKKKK.
.KWWWWWWWWWWWWK.
.KWaaaaaaAAAAWK.
.KWaaaaaaAAAAWK.
.KWaaaWWAAAAAWK.
.KWaaWWWWAAAAWK.
.KWaWWWWWWAAAWK.
.KWaaaWWAAAAAWK.
..KWaaWWAAAAWK..
..KWaaWWAAAAWK..
...KWaaaAAAWK...
....KWaaAAWK....
.....KWaAWK.....
......KWWK......
.......KK.......""", "turbo": """
................
KKK...KKK.......
KrrK..KrrK......
.KrrK..KrrK.....
.KrrrK.KrrrK....
..KorrK.KorrK...
..KoorrK.KoorrK.
...KGoorKKGoorrK
...KGoorKKGoorrK
..KoorrK.KoorrK.
..KorrK.KorrK...
.KrrrK.KrrrK....
.KrrK..KrrK.....
KrrK..KrrK......
KKK...KKK.......""", "star": """
.......KK.......
......KGGK......
......KGGK......
.....KWGGGK.....
.....KWGGGK.....
KKKKKKWGGGKKKKKK
KGGGGGGGGGGGGGoK
.KGGGGKGGKGGGoK.
..KGGGKGGKGGoK..
...KGGKGGKGoK...
...KGGGGGGGoK...
..KGGGGGGGGGoK..
..KGGGoooGGGoK..
.KGGooKKKooGGoK.
.KooKK...KKoooK.
..KK.......KKK..""", "lightning": """
........KKKKKK..
.......KyyyyK...
......KyyyyK....
.....KyyyyK.....
....KyyyyK......
...KyyyyKKKKK...
..KyyyyyyyyK....
..KKKKGyyyK.....
.....KGyyK......
....KGyyK.......
....KGyK........
...KGyK.........
...KGK..........
..KGK...........
..KK............""", "portal": """
.....KKKKKK.....
...KKvvvvvvKK...
..KvvuuuuuuvvK..
.KvuuaaaaaauuvK.
.KvuaaKKKKaauvK.
KvuaaKKKKKKaauvK
KvuaKKWKKKKKauvK
KvuaKKKKKKKKauvK
KvuaKKKKKKWKauvK
KvuaKKKKKKKKauvK
KvuaaKKKKKKaauvK
.KvuaaKKKKaauvK.
.KvuuaaaaaauuvK.
..KvvuuuuuuvvK..
...KKvvvvvvKK...
.....KKKKKK.....""", "wings": """
................
KK............KK
KWKK........KKWK
KWWWK......KWWWK
KWWWWK....KWWWWK
.KWWWWKKKKWWWWK.
KWWWWWKGGKWWWWWK
KsWWWWKGGKWWWWsK
.KsWWWKGGKWWWsK.
.KKWWWKGGKWWWKK.
.KsWWKKGGKKWWsK.
..KKWK.KK.KWKK..
...KsK....KsK...
....K......K....""", "rocket": """
................
.KKK............
.KrrK...........
..KrrKKKKKKKK...
.KKKrrWWWWWrrKK.
KoGKrrWWWWWrrrrK
oGWKrrWWKKWWrrrK
oGWKrrWKaaKWrrrK
oGWKrrWKaaKWrrrK
oGWKrrssKKssrrrK
KoGKrrsssssrrrrK
.KKKrrsssssrrKK.
..KrrKKKKKKKK...
.KrrK...........
.KKK............""", "ink": """
......WWWW......
..WW.WKKKKW.....
.WKKWWKKKKKWWW..
.WKKKKKKKKKKKKW.
..WKKvvKKKKKKKW.
..WKvvKKKKKKKW..
.WKKvKKKKKKKKKW.
WKKKKKKKKKKKKKKW
WKKKKKKKKKKKKKKW
.WKKKKKKKKKKKKW.
..WKKKKKKKKKKW..
..WKKKKKKKKKKKW.
.WKKKWKKKWWKKKW.
.WKKW.WKKW.WWW..
..WW..WKKW......
.......WW......."""}
strip("icons", [art(ICONS[k].split()) for k in ("peel", "shield", "turbo", "star", "lightning", "portal", "wings", "rocket", "ink")])

def bubble(shine):
    n = 30
    img = Image.new("RGBA", (n, n))
    c = (n - 1) / 2
    for y in range(n):
        for x in range(n):
            d = math.hypot(x - c, y - c)
            a = math.atan2(y - c, x - c)
            if c - 1.5 < d <= c + .3:
                img.putpixel((x, y), WHITE if (a + shine) % 2.1 < .8 else (60, 188, 252, 255))
            elif d <= c - 1.5 and (x + y) % 4 == 0 and y % 2:
                img.putpixel((x, y), (60, 188, 252, 120))
    return img
strip("bubble", [bubble(0), bubble(.7), bubble(1.4)])
strip("storm", [art(r.split()) for r in ("""
.....KKKKK......
...KKsssssKKK...
..KsssssssssxK..
.KssssssssssxxK.
.KxxxxxxxxxxxxK.
..KKKKKKKKKKKK..
................
................
................""", """
.....KKKKK......
...KKsssssKKK...
..KsssssssssxK..
.KssssssssssxxK.
.KxxxxxxxxxxxxK.
..KKKKKyyKKKKK..
......yy........
.....yyyy.......
.......yy.......
......yy........
......y.........""")])
strip("wing", [art("KKK... KWWKK. .KWWWK ..KWsK ...KKK".split()), art("....KK ..KKWK .KWWsK KWWsK. KKKK..".split())])
strip("stun", [art("...K... ..KGK.. KKKGKKK KGGGGGK .KGGGK. .KGKGK. .KK.KK.".split())])
strip("ember", [art("GG Go".split()), art("or r.".split())])
strip("flake", [art(".W. WWW .W.".split()), art("WW WW".split())])
strip("glint", [art("..W.. ..W.. WWyWW ..W.. ..W..".split()), art("... .y. ...".split())])

# The cannon, brought to the console's colors
PALETTE = [K, WHITE, GRAY, GRAY_DARK, (76, 76, 88, 255), ORANGE, BROWN, TAN, GOLD, RED, (60, 188, 252, 255)]
def quantized(source, name):
    img = Image.open(f"{sys.argv[1]}/{source}").convert("RGBA")
    out = Image.new("RGBA", img.size)
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = img.getpixel((x, y))
            if a > 127:
                out.putpixel((x, y), min(PALETTE, key=lambda c: (c[0] - r) ** 2 * 2 + (c[1] - g) ** 2 * 3 + (c[2] - b) ** 2))
    out.save(f"{OUT}/{name}.png")
quantized("Idle.png", "cannon_idle")
quantized("Shoot (44x28).png", "cannon_shoot")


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
GRASS = [LIME, GREEN, GREEN_DARK, TAN, ORANGE, BROWN]
# The same ground in the light of each kind of level (grass: light, middle,
# dark; earth: light, middle, dark)
GROUNDS = {
    "day": GRASS,
    "sunset": [(252, 224, 120), (200, 144, 0), (120, 72, 0), (252, 176, 104), (208, 80, 24), (124, 8, 32)],
    "night": [(120, 232, 216), (0, 136, 136), (0, 72, 96), (112, 112, 208), (64, 56, 160), (28, 20, 92)],
    "forest": [(160, 224, 32), (0, 144, 24), (0, 80, 24), (208, 144, 88), (140, 76, 24), (80, 36, 0)],
    "snow": [(252, 252, 252), (212, 236, 252), (128, 188, 252), (164, 200, 240), (92, 140, 212), (44, 80, 160)],
    "volcano": [(252, 228, 100), (248, 96, 0), (176, 20, 0), (128, 100, 112), (80, 52, 68), (40, 16, 32)],
    "sky": [(200, 248, 120), (72, 200, 72), (16, 136, 72), (252, 228, 240), (240, 152, 188), (176, 80, 136)],
}
for theme, colors in GROUNDS.items():
    colors = [tuple(c[:3]) + (255,) for c in colors]
    swap(tiles, dict(zip(GRASS, colors))).save(f"{OUT}/tiles_{theme}.png")

# Stone blocks, where the dungeon's and the castle's are in summer_.png
stone = Image.new("RGBA", (224, 320))
def block(col, row, light, mid, dark, top, bottom):
    for y in range(T):
        for x in range(T):
            shift = 8 if y >= 8 else 0
            jx, jy = (x + shift) % 16, y % 8
            c = mid
            if jy == 0 or jx == 0:
                c = light
            if jy == 6 or jx == 14:
                c = dark
            if jy == 7 or jx == 15:
                c = K
            if top:
                c = K if y == 0 else (WHITE if y == 1 else (light if y < 4 else c))
            if bottom and y == T - 1:
                c = K
            stone.putpixel((col * T + x, row * T + y), c)
for row, light, mid, dark in ((7, (188, 188, 200, 255), (124, 124, 140, 255), (76, 76, 96, 255)),
                              (12, (232, 208, 248, 255), (168, 136, 208, 255), (108, 76, 152, 255))):
    for col in (6, 7, 8):
        for d in range(3):
            block(col, row + d, light, mid, dark, d == 0, d == 2)
        for y in range(T):      # floating slabs, two rows above
            for x in range(T):
                edge = y in (0, 13) or col == 6 and x == 0 or col == 8 and x == T - 1
                if y < 14:
                    stone.putpixel((col * T + x, (row - 2) * T + y), K if edge else (light if y < 3 else (dark if y == 12 or x == 15 else mid)))
stone.save(f"{OUT}/stone.png")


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

def rgb(*c):
    return tuple(c) + (255,)

def mix(a, b, t):
    return tuple(int(x + (y - x) * t) for x, y in zip(a[:3], b[:3])) + (255,)

def sky_bands(name, colors):
    """Flat bands from top to bottom, with a checkered row between them"""
    img = Image.new("RGBA", (W, 270))
    band = 270 / len(colors)
    for y in range(270):
        i = min(int(y / band), len(colors) - 1)
        into = y - i * band
        for x in range(W):
            c = colors[i]
            if i + 1 < len(colors) and into > band - 6 and (x // 2 + y // 2) % 2:
                c = colors[i + 1]
            img.putpixel((x, y), c)
    img.save(f"{OUT}/{name}.png")

def stars(name, count, seed, color):
    img = Image.new("RGBA", (W, 200))
    r = random.Random(seed)
    for _ in range(count):
        x, y = r.randrange(W), r.randrange(200)
        img.putpixel((x, y), color)
        if r.random() < .25:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if 0 <= y + dy < 200:
                    img.putpixel(((x + dx) % W, y + dy), mix(color, (60, 60, 140), .5))
    img.save(f"{OUT}/{name}.png")

def disc(name, r, body, shade, craters=()):
    img = Image.new("RGBA", (r * 2 + 1, r * 2 + 1))
    for y in range(r * 2 + 1):
        for x in range(r * 2 + 1):
            if (x - r) ** 2 + (y - r) ** 2 <= r * r + r * .6:
                c = shade if (x - r + 4) ** 2 + (y - r + 4) ** 2 > (r - 1) ** 2 else body
                if any((x - cx) ** 2 + (y - cy) ** 2 <= cr * cr for cx, cy, cr in craters):
                    c = shade
                img.putpixel((x, y), c)
    img.save(f"{OUT}/{name}.png")

def peaks(name, height, tops, slope, fill, dark, edge, cap=None, cap_dark=None, glow=None):
    """Triangular mountains. tops: (x, y). cap: snow; glow: a crater of lava"""
    img = Image.new("RGBA", (W, height))
    for y in range(height):
        for x in range(W):
            best = None
            for (cx, cy) in tops:
                dx = (x - cx + W / 2) % W - W / 2
                jag = [0, 2, 1, 3, 1, 2][(x // 3) % 6]
                inside = y - cy - abs(dx) * slope - jag
                if glow and abs(dx) < 16 and y < cy + 16 * slope + 2:
                    continue
                if inside >= 0 and (best is None or inside < best[0]):
                    best = (inside, dx, y - cy)
            if best is None:
                continue
            inside, dx, down = best
            c = dark if dx > 0 and inside > 2 and (dx + down) % 24 < 15 else fill
            if cap and down < 30 + [0, 5, 2, 7, 3, 8][(x // 4) % 6]:
                c = cap_dark if dx > 2 else cap
            if glow and down < 60 and abs(dx) < 14 and (int(dx + 40) // 5) % 2 == 0 and down < 26 + (int(dx + 40) // 5) * 7 % 40:
                c = glow
            if inside < 1.6:
                c = edge
            img.putpixel((x, y), c)
    img.save(f"{OUT}/{name}.png")

def pines(name, height, count, seed, size, fill, light, edge, trunk, snow=None):
    """A row of stepped pines over a solid body"""
    img = Image.new("RGBA", (W, height))
    r = random.Random(seed)
    trees = sorted((r.random(), int((i + r.random() * .6) * W / count), size * r.uniform(.75, 1.2)) for i in range(count))
    base = int(size * 1.25)
    for x in range(W):
        for y in range(base - 4 + [0, 1, 2, 1][(x // 5) % 4], height):
            img.putpixel((x, y), fill)
    for _, cx, h in trees:
        h = int(h)
        top = base - h
        for y in range(h + 4):
            step = max(1, h // 4)
            half = int((y % step + (y // step) * step * .55) * .42) + 1
            if y >= h - 2:
                for x in range(-2, 3):
                    if 0 <= top + y < height:
                        img.putpixel(((cx + x) % W, top + y), trunk)
                continue
            for x in range(-half, half + 1):
                c = edge if abs(x) == half or y % step == step - 1 else (light if x < -half * .3 else fill)
                if snow and y % step < 3 and abs(x) < half:
                    c = snow
                if 0 <= top + y < height:
                    img.putpixel(((cx + x) % W, top + y), c)
    img.save(f"{OUT}/{name}.png")

def castle_line(name, height, towers, fill, edge, window):
    """Towers and walls with battlements and lit windows"""
    img = Image.new("RGBA", (W, height))
    def rect(x0, y0, w, h, c):
        for y in range(max(y0, 0), min(y0 + h, height)):
            for x in range(x0, x0 + w):
                img.putpixel((x % W, y), c)
    wall = max(t[1] for t in towers) + 26
    rect(0, wall, W, height, fill)
    rect(0, wall, W, 1, edge)
    for x in range(0, W, 16):
        rect(x, wall - 6, 8, 7, fill), rect(x, wall - 7, 8, 1, edge)
    for (x, top, w, roof) in towers:
        rect(x, top, w, height - top, fill)
        rect(x, top, 1, height - top, edge), rect(x + w - 1, top, 1, height - top, edge)
        if roof:
            for i in range(w // 2 + 4):
                rect(x + w // 2 - i, top - (w // 2 + 4) * 2 + i * 2, i * 2 + 1, 2, edge)
        else:
            for bx in range(x - 2, x + w, 8):
                rect(bx, top - 6, 5, 8, fill), rect(bx, top - 7, 5, 1, edge)
        for wy in range(top + 14, min(top + 100, height - 8), 24):
            if (wy + x) % 5:
                rect(x + w // 2 - 2, wy, 4, 7, window), rect(x + w // 2 - 1, wy - 1, 2, 1, window)
    img.save(f"{OUT}/{name}.png")

def rock_wall(name, dark, line, spark):
    img = Image.new("RGBA", (W, 270), dark)
    r = random.Random(name)
    for row in range(0, 270, 30):
        shift = 24 if (row // 30) % 2 else 0
        for x in range(W):
            img.putpixel((x, row), line)
        for x in range(shift, W, 48):
            for y in range(row, min(row + 30, 270)):
                img.putpixel((x, y), line)
        for _ in range(9):
            x, y = r.randrange(W - 6), min(row + r.randrange(6, 26), 268)
            for i in range(r.randint(3, 6)):
                img.putpixel((x + i, y), line)
    for _ in range(26):
        x, y = r.randrange(4, W - 4), r.randrange(20, 250)
        for dx, dy in ((0, -2), (0, -1), (-1, 0), (0, 0), (1, 0), (0, 1), (0, 2)):
            img.putpixel((x + dx, y + dy), WHITE if (dx, dy) == (0, -1) else spark[_ % len(spark)])
    img.save(f"{OUT}/{name}.png")

def teeth(name, height, seed, fill, light, edge, down):
    """Stalactites (down) or stalagmites"""
    img = Image.new("RGBA", (W, height))
    r = random.Random(seed)
    x = 0
    spikes = []
    while x < W:
        w = r.randint(16, 40)
        spikes.append((x + w // 2, w / 2 + 3, r.randint(height // 4, int(height * .62))))
        x += w
    for x in range(W):
        depth = max([8] + [int(h * (1 - abs((x - cx + W / 2) % W - W / 2) / half)) for cx, half, h in spikes if abs((x - cx + W / 2) % W - W / 2) < half])
        for y in range(depth + (0 if down else height // 3)):
            c = fill if y < depth + (0 if down else height // 3) - 2 else edge
            if c == fill and (x + y // 3) % 11 == 0:
                c = light
            yy = y if down else height - 1 - y
            if 0 <= yy < height:
                img.putpixel((x, yy), c)
    img.save(f"{OUT}/{name}.png")


FAR = [(40, 30, 90, 1.0), (165, 8, 70, 1.5), (270, 40, 90, 0.9), (390, 0, 80, 1.6), (460, 45, 80, .8)]
MID = [(90, 36, 100, .8), (230, 10, 74, 1.3), (330, 44, 80, .7), (440, 24, 86, 1.0)]
NEAR = [(60, 6, 46, 1.6), (120, 40, 60, .7), (215, 26, 60, 1.0), (300, 0, 40, 2.0), (350, 44, 70, .6), (440, 28, 56, 1.0)]
rnd = random.Random(4)
BUSHES, x = [], 0
while x < W:
    r = rnd.randint(12, 24)
    BUSHES.append((x, rnd.randint(4, 20), r, 1.0))
    x += int(r * 1.35)
FRONT, x = [], 0
while x < W:
    r = rnd.randint(9, 20)
    if rnd.random() < .72:
        FRONT.append((x, 34 - r - rnd.randint(0, 6), r, 1.0))
    x += int(r * 1.3)

def hills(theme, far, mid, near, bush, front):
    """Four rows of hills from pale to strong, and the ones before the camera.
    Each color comes with a lighter and a darker tone made from it"""
    def layer(name, height, shape, c, dots, flat=False):
        c = rgb(*c)
        dome_layer(f"{theme}_{name}", height, shape, c, None if flat else mix(c, (0, 0, 60), .22), mix(c, WHITE, .3 if not flat else .18),
                   dots, None if flat else mix(c, (0, 0, 60), .42))
    if far: layer("far", 220, FAR, far, 0, True)
    if mid: layer("mid", 220, MID, mid, 40)
    if near: layer("near", 200, NEAR, near, 46)
    if bush: layer("bushes", 190, BUSHES, bush, 50)
    layer("front", 34, FRONT, front, 0, True)

# --- One background per kind of level ----------------------------------------
# Layers: (image, scroll x, scroll y, y on screen at the start, autoscroll)

SCENES = {}
Image.new("RGBA", (W, 270), SKY).save(f"{OUT}/day_sky.png")
clouds("clouds_far", [(70, 26, .6), (190, 50, .5), (300, 18, .7), (420, 44, .55)], 70, rgb(188, 228, 252), rgb(164, 212, 252), None)
clouds("clouds_near", [(110, 30, 1.0), (275, 62, .8), (400, 24, 1.15)], 90, WHITE, SKY_LIGHT, None)
hills("day", (120, 188, 252), (104, 204, 220), (88, 208, 156), (36, 160, 120), (0, 64, 40))
def rolling(theme, sky_far="clouds_far", sky_near="clouds_near"):
    return [(f"{theme}_sky", 0, 0, 0, 0), (sky_far, .03, 0, 10, -3), (f"{theme}_far", .08, .02, 47, 0), (sky_near, .12, .03, 2, -9),
            (f"{theme}_mid", .2, .04, 80, 0), (f"{theme}_near", .36, .07, 115, 0), (f"{theme}_bushes", .58, .12, 145, 0)]
SCENES["day"] = (rolling("day"), "leaf")

sky_bands("sunset_sky", [rgb(88, 40, 136), rgb(168, 48, 136), rgb(228, 84, 96), rgb(252, 136, 72), rgb(252, 188, 96), rgb(252, 224, 152)])
disc("sun", 34, rgb(252, 240, 176), rgb(252, 216, 120))
clouds("sunset_clouds", [(110, 30, 1.0), (275, 62, .8), (400, 24, 1.15)], 90, rgb(252, 200, 168), rgb(228, 120, 136), None)
hills("sunset", (216, 96, 112), (172, 64, 120), (124, 44, 116), (84, 28, 96), (36, 8, 48))
SCENES["sunset"] = ([("sunset_sky", 0, 0, 0, 0), ("sun", .02, .01, 22, 0)] + rolling("sunset", "sunset_clouds", "sunset_clouds")[2:], "leaf")

Image.new("RGBA", (W, 270), rgb(120, 188, 252)).save(f"{OUT}/sky_sky.png")
hills("sky", (164, 212, 252), (140, 216, 232), (112, 208, 184), None, (232, 244, 252))
clouds("sky_front", [(60, 40, 1.6), (250, 70, 1.3), (400, 34, 1.8)], 100, WHITE, rgb(188, 228, 252), rgb(92, 148, 232))
SCENES["sky"] = ([("sky_sky", 0, 0, 0, 0), ("clouds_far", .03, .01, 24, -3), ("sky_far", .08, .02, 60, 0), ("sky_mid", .16, .04, 100, 0),
                  ("clouds_near", .25, .1, 2, -9), ("sky_near", .3, .08, 140, 0), ("sky_front", .5, .18, 150, -14)], "leaf")

sky_bands("night_sky", [rgb(0, 0, 40), rgb(8, 8, 72), rgb(24, 24, 112), rgb(48, 40, 144)])
stars("stars", 90, 5, WHITE)
stars("stars_far", 120, 9, rgb(120, 120, 220))
disc("moon", 22, rgb(252, 248, 208), rgb(216, 200, 152), ((16, 14, 4), (28, 26, 5), (17, 31, 3)))
clouds("night_clouds", [(110, 30, 1.0), (275, 62, .8), (400, 24, 1.15)], 90, rgb(72, 64, 168), rgb(48, 40, 136), None)
hills("night", (40, 36, 128), (28, 32, 108), (16, 40, 92), (8, 36, 72), (0, 8, 24))
SCENES["night"] = ([("night_sky", 0, 0, 0, 0), ("stars_far", .01, 0, 0, 0), ("stars", .02, 0, 0, 0), ("moon", .03, .01, 22, 0)]
                   + rolling("night", "", "night_clouds")[2:], "firefly")

sky_bands("forest_sky", [rgb(60, 188, 220), rgb(120, 220, 220), rgb(184, 244, 208)])
hills("forest", (112, 208, 176), None, None, (0, 88, 56), (0, 40, 24))
pines("forest_pines_far", 230, 15, 3, 74, rgb(64, 172, 136), rgb(96, 200, 156), rgb(40, 144, 120), rgb(40, 120, 104))
pines("forest_pines", 220, 9, 8, 104, rgb(16, 124, 92), rgb(48, 156, 108), rgb(0, 84, 72), rgb(0, 72, 64))
SCENES["forest"] = ([("forest_sky", 0, 0, 0, 0), ("clouds_near", .06, .02, 0, -6), ("forest_far", .1, .02, 50, 0),
                     ("forest_pines_far", .2, .04, 74, 0), ("forest_pines", .38, .07, 78, 0), ("forest_bushes", .6, .12, 148, 0)], "leaf")

sky_bands("snow_sky", [rgb(92, 148, 232), rgb(140, 188, 248), rgb(196, 224, 252)])
peaks("snow_peaks", 240, [(60, 30), (190, 4), (300, 44), (410, 14)], .95, rgb(116, 148, 220), rgb(88, 116, 196), rgb(64, 88, 168), WHITE, rgb(196, 216, 248))
hills("snow", None, None, (200, 224, 252), None, (92, 128, 200))
pines("snow_pines", 210, 11, 12, 62, rgb(72, 128, 168), rgb(104, 164, 196), rgb(40, 84, 136), rgb(48, 64, 112), WHITE)
SCENES["snow"] = ([("snow_sky", 0, 0, 0, 0), ("clouds_far", .04, 0, 8, -4), ("snow_peaks", .12, .03, 44, 0), ("snow_near", .28, .06, 118, 0),
                   ("snow_pines", .5, .1, 112, 0)], "snow")

sky_bands("volcano_sky", [rgb(24, 0, 16), rgb(64, 0, 16), rgb(120, 16, 0), rgb(184, 48, 0)])
peaks("volcano_far", 240, [(240, 0)], .8, rgb(88, 24, 32), rgb(60, 12, 28), rgb(28, 0, 12), glow=rgb(252, 152, 0))
peaks("volcano_peaks", 230, [(30, 40), (130, 10), (350, 24), (440, 50)], 1.2, rgb(64, 16, 32), rgb(44, 8, 24), rgb(20, 0, 8))
clouds("smoke", [(60, 30, 1.2), (230, 40, 1.5), (390, 26, 1.0)], 90, rgb(72, 32, 40), rgb(48, 16, 28), None)
hills("volcano", None, None, None, (40, 4, 20), (12, 0, 4))
SCENES["volcano"] = ([("volcano_sky", 0, 0, 0, 0), ("volcano_far", .08, .02, 40, 0), ("smoke", .1, .01, -14, -7),
                      ("volcano_peaks", .28, .06, 96, 0), ("volcano_bushes", .55, .12, 150, 0)], "ember")

rock_wall("cave_wall", rgb(28, 24, 48), rgb(44, 40, 72), [rgb(60, 188, 252), rgb(152, 120, 248)])
teeth("cave_far", 150, 2, rgb(48, 44, 84), rgb(68, 64, 112), rgb(24, 20, 48), True)
teeth("cave_floor", 150, 6, rgb(56, 48, 92), rgb(76, 68, 120), rgb(24, 20, 48), False)
teeth("cave_near", 120, 11, rgb(20, 16, 40), rgb(32, 28, 60), rgb(8, 4, 20), True)
hills("cave", None, None, None, None, (8, 4, 20))
SCENES["cave"] = ([("cave_wall", .08, 0, 0, 0), ("cave_far", .2, 0, -6, 0), ("cave_floor", .34, .05, 126, 0), ("cave_near", .5, 0, -30, 0)], "spark")

sky_bands("castle_sky", [rgb(16, 0, 40), rgb(40, 8, 72), rgb(76, 24, 104), rgb(120, 48, 128)])
castle_line("castle_far", 230, [(20, 60, 22, True), (120, 40, 30, True), (150, 74, 40, False), (260, 58, 24, True), (360, 30, 28, True), (420, 70, 36, False)],
            rgb(60, 28, 92), rgb(88, 48, 124), rgb(200, 120, 56))
castle_line("castle_near", 210, [(60, 66, 34, False), (210, 40, 40, True), (330, 74, 30, True), (440, 60, 36, False)],
            rgb(32, 12, 60), rgb(64, 36, 100), rgb(252, 188, 60))
hills("castle", None, None, None, None, (12, 0, 24))
SCENES["castle"] = ([("castle_sky", 0, 0, 0, 0), ("stars", .02, 0, 0, 0), ("moon", .03, .01, 20, 0), ("night_clouds", .08, .01, 34, -6),
                     ("castle_far", .16, .03, 58, 0), ("castle_near", .34, .05, 100, 0)], "firefly")

# The big top: the canvas, the public and the edge of the ring
canvas = Image.new("RGBA", (W, 270), rgb(36, 12, 56))
for y in range(270):
    for x in range(W):
        a = math.degrees(math.atan2(x - W / 2 + .5, y + 70))
        if int((a + 180) // 7.5) % 2:
            canvas.putpixel((x, y), rgb(60, 16, 68))
canvas.save(f"{OUT}/circus_sky.png")
crowd = Image.new("RGBA", (W, 84))
rnd = random.Random(29)
for row in range(5):
    y0 = row * 16
    for y in range(y0 + 10, 84):
        for x in range(W):
            crowd.putpixel((x, y), rgb(28, 16, 60) if y > y0 + 11 else rgb(84, 52, 116))
    for i in range(W // 12):
        x0 = i * 12 + (row % 2) * 6
        skin, shirt = rnd.choice([rgb(200, 140, 120), rgb(140, 92, 88), rgb(224, 172, 148)]), rnd.choice([rgb(168, 60, 88), rgb(60, 100, 168), rgb(168, 128, 60), rgb(60, 136, 120), rgb(120, 76, 172)])
        if rnd.random() < .1:
            continue
        up = rnd.randint(0, 2)
        for dy, a, b, c in [(0, 4, 8, rgb(48, 28, 48)), (1, 3, 9, rgb(48, 28, 48)), (2, 3, 9, skin), (3, 3, 9, skin), (4, 4, 8, skin)] + [(k, 2, 10, shirt) for k in range(5, 11)]:
            for x in range(a, b):
                crowd.putpixel(((x0 + x) % W, y0 + dy + 2 + up), c)
crowd.save(f"{OUT}/circus_crowd.png")
fence = Image.new("RGBA", (W, 30))
for x in range(W):
    u = x % 40
    drop = round(9 - 7 * math.sqrt(max(0, 1 - ((u - 19.5) / 20) ** 2)))
    for y in range(30):
        c = rgb(196, 148, 60) if y < 3 else rgb(40, 72, 132)
        if y >= 3 and y < 17 - drop:
            c = rgb(188, 172, 160)
        if y == 16 - drop or y == 3:
            c = rgb(24, 12, 44)
        star = abs(u - 19.5) + abs(y - 22)
        if y > 17 and star < 4:
            c = rgb(196, 148, 60)
        fence.putpixel((x, y), c)
fence.save(f"{OUT}/circus_fence.png")
hills("circus", None, None, None, None, (24, 4, 32))
SCENES["circus"] = ([("circus_sky", 0, 0, 0, 0), ("circus_crowd", .3, 0, 126, 0), ("circus_fence", .55, 0, 208, 0)], "spark")
LION = """
..............bb..........
.............bbbbbb.......
K...........bboooobb......
KK..........booKooKob.....
.KK........bbooooooobb....
..KKKKKKKKKbbboKKKoobb....
..KtttttttttbbootKtoob....
..KttttttttttbbbtttbbK....
..KttttttttttKbbbbbbK.....
..KtttttttttttKKKKK.......""".split()
strip("lion", [art(LION + legs.split()) for legs in ("""
..KttKKKKKKKttK...........
..KtK.KtK..KtKKtK.........
.KtK..KtK.KtK..KtK........
.KKK..KKK.KKK..KKK........""", """
..KttKKKKKKKttK...........
...KtKtK...KtKtK..........
...KtKtK...KtKtK..........
...KKKKK...KKKKK..........""")])

# What's behind steps back: every layer fades into the air of its place
# (light by day, dark by night), so whatever you play with stands out
AIR = {"circus": (rgb(36, 12, 56), .12), "day": ((206, 234, 252), .5), "sunset": ((92, 36, 100), .5), "sky": ((206, 234, 252), .5), "night": ((8, 8, 48), .5),
       "forest": ((198, 238, 226), .5), "snow": ((214, 232, 252), .5), "volcano": ((36, 4, 16), .5), "cave": ((16, 14, 30), .5),
       "castle": ((26, 10, 52), .5)}
faded = set()
for theme, (layers, _) in SCENES.items():
    air, much = AIR[theme]
    for name, *_ in layers:
        if not name or name in faded or name == "sky_front":
            continue
        faded.add(name)
        # (the sky itself, less: it's the light of the level)
        part = much * (.35 if name.endswith("_sky") or name in ("sun", "moon", "stars", "stars_far") else 1.0)
        image = Image.open(f"{OUT}/{name}.png").convert("RGBA")
        tones = {c: mix(c, air, part)[:3] + (c[3],) for _, c in image.getcolors(1 << 20)}
        image.putdata([tones[c] for c in image.getdata()])
        image.save(f"{OUT}/{name}.png")

FRONTS = {"sky": None}
for theme, (layers, drift) in SCENES.items():
    layers = [l for l in layers if l[0]]
    front = f"{theme}_front"
    if theme != "sky":
        layers = layers + [(front, 1.45, 0, 246, 0)]
    images = sorted({l[0] for l in layers})
    o = "[gd_scene format=3]\n\n"
    o += '[ext_resource type="Script" path="res://race/backgrounds/drift.gd" id="drift"]\n'
    for name in images:
        o += f'[ext_resource type="Texture2D" path="res://resources/nes/{name}.png" id="{name}"]\n'
    o += '\n[node name="Background" type="Node2D"]\nz_index = -10\n'
    o += 'editor_description = "Written by tools/gen_nes.py. Layers from far to near; the last one passes in front of the camera. The nearer ones also move a little when you climb."\n'
    for i, (name, sx, sy, y, auto) in enumerate(layers):
        node = f"Layer{i}"
        single = name in ("sun", "moon")
        o += f'\n[node name="{node}" type="Parallax2D" parent="."]\n'
        if name == front and theme != "sky":
            o += "z_index = 30\n"
        o += f"scroll_scale = Vector2({sx}, {sy})\n"
        if single:
            o += "repeat_size = Vector2(960, 0)\nrepeat_times = 3\n"
        elif not name.endswith("_sky"):
            o += "repeat_size = Vector2(480, 0)\nrepeat_times = 3\n"
        if auto:
            o += f"autoscroll = Vector2({auto}, 0)\n"
        # Levels start with the top of the screen around y = 461
        o += f'\n[node name="Sprite2D" type="Sprite2D" parent="{node}"]\nposition = Vector2({350 if single else 0}, {round(y + 461 * sy)})\n'
        o += f'texture = ExtResource("{name}")\ncentered = false\n'
    o += f'\n[node name="Drift" type="Node2D" parent="."]\nz_index = 29\nscript = ExtResource("drift")\nkind = "{drift}"\n'
    with open(f"{sys.argv[1]}/../race/backgrounds/{theme}.tscn", "w", newline="\n") as scene:
        scene.write(o)

strip("leaf", [art("....KK .KKlgK KlggdK KggdK. .KKK..".split()), art("...... .KKKK. KlgggK KgdddK .KKKK.".split())])
# The game's icon: a racer in full stride over the grass
icon = Image.new("RGBA", (32, 32), SKY)
icon.alpha_composite(Image.open(f"{OUT}/clouds_near.png").crop((82, 6, 114, 26)).convert("RGBA"), (0, 0))
icon.alpha_composite(Image.open(f"{OUT}/tiles_day.png").crop((16, 0, 32, 16)), (0, 24))
icon.alpha_composite(Image.open(f"{OUT}/tiles_day.png").crop((16, 0, 32, 16)), (16, 24))
racers = Image.open(f"{OUT}/runner.png").convert("RGBA")
w = racers.width // len(runner)
racer = swap(racers.crop((w, 0, w * 2, racers.height)), {PAINT: RED})
icon.alpha_composite(racer, ((32 - w) // 2, 24 - racers.height))
for i in range(32):
    for x, y in ((i, 0), (i, 31), (0, i), (31, i)):
        icon.putpixel((x, y), K)
icon.resize((256, 256), 0).save(f"{sys.argv[1]}/../icon.png")
print("ok")
