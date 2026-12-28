"""重绘《水浒群英》主菜单无字按钮。依赖 Python 3、Pillow、NumPy。

运行 python docs/agents/artist/buttons.py，输出 game/art/menu/buttons.png。
原图切片 (x, y, w, h) 为 (0, 0, 600, 144) 和 (0, 144, 600, 144)。
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw


OUTPUT = Path(__file__).resolve().parents[3] / "game/art/menu/buttons.png"
W, H = 600, 144
S = 4  # 在 2x 成品上再超采样，最后按预乘 alpha 独立缩小两行。
SIZE = W * S, H * S
Y, X = np.mgrid[:SIZE[1], :SIZE[0]].astype(np.float32) / S

# 起笔、行笔、收锋。首点后每六个数为一段三次贝塞尔曲线。
RED = [
    (22, 42), (40, 34, 42, 24, 82, 22), (170, 16, 236, 24, 332, 18),
    (399, 14, 497, 11, 568, 19), (561, 22, 557, 24, 552, 28),
    (563, 27, 571, 28, 576, 30), (563, 37, 579, 41, 568, 52),
    (561, 63, 574, 61, 567, 72), (566, 84, 578, 79, 566, 94),
    (568, 99, 577, 98, 582, 103), (553, 103, 571, 113, 535, 115),
    (553, 115, 555, 117, 560, 119), (484, 116, 438, 126, 333, 124),
    (230, 122, 104, 137, 29, 122), (41, 120, 49, 116, 36, 111),
    (20, 105, 36, 96, 26, 88), (22, 82, 32, 80, 24, 69),
    (16, 57, 33, 54, 38, 43), (34, 42, 27, 42, 22, 42),
]
GREEN = [
    (20, 32), (62, 18, 143, 16, 219, 19), (346, 23, 466, 9, 553, 20),
    (546, 24, 560, 25, 573, 26), (550, 34, 589, 38, 571, 48),
    (557, 58, 580, 60, 570, 72), (562, 80, 580, 82, 574, 88),
    (568, 96, 562, 91, 570, 104), (576, 114, 549, 111, 539, 118),
    (464, 130, 343, 122, 248, 126), (152, 130, 90, 124, 35, 125),
    (46, 118, 33, 116, 20, 115), (40, 109, 28, 105, 30, 96),
    (33, 89, 19, 89, 27, 79), (36, 69, 19, 69, 26, 53),
    (32, 43, 48, 42, 20, 32),
]


def polygon(draw, points, color):
    draw.polygon([(round(x * S), round(y * S)) for x, y in points], fill=color)


def stroke(path):
    mask = Image.new("L", SIZE)
    points = [path[0]]
    for segment in path[1:]:
        a, b = points[-1]
        c, d, e, f, g, h = segment
        for i in range(1, 41):
            t = i / 40
            u = 1 - t
            points.append((u**3*a + 3*u*u*t*c + 3*u*t*t*e + t**3*g,
                           u**3*b + 3*u*u*t*d + 3*u*t*t*f + t**3*h))
    polygon(ImageDraw.Draw(mask), points, 255)
    return mask


def noise(rng, dx, dy):
    grid = rng.standard_normal((round(H / dy), round(W / dx)), dtype=np.float32)
    return np.asarray(Image.fromarray(grid).resize(SIZE, Image.Resampling.BICUBIC))


def bristles(mask, rng, primary):
    draw = ImageDraw.Draw(mask)
    # 边沿分叉的长锋和短锋，沿笔势留出几道纸色。
    for top in (True, False):
        for left in (True, False):
            offset = (22 if primary else 19) if left else (17 if primary else 18)
            if not top:
                offset = (127 if primary else 125) if left else (119 if primary else 120)
            inward = 1 if top else -1
            end_y = 29 if top else 116
            for _ in range(15):
                start = rng.uniform(17, 105)
                length = rng.uniform(66, 230)
                y = offset + inward*rng.uniform(-5, 8)
                width = rng.uniform(0.25, 1.65)
                bend = rng.uniform(-4, 2)
                edge = []
                for t in np.linspace(0, 1, 24):
                    x = start + length*t
                    mid = y + (end_y-y)*t*t + bend*4*t*(1-t)
                    edge.append((x if left else W-x, mid, width*t**0.7))
                polygon(draw, [(x, m-w) for x,m,w in edge] +
                        [(x, m+w) for x,m,w in reversed(edge)], int(rng.integers(150, 256)))
    for left in (True, False):
        def px(x):
            return x if left else W-x

        for _ in range(35 if left else 62):
            y = rng.uniform(28, 117)
            x = rng.uniform(17 if left else 12, 40)
            x += (72-y)*0.12 if left else (y-72)*0.07
            width = rng.uniform(0.5, 3.4)
            end = rng.uniform(39, 74)
            tilt = rng.uniform(-4, 1) * (1 if left else -1)
            opacity = int(rng.integers(115, 255)) if x < 23 else 255
            polygon(draw, [(px(x), y), (px(end), y+tilt-width),
                           (px(end), y+tilt+width)], opacity)
        for _ in range(24 if left else 47):
            y = rng.uniform(23, 124)
            x = rng.uniform(9, 42)
            length = rng.uniform(10, 98 if abs(y-72) > 33 else 19)
            width = rng.uniform(0.25, 1.25)
            tilt = length * rng.uniform(-0.09, 0.025) * (1 if left else -1)
            polygon(draw, [(px(x), y-width), (px(x+length), y+tilt),
                           (px(x), y+width)], int(rng.integers(0, 120)))


def ornament(draw, x):
    # 金线菱花。中心实心小菱与外圈间露底。
    def diamond(w, h, color):
        polygon(draw, [(x-w, 72), (x, 72-h), (x+w, 72), (x, 72+h)], color)
    gold = "#f3d697"
    for side in (-1, 1):
        polygon(draw, [(x+side*27, 72), (x+side*12, 70.5),
                       (x+side*10, 72), (x+side*12, 73.5)], gold)
    diamond(14, 11, gold)
    diamond(10.6, 8.4, 0)
    diamond(6, 4.6, gold)


def button(primary):
    rng = np.random.default_rng(108 if primary else 72)
    mask = stroke(RED if primary else GREEN)
    bristles(mask, rng, primary)
    # 墨在纸纤维上洇开，纵向位移更小以保留横向笔路。
    fibre = noise(rng, 1.1, 0.62)
    drag = noise(rng, 17, 1.15)
    dx = 1.75*drag + 0.85*fibre + 2.6*noise(rng, 7, 6)
    dy = 0.84*noise(rng, 26, 13) + 0.43*noise(rng, 4, 2) + 0.18*fibre
    ix = np.clip(np.rint((X+dx)*S).astype(int), 0, SIZE[0]-1)
    iy = np.clip(np.rint((Y+dy)*S).astype(int), 0, SIZE[1]-1)
    alpha = np.asarray(mask)[iy, ix].astype(np.float32)
    edge = np.maximum(np.abs(X-300)/267, np.abs(Y+dy-72)/54)
    dry = np.clip((edge-0.72)*3.5, 0, 1)
    grain = noise(rng, 0.5, 0.5)
    alpha *= 1 - dry*np.clip((drag+0.65*fibre+0.4*grain-1.55)*0.7, 0, 1)
    # 朱砂、墨绿的浓淡变化集中在外沿，留出安静的白字区。
    base = (178, 48, 34) if primary else (26, 66, 61)
    tone = (72-Y)*0.17 + 2*noise(rng, 65, 22) + 1.6*grain
    tone += (0.23+dry)*(4*drag + 6*noise(rng, 55, 5) + 2*fibre)
    tone -= 6*dry
    rgb = np.array(base) + tone[..., None]*([1.3, 0.85, 0.56] if primary else [0.75, 1, 0.92])
    rgba = Image.fromarray(np.dstack((rgb.clip(0, 255), alpha)).astype(np.uint8))
    detail = Image.new("RGBA", SIZE)
    for x in (88, W-88):
        ornament(ImageDraw.Draw(detail), x)
    return Image.alpha_composite(rgba, detail).resize((W, H), Image.Resampling.LANCZOS)


if __name__ == "__main__":
    atlas = Image.new("RGBA", (W, 2*H))
    for row in range(2):
        atlas.paste(button(row == 0), (0, H*row))
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(OUTPUT)
