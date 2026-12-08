"""Generates a seamless 512x512 natural wind-rippled ochre sand & soil PBR tile
for TERRAVEIN: SOVEREIGNS OF 3021 (v5.7.0+34) using pure Python + Pillow."""
import math
import random
from pathlib import Path
from PIL import Image


def make_grid(fx: int, fy: int, seed: int) -> list[list[float]]:
    rng = random.Random(seed)
    return [[rng.random() for _ in range(fx)] for _ in range(fy)]


def sample_periodic(grid: list[list[float]], u: float, v: float) -> float:
    fy = len(grid)
    fx = len(grid[0])
    x = (u % 1.0) * fx
    y = (v % 1.0) * fy
    xi = int(x)
    yi = int(y)
    xf = x - xi
    yf = y - yi
    xf = xf * xf * (3.0 - 2.0 * xf)
    yf = yf * yf * (3.0 - 2.0 * yf)
    x0 = xi % fx
    x1 = (xi + 1) % fx
    y0 = yi % fy
    y1 = (yi + 1) % fy
    c00 = grid[y0][x0]
    c10 = grid[y0][x1]
    c01 = grid[y1][x0]
    c11 = grid[y1][x1]
    top = c00 + (c10 - c00) * xf
    bot = c01 + (c11 - c01) * xf
    return top + (bot - top) * yf


def main() -> None:
    size = 256  # Crisp tile upscaled/baked smoothly with ImageShader (fast pure-Python!)
    g_wx = make_grid(6, 6, 5701)
    g_wy = make_grid(6, 6, 5703)
    g_macro = make_grid(4, 4, 5710)
    g_mid = make_grid(14, 14, 5711)
    g_fine = make_grid(36, 36, 5712)
    g_peb = make_grid(48, 48, 5730)

    rng = random.Random(5720)
    heights = [[0.0] * size for _ in range(size)]
    two_pi = 2.0 * math.pi

    for y in range(size):
        v = y / size
        row = heights[y]
        for x in range(size):
            u = x / size
            wx = sample_periodic(g_wx, u, v) * 0.13
            wy = sample_periodic(g_wy, u, v) * 0.13
            # Organic diagonal wind-sculpted sand ripples matching natural reference
            phase = two_pi * (12.0 * (u + wx) + 2.0 * (v + wy))
            rip = 0.5 + 0.5 * math.sin(phase)
            h = (
                0.36 * (rip * rip * (1.2 - 0.2 * rip))
                + 0.24 * sample_periodic(g_macro, u, v)
                + 0.22 * sample_periodic(g_mid, u, v)
                + 0.14 * sample_periodic(g_fine, u, v)
                + rng.uniform(-0.045, 0.045)
            )
            row[x] = 0.0 if h < 0.0 else (1.0 if h > 1.0 else h)

    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        ym = (y - 1) % size
        yp = (y + 1) % size
        v = y / size
        for x in range(size):
            xm = (x - 1) % size
            xp = (x + 1) % size
            u = x / size
            h = heights[y][x]
            dx = heights[y][xp] - heights[y][xm]
            dy = heights[yp][x] - heights[ym][x]
            shade = 0.94 + (-dx * 1.9 - dy * 1.6)
            if shade < 0.62:
                shade = 0.62
            elif shade > 1.24:
                shade = 1.24

            t = max(0.0, min(1.0, h * 1.12 - 0.04))
            if t < 0.5:
                k = t * 2.0
                r = 122.0 + (178.0 - 122.0) * k
                g = 89.0 + (136.0 - 89.0) * k
                b = 52.0 + (85.0 - 52.0) * k
            else:
                k = (t - 0.5) * 2.0
                r = 178.0 + (220.0 - 178.0) * k
                g = 136.0 + (180.0 - 136.0) * k
                b = 85.0 + (124.0 - 85.0) * k

            r *= shade
            g *= shade
            b *= shade

            peb = sample_periodic(g_peb, u, v)
            if peb > 0.885:
                r = r * 0.72 + 28.0
                g = g * 0.72 + 22.0
                b = b * 0.72 + 15.0
            elif peb < 0.065 and h > 0.55:
                r += 18.0
                g += 15.0
                b += 10.0

            px[x, y] = (
                int(max(0, min(255, r))),
                int(max(0, min(255, g))),
                int(max(0, min(255, b))),
            )

    img = img.resize((512, 512), Image.Resampling.BICUBIC)
    out_path = Path(r"d:\Exo_game\assets\biomes\ground_dirt_road_pbr.png")
    img.save(out_path, optimize=True)
    print(f"Saved seamless natural rippled sand PBR texture -> {out_path} ({img.size})")


if __name__ == "__main__":
    main()
