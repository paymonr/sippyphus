"""Renders Sippyphus launcher icons from the vector logo in assets/icon/:
a figure pushing a glass of water up a hill.

  uphill-glass.svg      the full logo (1024 viewBox); also the master PNG
  icon-background.svg   adaptive-icon background: sky and hill, full bleed
  icon-foreground.svg   adaptive-icon foreground: glass, water, ring, figure,
                        scaled to 0.86 so the foot stays inside the 66dp safe circle
  icon-monochrome.svg   themed-icon layer: glass, water and figure as one shape

Run: CHROME=/path/to/chrome-headless-shell python3 tool/make_icon.py
Needs Pillow and any headless Chrome/Chromium (it draws the SVGs exactly as a browser does).
Writes Android mipmaps, the adaptive-icon XML and assets/icon/icon.png (1024 px).
"""
import os
import subprocess
import tempfile

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
ICON = os.path.join(ROOT, "assets/icon")
RES = os.path.join(ROOT, "android/app/src/main/res")
CHROME = os.environ.get("CHROME", "chrome-headless-shell")


def render(svg, size):
    """The SVG drawn at size×size, transparent where the SVG is."""
    with tempfile.TemporaryDirectory() as d:
        page = os.path.join(d, "r.html")
        out = os.path.join(d, "r.png")
        with open(page, "w") as fh:
            fh.write('<html><body style="margin:0;background:transparent">'
                     f'<img src="file://{os.path.abspath(svg)}" width="{size}" height="{size}" style="display:block">'
                     '</body></html>')
        subprocess.run([CHROME, "--no-sandbox", "--hide-scrollbars", "--allow-file-access-from-files",
                        "--default-background-color=00000000", f"--window-size={size},{size}",
                        f"--screenshot={out}", f"file://{page}"],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return Image.open(out).convert("RGBA").copy()


def rounded(img, radius_frac=0.22):
    S = img.size[0] * 4
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, S - 1, S - 1], radius=int(S * radius_frac), fill=255)
    mask = mask.resize(img.size, Image.LANCZOS)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def main():
    svg = lambda name: os.path.join(ICON, name)
    render(svg("uphill-glass.svg"), 1024).save(os.path.join(ICON, "icon.png"))
    # Legacy icons show what an adaptive launcher would: the middle 72 of 108dp.
    big_bg = render(svg("icon-background.svg"), 1024)
    big_fg = render(svg("icon-foreground.svg"), 1024)
    legacy = Image.alpha_composite(big_bg, big_fg)
    inset = round(1024 * 18 / 108)
    legacy = legacy.crop((inset, inset, 1024 - inset, 1024 - inset))
    densities = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
    for name, f in densities.items():
        folder = os.path.join(RES, f"mipmap-{name}")
        os.makedirs(folder, exist_ok=True)
        rounded(legacy.resize((int(48 * f), int(48 * f)), Image.LANCZOS)).save(os.path.join(folder, "ic_launcher.png"))
        layer = int(108 * f)
        for part in ["foreground", "background", "monochrome"]:
            render(svg(f"icon-{part}.svg"), layer).save(os.path.join(folder, f"ic_launcher_{part}.png"))
    anydpi = os.path.join(RES, "mipmap-anydpi-v26")
    os.makedirs(anydpi, exist_ok=True)
    with open(os.path.join(anydpi, "ic_launcher.xml"), "w") as fh:
        fh.write('<?xml version="1.0" encoding="utf-8"?>\n'
                 '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
                 '    <background android:drawable="@mipmap/ic_launcher_background"/>\n'
                 '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
                 '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>\n'
                 '</adaptive-icon>\n')
    colour = os.path.join(RES, "values/ic_launcher_background.xml")
    if os.path.exists(colour):
        os.remove(colour)


if __name__ == "__main__":
    main()
