# ZaraiSaathi Water Intelligence

The original Flutter/Firebase app now provides a location-based seven-day forecast,
three-day indicative crop water balance, same-crop recorded water comparisons,
satellite location links, and a private village water coordination workspace.
These are independent of Gemini; the farmer can send an editable forecast summary
to an advisor or open Gemini and explicitly submit it. Advisor access remains
limited to assigned farmers. The sensor card is intentionally **Coming soon**.

## 1. Update and run the Flutter app

From the repository root:

    flutter pub get
    flutter gen-l10n
    firebase deploy --config firebase.json --only firestore:rules --project YOUR_PROJECT_ID

Keep the same Firebase/App Check configuration used by the original app.
Use `firebase.json`, NOT `firebase.records.json`. Add or edit a farm's saved
coordinates, open Water intelligence, and tap Load forecast. It calls
Open-Meteo at https://api.open-meteo.com/v1/forecast with rounded coordinates,
seven daily forecasts and Asia/Karachi timezone. It does not send identity,
farm name, or exact location. Weather needs an internet connection; failure
shows an error rather than demo weather. The free public Open-Meteo API is
intended for non-commercial evaluation; confirm provider terms and configure
an appropriate service for production.

## 2. Automatic background notification setup (optional)

The app's manual forecast, water comparison, village records, and normal advisor
communication work without the new functions. In-app server alerts require
deploying these functions to your own Firebase project. Deployment uses the
Blaze billing plan and may incur charges; do not deploy into a demo project or
enable billing without approval.

    npm install --prefix functions
    npm test --prefix functions
    firebase deploy --config firebase.json --only functions:water-automation --project YOUR_PROJECT_ID

The schedule runs at 06:00 Pakistan time, only for farmers who enable alerts from
Water alerts. It analyzes farms with coordinates and active crops, uses the
three-day forecast/ET0, checks upcoming irrigation, and notifies upcoming
recorded water turns. The forecast fetch is cached by rounded grid per run.
The advisor request and response triggers create private inbox items. Alert IDs
deduplicate retries; clients may mark a message read, never create notifications.
The deployment does not accept client-supplied email destinations.

## 3. Optional verified email delivery

The server writes a generic notification into the private `mail` collection
only when `WATER_EMAIL_QUEUE_ENABLED=true`, the recipient opts in, and Firebase
Auth supplies a verified email. Default is false. To actually deliver email:

- Install and configure Firebase's Trigger Email extension (collection: mail),
  with your own SMTP provider and sender. See
  https://firebase.google.com/docs/extensions/official/firestore-send-email
- Configure its service account and costs in your own Firebase Console. The
  Firestore rules deny all direct client reads and writes to the mail outbox.
- Set the non-secret parameter WATER_EMAIL_QUEUE_ENABLED=true during functions
  deployment (or in the ignored functions/.env.YOUR_PROJECT_ID).
- Redeploy functions, enable email in the user's Water alerts preferences, and
  test with a verified account.

No email provider credentials are included or needed for the app's normal tools.
No external messages are delivered until an administrator configures the
extension. SMS is not enabled: phone numbers in the current registration
form are unverified. A future SMS system requires verified numbers, opt-in,
and a provider account.

## 4. Model and limitations

The estimate is atmospheric crop demand (three-day reference ET0 times an
illustrative crop/stage coefficient, less 50% of forecast precipitation,
clamped to zero). The quantity in litres is net water over the entered
crop area, not gross irrigation volume or a measured field condition.
Coefficients and rainfall adjustment are unvalidated local assumptions;
rice, generic crops and invalid areas have no estimate. Do not change
irrigation solely from this number; verify root-zone moisture and consult
a local agriculture advisor. The previous vs latest 14 completed days
comparison excludes estimated volumes and requires recorded values in both
periods. A lower recorded total is not proof of water savings.

The village workspace lets assigned facilitators record turns and resolve
reported shortages/leakage; farmers can report issues and mark a turn complete.
It does not modify official canal allocations or expose another farmer's
phone number/records. Satellite links show imagery, not NDVI or measured
moisture. Soil sensors and automatic pump control are intentionally not active.

## 5. Tests

    flutter analyze --no-fatal-infos
    flutter test
    npm test --prefix functions
    firebase emulators:exec --only firestore --config firebase.json --project demo-zaraisaathi "npm --prefix rules-tests run test:original"

The weather widget tests use deterministic forecast fixtures to avoid dependence
on internet availability. The emulator tests cover consent and cross-role
permissions. Live weather availability, scheduled Cloud Function execution,
SMTP delivery and actual farm water savings must be verified after deployment.
