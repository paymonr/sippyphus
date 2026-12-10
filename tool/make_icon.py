"""Generates Sippyphus launcher icons: a water drop on an uphill slope.

Run: python3 tool/make_icon.py  (needs Pillow). Writes Android mipmaps,
adaptive-icon foreground layers, and assets/icon/icon.png (1024 px master).
"""
import math
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "android/app/src/main/res")
BG = (21, 101, 192)        # deep blue
HILL = (144, 202, 249)     # light blue slope
DROP = (255, 255, 255)
SS = 4                     # supersampling factor


def draw_art(size, scale=1.0, background=True):
    """Art in a size x size canvas; `scale` shrinks it toward the centre."""
    S = size * SS
    img = Image.new("RGBA", (S, S), BG + (255,) if background else (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def p(x, y):  # unit coords (0..1) -> pixels, scaled about the centre
        return ((0.5 + (x - 0.5) * scale) * S, (0.5 + (y - 0.5) * scale) * S)

    # Slope rising left->right, filled below.
    d.polygon([p(-0.2, 0.92), p(1.2, 0.42), p(1.2, 1.3), p(-0.2, 1.3)], fill=HILL)
    # Drop resting tangent on the slope, tip trailing downhill (it's being
    # pushed uphill, forever).
    cx, r = 0.47, 0.16
    ax, ay, vx, vy = -0.2, 0.92, 1.4, -0.5          # slope line
    nx, ny = 0.5 / math.hypot(vx, vy), 1.4 / math.hypot(vx, vy)
    cy = ay + (-r * 1.0 - (cx - ax) * nx) / ny + 0.004
    theta = math.radians(-22)
    length = 1.85 * r
    tip = (cx + length * math.sin(theta), cy - length * math.cos(theta))
    dx, dy = tip[0] - cx, tip[1] - cy
    dist = math.hypot(dx, dy)
    base = math.atan2(dy, dx)
    off = math.acos(r / dist)
    t1 = (cx + r * math.cos(base + off), cy + r * math.sin(base + off))
    t2 = (cx + r * math.cos(base - off), cy + r * math.sin(base - off))
    d.polygon([p(*tip), p(*t1), p(*t2)], fill=DROP)
    x0, y0 = p(cx - r, cy - r)
    x1, y1 = p(cx + r, cy + r)
    d.ellipse([x0, y0, x1, y1], fill=DROP)
    return img.resize((size, size), Image.LANCZOS)


def rounded(img, radius_frac=0.22):
    S = img.size[0] * SS
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, S - 1, S - 1], radius=int(S * radius_frac), fill=255)
    mask = mask.resize(img.size, Image.LANCZOS)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def main():
    os.makedirs(os.path.join(ROOT, "assets/icon"), exist_ok=True)
    draw_art(1024).save(os.path.join(ROOT, "assets/icon/icon.png"))
    densities = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
    for name, f in densities.items():
        folder = os.path.join(RES, f"mipmap-{name}")
        os.makedirs(folder, exist_ok=True)
        rounded(draw_art(int(48 * f))).save(os.path.join(folder, "ic_launcher.png"))
        # Adaptive foreground: 108dp canvas, art kept inside the 66dp safe zone.
        draw_art(int(108 * f), scale=72 / 108, background=False).save(
            os.path.join(folder, "ic_launcher_foreground.png"))
    anydpi = os.path.join(RES, "mipmap-anydpi-v26")
    os.makedirs(anydpi, exist_ok=True)
    with open(os.path.join(anydpi, "ic_launcher.xml"), "w") as fh:
        fh.write('<?xml version="1.0" encoding="utf-8"?>\n'
                 '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
                 '    <background android:drawable="@color/ic_launcher_background"/>\n'
                 '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
                 '    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>\n'
                 '</adaptive-icon>\n')
    with open(os.path.join(RES, "values/ic_launcher_background.xml"), "w") as fh:
        fh.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
                 '    <color name="ic_launcher_background">#%02X%02X%02X</color>\n</resources>\n' % BG)


if __name__ == "__main__":
    main()
