"""v0.15 four-corner terrain atlas. Run with Python, numpy, Pillow and skia-python."""
import ast
from itertools import product
import math
from pathlib import Path
from random import Random
from types import SimpleNamespace

import numpy as np
from PIL import Image
import skia as sk

HERE = Path(__file__).resolve().parent
OUTPUT = HERE.parents[2] / "game/art/terrain/terrain.png"
SIZE, SS, COLS = 64, 2, 27
N = SIZE * SS
GRASS, WOOD, LAKE = range(3)
rng = Random()
u, pick = rng.uniform, rng.choice


def brushes():
    # Import only the existing vector brushes. Importing the module normally also
    # loads the retired map config and allocates an 8192 x 8192 drawing surface.
    source = HERE / "terrain_build.py"
    module = ast.parse(source.read_text(encoding="utf8"))
    names = {"rgb", "mix", "color", "paint", "grad", "oval", "glow", "path", "polygon",
             "arc", "petal", "stone", "tuft", "blossoms", "pad", "lobe", "puff", "tree"}
    module.body = [node for node in module.body
                   if (isinstance(node, ast.FunctionDef) and node.name in names)
                   or (isinstance(node, ast.Assign) and isinstance(node.targets[0], ast.Name)
                       and node.targets[0].id == "PALETTES")]
    env = dict(vars(math), sk=sk, rng=rng, u=u, pick=pick)
    exec(compile(module, str(source), "exec"), env)
    return SimpleNamespace(**env), env


b, scope = brushes()


def canvas():
    surface = sk.Surface(N, N)
    cv = surface.getCanvas()
    cv.scale(SS, SS)
    scope["cv"] = cv
    cv.clear(sk.ColorTRANSPARENT)
    return surface


def snapshot(surface):
    return surface.makeImageSnapshot().toarray(colorType=sk.ColorType.kRGBA_8888_ColorType)


def smooth(t):
    t = np.clip(t, 0, 1)
    return t*t*(3-2*t)


# Sample both outermost pixels at the same world-space boundary, without
# leaking the center, the opposite corners or the random seed into that edge.
axis = np.clip((np.arange(N, dtype="f") + .5)/SS - 1, 0, 62)/62
x, y = np.meshgrid(axis, axis)
dx, dy = np.minimum(x, 1-x), np.minimum(y, 1-y)
inset = np.minimum(dx, dy)*62
fade = smooth(inset/5)
grid = inset == 0
rim = (inset > 0) & (inset < 1)
center = smooth(dx/.39) * smooth(dy/.39)
a, c = smooth((x-.08)/.84), smooth((y-.08)/.84)
weights = np.stack((center, (1-a)*(1-c)*(1-center), a*(1-c)*(1-center),
                    a*c*(1-center), (1-a)*c*(1-center)))
tx, ty = x % 1, y % 1
wave = np.sin(math.tau*(2*tx+ty)) + .56*np.sin(math.tau*(tx-3*ty))
light = np.cos(math.tau*(tx+ty)) + .66*np.sin(math.tau*(2*ty-tx))


def canopy():
    """Continuous understorey under the individually drawn tree crowns."""
    surface = canvas()
    rng.seed(891)
    for px, py, r, tone in [(0, 0, 17, 5), (35, 1, 18, 2), (0, 29, 17, 5),
                            (16, 55, 12, 2), (53, 43, 15, 2), (42, 60, 10, 5)]:
        seed = rng.randrange(10000)
        for i, j in product((-64, 0, 64), repeat=2):
            rng.seed(seed)
            b.puff(px+i, py+j, r, b.PALETTES[tone], 0)
    foliage = snapshot(surface)
    # Average the two boundary samples of the periodic painting.
    for dim in (0, 1):
        view = foliage.swapaxes(0, dim)
        view[:SS] = view[-SS:] = np.concatenate((view[:SS], view[-SS:])).mean(axis=0)
    return foliage


leaves = canopy()


