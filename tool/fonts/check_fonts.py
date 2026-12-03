"""Check that the bundled Latin fonts can draw every character the app shows.

Reads every Dart file in lib/ and content/names-review.json, takes each
non-Arabic character, and checks it is in every Cormorant Garamond file.
Manrope has no letters like "ḥ", so the theme falls back to Cormorant
(fontFamilyFallback in lib/src/theme/lantern_theme.dart); this check makes
sure that fallback can draw them. Arabic text uses Amiri, which is not
subset. Exits 1 if any character is missing.

Usage (needs: pip install fonttools):
  python3 -I tool/fonts/check_fonts.py
"""

import pathlib
import sys

from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parents[2]
LATIN_FONTS = sorted((ROOT / "assets/fonts").glob("CormorantGaramond-*.ttf"))
THEME = ROOT / "lib/src/theme/lantern_theme.dart"


def is_arabic(cp: int) -> bool:
    return 0x0600 <= cp <= 0x06FF or 0x08A0 <= cp <= 0x08FF or 0xFB50 <= cp <= 0xFEFF


def used_characters() -> set[int]:
    text = (ROOT / "content/names-review.json").read_text(encoding="utf-8")
    for path in (ROOT / "lib").rglob("*.dart"):
        text += path.read_text(encoding="utf-8")
    # Printable characters only; Arabic is drawn by Amiri.
    return {ord(c) for c in text if c.isprintable() and c != " " and not is_arabic(ord(c))}


def main() -> int:
    if "fontFamilyFallback: const [AppFonts.display]" not in THEME.read_text(encoding="utf-8"):
        print("The theme no longer falls back to Cormorant; update this check.")
        return 1
    chars = used_characters()
    missing_any = False
    for font in LATIN_FONTS:
        cmap = set(TTFont(font).getBestCmap())
        missing = sorted(chars - cmap)
        if missing:
            missing_any = True
            shown = " ".join(f"U+{cp:04X}({chr(cp)})" for cp in missing)
            print(f"{font.name}: missing {shown}")
    if not missing_any:
        print(f"OK: {len(LATIN_FONTS)} fonts draw all {len(chars)} characters the app uses")
    return 1 if missing_any else 0


if __name__ == "__main__":
    sys.exit(main())
