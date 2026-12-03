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

## Learn, Quiz, Tasbih (Phase 3)

- **Learn**: flip cards (Arabic on the front, meaning on the back), "I know it", progress saved, "Start again".
- **Quiz**: 10 or 25 questions, name → meaning or meaning → name, 4 choices, only from the reviewed list.
- **Tasbih** (from a name's page): big tap area, count per name per day, all-time total, daily goal
  (33, 99, 100 or your own), vibration on/off.

## Firebase + Play (Phase 4)

- **Analytics + Crashlytics**: anonymous only (no advertising ID, no Android ID, no ad use). Users can turn them off in
  Settings → Privacy. Events are limited to an allow-list in `lib/src/telemetry/telemetry.dart`.
- **In-app update**: flexible for normal releases, immediate when important. The owner controls this with Firebase Remote Config
  (`update_mode` = soft / forced / off, `min_version_code`).
- **In-app review**: after a good quiz (10+ questions, 70%+) or the 20th learned name; never on the first open.
- Everything is off, and the app still works, without `android/app/google-services.json`.
- Your steps: [`docs/firebase-play-setup.md`](docs/firebase-play-setup.md).

## Adding approved audio (only after the owner confirms the set)

1. Put the files in one folder, named by id: `001.mp3` … `099.mp3` (any format).
2. Run `python3 -I tool/audio/prepare_audio.py <folder> . --set-name "<set>" --licence "<licence>"`.
   It trims silence, levels the volume, makes mono AAC files (about 2 MB in total) and writes
   `assets/audio/manifest.json`.
3. Play and Play all appear for every name that has a file.

## Credits

- Quran text: [Tanzil Project](https://tanzil.net), CC BY 3.0, used verbatim.
- List and English glosses: Jāmiʿ at-Tirmidhī 3507 (Arabic text and Darussalam translation, via sunnah.com).
- Fonts: Amiri, Cormorant Garamond, Manrope (SIL Open Font Licence).
