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

       firebase deploy --only firestore --project YOUR_PROJECT_ID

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

1. Firebase console > your project > **AI Logic** (under AI) > **Get started**.
2. Choose **Gemini Developer API** (works on the free Spark plan, with limits).
3. Let it enable the APIs. Do not paste any API key into the app.

Model names are in `lib/services/ai/ai_service.dart`. Google retires models, so
update them if the AI stops answering.