def ground(types):
    forest, lake = (weights[np.array(types) == t].sum(axis=0) for t in (WOOD, LAKE))
    assert np.all(weights[np.array(types) == types[0]].sum(axis=0)[48:80, 48:80] > .95)
    phase = u(0, math.tau)
    fleck = (np.sin(8*y + 4*x + phase) + .63*np.sin(17*y-8*x + 2*phase)
             + .36*np.sin(26*y+14*x-phase))*fade
    ripples = (np.sin(13*y+2*x+phase)+.5*np.sin(27*y-3*x+3*phase))*fade
    d = (lake-.5)*43 + lake*(1-lake)*(3*wave+3.5*fleck)
    f = forest + forest*(1-forest)*(.22*wave+.29*fleck)
    image = np.full((N, N, 3), b.rgb("76ba78"), dtype="f")

    def layer(tint, opacity):
        color = b.rgb(tint) if isinstance(tint, str) else tint
        image[:] += np.clip(opacity, 0, 1)[..., None]*(np.asarray(color, dtype="f")-image)

    layer("d7e986", .53+.02*light+.066*fleck+.071*(fleck>.8)-.047*(fleck<-.85)+u(-.1,.1)*fade)
    layer("419977", .45*smooth(lake*3))
    layer("176354", .67*smooth(f*2.4))
    layer("153f3d", smooth((f-.32)/.55))
    layer(leaves[:, :, :3], smooth((f-.46)/.4)*leaves[:, :, 3]/255)
    layer("387953", grid*.061*(1-forest))
    layer("fffcc3", rim*.058*(1-forest))

    # Turf, sandstone, surf and turquoise shallows.
    for tint, stop in [("74b55b", -7), ("d2e886", -5.5), ("719f4e", -4),
                       ("846741", -2.5), ("ebc77d", -1), ("be995f", .8+fleck*.42),
                       ("ffe4a0", 2), ("fff4bc", 3.5), ("b3e8b6", 5)]:
        layer(tint, d-stop+.5)
    layer("78d9ba", (d-4)/6)
    layer("3dc1b5", (d-9)/10)
    layer("229fab", (d-14)/12 + np.maximum(d-15, 0)*.018*ripples)
    layer("167993", smooth((d-12)/8)*(.15+.025*ripples))
    layer("115e77", .46*forest*smooth(d/7))
    for stop, alpha in [(7.2, .86), (11.5, .65), (15, .36)]:
        layer("f5ffdd", np.clip(1.05-abs(d-stop-.5*wave), 0, 1)*alpha*
              np.clip(.62+.33*light+.35*fleck, 0, 1))
    layer("a1f5ce", smooth((d-14)/6)*.065*smooth((ripples-1.05)/.3))
    return image, f, d


def meadow(f, d):
    for _ in range(6):
        px, py = rng.randrange(4, 56), rng.randrange(5, 60)
        if f[py, px] > .34 or d[py, px] > -9:
            continue
        b.petal(px, py, u(4, 13), u(-2, .5), u(1, 4),
                pick(["5eaa55", "f5f895", "edf694", "6cad50"]), u(.25, .52), -1)
    for _ in range(rng.randrange(1, 4)):
        px, py = rng.randrange(9, 55), rng.randrange(13, 59)
        if f[py, px] < .45 and d[py, px] < -9:
            b.tuft(px, py, u(4, 10), a=u(.52, .95), n=pick([3, 5]))


def accents(number):
    px, py = u(17, 46), u(20, 47)
    if number % 12 in (2, 5, 9):
        tone = ["fffbdf", "ffbc94", "ffdc55", "ffe486", "eae0ff"][number % 5]
        for _ in range(rng.randint(2, 4)):
            ax, ay, r = px+u(-10, 10), py+u(-7, 7), u(2, 4)
            b.tuft(ax, ay+r*1.45, 2*r, n=3)
            b.blossoms(ax, ay, r, tone)
        for _ in range(5):
            b.oval(px+u(-15, 15), py+u(-10, 10), 1, .96, tone, .85)
    elif number % 12 == 3:
        for _ in range(3):
            b.stone(px+u(-8, 8), py+u(-5, 5), u(2, 5))


