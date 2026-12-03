# Push (FCM) setup: your steps

> The full guide (keystore, Firebase, Play Console) is [`firebase-play-setup.md`](firebase-play-setup.md).

The app works **without** this. Push stays off and the "Stay in touch?" card never appears until
`android/app/google-services.json` exists. **Never commit that file** (it is in `.gitignore`).

## 1. Create the Firebase project
1. Open https://console.firebase.google.com → **Add project** → name it `Asmaul Husna`.
2. Google Analytics: you may turn it on now (we use it in Phase 4) or later.

## 2. Add the Android app
1. In the project: **Add app → Android**.
2. Android package name: `com.kulmis.asmaulhusna` (must match exactly).
3. App nickname: `Asmaul Husna`. SHA-1: not needed for push.
4. Download **google-services.json**.
5. Put it here on your PC: `android/app/google-services.json`. Do not commit it.

## 3. Build and test
```
flutter clean
flutter run
```
- Open the app twice. On the 2nd open you see **"Stay in touch?"** → tap **Yes, please** → allow notifications.
- Or: **Settings → Updates → Occasional updates from Kulmiss**.

## 4. Send a test message
1. Firebase console → **Messaging** (Engage) → **Create your first campaign** → **Firebase Notification messages**.
2. Title and text: your message.
3. Target: **Topic** → `updates`.
4. Optional: **Additional options → Custom data**, to choose what a tap opens:
   - key `nameId`, value `1`–`99`: opens that name in the app.
   - key `link`, value a full link: opens it with the phone's own app.
     A website (`https://…`) opens in the default browser (usually Chrome).
     A Play link (`https://play.google.com/store/apps/details?id=…` or `market://details?id=…`) opens the Play Store.
   - Only `https`, `http` and `market` links work. Anything else is ignored and the tap just opens the app.
   - If you send both, `nameId` wins.
5. Publish. A user who said yes receives it. A user who said no receives nothing.

## Privacy
- No push token exists until the user says yes (`firebase_messaging_auto_init_enabled = false`).
- Saying no, or turning the switch off, removes the token and leaves the topic.
- No advertising ID is used.
