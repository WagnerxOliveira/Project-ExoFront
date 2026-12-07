#!/usr/bin/env python3
"""
TERRAVEIN: SOVEREIGNS OF 3021 — AAA Custom RTS Cursor Pipeline
Generates 10 hardware-accelerated tactical cursors (`32x32` @1x + `48x48` @1.5x)
using 4x supersampling + Lanczos downsampling, metallic chamfered bevels,
high-contrast 1.5px obsidian outlines, and TerraVein cyan/gold/emerald/crimson cores.
"""
from pathlib import Path
import math
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT_WEB = ROOT / "web" / "cursors"
OUT_ASSETS = ROOT / "assets" / "cursors"


def _new_hi(size: int = 128) -> Image.Image:
    return Image.new("RGBA", (size, size), (0, 0, 0, 0))


def _poly(draw: ImageDraw.ImageDraw, pts, fill=None, outline=None, width=1):
    draw.polygon(pts, fill=fill)
    if outline and width > 0:
        closed = list(pts) + [pts[0]]
        draw.line(closed, fill=outline, width=width, joint="curve")


def _add_outer_glow(img: Image.Image, glow_color, radius: int = 4, alpha_scale: float = 0.55) -> Image.Image:
    alpha = img.split()[3]
    glow = Image.new("RGBA", img.size, glow_color + (0,))
    g_alpha = alpha.filter(ImageFilter.GaussianBlur(radius))
    g_alpha = g_alpha.point(lambda a: 0 if a * alpha_scale < 18 else int(min(255, a * alpha_scale)))
    glow.putalpha(g_alpha)
    return Image.alpha_composite(glow, img)


def _draw_pointer(highlighted: bool = False) -> Image.Image:
    # 128x128 hi-res canvas -> hotspot (12, 12) => (3, 3) at 32x32
    base = _new_hi(128)
    d = ImageDraw.Draw(base)

    # Outer dark obsidian stroke silhouette (high contrast on grass, water, snow, dark UI)
    outer_pts = [
        (12, 10),
        (106, 56),
        (68, 66),
        (82, 104),
        (66, 112),
        (50, 74),
        (24, 98),
    ]
    _poly(d, outer_pts, fill=(4, 10, 18, 255), outline=(4, 10, 18, 255), width=12)

    # Left sunlit metallic titanium bevel
    left_face = [
        (14, 14),
        (56, 62),
        (26, 92),
    ]
    # Right cyan-steel chamfered bevel
    right_face = [
        (14, 14),
        (100, 56),
        (64, 64),
        (56, 62),
    ]
    # Stem tail
    stem_face = [
        (54, 66),
        (66, 63),
        (78, 102),
        (66, 108),
    ]

    if highlighted:
        c_left = (240, 253, 255, 255)
        c_right = (56, 229, 255, 255)
        c_stem = (14, 165, 233, 255)
        c_edge = (186, 250, 255, 255)
        core_fill = (255, 224, 82, 255)
    else:
        c_left = (226, 238, 248, 255)
        c_right = (14, 165, 210, 255)
        c_stem = (51, 85, 114, 255)
        c_edge = (103, 243, 255, 255)
        core_fill = (250, 204, 21, 255)

    d.polygon(left_face, fill=c_left)
    d.polygon(right_face, fill=c_right)
    d.polygon(stem_face, fill=c_stem)

    # Crisp luminous cyan bevel ridge
    d.line([(14, 14), (100, 56)], fill=c_edge, width=4)
    d.line([(14, 14), (26, 92)], fill=(255, 255, 255, 230), width=3)
    d.line([(14, 14), (56, 62)], fill=(8, 47, 73, 180), width=3)

    # TerraVein golden crystal core diamond
    core = [(42, 42), (56, 52), (46, 66), (32, 54)]
    _poly(d, core, fill=core_fill, outline=(255, 251, 235, 255), width=2)
    d.ellipse([41, 49, 49, 57], fill=(255, 255, 255, 245))

    return _add_outer_glow(
        base,
        (0, 229, 255) if highlighted else (0, 200, 235),
        radius=6 if highlighted else 4,
        alpha_scale=0.68 if highlighted else 0.42,
    )


