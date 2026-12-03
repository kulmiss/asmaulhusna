# Release plan: version 1.0.0 (1)

Simple order: **check → build → internal test → closed test → production in steps.**
Firebase, keystore, Play and audio steps are yours. Setup details are in
[firebase-play-setup.md](firebase-play-setup.md).

## 1. Before the first build (checklist)

| # | Task | Who | Done when |
|---|---|---|---|
| 1 | Check all 99 names | You | ✅ Done 3 Dec 2026: all 99 in `tool/sources/approvals.json`, banner gone |
| 2 | Remake store screenshots | Me | ✅ Done: no "Draft" in the pictures |
| 3 | Keystore + `android/key.properties` | You | Release build says it is signed with your key (not debug) |
| 4 | `android/app/google-services.json` | You | Settings shows the Privacy and Updates switches |
| 5 | Privacy policy online | You | Fill the 2 blanks in `store/privacy-policy.md`, put it online, copy the URL |
| 6 | Play Console: store listing | You | Texts and pictures from `store/` |
| 7 | Play Console: app content | You | Privacy policy, Ads: No, Data safety, Content rating, Target audience |
| 8 | Audio | You | Not needed for 1.0. The player stays hidden. |
| 9 | Merge the PRs | You | #5 → #6 → #7 → #8 → #9 → #10, each with "Create a merge commit". Build from `main` |
| 10 | Somali texts | You | Checked in `content/somali-review.csv` (app works without Somali meanings: English is shown) |
| 11 | Play Console: "Alarms & reminders" | You | If Play asks about exact alarms, answer: *a daily reminder at a time the user picks; the user grants it in phone settings; without it the reminder still works.* If Play refuses, tell me: I switch the reminder back to inexact (one line) |
| 12 | Release notes | You | Paste `store/release-notes-1.0.0.md` into "What's new" |

**Code side ready (checked 3 Dec 2026):** version 1.0.0 (1), all tests pass, release AAB
builds, gitleaks clean, accessibility checked in English and Somali, store texts and
pictures meet Play limits.

Never commit `key.properties`, `*.jks`, `*.keystore` or `google-services.json`.
CI blocks them, and gitleaks checks every PR.

## 2. Build the release

```
flutter clean
flutter pub get
flutter test
flutter build appbundle --release --split-debug-info=build/symbols
```

- Upload: `build/app/outputs/bundle/release/app-release.aab`
- **Keep** the `build/symbols` folder for this version (zip it, name it `symbols-1.0.0-1.zip`).
  You need it to read Dart crash reports.
- Upload the symbols to Crashlytics (Firebase CLI 11.9.0 or newer), **before** you roll out:

```
firebase crashlytics:symbols:upload --app=YOUR_FIREBASE_ANDROID_APP_ID build/symbols
```

  The App ID looks like `1:123456789:android:abc123` (Firebase → Project settings → Your apps).
  It is not the package name.

**Every new upload needs a higher version code.** In `pubspec.yaml`:
`1.0.0+1` → `1.0.1+2` → `1.0.2+3` … The number after `+` must always go up.

## 3. Testing tracks

| Track | Who | How long | Move on when |
|---|---|---|---|
| Internal testing | You + up to 100 people you choose | 1–2 days | App installs from Play, no crash, all screens work |
| Closed testing | **at least 12 testers** | **at least 14 days in a row** | Required for new personal accounts (see below) |
| Production | Everyone | Staged (section 4) | |

**New personal developer account?** Google requires a closed test with at
least 12 testers who stay opted in for 14 days in a row, before you can apply
for production access. Then you answer some questions in Play Console, and
Google reviews it. Plan about 3 weeks. Organization accounts don't have this rule.

What testers should check (send them this list):

1. Open the app with the internet off. Everything works.
2. Light and dark mode. Big text (phone settings → font size at maximum).
3. Open a few names, add favourites, use Learn, do a quiz, use Tasbih.
4. Turn on the daily reminder. It arrives (maybe a few minutes late).
5. TalkBack on: every button says what it does.
6. Turn the phone sideways and back. Nothing is lost.

## 4. Production: staged rollout

Play Console → Production → Create release → set **rollout percentage**.

| Step | Users | Wait at least | Go to next step only if |
|---|---|---|---|
| 1 | 10% | 2 days | No new crash type in Crashlytics, crash-free users ≥ 99.5% |
| 2 | 25% | 2 days | Same, and no 1-star review about a bug |
| 3 | 50% | 2 days | Same, and Android vitals below the bad-behaviour lines |
| 4 | 100% | — | Done |

Android vitals bad-behaviour lines (Google Play's, overall):
**user-perceived crash rate 1.09%**, **user-perceived ANR rate 0.47%**.
Stay far below them. Above them, Play can show the app less.

Where to look every day during the rollout:

- Firebase → Crashlytics (crash-free users, new issues)
- Play Console → Quality → Android vitals (crashes, ANRs)
- Play Console → Ratings and reviews

## 5. If something goes wrong

| Problem | What to do |
|---|---|
| New crash or bad bug during rollout | Play Console → Production → **Halt rollout**. Users who already have it keep it; nobody new gets it. |
| Fix is ready | Raise the version (e.g. `1.0.1+2`), build, upload, start again at 10%. |
| Bad version already at 100% | Play cannot go back to an older version code. Build the **last good code** with a **higher** version code and release that. |
| Users must update now (serious bug) | Firebase Remote Config: set `min_version_code` to the fixed version code and `update_mode` to `forced`. Publish. Phones below that version must update. |
| Gentle nudge to update | Remote Config `update_mode` = `soft`. Or give the Play release in-app update priority 4–5 (Play Developer API) to get the immediate update screen. |

Remote Config only works when `google-services.json` was in the build.

## 6. After 100%

- Tag the release in git: `git tag v1.0.0 && git push origin v1.0.0`.
- Keep `symbols-1.0.0-1.zip` safe.
- Make the GitHub repo **private** when the app is finished.
