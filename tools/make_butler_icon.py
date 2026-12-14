#!/usr/bin/env python3
"""Generate T_Icon_ChestButler.png from the vanilla Ash Chest icon + golden aura + butler mustache."""
from __future__ import annotations

import io
import math
import struct
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

UBULK = Path(
    r"C:\Users\Buloque\.gemini\antigravity\brain\b7297cf8-f5a6-4815-9712-80c9bfe35e9f"
    r"\scratch\ash_icon\RSDragonwilds\Content\Art\UI\Icons\Furniture_Storage\T_Icon_Storage_Chest_Sml_01v1.ubulk"
)
OUT_PNG = Path(__file__).parent / "T_Icon_ChestButler.png"


def decode_bc7_256(ubulk_path: Path) -> Image.Image:
    raw = ubulk_path.read_bytes()
    w, h = 256, 256
    dds = bytearray(148)
    dds[0:4] = b"DDS "
    struct.pack_into("<I", dds, 4, 124)
    struct.pack_into("<I", dds, 8, 0x81007)
    struct.pack_into("<I", dds, 12, h)
    struct.pack_into("<I", dds, 16, w)
    struct.pack_into("<I", dds, 20, 65536)
    struct.pack_into("<I", dds, 76, 32)
    struct.pack_into("<I", dds, 80, 0x4)
    dds[84:88] = b"DX10"
    struct.pack_into("<I", dds, 108, 0x1000)
    struct.pack_into("<IIIII", dds, 128, 98, 3, 0, 1, 0)
    img = Image.open(io.BytesIO(bytes(dds) + raw[:65536]))
    img.load()
    return img.convert("RGBA")


def build_golden_aura(chest: Image.Image) -> Image.Image:
    alpha = chest.getchannel("A")
    outer = alpha.filter(ImageFilter.GaussianBlur(radius=14))
    rim = alpha.filter(ImageFilter.GaussianBlur(radius=4))

    w, h = chest.size
    aura = Image.new("RGBA", (w, h), (0, 0, 0, 0))

    outer_layer = Image.new("RGBA", (w, h), (255, 196, 56, 0))
    outer_a = outer.point(lambda a: min(255, int(a * 1.45)))
    outer_layer.putalpha(outer_a)

    rim_layer = Image.new("RGBA", (w, h), (255, 232, 130, 0))
    rim_a = rim.point(lambda a: min(255, int(a * 1.3)))
    rim_layer.putalpha(rim_a)

    aura = Image.alpha_composite(aura, outer_layer)
    aura = Image.alpha_composite(aura, rim_layer)
    return aura


def draw_mustache(base: Image.Image) -> Image.Image:
    bbox = base.getbbox() or (40, 40, 216, 216)
    bx0, by0, bx1, by1 = bbox
    # Center on the chest's front panel (slightly left of center due to isometric angle)
    cx = bx0 + (bx1 - bx0) * 0.43
    cy = by0 + (by1 - by0) * 0.53
    span = (bx1 - bx0) * 0.21

    scale = 2
    hi = Image.new("RGBA", (base.width * scale, base.height * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(hi)

    def wing_poly(sign: float) -> list[tuple[float, float]]:
        pts_top = []
        pts_bot = []
        steps = 24
        for i in range(steps + 1):
            t = i / steps
            x = cx + sign * (t * span)
            # Classic butler mustache: arches down from center, then sweeps up into a curled tip
            y_mid = cy + math.sin(t * math.pi * 0.92) * (span * 0.16) - (t ** 3.2) * (span * 0.24)
            half_thick = span * (0.14 * (1.0 - 0.80 * t) + 0.03 * math.sin(t * math.pi))
            pts_top.append((x * scale, (y_mid - half_thick) * scale))
            pts_bot.append((x * scale, (y_mid + half_thick) * scale))
        return pts_top + list(reversed(pts_bot))

    for sign in (-1.0, 1.0):
        poly = wing_poly(sign)
        draw.polygon(poly, fill=(38, 24, 16, 248), outline=(245, 200, 88, 255), width=2 * scale)
        tip_x = (cx + sign * span) * scale
        tip_y = (cy - span * 0.20) * scale
        r = 2.4 * scale
        draw.ellipse(
            (tip_x - r, tip_y - r, tip_x + r, tip_y + r),
            fill=(38, 24, 16, 248),
            outline=(245, 200, 88, 255),
            width=2 * scale,
        )

    mustache = hi.resize(base.size, Image.Resampling.LANCZOS)
    return Image.alpha_composite(base, mustache)


def main() -> None:
    chest = decode_bc7_256(UBULK)
    aura = build_golden_aura(chest)
    final = Image.alpha_composite(aura, chest)
    final.save(OUT_PNG, "PNG")
    print(f"Saved {OUT_PNG} ({final.size[0]}x{final.size[1]})")


if __name__ == "__main__":
    main()