def waves(d):
    for _ in range(rng.randrange(2, 6)):
        px, py = rng.randrange(12, 52), rng.randrange(6, 57)
        if d[py, px] < 9:
            continue
        r = min(u(4, 21), px-2, 62-px, d[py, px])
        b.petal(px-r, py, r*1.9, -1, u(.9, 2.6), pick(["afffdc", "d1ffde", "1e8497"]),
                u(.32, .68), u(-2, 2))
        if rng.random() < .055:
            b.glow(px, py, 10, 7, "fffcd3", .4)
            for sx, sy in [(5, 0), (0, 4)]:
                b.petal(px-sx, py-sy, 2*sx, 2*sy, 1.7, "fffde0")


def decorate(types, number, f, d):
    surface = canvas()
    core = types[0]
    pure = all(t == core for t in types)
    if GRASS in types:
        meadow(f, d)
        if pure:
            accents(number)
    if LAKE in types:
        waves(d)
        if pure and number % COLS == 8:
            b.pad(42, 18, 6, False)
            b.pad(27, 28, 9, False)
        if pure and number % COLS == 10:
            b.pad(21, 24, 8, False)
            b.pad(37, 38, 15, True)
            b.pad(15, 49, 5, False)
        if not pure:
            shore = np.argwhere((abs(d[10:55, 10:55]-1) < 1))
            if len(shore) and number % 5 in (1, 3, 4):
                py, px = map(int, pick(shore)+10)
                b.stone(px, py, u(2.3, 5.3))
                b.stone(px-5, py+2, u(1.4, 2.6))
                if number % 5 == 3 and py > 24:
                    b.oval(px, py, 12, 2, "f2ffec", .7, .85)
                    b.tuft(px, py, 17, ("257758", "58a343", "cee96d"), n=8)
                    b.arc(px, py, px+1, py-11, px+5, py-17, "6c7836", 1, 1.3)
                    b.arc(px+4, py-15, px+5, py-17, px+6, py-19, "ad5d2b", 1, 2.8)
                    b.arc(px+3, py-15, px+4, py-17, px+5, py-19, "f6c260", 1, .93)
    if WOOD in types:
        for px, py in [(13, 13), (51, 13), (51, 51), (13, 51)]:
            if f[py, px] > .48:
                b.puff(px+u(-4,4), py+u(-4,4), u(8, 16),
                       b.PALETTES[pick([0, 1, 2, 4, 5])], pick([0, 1]))
        if core == WOOD:
            pine = number % 5 == 1
            px, py = u(26, 38), u(29, 40)
            r = u(21, 29) if pure else u(18, 23)
            if pine:
                py, r = 37, 22
            b.glow(px+4, py+12, 34, 23, "124d45", .7)
            palette = pick([0, 1, 2, 2, 4, 5]) if not pure else pick([0, 1, 2, 2, 3, 4, 5])
            b.tree(px, py, r, b.PALETTES[5 if pine else palette], pine)
    return snapshot(surface)


def tile(types, number):
    rng.seed(3816+number)
    base, forest, lake = ground(types)
    art = decorate(types, number, forest[::SS, ::SS], lake[::SS, ::SS])
    alpha = art[:, :, 3]/255 * fade
    base += (art[:, :, :3]-base)*alpha[:, :, None]
    return np.rint(base.reshape(SIZE, SS, SIZE, SS, 3).mean(axis=(1, 3))).astype("uint8")


def generate():
    atlas = np.empty((12*SIZE, COLS*SIZE, 3), dtype="uint8")
    edges = {}
    patterns = list(product(range(3), repeat=5)) + [(t,)*5 for t in range(3) for _ in range(COLS)]
    for i, types in enumerate(patterns):
        core, nw, ne, se, sw = types
        if i < 243:
            assert i == core*81 + nw*27 + ne*9 + se*3 + sw
        pixels = tile(types, i)
        for key, edge in [(("h", nw, ne), pixels[0]), (("h", sw, se), pixels[-1]),
                          (("v", nw, sw), pixels[:, 0]), (("v", ne, se), pixels[:, -1])]:
            assert np.array_equal(edges.setdefault(key, edge), edge), (i, key)
        row, col = divmod(i, COLS)
        atlas[row*SIZE:(row+1)*SIZE, col*SIZE:(col+1)*SIZE] = pixels
    assert len(edges) == 18
    return Image.fromarray(atlas)


if __name__ == "__main__":
    result = generate()
    result.save(OUTPUT)
    print("324 tiles, 1296 edges verified", result.size)
