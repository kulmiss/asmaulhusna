# Firebase + Google Play setup: your steps

The app works without any of this. Each part turns on when you finish it.
**Never commit** `google-services.json`, `key.properties`, `*.jks` or `*.keystore`. They are in `.gitignore`, and CI fails if one is committed.

---

## Part A: Upload key (keystore), once

1. On your PC, in a folder **outside** the project (for example `C:\Users\faadi\keys\`), run:
   ```
   keytool -genkey -v -keystore asmaulhusna-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   Choose a strong password and write it down.
2. Create `android/key.properties` in the project (it stays on your PC only):
   ```
   storeFile=C:/Users/faadi/keys/asmaulhusna-upload.jks
   storePassword=YOUR_STORE_PASSWORD
   keyAlias=upload
   keyPassword=YOUR_KEY_PASSWORD
   ```
3. **Back up** the `.jks` file and the passwords, somewhere safe and offline. If you lose them, you must ask Google to reset the upload key.
4. Build: `flutter build appbundle --release` → `build/app/outputs/bundle/release/app-release.aab`.

## Part B: Firebase project

1. https://console.firebase.google.com → **Add project** → `Asmaul Husna`.
   Turn **Google Analytics** on and choose/create an Analytics account.
2. **Add app → Android**:
   - Package name: `com.kulmis.asmaulhusna` (exactly)
   - Nickname: `Asmaul Husna`. SHA-1: not needed.
   - Download **google-services.json** → put it in `android/app/google-services.json`.
3. **Analytics privacy settings** (Analytics → Admin, the gear icon):
   - Data collection → **Google signals: OFF**.
   - Data retention → **2 months**.
   - Account settings → Data sharing settings → untick everything (Google products, benchmarking, technical support, account specialists).
4. **Crashlytics**: Firebase menu → Run → Crashlytics → **Enable**. It shows data after the first crash report.
5. **Remote Config**: Run → Remote Config → **Create configuration**. Add 2 parameters:

   | Key | Type | Default value | Meaning |
   |---|---|---|---|
   | `update_mode` | String | `soft` | `soft` = offer a small update in the background (flexible) · `forced` = everyone must update now (immediate) · `off` = do not ask |
   | `min_version_code` | Number | `0` | Anyone below this build number must update (immediate). Example: `5` forces everyone on build 4 or lower. |

   Click **Publish changes**. Phones read it within about 6 hours (or on the next app start after that).
6. **Cloud Messaging (push)**: nothing more to set up. To send a message, see [`push-setup.md`](push-setup.md).
7. Build and run: `flutter clean` → `flutter run`. Settings now shows **Privacy** and **Updates** switches.

## Part C: Google Play Console

1. https://play.google.com/console → **Create app**:
   - Name: `Asmaul Husna`, default language English, **App**, **Free**. Tick the declarations.
2. **App signing**: keep **Play App Signing** (the default). You upload with your upload key (Part A).
3. **App content** (left menu → Policy → App content). Suggested answers (please check them):
   - **Privacy policy**: required, because the app sends anonymous statistics and crash reports. Put a page online (for example in your `kulmiss/policies` repo) and paste its URL.
   - **Ads**: No ads.
   - **App access**: All functionality available without special access.
   - **Content rating**: questionnaire → category *Reference, News or Educational*; no violence, no sexual content, no gambling.
   - **Target audience**: 13+ is simplest. If you choose under 13, Google's Families policy also applies to Firebase.
   - **Data safety** (only true when `google-services.json` is in the build):
     - Data collected: **App activity → App interactions** (analytics), **App info and performance → Crash logs, Diagnostics** (Crashlytics), **Device or other IDs** (Firebase installation ID, used for analytics, crash reports and push).
     - Shared with third parties: **No** (Google acts as a service provider).
     - Processed ephemerally: No. Encrypted in transit: **Yes**.
     - Collection is optional: **Yes**. Users can turn it off in Settings → Privacy, and push is opt-in.
     - Purpose: **Analytics**, **App functionality** (crash fixes, push).
     - No location, no personal info, no contacts, no ads.
4. **Testing → Internal testing → Create release**: upload `app-release.aab`, name it `1.0.0 (1)`, save, review, **Start rollout**. Add testers (your email list) and open the opt-in link on your phone.
5. **Store listing**: we do this in Phase 5.

## Part D: Test in-app update and review (needs Play)

In-app update and review only work when the app is **installed from Google Play** (the internal testing track is enough). From `flutter run` they quietly do nothing.

**Update test**
1. Install build 1 from the internal testing link.
2. In `pubspec.yaml` change `version: 1.0.0+1` → `1.0.1+2`. Build and upload it to internal testing.
3. Wait until Play shows the update, then open the app:
   - With `update_mode = soft`: a small Play dialog offers the update; after the download, the app shows **"An update is ready. Restart"**.
   - With `update_mode = forced` (or `min_version_code = 2`): a full-screen Play update appears.
4. The flexible offer comes at most once every 3 days. The forced update shows on every start.

Note: Play's own "update priority" can only be set through the Play Developer API, not in the Console. That is why we use the Remote Config switch, which you can change in the Firebase console at any time.

**Review test**
- Open the app twice (it never asks on the first open). Then either finish a quiz of 10+ questions with 70% or more right, or mark your 20th name as learned.
- Google decides if the card really shows. It limits how often, and on internal testing the card may show without a "Submit" button. The app waits 120 days before asking again.

## Part E: What the app sends (for your privacy policy)

- **Statistics** (on by default; Settings → Privacy can turn them off): which screens are opened, plus these events with numbers only:
  - `name_open` (name number), `favourite`, `learn_mark` (count)
  - `quiz_complete` (score / total), `tasbih_goal`
  - `reminder` and `push_optin` (on/off), `theme` (system/light/dark)
  - `update_prompt` and `review_prompt` (kind)
- **Crash reports**: the error and code location, phone model and Android version.
- **Never**: name, email, account, contacts, location, advertising ID (the permission is removed), Android ID.
