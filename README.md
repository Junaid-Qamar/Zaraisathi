# ZaraiSaathi — Smart Farming, Better Future.

**Water intelligence:** see [setup and deployment](docs/WATER_INTELLIGENCE.md) for live forecasts, crop water estimates, village coordination and optional server notifications.

**Repository recovery:** Start with [the original bilingual application setup](docs/REPOSITORY_RECOVERY.md). Its MVVM design is restored as the default. The detailed guide below describes the separately retained records workspace; use its explicit mode and distinct Firebase configuration.

ZaraiSaathi is a Flutter agriculture management application for a university Mobile Application Development project. It targets Android and responsive Flutter Web (mobile, tablet and desktop browsers).

**For the default, original bilingual app (ZaraiSaathi):** follow [Firebase setup](docs/FIREBASE_SETUP.md). After authenticating the Firebase CLI, deploy only its rules:
```bash
firebase deploy --config firebase.json --only firestore:rules --project YOUR_PROJECT_ID
```
Do not deploy `firebase.records.json` to the same project: its user and advisor collections are incompatible.

**Start here:** There are two explicitly separated modes. The alternate records Firebase mode requires a real Firebase configuration and RECORDS_WORKSPACE=true; demo mode is a local, persistent sample workspace and does not contact Firebase. A local Firebase Emulator mode also exists for development.

## 1. Quick demonstration (no Firebase credentials)

Install Flutter **3.29.3 or a compatible newer stable release** (Dart 3.7+) and Android Studio for Android, or Chrome for web. Open the extracted `ZaraiSaathi` folder in VS Code or Android Studio. From a terminal:

```bash
flutter doctor
flutter pub get
flutter run -d chrome --dart-define=DEMO_MODE=true
```

For an Android emulator or connected Android phone (USB debugging enabled):

```bash
flutter devices
flutter run --dart-define=DEMO_MODE=true
```

Build a debug APK to install on a phone:

```bash
flutter build apk --debug --dart-define=DEMO_MODE=true
```

The generated APK will be in `build/app/outputs/flutter-apk/app-debug.apk`. The demo mode banner is always visible after signing in. Use **Quick demo access** buttons or these synthetic credentials:

| Role | Email | Password |
|---|---|---|
| Farmer | farmer@demo.local | Demo1234! |
| Advisor | advisor@demo.local | Demo1234! |
| Village facilitator | facilitator@demo.local | Demo1234! |
| Administrator | admin@demo.local | Demo1234! |

Demo data is stored with SharedPreferences on the device. All demo accounts share the explicitly labeled demo dataset; do not put real personal data in demo mode. New demo accounts use the same preview password. Reset the demo by clearing application/browser site data. A pending staff request is seeded for the admin demonstration.

## 2. Connect the alternate records workspace to its own Firebase project

