"""Draws the launcher icon, splash mark and notification icon.

Original artwork: an 8-point star (khatam) with "99 MAGAC" (Somali: "99
names"), digits in Latin as Somali writes them. No people.
Run:  python3 -I tool/icons/make_icons.py <repo root>
Needs: Pillow, Playwright + Chrome (draws the digits in the app's Cormorant font).
"""
import asyncio
import math
import pathlib
import sys

from PIL import Image, ImageDraw
from playwright.async_api import async_playwright

ROOT = pathlib.Path(sys.argv[1]).resolve()
OUT = ROOT / "assets" / "icon"
OUT.mkdir(parents=True, exist_ok=True)
DIGITS_FONT = (ROOT / "assets" / "fonts" / "CormorantGaramond-SemiBold.ttf").as_uri()

NIGHT_TOP, NIGHT = "#1E3350", "#0B1626"
GOLD, GOLD_LIGHT = "#D9B46C", "#F3E3B8"


def star_points(cx, cy, r, turn):
    """Corners of a square of 'radius' r, turned by `turn` radians."""
    return " ".join(
        f"{cx + r * math.cos(turn + math.pi / 4 + k * math.pi / 2):.2f},"
        f"{cy + r * math.sin(turn + math.pi / 4 + k * math.pi / 2):.2f}"
        for k in range(4)
    )


def mark_svg(size, color, scale, digits=True, glow=False):
    """The khatam + "99 MAGAC" mark, centred, `scale` = share of the canvas used."""
    c = size / 2
    r = size * scale / 2
    sq = []
    for turn in (0, math.pi / 4):
        sq.append(f'<polygon points="{star_points(c, c, r, turn)}"/>')
    inner = []
    for turn in (0, math.pi / 4):
        inner.append(f'<polygon points="{star_points(c, c, r * 0.80, turn)}"/>')
    big, small = r * 0.62, r * 0.165
    text = (
        f'<text x="{c}" y="{c + r * 0.10:.1f}" text-anchor="middle" '
        f'font-family="A" font-weight="600" font-size="{big:.1f}" '
        f'style="font-variant-numeric: lining-nums" fill="{color}">99</text>'
        f'<text x="{c}" y="{c + r * 0.34:.1f}" text-anchor="middle" '
        f'font-family="A" font-weight="600" font-size="{small:.1f}" '
        f'letter-spacing="{small * 0.18:.1f}" fill="{color}">MAGAC</text>'
        if digits else ""
    )
    filt = (
        '<filter id="g"><feGaussianBlur stdDeviation="%.1f"/></filter>' % (size * 0.012)
        if glow else ""
    )
    glow_layer = (
        f'<g filter="url(#g)" opacity="0.55" fill="none" stroke="{color}" '
        f'stroke-width="{size * 0.022:.1f}">{"".join(sq)}</g>' if glow else ""
    )
    return f"""
    <defs>{filt}</defs>
    {glow_layer}
    <g fill="none" stroke="{color}" stroke-linejoin="miter" stroke-width="{size * 0.018:.1f}">{''.join(sq)}</g>
    <g fill="none" stroke="{color}" stroke-opacity="0.55" stroke-width="{size * 0.006:.1f}">{''.join(inner)}</g>
    <circle cx="{c}" cy="{c}" r="{r * 0.56:.1f}" fill="none" stroke="{color}" stroke-width="{size * 0.008:.1f}"/>
    {text}"""


def lattice(size, color, opacity, cell):
    parts = []
    for y in range(int(cell / 2), size + cell, cell):
        for x in range(int(cell / 2), size + cell, cell):
            for turn in (0, math.pi / 4):
                parts.append(f'<polygon points="{star_points(x, y, cell * 0.3 * math.sqrt(2), turn)}"/>')
    return f'<g fill="none" stroke="{color}" stroke-opacity="{opacity}" stroke-width="{size / 900:.2f}">{"".join(parts)}</g>'


def page(svg_body, size, background="transparent"):
    return f"""<!DOCTYPE html><html><head><style>
    @font-face {{ font-family: A; src: url({DIGITS_FONT}); }}
    html,body {{ margin:0; background:{background}; }}
    </style></head><body>
    <svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">{svg_body}</svg>
    </body></html>"""


def night_background(size):
    return f"""<defs><radialGradient id="bg" cx="50%" cy="35%" r="75%">
      <stop offset="0" stop-color="{NIGHT_TOP}"/><stop offset="0.7" stop-color="{NIGHT}"/></radialGradient></defs>
      <rect width="{size}" height="{size}" fill="url(#bg)"/>{lattice(size, GOLD, 0.10, size // 9)}"""


async def render(jobs):
    async with async_playwright() as p:
        browser = await p.chromium.launch(
            executable_path="/usr/bin/google-chrome", args=["--allow-file-access-from-files"])
        for name, html, size, transparent in jobs:
            pg = await browser.new_page(viewport={"width": size, "height": size})
            await pg.set_content(html)
            await pg.evaluate("document.fonts.ready")
            await pg.wait_for_timeout(300)
            await pg.screenshot(path=str(OUT / name), omit_background=transparent)
            await pg.close()
        await browser.close()


S = 1024
jobs = [
    # Adaptive icon layers. flutter_launcher_icons adds a 16% inset, so the mark can use 62% here.
    ("ic_background.png", page(night_background(S), S), S, False),
    ("ic_foreground.png", page(mark_svg(S, GOLD, 0.62, glow=True), S), S, True),
    # Android 13 themed icon: one-colour shape.
    ("ic_monochrome.png", page(mark_svg(S, "#FFFFFF", 0.62), S), S, True),
    # Legacy / store icon: everything on one square.
    ("icon.png", page(night_background(S) + mark_svg(S, GOLD, 0.62, glow=True), S), S, False),
    # Splash marks (Android 12+ shows them inside a circle: keep them small).
    ("splash_light.png", page(mark_svg(S, "#A8803C", 0.55), S), S, True),
    ("splash_dark.png", page(mark_svg(S, GOLD, 0.55, glow=True), S), S, True),
]
asyncio.run(render(jobs))

# Notification icon: plain white silhouette on transparent (Android rule).
DENSITIES = {"mdpi": 24, "hdpi": 36, "xhdpi": 48, "xxhdpi": 72, "xxxhdpi": 96}
for density, px in DENSITIES.items():
    big = px * 8
    img = Image.new("LA", (big, big), (0, 0))
    d = ImageDraw.Draw(img)
    c, r = big / 2, big * 0.42 / math.sqrt(2) * math.sqrt(2)
    for turn in (0, math.pi / 4):
        pts = [(c + r * math.cos(turn + math.pi / 4 + k * math.pi / 2),
                c + r * math.sin(turn + math.pi / 4 + k * math.pi / 2)) for k in range(4)]
        d.polygon(pts, fill=(255, 255))
    hole = big * 0.17
    d.ellipse([c - hole, c - hole, c + hole, c + hole], fill=(0, 0))
    dest = ROOT / "android" / "app" / "src" / "main" / "res" / f"drawable-{density}"
    dest.mkdir(parents=True, exist_ok=True)
    img.resize((px, px), Image.LANCZOS).convert("RGBA").save(dest / "ic_stat_asmaulhusna.png")

print("ok")
