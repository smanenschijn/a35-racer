#!/usr/bin/env python3
"""Draws the shared texture pictures of the game (needs numpy and Pillow):  python3 tools/textures/gen_textures.py

  noise.png   512, tileable: R soft clouds, G puffy billows, B a net of cells (cracks, ripples), A fine grain
  leaves.png  2x2 foliage cards, grey = shade: broad leaves | airy birch / needles | willow shoots
  verge.png   4x1 plants for the roadside, in colour: grass | seed heads | reeds | wild flowers
  spray.png   2x2 soft smoke / spray puffs, lit from above (grey = light)
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../godot/assets/textures')
RNG = np.random.default_rng(35)
random.seed(35)


def norm(a):
    return (a - a.min()) / (a.max() - a.min())


def perlin(n, cells):
    """Tileable gradient noise, n x n, `cells` periods."""
    ang = RNG.random((cells, cells)) * 2 * np.pi
    gx, gy = np.cos(ang), np.sin(ang)
    p = np.arange(n) * cells / n
    x, y = np.meshgrid(p, p)
    xi, yi = x.astype(int), y.astype(int)
    xf, yf = x - xi, y - yi
    fade = lambda t: t * t * t * (t * (t * 6 - 15) + 10)  # noqa: E731
    u, v = fade(xf), fade(yf)

    def g(ix, iy, dx, dy):
        return gx[iy % cells, ix % cells] * dx + gy[iy % cells, ix % cells] * dy
    a = g(xi, yi, xf, yf) * (1 - u) + g(xi + 1, yi, xf - 1, yf) * u
    b = g(xi, yi + 1, xf, yf - 1) * (1 - u) + g(xi + 1, yi + 1, xf - 1, yf - 1) * u
    return a * (1 - v) + b * v


def fbm(n, cells, octaves, gain=0.5):
    return sum(perlin(n, cells * 2 ** o) * gain ** o for o in range(octaves))


def worley(n, cells):
    """Tileable: distance to the nearest and second nearest point, in cells."""
    pts = [((i + RNG.random()), (j + RNG.random())) for i in range(cells) for j in range(cells)]
    p = np.arange(n) * cells / n
    x, y = np.meshgrid(p, p)
    d1, d2 = np.full((n, n), 9.0), np.full((n, n), 9.0)
    for px, py in pts:
        dx = np.abs(x - px)
        dy = np.abs(y - py)
        d = np.hypot(np.minimum(dx, cells - dx), np.minimum(dy, cells - dy))
        d2 = np.where(d < d1, d1, np.minimum(d2, d))
        d1 = np.minimum(d1, d)
    return d1, d2


def noise():
    n = 512
    soft = norm(fbm(n, 4, 6))
    puffs = sum((1 - np.clip(worley(n, c)[0], 0, 1)) * w for c, w in ((5, 0.5), (10, 0.27), (20, 0.15), (40, 0.08)))
    puffs = norm(puffs * 0.75 + norm(fbm(n, 4, 5)) * 0.45)
    d1, d2 = worley(n, 9)
    net = 1 - np.clip((d2 - d1) * 6, 0, 1)
    grain = norm(fbm(n, 64, 2) + RNG.normal(0, 0.12, (n, n)))
    img = np.stack([soft, puffs, net, grain], -1)
    Image.fromarray((img * 255).astype(np.uint8), 'RGBA').save(f'{OUT}/noise.png')


SS = 4   # supersampling


def leaf(d, x, y, a, ln, w, shade):
    """One pointed leaf from (x, y) in direction a."""
    pts_l, pts_r = [], []
    ca, sa = math.cos(a), math.sin(a)
    for k in range(7):
        t = k / 6
        half = w * math.sin(math.pi * min(1, t * 0.92 + 0.08)) ** 0.8
        px, py = x + ca * ln * t, y + sa * ln * t
        pts_l.append((px - sa * half, py + ca * half))
        pts_r.append((px + sa * half, py - ca * half))
    s = int(shade)
    d.polygon(pts_l + pts_r[::-1], fill=(s, s, s, 255))
    s2 = int(min(255, shade * 1.18))
    d.polygon(pts_l + [(x + ca * ln, y + sa * ln), (x, y)], fill=(s2, s2, s2, 255))


def card(draw):
    n = 256 * SS
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    draw(ImageDraw.Draw(im), n)
    return im


def broad(d, n, count=330, size=0.085, reach=0.43):
    for i in range(count):
        k = i / count                    # deep and dark first, bright on top
        r = reach * math.sqrt(random.random()) * (1.0 - 0.25 * k)
        a = random.random() * math.tau
        x, y = n / 2 + math.cos(a) * r * n, n / 2 + math.sin(a) * r * n
        leaf(d, x, y, a + random.uniform(-1.1, 1.1), n * size * random.uniform(0.7, 1.2), n * size * 0.3,
             95 + 125 * k + random.uniform(-18, 18))


def airy(d, n):
    for i in range(16):
        a = random.random() * math.tau
        x, y = n / 2, n / 2
        ln = n * random.uniform(0.25, 0.42)
        ex, ey = x + math.cos(a) * ln, y + math.sin(a) * ln
        d.line([(x, y), (ex, ey)], fill=(80, 80, 80, 255), width=int(n * 0.006))
        for k in range(13):
            t = random.uniform(0.15, 1.0)
            leaf(d, x + (ex - x) * t, y + (ey - y) * t, a + random.uniform(-1.4, 1.4), n * 0.06, n * 0.021,
                 random.uniform(110, 235))


def needles(d, n):
    for i in range(26):
        a = random.random() * math.tau
        r0 = random.uniform(0, 0.16) * n
        x, y = n / 2 + math.cos(a) * r0, n / 2 + math.sin(a) * r0
        ln = n * random.uniform(0.16, 0.30)
        for k in range(34):
            t = k / 34
            px, py = x + math.cos(a) * ln * t, y + math.sin(a) * ln * t
            for s in (-1, 1):
                b = a + s * random.uniform(0.35, 0.8)
                q = n * random.uniform(0.04, 0.075)
                v = int(90 + 120 * i / 26 + random.uniform(-15, 25))
                d.line([(px, py), (px + math.cos(b) * q, py + math.sin(b) * q)], fill=(v, v, v, 255), width=int(n * 0.0065))


def willow(d, n):
    for i in range(42):
        a = -math.pi / 2 + random.uniform(-1.9, 1.9)
        x, y = n * 0.5 + random.uniform(-0.05, 0.05) * n, n * 0.55
        ln = n * random.uniform(0.25, 0.45)
        for k in range(15):
            t = k / 15
            px, py = x + math.cos(a) * ln * t, y + math.sin(a) * ln * t + n * 0.12 * t * t
            leaf(d, px, py, a + random.choice((-1, 1)) * random.uniform(0.2, 0.7), n * 0.07, n * 0.011,
                 random.uniform(110, 235))


def finish(im, size, bleed=(120, 120, 120)):
    """Down to size, with the colour bled into the transparent parts (no dark fringes)."""
    im = im.resize(size, Image.LANCZOS)
    a = np.asarray(im).astype(float)
    alpha = a[..., 3:] / 255
    rgb = a[..., :3]
    acc = np.asarray(Image.fromarray((np.concatenate([rgb * alpha, alpha * 255], -1)).astype(np.uint8), 'RGBA')
                     .filter(ImageFilter.GaussianBlur(7))).astype(float)
    fill = np.where(acc[..., 3:] > 1, acc[..., :3] / np.maximum(acc[..., 3:] / 255, 0.004), np.array(bleed))
    rgb = np.where(alpha > 0.5, rgb, np.clip(fill, 0, 255))
    return Image.fromarray(np.concatenate([rgb, a[..., 3:]], -1).astype(np.uint8), 'RGBA')


def leaves():
    at = Image.new('RGBA', (512, 512))
    for i, f in enumerate((broad, airy, needles, willow)):
        at.paste(finish(card(f), (256, 256)), ((i % 2) * 256, (i // 2) * 256))
    at.save(f'{OUT}/leaves.png')


def blade(d, x, y, h, lean, w, c0, c1):
    """A grass blade from the ground up, dark at the foot."""
    prev = None
    for k in range(13):
        t = k / 12
        px, py = x + lean * t * t, y - h * t
        hw = w * (1 - t) ** 0.7 / 2 + 0.6
        if prev:
            q = (t * 0.75 + 0.25)
            c = tuple(int(c0[i] + (c1[i] - c0[i]) * q) for i in range(3))
            d.polygon([(prev[0] - prev[2], prev[1]), (prev[0] + prev[2], prev[1]), (px + hw, py), (px - hw, py)], fill=(*c, 255))
        prev = (px, py, hw)
    return prev[0], prev[1]


def verge():
    G0, G1 = (44, 62, 22), (132, 158, 62)
    STRAW = (196, 172, 104)

    def grass(d, n):
        for i in range(120):
            x = n * (0.5 + random.gauss(0, 0.17))
            h = n * random.uniform(0.25, 0.8) * (1 - abs(x / n - 0.5) * 1.1)
            c1 = STRAW if random.random() < 0.16 else tuple(int(v * random.uniform(0.8, 1.15)) for v in G1)
            blade(d, x, n, h, n * random.uniform(-0.2, 0.2), n * 0.02, G0, c1)

    def seeds(d, n):
        for i in range(60):
            x = n * (0.5 + random.gauss(0, 0.15))
            blade(d, x, n, n * random.uniform(0.2, 0.5), n * random.uniform(-0.15, 0.15), n * 0.017, G0, G1)
        for i in range(26):
            x = n * (0.5 + random.gauss(0, 0.14))
            px, py = blade(d, x, n, n * random.uniform(0.55, 0.9), n * random.uniform(-0.16, 0.16), n * 0.009, (90, 96, 44), STRAW)
            for k in range(14):
                v = random.uniform(0.85, 1.15)
                r = n * 0.008
                cx, cy = px + random.gauss(0, n * 0.009), py + k * n * 0.009
                d.ellipse([cx - r, cy - r * 1.5, cx + r, cy + r * 1.5], fill=(int(178 * v), int(142 * v), int(84 * v), 255))

    def reeds(d, n):
        for i in range(46):
            x = n * (0.5 + random.gauss(0, 0.2))
            blade(d, x, n, n * random.uniform(0.45, 0.88), n * random.uniform(-0.14, 0.14), n * 0.018, (52, 66, 30), (150, 156, 84))
        for i in range(9):
            x = n * random.uniform(0.2, 0.8)
            px, py = blade(d, x, n, n * random.uniform(0.6, 0.86), n * random.uniform(-0.06, 0.06), n * 0.012, (70, 76, 36), (140, 130, 70))
            d.rounded_rectangle([px - n * 0.014, py - n * 0.02, px + n * 0.014, py + n * 0.10], n * 0.014, fill=(92, 56, 30, 255))

    def flowers(d, n):
        for i in range(80):
            x = n * (0.5 + random.gauss(0, 0.18))
            blade(d, x, n, n * random.uniform(0.15, 0.5), n * random.uniform(-0.15, 0.15), n * 0.017, G0, G1)
        for i in range(24):
            x = n * (0.5 + random.gauss(0, 0.18))
            px, py = blade(d, x, n, n * random.uniform(0.35, 0.82), n * random.uniform(-0.12, 0.12), n * 0.008, G0, (110, 140, 60))
            r = n * random.uniform(0.022, 0.034)
            kind = i % 4
            if kind == 0:     # oxeye daisy
                for k in range(9):
                    a = k / 9 * math.tau
                    d.ellipse([px + math.cos(a) * r - r * 0.5, py + math.sin(a) * r * 0.8 - r * 0.5, px + math.cos(a) * r + r * 0.5,
                               py + math.sin(a) * r * 0.8 + r * 0.5], fill=(248, 246, 236, 255))
                d.ellipse([px - r * 0.6, py - r * 0.5, px + r * 0.6, py + r * 0.5], fill=(240, 186, 30, 255))
            else:             # poppy, cornflower, buttercup
                c = ((222, 44, 28), (80, 98, 216), (250, 208, 40))[kind - 1]
                d.ellipse([px - r, py - r, px + r, py + r], fill=(*c, 255))
                d.ellipse([px - r * 0.35, py - r * 0.35, px + r * 0.35, py + r * 0.35], fill=tuple(int(v * 0.45) for v in c) + (255,))

    at = Image.new('RGBA', (1024, 256))
    for i, f in enumerate((grass, seeds, reeds, flowers)):
        at.paste(finish(card(f), (256, 256), (90, 110, 45)), (i * 256, 0))
    at.save(f'{OUT}/verge.png')


def spray():
    n = 256
    at = Image.new('LA', (512, 512))
    yy, xx = np.mgrid[0:n, 0:n] / n - 0.5
    for i in range(4):
        dens = np.zeros((n, n))
        light = np.zeros((n, n))
        for k in range(26):
            a, r = random.random() * math.tau, 0.2 * math.sqrt(random.random())
            cx, cy, s = math.cos(a) * r, math.sin(a) * r, random.uniform(0.12, 0.25)
            q = np.clip(1 - np.hypot(xx - cx, yy - cy) / s, 0, 1)
            q = q * q * (3 - 2 * q)
            dens += q * 0.3
            light = np.maximum(light, q * (0.62 - (yy - cy) / s * 0.38 - cy * 0.5))
        nz = norm(fbm(n, 5, 5))
        edge = np.clip(1 - np.hypot(xx, yy) / 0.48, 0, 1) ** 0.6
        alpha = np.clip(dens * (0.45 + 0.85 * nz), 0, 1) * edge
        lum = np.clip(0.42 + light * 0.75 * (0.75 + 0.5 * nz), 0, 1)
        im = np.stack([lum, alpha], -1)
        at.paste(Image.fromarray((im * 255).astype(np.uint8), 'LA'), ((i % 2) * n, (i // 2) * n))
    at.save(f'{OUT}/spray.png')


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    noise()
    leaves()
    verge()
    spray()
