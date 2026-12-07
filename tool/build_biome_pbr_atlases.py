#!/usr/bin/env python3
"""
TERRAVEIN: SOVEREIGNS OF 3021 — AAA Intro, Biome PBR & Botanical HD Atlas Pipeline
- Toroidal seamless post-processing for 512x512 PBR terrain & riverbed textures
- Chroma-key alpha matting + magenta de-spill for 4 HD isometric trees, 8 grass tufts, 8 ground decals
- Luminance-aware clean alpha extraction for the Primordial Crystal HD
- Lightweight web-optimized PNG compression (keeps total assets compact for fast WASM boot)
"""
from pathlib import Path
import glob
import math
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
BRAIN = Path(r"C:\Users\Wagner Oliveira\.gemini\antigravity\brain\6ea97165-cabf-40c3-ad63-5f66c41b9a65")
OUT_INTRO = ROOT / "assets" / "intro"
OUT_BIOMES = ROOT / "assets" / "biomes"
AUDIT_DIR = ROOT / "build" / "visual_audit"


def _find_raw(prefix: str) -> Path:
    matches = sorted(BRAIN.glob(f"{prefix}_*.jpg")) + sorted(BRAIN.glob(f"{prefix}_*.png"))
    if not matches:
        raise FileNotFoundError(f"Raw asset not found for prefix: {prefix}")
    return matches[-1]


def _make_toroidal_seamless(img: Image.Image, size: int = 512, blend_frac: float = 0.16) -> Image.Image:
    """Guarantees 100% seamless horizontal and vertical wrapping via offset-center diamond blend."""
    img = img.convert("RGB").resize((size, size), Image.Resampling.LANCZOS)
    # Shift by half-tile so original seams move to center, then blend with original using smooth radial/diamond mask
    half = size // 2
    shifted = Image.new("RGB", (size, size))
    shifted.paste(img.crop((0, 0, half, half)), (half, half))
    shifted.paste(img.crop((half, 0, size, half)), (0, half))
    shifted.paste(img.crop((0, half, half, size)), (half, 0))
    shifted.paste(img.crop((half, half, size, size)), (0, 0))

    # Create smooth border mask: 0 at edges (uses shifted -> seamless!), 255 in center (uses original)
    mask = Image.new("L", (size, size), 255)
    m_px = mask.load()
    margin = max(8, int(size * blend_frac))
    for y in range(size):
        dy = min(y, size - 1 - y)
        wy = min(1.0, dy / margin)
        wy = wy * wy * (3.0 - 2.0 * wy)
        for x in range(size):
            dx = min(x, size - 1 - x)
            wx = min(1.0, dx / margin)
            wx = wx * wx * (3.0 - 2.0 * wx)
            m_px[x, y] = int(255 * wx * wy)

    return Image.composite(img, shifted, mask)


def _make_horizontal_seamless(img: Image.Image, w: int, h: int, blend_px: int = 36) -> Image.Image:
    """Makes equirectangular world map horizontally seamless across longitude 180/-180."""
    img = img.convert("RGB").resize((w, h), Image.Resampling.LANCZOS)
    half = w // 2
    shifted = Image.new("RGB", (w, h))
    shifted.paste(img.crop((0, 0, half, h)), (half, 0))
    shifted.paste(img.crop((half, 0, w, h)), (0, 0))

    mask = Image.new("L", (w, h), 255)
    m_px = mask.load()
    for x in range(w):
        dx = min(x, w - 1 - x)
        wx = min(1.0, dx / blend_px)
        wx = wx * wx * (3.0 - 2.0 * wx)
        val = int(255 * wx)
        for y in range(h):
            m_px[x, y] = val
    return Image.composite(img, shifted, mask)


