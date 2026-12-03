# Asmaul Husna

The 99 Names of Allah. An offline Android app by **Kulmiss**, built with Flutter.

- Package: `com.kulmis.asmaulhusna` · Android 8.0+ (code ready for iOS later)
- Fully offline: names, fonts and (later) audio are bundled. No backend.
- Design: "Lantern & Paper": warm paper (light) and night sky (dark).

> **Content status: DRAFT.** Every name is marked `needs_review` until the owner checks it.
> See [`content/README.md`](content/README.md).

## Run it

```bash
flutter pub get
flutter run            # on a phone or emulator
flutter test           # unit, widget and golden tests
flutter analyze
flutter build appbundle --release
```

Release signing reads `android/key.properties` (never committed). Without it, a release
build is signed with the debug key: fine for testing, not for Google Play.

## Where things are

| Path | What |
|---|---|
| `content/names-review.json` / `.csv` | The 99 names, with a source for every field (the app reads the JSON) |
| `tool/build_names.py` | Builds both review files from the sources below |
| `tool/sources/` | Tanzil Quran text (CC BY 3.0) and the Tirmidhi 3507 record |
| `assets/audio/manifest.json` | Approved recitation files (empty: play buttons stay hidden) |
| `assets/fonts/` | Amiri, Cormorant Garamond, Manrope (SIL OFL) |
| `tool/icons/make_icons.py` | Draws the launcher, splash and notification icons |
| `test/goldens/` | Screenshots used by the golden tests |

## Daily name, reminder, push (Phase 2)

- **Name of the day**: the same for everyone on the same date (1 Jan 2026 = name 1, then +1 a day, in a cycle).
- **Daily reminder** (Settings): inexact, so it may be a few minutes late; no exact-alarm permission. The next 30 days
  are scheduled and refreshed on every app start.
- **Push (FCM)**: optional. Off until `android/app/google-services.json` exists. See [`docs/push-setup.md`](docs/push-setup.md).

## Adding approved audio (later)

1. Put files in `assets/audio/` (for example `002.m4a`).
2. List them in `assets/audio/manifest.json`: `"files": {"2": "assets/audio/002.m4a"}` and fill in `licence`.
3. Play and Play-all appear only for names that have a file.

## Credits

- Quran text: [Tanzil Project](https://tanzil.net), CC BY 3.0, used verbatim.
- List and English glosses: Jāmiʿ at-Tirmidhī 3507 (Arabic text and Darussalam translation, via sunnah.com).
- Fonts: Amiri, Cormorant Garamond, Manrope (SIL Open Font Licence).
