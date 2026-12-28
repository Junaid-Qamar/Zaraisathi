# Firebase setup

Console menu names change from time to time; look for the closest match.

1. At https://console.firebase.google.com create a project (Analytics is optional).
2. **Authentication** > Sign-in method > enable **Email/Password**.
3. **Firestore Database** > Create database > production mode. Pick a region near
   Pakistan (for example `asia-south1`). The region cannot be changed later.
4. Install the tools (needs Node.js):

       npm install -g firebase-tools
       firebase login
       dart pub global activate flutterfire_cli

5. In the project folder:

       flutterfire configure --platforms=android,web

   This registers the Android and Web apps for you and replaces
   `lib/firebase_options.dart`. If `flutterfire` is not found, add Dart's
   global `bin` folder to your PATH (the activate command prints it).
6. Publish the Firestore rules and indexes. `flutterfire configure` may have
   created `firebase.json`; add this key to it (keep the existing keys):

       "firestore": {
         "rules": "firebase/firestore.rules",
         "indexes": "firebase/firestore.indexes.json"
       }

   Then run:

       firebase deploy --config firebase.json --only firestore:rules,firestore:indexes --project YOUR_PROJECT_ID

   **Important:** the default app uses `firebase/firestore.rules`. Never deploy
   `firebase.records.json` to this app's project; that file belongs to the
   separate records workspace and can prevent advisor approvals, directory
   reads and announcement publishing. To update the default app's existing
   Firestore rules without changing Storage or indexes, run:

       firebase deploy --config firebase.json --only firestore:rules --project YOUR_PROJECT_ID

7. **Authorized domains** (Authentication > Settings): `localhost` is used for
   development. Add your hosting domain when you deploy. If `localhost` is not
   listed, add it.

## Storage (needed from Phase 3)

Cloud Storage now requires the **Blaze** (pay-as-you-go) plan, which needs a
billing account. There is still a no-cost usage allowance. Do not upgrade until
you have decided how to handle images. If you do, set a budget alert.
After enabling Storage, add to `firebase.json`:

    "storage": { "rules": "firebase/storage.rules" }

and run `firebase deploy --only storage`.

## AI advisor (Firebase AI Logic)

1. Open the same Firebase project used by your app. Under **AI > AI Logic**,
   select **Get started** and choose the **Gemini Developer API** (free-tier
   limits apply). Let Firebase enable the APIs; do not embed a Gemini API key.
2. In **Security > App Check > Apps**, register the web app using reCAPTCHA
   v3 or reCAPTCHA Enterprise. Follow the console instructions for your
   selected provider, including registering the actual deployment domain.
   Keep the reCAPTCHA secret key in the Firebase console. Only the **public
   site key** belongs in the Flutter build.
3. For a local Chrome test, run the following command (replace SITE_KEY).
   If you use the Enterprise provider, also add
   `--dart-define=APPCHECK_WEB_ENTERPRISE=true`.

       flutter pub get
       flutter run -d chrome --web-port=52870 --dart-define=APPCHECK_DEBUG=true --dart-define=APPCHECK_WEB_SITE_KEY=SITE_KEY

   Open Chrome DevTools (F12), select Console, and submit a question in the
   AI advisor. Firebase logs a private App Check debug token. In the Firebase
   console, open the web app's **Manage debug tokens** menu and register the
   token, then reload and retry. Never paste this token into GitHub, chats,
   screenshots, or release builds. If it leaks, revoke it.
4. Production web builds must use the registered public site key without the
   debug flag. For example:

       flutter build web --release --dart-define=APPCHECK_WEB_SITE_KEY=SITE_KEY

   Include the Enterprise flag if that is the registered provider.
5. For Android, register the Android app with **Play Integrity** in App Check
   before shipping. For local debugging only, run
   `flutter run --dart-define=APPCHECK_DEBUG=true` and register the debug
   token shown in the Android device log with the Android app entry.
   The debug flag has no effect in profile or release builds.

App Check is initialized on the first AI request, so missing AI-specific
configuration does not block sign-in, farm records or navigation. The Firebase
emulator suite does not emulate AI Logic; use the real configured Firebase
project for AI tests. If AI still fails, check the browser or device logs for
the error code (do not share tokens, keys, prompts, or personal data), and
verify AI Logic is enabled, App Check registration and project quotas.

Official guidance:
- https://firebase.google.com/docs/ai-logic/app-check
- https://firebase.google.com/docs/app-check/flutter/debug-provider

Model names are in `lib/services/ai/ai_service.dart`. Google retires models,
so consult the current AI Logic model list if a model becomes unavailable.


## Administrator and advisor workflow verification

After deploying the original app's rules to its actual Firebase project:

1. Sign in with a verified, active administrator. Approve the pending advisor.
   The server transaction updates the user status, public advisor directory
   and activity log together. If an active advisor is missing from the
   directory, use **Restore advisor directory** from that user's actions.
2. The advisor can check approval status without signing out. Sign in as a
   verified farmer, select the approved advisor, choose a category, type a
   question, and submit it. The list updates from Firestore.
3. On the advisor account, use **Questions** to start review or reply and
   **Farmers** to see consenting farmers' records and advise on planned irrigation.
4. Publish an announcement from the admin or advisor Guidance page; the
   farmer's Guidance page should show it. Admins may manage villages and
   categories too. Only the author or administrator may delete an announcement.

These cross-account actions require a server acknowledgement (online). Farm
records retain their existing offline write queue. A permission error
requires checking the project's deployed rules and the administrator's
verified active profile; do not loosen rules or disable App Check to work
around it. The GitHub pipeline verifies the original schema in its emulator.

## Presentation-day local launch and live conversations

Do this once on Windows PowerShell, from the repository root:

    powershell -ExecutionPolicy Bypass -File .\tools\run_web.ps1 -Configure

Enter the public reCAPTCHA Enterprise site key (or accept the existing
ZaraiSaathi site key), and paste the **already registered web App Check debug
token privately into the prompt**. These are different values. The script
stores debug defines in your Windows user profile, outside Git; it uses a
fixed localhost port. If your working setup passes Firebase options using a
local JSON file rather than FlutterFire-generated Dart options, use
`-FirebaseDefinesFile path-to-your-existing-config.json` during configuration;
the original file is not modified. On future launches:

    powershell -ExecutionPolicy Bypass -File .\tools\run_web.ps1

If you don't have a registered token, first launch with a blank debug token,
register the browser's logged token in Firebase Console, then configure the
script again with that exact token. Never share the token or use this debug
build publicly. The latest Flutter code still requires production reCAPTCHA
or Play Integrity for release use.

The updated conversations allow follow-up messages from farmers and authorized
facilitators. Deploy the checked-in original-app Firestore rules before testing
them in the live Firebase project (not the separate records workspace):

    firebase deploy --config firebase.json --only firestore:rules --project zaraisaathi

Use the actual configured Firebase project if different. The in-app
conversation activity list and badge derive from live request documents and
work without Cloud Functions. Read markers are local to the current device.
Scheduled water alerts and external email still require deployed Cloud
Functions and configured email delivery; if using them, redeploy the updated
functions:

    firebase deploy --config firebase.json --only functions:water-automation --project zaraisaathi

See WATER_INTELLIGENCE.md for opt-in and server setup. These commands do not
delete existing farm, request, account or message records.
