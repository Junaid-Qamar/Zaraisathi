# ZaraiSaathi release verification

## Automated checks

Run `flutter pub get`, `flutter gen-l10n`, `flutter analyze` and
`flutter test`. GitHub Actions also runs domain checks, the original and
records/demo web builds, Android APK build, and both Firestore rules suites.
The original farmer screen tests use in-memory repositories and a test AI
service; they do not submit a live farming photo or personal data to Gemini.

## Manual acceptance checks (real configured Firebase project)

1. Sign in with a verified farmer account. Verify farm and crop lists,
   creation, edits, deletion confirmations, irrigation planning and recorded
   water analytics using dedicated test records. Do not alter real farmer data.
2. Check role sign-in and restricted navigation using separate farmer,
   advisor, facilitator and administrator test accounts.
3. AI text: ask an agriculture question; wait for a Gemini reply. Confirm
   meaningful text appears and does not duplicate a request on repeated taps.
4. AI crop image: select a JPG, PNG or WebP photo from the gallery (or camera
   on a permitted device). Check the preview, remove and reselect it, then
   submit a crop question and/or photo alone. Try a corrupt/unsupported file
   and a photo over 8 MB, and verify a readable error appears without sending.
5. Switch to Urdu using the existing language preference. Ask in Urdu and
   verify an Urdu reply and right-to-left layout. Switch back to English.
6. Disconnect networking: the AI controls should indicate that internet is
   required. The existing draft/attachment and earlier answer should remain
   visible on the open screen; cached farming records and bundled photos
   remain available where previously cached. Reconnect and retry explicitly.
   Wi-Fi connection alone does not guarantee internet reachability, so an
   actual service error can still be shown when a connection has no internet.
7. Inspect mobile portrait, narrow browser, desktop sidebar, light and dark
   themes. Confirm readable labels and clickable cards. Crop photographs
   are illustrative, not photos of the user's actual farm or a diagnosis.

Use the App Check setup in [FIREBASE_SETUP.md](FIREBASE_SETUP.md). Register
local debug tokens privately and use production attestation for release.
Never commit debug tokens or secret keys.

Product refresh: verify the compact sign-in/sign-up switch, farmer creation,
professional role applications (still admin-approved), language switch,
privacy page, profile appearance settings and password reset. Check water
range selection and crop mix against known records. See FIELD_MAPPING.md for
location and satellite acceptance checks; no real GPS or third-party map call
is made in the automated tests.
