"""Make the bundled Cormorant Garamond files smaller.

Keeps EVERY character of the original font (same cmap). Only removes extra
OpenType styles the app never uses (small caps, stylistic sets, swashes,
fractions...). Nothing the app draws changes; the golden tests prove it.

Fonts are SIL OFL 1.1 with no Reserved Font Name, so a subset may keep its name.

Usage (needs: pip install fonttools):
  python3 -I tool/fonts/subset_fonts.py <folder with the original TTFs> assets/fonts

Originals: https://github.com/CatharsisFonts/Cormorant (static TTF, the
Medium, SemiBold and MediumItalic files).
"""

import pathlib
import sys

from fontTools import subset
from fontTools.ttLib import TTFont

FILES = [
    "CormorantGaramond-Medium.ttf",
    "CormorantGaramond-SemiBold.ttf",
    "CormorantGaramond-MediumItalic.ttf",
]

# Default-on features for Latin text, plus numerals and case forms.
KEEP_FEATURES = "kern,liga,calt,ccmp,locl,mark,mkmk,lnum,pnum,tnum,onum,case"


def subset_one(src: pathlib.Path, dst: pathlib.Path) -> None:
    subset.main(
        [
            str(src),
            "--unicodes=*",
            f"--layout-features={KEEP_FEATURES}",
            "--name-IDs=*",
            "--name-legacy",
            "--name-languages=*",
            "--glyph-names",
            "--notdef-outline",
            f"--output-file={dst}",
        ]
    )
    before = set(TTFont(src).getBestCmap())
    after = set(TTFont(dst).getBestCmap())
    if before != after:
        raise SystemExit(f"{dst.name}: characters changed, stopping")
    print(f"{dst.name}: {src.stat().st_size:,} -> {dst.stat().st_size:,} bytes, same characters")


def main() -> None:
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    src_dir, out_dir = map(pathlib.Path, sys.argv[1:])
    for name in FILES:
        subset_one(src_dir / name, out_dir / name)


if __name__ == "__main__":
    main()
