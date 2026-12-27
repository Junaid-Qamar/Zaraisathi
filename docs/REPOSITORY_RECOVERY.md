# Repository recovery and verification

This repository had two overlapping apps. Both sets of source files and features are retained; the original branded, bilingual MVVM application is now the default entrypoint. The separate records workspace remains available with explicit flags.

## Run

```sh
flutter pub get
flutter gen-l10n
flutter run -d chrome --dart-define=USE_EMULATORS=true
```

First start `firebase emulators:start --project demo-zaraisaathi` in another terminal. The default Firebase deployment file points to the original app's existing rules and data schema. Do not deploy to a live Firebase project just to try the app.

The original Android application ID is `pk.zaraisaathi.zaraisaathi`. Existing Android Firebase client settings are retained. For real web use, configure FlutterFire or supply the Firebase options listed in the existing README. The Firebase SDK uses an explicitly configured emulator in testing. Live login, mail, Storage and AI require the actual project and its settings; App Check must be configured where enforced.

The existing English demo can be opened with `flutter run -d chrome --dart-define=DEMO_MODE=true`. For the alternate records workspace with its own Firebase project, set `RECORDS_WORKSPACE=true`, configure that project separately, and use `firebase.records.json` for its rules. Do not use both schemas against the same production data; the user profile contracts differ.

## Quality gate

GitHub Actions runs localization generation, analyzer, widget/unit/domain checks, two web builds, Android debug build and emulator rules tests for both the original and records workspaces. This is a debug artifact, not a signed Play Store release. Tests do not prove the real Firebase project or on-device browser behavior; verify those with authorized development credentials before release. No Firebase rules were deployed by this repair.

Dashboard improvements retain the original village image, logo, agricultural colors, navigation, metrics, AI and advisor features, and Urdu translations. Metric and action tiles fit available width and report data errors instead of inventing statistics.