def _draw_attack() -> Image.Image:
    # Hotspot center (64, 64) -> (16, 16)
    base = _new_hi(128)
    d = ImageDraw.Draw(base)
    cx, cy = 64, 64

    # Dark contrast backing ring
    d.ellipse([22, 22, 106, 106], outline=(12, 4, 8, 245), width=14)
    # Crimson tactical ring
    d.ellipse([24, 24, 104, 104], outline=(255, 61, 113, 245), width=6)
    d.ellipse([30, 30, 98, 98], outline=(251, 146, 60, 190), width=2)

    # 4 razor prongs pointing inward
    for ang_deg in (0, 90, 180, 270):
        a = math.radians(ang_deg)
        ca, sa = math.cos(a), math.sin(a)
        px, py = -sa, ca
        outer_tip = (cx + ca * 58, cy + sa * 58)
        inner_tip = (cx + ca * 20, cy + sa * 20)
        p_l = (cx + ca * 44 + px * 9, cy + sa * 44 + py * 9)
        p_r = (cx + ca * 44 - px * 9, cy + sa * 44 - py * 9)
        _poly(d, [outer_tip, p_l, inner_tip, p_r], fill=(12, 4, 8, 255), outline=(12, 4, 8, 255), width=8)
        _poly(d, [outer_tip, p_l, inner_tip, p_r], fill=(255, 61, 113, 255))
        d.line([outer_tip, inner_tip], fill=(254, 240, 138, 240), width=3)

    # Center target pip
    d.ellipse([54, 54, 74, 74], fill=(12, 4, 8, 255))
    d.ellipse([58, 58, 70, 70], fill=(254, 240, 138, 255))
    return _add_outer_glow(base, (255, 61, 113), radius=6, alpha_scale=0.65)


def _draw_move() -> Image.Image:
    # Hotspot center (64, 64) -> (16, 16)
    base = _new_hi(128)
    d = ImageDraw.Draw(base)
    cx, cy = 64, 64

    # Outer tactical beacon ring with 4 directional chevrons
    d.ellipse([26, 26, 102, 102], outline=(4, 12, 20, 240), width=14)
    d.ellipse([28, 28, 100, 100], outline=(0, 229, 255, 250), width=6)

    for ang_deg in (45, 135, 225, 315):
        a = math.radians(ang_deg)
        ca, sa = math.cos(a), math.sin(a)
        px, py = -sa, ca
        tip = (cx + ca * 22, cy + sa * 22)
        b1 = (cx + ca * 48 + px * 11, cy + sa * 48 + py * 11)
        b2 = (cx + ca * 48 - px * 11, cy + sa * 48 - py * 11)
        _poly(d, [tip, b1, b2], fill=(4, 12, 20, 255), outline=(4, 12, 20, 255), width=7)
        _poly(d, [tip, b1, b2], fill=(103, 243, 255, 255))

    # Central move waypoint diamond
    dm = [(64, 50), (78, 64), (64, 78), (50, 64)]
    _poly(d, dm, fill=(4, 12, 20, 255), outline=(4, 12, 20, 255), width=6)
    _poly(d, dm, fill=(52, 211, 153, 255))
    d.ellipse([60, 60, 68, 68], fill=(255, 255, 255, 255))
    return _add_outer_glow(base, (0, 229, 255), radius=5, alpha_scale=0.60)


def _draw_build() -> Image.Image:
    # Emerald holographic construction brackets + core diamond, hotspot (16, 16)
    base = _new_hi(128)
    d = ImageDraw.Draw(base)

    # 4 corner brackets
    corners = [
        [(20, 48), (20, 20), (48, 20)],
        [(80, 20), (108, 20), (108, 48)],
        [(108, 80), (108, 108), (80, 108)],
        [(48, 108), (20, 108), (20, 80)],
    ]
    for pts in corners:
        d.line(pts, fill=(4, 14, 10, 250), width=16, joint="curve")
    for pts in corners:
        d.line(pts, fill=(16, 185, 129, 255), width=8, joint="curve")
        d.line(pts, fill=(167, 243, 208, 235), width=3, joint="curve")

    # Center blueprint crosshair + emerald diamond
    d.line([(64, 34), (64, 94)], fill=(4, 14, 10, 220), width=8)
    d.line([(34, 64), (94, 64)], fill=(4, 14, 10, 220), width=8)
    d.line([(64, 36), (64, 92)], fill=(52, 211, 153, 255), width=4)
    d.line([(36, 64), (92, 64)], fill=(52, 211, 153, 255), width=4)

    dm = [(64, 48), (80, 64), (64, 80), (48, 64)]
    _poly(d, dm, fill=(4, 14, 10, 255), outline=(4, 14, 10, 255), width=6)
    _poly(d, dm, fill=(110, 231, 183, 255))
    d.ellipse([60, 60, 68, 68], fill=(254, 240, 138, 255))
    return _add_outer_glow(base, (16, 185, 129), radius=6, alpha_scale=0.65)


