#!/usr/bin/env python3
"""Draws the costume trails' transparent images: a particle and a ribbon for each
outfit. White-and-shade where the game tints them, so one image works with any colour.

    python3 tools/make_trail_textures.py tools/trails

After uploading, put the ids in Trails.Textures in src/shared/Config/Trails.luau, under the file
names without ".png" (particle_rags, ribbon_rags ...). The game sets particle colours and tints ribbons.
"""
import math
import os
import struct
import sys
import zlib


def clamp(x, a=0.0, b=1.0):
    return max(a, min(b, x))


def png(path, w, h, pixel):
    rows = bytearray()
    for j in range(h):
        rows.append(0)
        for i in range(w):
            # x, y from -1 to 1, y upwards
            r, g, b, a = pixel((i + 0.5) / w * 2 - 1, 1 - (j + 0.5) / h * 2)
            rows.extend((int(r), int(g), int(b), int(clamp(a) * 255)))

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    with open(path, "wb") as out:
        out.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(rows), 9)) + chunk(b"IEND", b""))


# ---------------------------------------------------------------- shapes, as distance (negative inside)

def circle(x, y, cx, cy, r):
    return math.hypot(x - cx, y - cy) - r


def ellipse(x, y, cx, cy, rx, ry, turn=0.0):
    c, s = math.cos(turn), math.sin(turn)
    dx, dy = x - cx, y - cy
    u, v = dx * c + dy * s, -dx * s + dy * c
    return (math.hypot(u / rx, v / ry) - 1) * min(rx, ry)


def leaf(x, y, cx, cy, long, wide, turn=0.0):
    c, s = math.cos(turn), math.sin(turn)
    dx, dy = x - cx, y - cy
    u, v = dx * c + dy * s, -dx * s + dy * c
    t = v / long
    if abs(t) > 1:
        return math.hypot(u, abs(v) - long)
    return abs(u) - wide * (1 - t * t)


def star(x, y, r, pinch=0.45, stretch=1.0):
    return (abs(x / r) ** pinch + abs(y / (r * stretch)) ** pinch) ** (1 / pinch) * r - r






def fill(d, soft=0.025):
    return clamp(0.5 - d / soft)


def solid(distance, color=(255, 255, 255), glow=0.0, soft=0.025):
    def pixel(x, y):
        d = distance(x, y)
        a = fill(d, soft)
        if glow and d > 0:
            a = max(a, clamp(1 - d / glow) ** 2 * 0.55)
        return (*color, a)
    return pixel


# ---------------------------------------------------------------- the images

def noise(x, y):
    return math.sin(x * 7.3 + y * 3.1) * math.sin(y * 9.1 - x * 4.7) * 0.5 + math.sin(x * 15.7 - y * 13.3) * 0.25


def puff(x, y):
    d = min(circle(x, y, -0.3, -0.1, 0.45), circle(x, y, 0.15, 0.18, 0.55), circle(x, y, 0.45, -0.2, 0.36), circle(x, y, -0.05, -0.3, 0.4))
    a = clamp(-d / 0.35 + noise(x, y) * 0.25)
    return (255, 255, 255, a * 0.9)


def wave_ribbon(x, y, kind):
    along = (x + 1) / 2  # 0 at the newest end
    fade = clamp(1 - along) ** 0.7
    if kind == "water":
        mid = math.sin(x * 4.2) * 0.22
        body = clamp(1 - abs(y - mid) / 0.55) ** 1.2
        crest = clamp(1 - abs(y - mid - 0.34 - math.sin(x * 9) * 0.08) / 0.11)
        return (255, 255, 255, max(body * 0.65, crest) * fade)
    if kind == "dust":
        a = clamp(1 - abs(y) / 0.8) * clamp(0.6 + noise(x * 2, y * 2))
        return (255, 255, 255, a * fade * 0.7)
    if kind == "streak":
        a = sum(clamp(1 - abs(y - o - math.sin(x * 2 + o * 9) * 0.06) / (w * fade + 0.02)) for o, w in ((0.3, 0.12), (-0.05, 0.22), (-0.45, 0.09)))
        return (255, 255, 255, clamp(a) * fade)
    if kind == "stars":
        body = clamp(1 - abs(y - math.sin(x * 3) * 0.18) / 0.7) ** 1.6
        dots = max(fill(star(x - cx, y - cy, 0.13)) for cx, cy in ((-0.6, 0.35), (-0.1, -0.3), (0.45, 0.2)))
        return (255, 255, 255, max(body * 0.8, dots) * fade)
    a = sum(clamp(1 - abs(y - o - math.sin(x * 3.4 + o * 5) * 0.14) / w) for o, w in ((0.34, 0.2), (-0.3, 0.26), (0.0, 0.07)))
    return (255, 255, 255, clamp(a) * fade)


IMAGES = {
    "particle_rags": puff,
    "particle_willow": solid(lambda x, y: leaf(x, y, 0, 0, 0.85, 0.45, -0.7)),
    "particle_tidewater": solid(lambda x, y: min(circle(x, y, 0, -0.25, 0.45), leaf(x, y, 0, 0.2, 0.68, 0.3)), glow=0.2),
    "particle_emberguard": solid(lambda x, y: abs(x) / 0.45 + abs(y) / 0.85 - 1, glow=0.25),
    "particle_starfall": solid(lambda x, y: star(x, y, 0.9), glow=0.15),
    "particle_dawnfire": solid(lambda x, y: star(x, y, 0.6, 0.75, 1.5), glow=0.25),
    "ribbon_rags": lambda x, y: wave_ribbon(x, y, "dust"),
    "ribbon_willow": lambda x, y: wave_ribbon(x, y, "wind"),
    "ribbon_tidewater": lambda x, y: wave_ribbon(x, y, "water"),
    "ribbon_emberguard": lambda x, y: wave_ribbon(x, y, "streak"),
    "ribbon_starfall": lambda x, y: wave_ribbon(x, y, "stars"),
    "ribbon_dawnfire": lambda x, y: wave_ribbon(x, y, "wind"),
}


def main():
    folder = sys.argv[1]
    os.makedirs(folder, exist_ok=True)
    for name, pixel in IMAGES.items():
        png(os.path.join(folder, name + ".png"), 256 if name.startswith("ribbon") else 128, 64 if name.startswith("ribbon") else 128, pixel)
    print("drew", len(IMAGES), "images")


main()