def _chroma_key_magenta(img: Image.Image, despill: bool = True) -> Image.Image:
    """
    High-precision magenta (#FF00FF) chroma-key alpha matting + green-channel-preserving de-spill.
    Works cleanly on foliage, dark wood, boulders, and glowing cyan/gold crystals.
    """
    rgba = img.convert("RGBA")
    w, h = rgba.size
    src = rgba.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dst = out.load()

    for y in range(h):
        for x in range(w):
            r, g, b, _ = src[x, y]
            # Magenta score: high R and B, low G
            rb_min = r if r < b else b
            mag_excess = rb_min - g
            rb_diff = abs(r - b)

            # Pure background detection + smooth semi-transparent fringe transition
            if mag_excess > 72 and rb_diff < 95 and rb_min > 120:
                a = 0
            elif mag_excess > 22 and rb_diff < 115 and rb_min > 75:
                t = (mag_excess - 22.0) / 50.0
                if t > 1.0:
                    t = 1.0
                a = int(255.0 * (1.0 - t) ** 1.35)
            else:
                a = 255

            if a == 0:
                dst[x, y] = (0, 0, 0, 0)
            else:
                nr, ng, nb = r, g, b
                if despill and mag_excess > 8:
                    # Suppress magenta spill without dulling true warm/cyan highlights
                    spill = min(mag_excess, int(rb_min * 0.65))
                    if a < 255:
                        # On semi-transparent fringe pixels, strongly remove magenta halo
                        cap = min(g + 16, 255)
                        nr = min(r, cap) if r > g + 16 else r
                        nb = min(b, cap) if b > g + 16 else b
                    else:
                        # Subtle interior edge de-spill only when both R and B exceed G
                        if r > g + 20 and b > g + 20 and rb_diff < 70:
                            nr = max(g, r - int(spill * 0.55))
                            nb = max(g, b - int(spill * 0.55))
                dst[x, y] = (nr, ng, nb, a)

    # Clean isolated 1px border speckles by zeroing border frame
    for x in range(w):
        dst[x, 0] = (0, 0, 0, 0)
        dst[x, h - 1] = (0, 0, 0, 0)
    for y in range(h):
        dst[0, y] = (0, 0, 0, 0)
        dst[w - 1, y] = (0, 0, 0, 0)
    return out


