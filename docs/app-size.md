# App size

Measured on 3 Dec 2026 with Flutter 3.50.1, one phone APK (arm64), release mode.
Google Play sends each phone only the parts it needs from the AAB, so the
arm64 APK is the closest number to what a modern phone downloads. Play also
compresses the download, so the real download is smaller. I could not measure
the exact Play download here (that needs Google's bundletool).

| Step | arm64 APK |
|---|---|
| Before (Phase 4 assets) | 23.4 MB |
| Smaller Latin fonts + smaller PNGs (same pixels) | 23.1 MB |
| Plus `--split-debug-info` | **22.1 MB** |
| Plus full time zone data (fixes East African zones) | **22.3 MB** |

## What uses the space (arm64 APK, before compression)

| Part | Size | Can we shrink it? |
|---|---|---|
| Flutter engine (`libflutter.so`) | 11.1 MB | No, every Flutter app has it |
| App code (`libapp.so`) | 5.8 MB | Already smaller with `--split-debug-info` |
| Java/Kotlin code (Firebase, Play) | 3.7 MB | Already shrunk by R8 |
| Fonts | 1.7 MB | Amiri (Arabic) is kept whole on purpose |
| Pictures (icon, splash) | 1.6 MB | Already optimized, same pixels |

## What changed

1. **Latin fonts.** `tool/fonts/subset_fonts.py` removes extra styles
   (small caps, swashes, stylistic sets) from Cormorant Garamond. It keeps
   **every** character. The 3 files went from 1.28 MB to 0.60 MB.
   The golden screenshots did not change at all, which proves the text looks
   the same. Amiri (Arabic) is not touched, so the Quran-style shaping stays
   exactly right.
2. **Font check in CI.** `tool/fonts/check_fonts.py` checks that the fonts
   can draw every character the app shows (for example ḥ, ṣ, ʿ).
3. **Pictures.** All PNG files were re-packed without loss (oxipng).
   A script compared every pixel of all 89 files: no difference.
4. **`--split-debug-info=build/symbols`.** Moves debug data out of the app.
   Keep the `build/symbols` folder for each release. Crashlytics needs it
   to show readable Dart errors (see docs/release-plan.md).
