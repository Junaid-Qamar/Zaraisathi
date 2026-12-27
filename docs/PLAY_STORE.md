# Putting ZaraiSaathi on Google Play

This takes weeks, not a day.

## 1. Before you build
- Choose the application id **before the first upload**; it can never change.
  See `applicationId` in `android/app/build.gradle.kts`.
- Set the name users see: in `android/app/src/main/AndroidManifest.xml`,
  `android:label="ZaraiSaathi"`. Also check that the file contains
  `<uses-permission android:name="android.permission.INTERNET"/>`.
- If you change the application id, run `flutterfire configure` again.

## 2. Sign the app
Follow https://docs.flutter.dev/deployment/android to create an upload keystore
and `android/key.properties`. Back both up. Never share or commit them.

    flutter build appbundle --release

Upload `build/app/outputs/bundle/release/app-release.aab`.

## 3. Play Console
- Developer account (one-time US$25).
- A new *personal* account needs a closed test with at least 12 testers who
  stay opted in for 14 days before production access.
- Privacy policy URL: host `docs/privacy-policy.html` (for example with Firebase
  Hosting or GitHub Pages) after putting your contact email in it.
- Account deletion URL: the same page explains how to delete.
- Data safety form: name, email, phone, address (village, district), farm
  location if entered, photos sent for AI advice, user messages.
- Screenshots, 512x512 icon (`assets/images/logo.png`), description,
  content rating.
- Check the current target API level requirement in Play Console.

## 4. Before real farmers use it
- Turn on **Firebase App Check** (Play Integrity) so others cannot use up your
  AI quota.
- Set budget and quota alerts.
- Have an agriculture expert check the irrigation values and AI behaviour.
- Test the security rules with accounts of every role.
- Deleting a user as admin removes their data, not their login. Remove the login
  in Firebase console > Authentication.
- Web visitors also need to be able to delete accounts and read the policy.
