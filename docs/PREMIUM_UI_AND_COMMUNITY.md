# Reference-driven UI and collaboration
The UI follows the original ZaraiSaathi mobile and desktop mockups, not a third-party app clone. Shared theme tokens live in lib/core/theme. Mobile keeps the farmer navigation destinations and adds community access through the drawer and dashboard. Dashboard metrics, administrator signup history and water charts use existing records; no sample measurements are substituted in production.

## Deployment
Use the existing registered Firebase App Check debug token for local testing. Do not commit it. Generate the updated English/Urdu localization files with flutter gen-l10n. Deploy the revised Firestore and Storage rules to the existing project after confirming the selected Firebase project. A configured Storage bucket is needed for optional photos. No SMS or email gateway is added by this UI release.

Community posts, comments and reactions require an active verified account; only farmers can publish posts, react or comment. Community photos are shared with active verified members. Private advisor attachments are available to the requesting farmer, assigned advisor and active administrator; facilitators retain their text consultation workflow. Uploads are limited to 5 MB JPEG, PNG or WebP; the app validates image signatures. Storage paths are private and no public download URL is written to Firestore. Failed writes attempt to remove the uploaded image; administrators may need to clean up orphaned objects following interrupted uploads or deleted records.

The existing features retain their Firebase collections and data model; new optional fields do not require migrating existing documents.