def _key_black_crystal(img: Image.Image) -> Image.Image:
    """Cleanly extracts luminous crystal from pure #000000 black background."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    src = rgba.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dst = out.load()

    for y in range(h):
        for x in range(w):
            r, g, b, _ = src[x, y]
            mx = max(r, g, b)
            lum = 0.299 * r + 0.587 * g + 0.114 * b
            if mx < 16:
                dst[x, y] = (0, 0, 0, 0)
            elif mx < 64:
                t = (mx - 16.0) / 48.0
                a = int(255.0 * (t ** 1.15))
                # Un-premultiply slightly so crystal edges sparkle instead of turning grey
                boost = 1.0 / max(0.32, t)
                dst[x, y] = (
                    min(255, int(r * boost)),
                    min(255, int(g * boost)),
                    min(255, int(b * boost)),
                    a,
                )
            else:
                # Inside crystal silhouette: solid opaque even in dark refractive facets
                a = 255 if lum >= 42 else int(min(255, 175 + lum * 2.0))
                dst[x, y] = (r, g, b, a)
    return out


def _trim_and_place(
    sprite: Image.Image,
    cell_w: int,
    cell_h: int,
    margin_x: int = 8,
    margin_top: int = 8,
    margin_bottom: int = 10,
    align_bottom: bool = True,
) -> Image.Image:
    bbox = sprite.getbbox()
    cell = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
    if bbox is None:
        return cell
    cropped = sprite.crop(bbox)
    cw, ch = cropped.size
    avail_w = cell_w - margin_x * 2
    avail_h = cell_h - margin_top - margin_bottom
    scale = min(avail_w / max(1, cw), avail_h / max(1, ch))
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    px = (cell_w - nw) // 2
    py = (cell_h - margin_bottom - nh) if align_bottom else (margin_top + (avail_h - nh) // 2)
    cell.alpha_composite(resized, (px, py))
    return cell


def _save_compact_rgb(img: Image.Image, path: Path, colors: int = 256, max_bytes: int = 260_000, dither=Image.Dither.NONE):
    img.save(path, format="PNG", optimize=True, compress_level=9)
    if path.stat().st_size > max_bytes:
        q = img.quantize(colors=colors, method=Image.Quantize.FASTOCTREE, dither=dither)
        q.save(path, format="PNG", optimize=True, compress_level=9)


def _save_compact_rgba(img: Image.Image, path: Path, max_bytes: int = 260_000):
    img.save(path, format="PNG", optimize=True, compress_level=9)
    if path.stat().st_size > max_bytes:
        q = img.quantize(colors=256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
        q.save(path, format="PNG", optimize=True, compress_level=9)


def _make_checkerboard(w: int, h: int, tile: int = 16) -> Image.Image:
    bg = Image.new("RGBA", (w, h), (24, 34, 42, 255))
    d = ImageDraw.Draw(bg)
    for y in range(0, h, tile):
        for x in range(0, w, tile):
            if ((x // tile) + (y // tile)) % 2 == 0:
                d.rectangle([x, y, x + tile - 1, y + tile - 1], fill=(38, 52, 62, 255))
    return bg


def main():
    OUT_INTRO.mkdir(parents=True, exist_ok=True)
    OUT_BIOMES.mkdir(parents=True, exist_ok=True)
    AUDIT_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Intro HD Assets (< 600 KB total target!)
    print("Building Intro HD assets...")
    earth = _make_horizontal_seamless(Image.open(_find_raw("raw_earth_3021_equirect")), 1024, 512, blend_px=40)
    _save_compact_rgb(earth, OUT_INTRO / "earth_3021_equirect.png", colors=192, max_bytes=220_000)

    nebula = Image.open(_find_raw("raw_nebula_deep_space")).convert("RGB").resize((1024, 576), Image.Resampling.LANCZOS)
    _save_compact_rgb(nebula, OUT_INTRO / "nebula_deep_space.png", colors=64, max_bytes=160_000)

    crystal_raw = Image.open(_find_raw("raw_primordial_crystal_hd"))
    crystal_rgba = _key_black_crystal(crystal_raw)
    crystal_512 = _trim_and_place(crystal_rgba, 512, 512, margin_x=22, margin_top=22, margin_bottom=22, align_bottom=False)
    _save_compact_rgba(crystal_512, OUT_INTRO / "primordial_crystal_hd.png", max_bytes=120_000)

    intro_total = sum((OUT_INTRO / f).stat().st_size for f in [
        "earth_3021_equirect.png", "nebula_deep_space.png", "primordial_crystal_hd.png"
    ])
    print(f"  Intro assets total: {intro_total / 1024:.1f} KB")

    # 2. Seamless 512x512 PBR Biome & Riverbed Textures
    print("Building Seamless PBR Biome textures...")
    seamless_map = {
        "ground_meadow_pbr.png": "raw_ground_meadow_pbr",
        "ground_dirt_road_pbr.png": "raw_ground_dirt_road_pbr",
        "ground_basalt_citadel_pbr.png": "raw_ground_basalt_citadel_pbr",
        "ground_shore_rock_pbr.png": "raw_ground_shore_rock_pbr",
        "water_bed_seamless.png": "raw_water_bed_seamless",
    }
    pbr_preview = Image.new("RGB", (512 * 5, 512))
    for i, (out_name, raw_prefix) in enumerate(seamless_map.items()):
        tex = _make_toroidal_seamless(Image.open(_find_raw(raw_prefix)), size=512, blend_frac=0.18)
        _save_compact_rgb(tex, OUT_BIOMES / out_name, colors=256)
        pbr_preview.paste(tex, (i * 512, 0))
        print(f"  {out_name}: {(OUT_BIOMES / out_name).stat().st_size / 1024:.1f} KB")
    pbr_preview.resize((1280, 256), Image.Resampling.LANCZOS).save(AUDIT_DIR / "pbr_biomes_strip.png")

    # 3. 4-Species Botanical Trees HD Atlas (1024x256 RGBA: 4 x 256x256 cells)
    print("Building Trees 3021 HD Atlas...")
    tree_atlas = Image.new("RGBA", (1024, 256), (0, 0, 0, 0))
    tree_prefixes = [
        "raw_tree_1_oak",
        "raw_tree_2_pine",
        "raw_tree_3_canopy",
        "raw_tree_4_damaged",
    ]
    for i, pref in enumerate(tree_prefixes):
        matted = _chroma_key_magenta(Image.open(_find_raw(pref)))
        cell = _trim_and_place(matted, 256, 256, margin_x=10, margin_top=10, margin_bottom=10, align_bottom=True)
        tree_atlas.alpha_composite(cell, (i * 256, 0))
    _save_compact_rgba(tree_atlas, OUT_BIOMES / "trees_3021_hd_atlas.png", max_bytes=280_000)
    print(f"  trees_3021_hd_atlas.png: {(OUT_BIOMES / 'trees_3021_hd_atlas.png').stat().st_size / 1024:.1f} KB")

    # 4. 8-Variation Grass Tufts HD Atlas (512x256 RGBA: 4x2 grid of 128x128 cells)
    print("Building Grass Tufts HD Atlas...")
    grass_sheet = Image.open(_find_raw("raw_grass_tufts_sheet"))
    gw, gh = grass_sheet.size
    grass_atlas = Image.new("RGBA", (512, 256), (0, 0, 0, 0))
    for row in range(2):
        for col in range(4):
            sub = grass_sheet.crop((
                int(col * gw / 4),
                int(row * gh / 2),
                int((col + 1) * gw / 4),
                int((row + 1) * gh / 2),
            ))
            matted = _chroma_key_magenta(sub)
            cell = _trim_and_place(matted, 128, 128, margin_x=6, margin_top=8, margin_bottom=8, align_bottom=True)
            grass_atlas.alpha_composite(cell, (col * 128, row * 128))
    _save_compact_rgba(grass_atlas, OUT_BIOMES / "grass_tufts_hd_atlas.png", max_bytes=200_000)
    print(f"  grass_tufts_hd_atlas.png: {(OUT_BIOMES / 'grass_tufts_hd_atlas.png').stat().st_size / 1024:.1f} KB")

    # 5. 8-Variation Ground Details Atlas (512x256 RGBA: 4x2 grid of 128x128 cells)
    print("Building Ground Details HD Atlas...")
    det_sheet = Image.open(_find_raw("raw_ground_details_sheet"))
    dw, dh = det_sheet.size
    det_atlas = Image.new("RGBA", (512, 256), (0, 0, 0, 0))
    for row in range(2):
        for col in range(4):
            sub = det_sheet.crop((
                int(col * dw / 4),
                int(row * dh / 2),
                int((col + 1) * dw / 4),
                int((row + 1) * dh / 2),
            ))
            matted = _chroma_key_magenta(sub)
            cell = _trim_and_place(matted, 128, 128, margin_x=6, margin_top=6, margin_bottom=6, align_bottom=False)
            det_atlas.alpha_composite(cell, (col * 128, row * 128))
    _save_compact_rgba(det_atlas, OUT_BIOMES / "ground_details_atlas.png", max_bytes=220_000)
    print(f"  ground_details_atlas.png: {(OUT_BIOMES / 'ground_details_atlas.png').stat().st_size / 1024:.1f} KB")

    # 6. Visual Alpha Audit Contact Sheets (Checkerboard background)
    tree_audit = _make_checkerboard(1024, 256)
    tree_audit.alpha_composite(tree_atlas)
    tree_audit.save(AUDIT_DIR / "trees_alpha_audit.png")

    grass_audit = _make_checkerboard(512, 256)
    grass_audit.alpha_composite(grass_atlas)
    grass_audit.save(AUDIT_DIR / "grass_alpha_audit.png")

    det_audit = _make_checkerboard(512, 256)
    det_audit.alpha_composite(det_atlas)
    det_audit.save(AUDIT_DIR / "ground_details_alpha_audit.png")

    crys_audit = _make_checkerboard(512, 512)
    crys_audit.alpha_composite(crystal_512)
    crys_audit.save(AUDIT_DIR / "crystal_alpha_audit.png")

    print("All Intro, Biome PBR, Grass & Botanical HD atlases built successfully!")


if __name__ == "__main__":
    main()
