"""Check the Play store texts and graphics against Google Play's limits.

Text: title <= 30, short description <= 80, full description <= 4000,
release notes <= 500 characters. Graphics: icon 512x512 PNG with alpha (<= 1 MB); feature graphic
1024x500 without alpha; 2-8 phone screenshots without alpha, 320-3840 px per
side, long side at most 2x the short side. Exits 1 on any problem.

Usage: python3 -I tool/store/check_listing.py
"""

import pathlib
import sys

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
LISTING = ROOT / "store/listing"
GRAPHICS = ROOT / "store/graphics"
LIMITS = {"title.txt": 30, "short_description.txt": 80, "full_description.txt": 4000}


def main() -> int:
    problems = []
    for lang in sorted(p for p in LISTING.iterdir() if p.is_dir()):
        for name, limit in LIMITS.items():
            text = (lang / name).read_text(encoding="utf-8").strip()
            n = len(text)
            print(f"{lang.name}/{name}: {n} / {limit}")
            if not text or n > limit:
                problems.append(f"{lang.name}/{name}: {n} characters (limit {limit})")

    notes = (ROOT / "store/release-notes-1.0.0.md").read_text(encoding="utf-8")
    en_notes = notes.split("## en-US (max 500 characters)\n", 1)[1].strip()
    print(f"release notes en-US: {len(en_notes)} / 500")
    if not en_notes or len(en_notes) > 500:
        problems.append(f"release notes: {len(en_notes)} characters (limit 500)")

    icon = Image.open(GRAPHICS / "icon-512.png")
    if icon.size != (512, 512) or icon.mode != "RGBA" or (GRAPHICS / "icon-512.png").stat().st_size > 1024 * 1024:
        problems.append(f"icon-512.png: {icon.size} {icon.mode}")
    feature = Image.open(GRAPHICS / "feature-graphic.png")
    if feature.size != (1024, 500) or feature.mode != "RGB":
        problems.append(f"feature-graphic.png: {feature.size} {feature.mode}")
    phones = sorted(GRAPHICS.glob("phone-*.png"))
    if not 2 <= len(phones) <= 8:
        problems.append(f"{len(phones)} phone screenshots (need 2-8)")
    for f in phones:
        im = Image.open(f)
        w, h = im.size
        if im.mode != "RGB" or min(w, h) < 320 or max(w, h) > 3840 or max(w, h) > 2 * min(w, h):
            problems.append(f"{f.name}: {w}x{h} {im.mode}")

    for p in problems:
        print("PROBLEM:", p)
    if not problems:
        print(f"OK: texts, icon, feature graphic and {len(phones)} phone screenshots meet Play limits")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
