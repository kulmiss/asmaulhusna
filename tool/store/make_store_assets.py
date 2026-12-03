"""Make the Google Play graphics from the app's own golden screenshots.

Output (all in store/graphics/):
  icon-512.png            512 x 512, 32-bit PNG (Play app icon)
  feature-graphic.png     1024 x 500, 24-bit PNG, no alpha
  phone-01..06.png        1080 x 1920 (9:16), 24-bit PNG, no alpha

The phone pictures are the real app screens from test/goldens/, so they always
match the app. Run again after the goldens change (for example after the
owner approves the names and the "Draft content" banner goes away).

Needs Pillow with raqm (for the Arabic title).
Usage: python3 -I tool/store/make_store_assets.py
"""

import math
import pathlib
import re

from PIL import Image, ImageDraw, ImageFilter, ImageFont, features

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "store/graphics"
GOLDENS = ROOT / "test/goldens"
FONTS = ROOT / "assets/fonts"

# Lantern palette (lib/src/theme/lantern_theme.dart).
LIGHT = dict(bg="#F6EFE2", glow="#FBF6EC", ink="#2A2118", muted="#65584A", gold="#A8803C", goldText="#7A5A22")
DARK = dict(bg="#0B1626", glow="#1E3350", ink="#EDE6D6", muted="#C4BBA8", gold="#D9B46C", goldText="#E3C27E")

# (golden file, theme, caption, sub-caption). Captions describe features only.
SCREENS = [
    ("list_light", LIGHT, "The 99 Names of Allah", "Arabic with full tashkeel"),
    ("detail_dark", DARK, "Big, clear Arabic", "Each name on its own page"),
    ("learn_front_light", LIGHT, "Learn the 99 names", "Flip cards: Arabic first, then the meaning"),
    ("quiz_answered_dark", DARK, "Test yourself", "A gentle quiz on the meanings"),
    ("tasbih_light", LIGHT, "Dhikr counter", "Count, set a daily goal, feel each tap"),
    ("list_dark", DARK, "Calm in light and dark", "Works fully offline. No ads."),
    ("detail_light", LIGHT, "Every name, with its source", "Meanings from trusted, named sources"),
    ("tasbih_dark", DARK, "Gentle at night", "Your counts stay on your phone"),
]


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONTS / name), size)


def arabic_title() -> str:
    src = (ROOT / "lib/src/ui/strings.dart").read_text(encoding="utf-8")
    return re.search(r"titleArabic = '([^']+)'", src).group(1)


def glow_background(size, theme) -> Image.Image:
    w, h = size
    img = Image.new("RGB", size, theme["bg"])
    glow = Image.new("RGB", size, theme["glow"])
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).ellipse((-w * 0.3, -h * 0.35, w * 1.3, h * 0.55), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(min(w, h) / 5))
    img.paste(glow, (0, 0), mask)
    return img


def octagram(draw, cx, cy, r, colour, width):
    """Two overlapping squares: the eight-point star used across the app."""
    for turn in (0, math.pi / 4):
        pts = [(cx + r * math.cos(turn + k * math.pi / 2), cy + r * math.sin(turn + k * math.pi / 2)) for k in range(4)]
        draw.polygon(pts, outline=colour, width=width)


def center_text(draw, y, text, fnt, fill, width, **kw):
    box = draw.textbbox((0, 0), text, font=fnt, **kw)
    draw.text(((width - (box[2] - box[0])) / 2 - box[0], y), text, font=fnt, fill=fill, **kw)


def phone(golden: str, theme, caption: str, sub: str, index: int) -> None:
    W, H = 1080, 1920
    img = glow_background((W, H), theme)
    d = ImageDraw.Draw(img)
    center_text(d, 92, caption, font("CormorantGaramond-SemiBold.ttf", 78), theme["ink"], W)
    center_text(d, 205, sub, font("Manrope-Regular.ttf", 38), theme["muted"], W)

    shot = Image.open(GOLDENS / f"{golden}.png").convert("RGB")
    target_h = 1560
    target_w = round(shot.width * target_h / shot.height)
    shot = shot.resize((target_w, target_h), Image.LANCZOS)
    x, y, radius = (W - target_w) // 2, 300, 44

    shadow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(shadow).rounded_rectangle((x, y + 14, x + target_w, y + target_h + 14), radius, fill=90)
    shadow = shadow.filter(ImageFilter.GaussianBlur(22))
    img.paste(Image.new("RGB", (W, H), "#000000"), (0, 0), shadow)

    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, target_w - 1, target_h - 1), radius, fill=255)
    img.paste(shot, (x, y), mask)
    d.rounded_rectangle((x - 2, y - 2, x + target_w + 1, y + target_h + 1), radius + 2, outline=theme["gold"], width=3)
    img.save(OUT / f"phone-{index:02d}.png", optimize=True)


def feature_graphic() -> None:
    W, H = 1024, 500
    t = DARK
    img = glow_background((W, H), t)
    d = ImageDraw.Draw(img)
    faint = "#1C2C44"
    for cx in range(-40, W + 80, 120):
        for cy in range(-40, H + 80, 120):
            octagram(d, cx, cy, 42, faint, 2)

    icon = Image.open(ROOT / "assets/icon/icon.png").convert("RGB").resize((300, 300), Image.LANCZOS)
    mask = Image.new("L", icon.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, 299, 299), 66, fill=255)
    img.paste(icon, (84, 100), mask)
    d.rounded_rectangle((82, 98, 385, 401), 68, outline=t["gold"], width=3)

    x = 440
    d.text((x, 92), "Asmaul Husna", font=font("CormorantGaramond-SemiBold.ttf", 92), fill=t["ink"])
    d.text((x, 205), "The 99 Names of Allah", font=font("Manrope-SemiBold.ttf", 38), fill=t["goldText"])
    d.text(
        (x, 268),
        arabic_title(),
        font=font("Amiri-Bold.ttf", 64),
        fill="#F3E3B8",
        direction="rtl",
        language="ar",
    )
    d.text((x, 392), "Learn  ·  Quiz  ·  Tasbih  ·  Offline", font=font("Manrope-Regular.ttf", 28), fill=t["muted"])
    img.save(OUT / "feature-graphic.png", optimize=True)


def store_icon() -> None:
    Image.open(ROOT / "assets/icon/icon.png").convert("RGBA").resize((512, 512), Image.LANCZOS).save(
        OUT / "icon-512.png", optimize=True
    )


def main() -> None:
    if not features.check("raqm"):
        raise SystemExit("Pillow needs raqm to draw Arabic correctly.")
    OUT.mkdir(parents=True, exist_ok=True)
    store_icon()
    feature_graphic()
    for i, (golden, theme, caption, sub) in enumerate(SCREENS, start=1):
        phone(golden, theme, caption, sub, i)
    for f in sorted(OUT.glob("*.png")):
        im = Image.open(f)
        print(f"{f.name}: {im.size[0]}x{im.size[1]} {im.mode} {f.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