def _draw_invalid() -> Image.Image:
    # Crimson prohibited indicator, hotspot (16, 16)
    base = _new_hi(128)
    d = ImageDraw.Draw(base)

    # Soft red warning fill
    d.ellipse([22, 22, 106, 106], fill=(127, 29, 29, 120))
    # High-contrast dark outline
    d.ellipse([22, 22, 106, 106], outline=(16, 4, 8, 250), width=18)
    d.line([(36, 36), (92, 92)], fill=(16, 4, 8, 250), width=18)
    d.line([(92, 36), (36, 92)], fill=(16, 4, 8, 250), width=18)

    # Crisp crimson ring + X
    d.ellipse([22, 22, 106, 106], outline=(244, 63, 94, 255), width=9)
    d.line([(38, 38), (90, 90)], fill=(251, 113, 133, 255), width=9)
    d.line([(90, 38), (38, 90)], fill=(251, 113, 133, 255), width=9)
    d.ellipse([22, 22, 106, 106], outline=(255, 228, 230, 180), width=2)
    return _add_outer_glow(base, (244, 63, 94), radius=6, alpha_scale=0.62)


def _draw_pan(direction: str) -> Image.Image:
    # Neon cyan double-chevron edge pan arrow pointing N/S/E/W, hotspot (16, 16)
    base = _new_hi(128)
    d = ImageDraw.Draw(base)

    # Draw pointing NORTH, then rotate
    outer_arrow = [
        (64, 14),
        (106, 62),
        (82, 62),
        (82, 108),
        (46, 108),
        (46, 62),
        (22, 62),
    ]
    _poly(d, outer_arrow, fill=(4, 12, 22, 255), outline=(4, 12, 22, 255), width=12)

    # Sunlit left half & cyan right half
    left_half = [(64, 18), (64, 104), (50, 104), (50, 58), (28, 58)]
    right_half = [(64, 18), (100, 58), (78, 58), (78, 104), (64, 104)]
    d.polygon(left_half, fill=(186, 250, 255, 255))
    d.polygon(right_half, fill=(0, 229, 255, 255))
    d.line([(64, 18), (100, 58)], fill=(255, 255, 255, 230), width=3)
    d.line([(64, 18), (28, 58)], fill=(255, 255, 255, 240), width=3)

    # Golden TerraVein chevron accent inside shaft
    accent = [(64, 46), (76, 60), (64, 70), (52, 60)]
    _poly(d, accent, fill=(250, 204, 21, 255), outline=(255, 255, 255, 220), width=2)

    img = _add_outer_glow(base, (0, 229, 255), radius=5, alpha_scale=0.60)
    angle = {"n": 0, "e": -90, "s": 180, "w": 90}[direction]
    if angle != 0:
        img = img.rotate(angle, resample=Image.Resampling.BICUBIC)
    return img


def main():
    OUT_WEB.mkdir(parents=True, exist_ok=True)
    OUT_ASSETS.mkdir(parents=True, exist_ok=True)

    generators = {
        "cursor_default": lambda: _draw_pointer(False),
        "cursor_pointer": lambda: _draw_pointer(True),
        "cursor_attack": _draw_attack,
        "cursor_move": _draw_move,
        "cursor_build": _draw_build,
        "cursor_invalid": _draw_invalid,
        "cursor_pan_n": lambda: _draw_pan("n"),
        "cursor_pan_s": lambda: _draw_pan("s"),
        "cursor_pan_e": lambda: _draw_pan("e"),
        "cursor_pan_w": lambda: _draw_pan("w"),
    }

    sheet = Image.new("RGBA", (10 * 64, 80), (14, 24, 34, 255))
    sdraw = ImageDraw.Draw(sheet)

    for i, (name, fn) in enumerate(generators.items()):
        hi = fn()
        img32 = hi.resize((32, 32), Image.Resampling.LANCZOS)
        img48 = hi.resize((48, 48), Image.Resampling.LANCZOS)

        img32.save(OUT_WEB / f"{name}.png", optimize=True)
        img48.save(OUT_WEB / f"{name}_48.png", optimize=True)
        img32.save(OUT_ASSETS / f"{name}.png", optimize=True)

        # Checker tile preview on contact sheet
        bx = i * 64
        sdraw.rectangle([bx + 4, 8, bx + 60, 64], fill=(26, 48, 38, 255), outline=(56, 189, 248, 120))
        sheet.alpha_composite(img48, (bx + 8, 12))

    audit_dir = ROOT / "build" / "visual_audit"
    audit_dir.mkdir(parents=True, exist_ok=True)
    sheet.save(audit_dir / "cursors_contact_sheet.png")
    print(f"Generated {len(generators)} cursors (@1x 32x32 + @1.5x 48x48) in {OUT_WEB} & {OUT_ASSETS}")


if __name__ == "__main__":
    main()