1. Create a Firebase project in the Firebase console. Use a location appropriate for your deployment.
2. In Authentication, enable the **Email/Password** provider.
3. Create **Cloud Firestore** in native mode. Create Firebase Storage. Check the console's current service availability, plan requirements and quotas before enabling Storage or deploying. Never leave unrestricted test-mode rules in production.
4. Install and authenticate the Firebase and FlutterFire command-line tools on your development computer:

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
```

Ensure the Dart global executables directory is in PATH (on most Linux systems: `$HOME/.pub-cache/bin`; on Windows: the Pub cache bin folder).

5. From the project folder, run the following, replacing YOUR_PROJECT_ID with the project ID:

```bash
flutterfire configure --project=YOUR_PROJECT_ID --platforms=android,web --android-package-name=pk.zaraisaathi.zarai_saathi
```

Choose the matching Android app and the web app. The Android application ID is `pk.zaraisaathi.zarai_saathi`. The command generates `lib/firebase_options.dart` using the real Firebase client settings. Ensure any CLI-generated platform config files match the same project.

6. Deploy rules to the **separate records workspace project only**. Do not use this command for the original bilingual app.

```bash
firebase deploy --config firebase.records.json --only firestore:rules,firestore:indexes,storage --project YOUR_PROJECT_ID
```

If prompted by Firebase when deploying Storage rules that access Firestore, enable the required cross-service rules permissions. Review the deployment output. Do not put a service account JSON private key into Flutter.

7. Run the real application (no demo flag):

```bash
flutter run -d chrome --dart-define=RECORDS_WORKSPACE=true
# or for Android:
flutter run --dart-define=RECORDS_WORKSPACE=true
```

If the generated configuration is absent, a setup-required screen appears. There is deliberately no automatic fallback to demo mode.

**Alternative configuration:** The shipped placeholder supports the following compile-time values for Android and web: `FIREBASE_PROJECT_ID`, `FIREBASE_API_KEY`, `FIREBASE_ANDROID_APP_ID`, `FIREBASE_WEB_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_STORAGE_BUCKET`, and optional `FIREBASE_AUTH_DOMAIN`. Prefer FlutterFire CLI generation. Different web/Android API keys may require the generated options approach. Firebase client configuration is not a substitute for database authorization.

### First administrator (trusted operator only)

1. Register a new account using the actual application.
2. In the Firebase console, open Firestore and find `users/{uid}` using the UID in Firebase Authentication.
3. As the trusted project owner, update that document's `role` field from `farmer` to `admin`. Do not change the Auth UID. Sign out and sign back in if needed.
4. Keep the administrator account private. No client-side sign-up can create an administrator or self-grant advisor/facilitator access.

Register other accounts with **Farmer**, **Agriculture advisor**, or **Village facilitator** on the sign-up form. Requested staff roles are initially farmer accounts with a pending request. The admin approves or rejects them in User Management. Once a facilitator is approved, the administrator assigns a farmer to that facilitator. Approved advisors appear in the farmer's advisor directory.

### Browser considerations

Enable appropriate Firebase Auth authorized domains for the production host. Crop photos use authenticated Storage byte downloads, not public tokenized image URLs. If the browser blocks Storage downloads due to CORS, configure your Storage bucket to allow only the actual app origins, following Firebase/Google Cloud's bucket CORS documentation.

Firestore disk persistence is enabled by default on Android and explicitly enabled on compatible browsers. Use `--dart-define=SHARED_DEVICE=true` for web on shared or untrusted devices to use session authentication and skip persistent disk caching. Even on trusted-device mode, avoid using the application on public computers. Browser support varies.

## 3. Run using real Firebase SDKs with local Firebase Emulators

With the shipped **placeholder** `firebase_options.dart` (before FlutterFire configuration), start the local emulators:

```bash
firebase emulators:start --config firebase.records.json --project demo-zaraisaathi
```

Then in another terminal:

```bash
flutter run -d chrome --dart-define=RECORDS_WORKSPACE=true --dart-define=USE_EMULATORS=true
```

On the Android Studio emulator, use the same define and select the emulator device. The default Android host is `10.0.2.2`; web uses localhost. Override the host with `--dart-define=EMULATOR_HOST=HOST` if using a suitable authorized development device. The emulator must be reachable from that device, and debug builds permit local HTTP for this purpose. Do not expose emulator ports publicly.

Use the Emulator UI, usually at http://localhost:4000, to inspect Auth and Firestore and bootstrap the initial admin role. The demo configuration uses the reserved `demo-zaraisaathi` project name; emulator data is isolated from real cloud data. If you already replaced the options file with production FlutterFire settings, use emulator mode with matching project ID and confirm the local emulators are active before signing in.

## 4. What is implemented

| Area | Features |
|---|---|
| Authentication | Email/password registration and login, password visibility, reset email, session listening, profile completion, logout. |
| Farmer | Overview, acreage, active crops, irrigation due, seven-day water chart; editable/searchable/deletable farms, crops, irrigation schedules, water logs, finances, activity history; crop photo attachments. |
| Advisor | Own consultation inbox, threaded replies, resolve conversation; counts for open/resolved. |
| Facilitator | Assigned farmer list and access to the selected farmer's data-entry workspace. |
| Admin | User search, staff requests, approvals/rejections/revocations, facilitator assignment. No client-side admin promotion. |
| Offline | Firestore cached reads, record and conversation write queue, pending/cache metadata. Demo persists local data independently. Login, initial setup, staff approvals, profile edits and photo transfers require connectivity in Firebase mode. |
| UI | Green-and-white theme, centered authentication, wide-screen sidebar, mobile drawer and bottom navigation, dialogs, confirmation, search, empty/loading/error states, usable forms. |
| Storage | Crop attachments in authenticated farmer-scoped paths; size/type checks and protected reads. |

### Scope and constraints
- English interface with clear labels and large touch controls. Full Urdu localization is not included.
- Irrigation schedules are in-app plans and due indicators, not operating system push alarms or sensor automation. Litres are recorded by users, not read from a meter. No fabricated weather forecasts or automated agronomy recommendations.
- Existing records store farm-name snapshots; deleting a farm does not erase historic crop, financial or water records. If a linked farm was removed, relink the record to an existing farm when editing.
- Storage files uploaded but then detached, replaced or canceled may remain in the protected owner directory. For a production rollout, add a privileged cleanup function/lifecycle policy after ensuring files are not referenced by a record.
- Real data isolation is enforced by supplied security rules; demo is only a local classroom preview. Server-denied queued writes are rolled back by Firestore and the app reports the error while the shell is open.
- The original logo or design mockup was not available. The delivered brand mark is a temporary replaceable agricultural symbol, not a claim to reproduce the original logo. Replace `assets/logo.png`, web icons, and Android launcher icons with the genuine supplied logo. The app aesthetic follows the requested green-and-white identity.
- The Android/Web targets are included. iOS and native desktop binaries are outside the requested scope.
- Release signing configuration is for development builds only; configure your own upload key and Android release signing prior to Play Store publishing.

## 5. Test and quality checks on your development computer

```bash
dart format --output=none --set-exit-if-changed lib test tools/domain_smoke.dart
dart tools/domain_smoke.dart
flutter analyze
flutter test
```

For security rules tests, install dependencies and run the Firebase emulator:

```bash
cd rules-tests
npm install
cd ..
firebase emulators:exec --config firebase.records.json --only firestore --project demo-zaraisaathi "npm --prefix rules-tests test"
```

See `docs/TESTING.md` for performed checks versus remaining execution and a full acceptance checklist. Do not publish until the remaining Flutter/Firebase tests pass on your target configuration.

## 6. Production web hosting

After successful Firebase configuration and tests:

```bash
flutter build web --release --dart-define=RECORDS_WORKSPACE=true
firebase deploy --config firebase.records.json --only hosting --project YOUR_PROJECT_ID
```

For local APK build:
```bash
flutter build apk --release --dart-define=RECORDS_WORKSPACE=true
```
For public distribution, configure your own Android signing credentials first. Do not ship the demo flag with a production build.

## 7. Repository structure

```text
ZaraiSaathi/
  lib/
    main.dart                  application startup and session gate
    firebase_options.dart      Firebase options placeholder
    core/models.dart           data models and domain calculations
    data/backend.dart          repository contract
    data/firebase_backend.dart Firebase implementations and queues
    data/demo_backend.dart     labeled local preview implementation
    ui/
      design.dart              theme, shared widgets, feedback
      auth.dart                login, registration, reset, onboarding
      shell.dart               responsive navigation, profile and about
      dashboard.dart           role dashboards, totals and chart
      records.dart             CRUD lists/forms and crop photos
      consultations.dart       farmer-advisor conversation flows
      staff.dart               administrator and facilitator workspaces
  android/                     Android Gradle scaffold
  web/                         Flutter Web scaffold and icons
  assets/                      replaceable brand mark
  firestore.rules              database authorization and validation
  storage.rules                authenticated photo policy
  firebase.json                deployment and emulator configuration
  test/                        Flutter widget/repository tests
  rules-tests/                 Firestore Rules Emulator test suite
  tools/domain_smoke.dart      standalone Dart domain checks
  docs/                        architecture, validation and viva notes
```

No real Firebase credentials or student personal data are included. The interface is built in Flutter; it is not a static dashboard template.

### Farm mapping
The original Flutter app supports optional farm GPS coordinates and Google
Maps satellite links without a map API key. For optional inline satellite
preview and manual acceptance checks, see [Field mapping](docs/FIELD_MAPPING.md).
