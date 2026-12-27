# Architecture and data design

ZaraiSaathi uses a repository/interface pattern so user-interface widgets depend on a common Backend contract rather than directly manipulating Firebase. The Firebase repository implements real Auth, Firestore and Storage operations. The DemoBackend implements the same contract using local SharedPreferences and visible sample data. Domain calculations are independent of Flutter and Firebase.

## System overview

```
 responsive Flutter UI (Android, Web)
             |
 Auth gate -> user profile -> role-based navigation
             |
         Backend interface
        /                  \
 FirebaseBackend         DemoBackend (explicit flag)
  Auth  Firestore Storage  SharedPreferences
   |       |      |
  UID   rules   Storage rules
```

Firebase Auth determines authenticated identity. Firestore user role data controls what the application shows, and Security Rules independently enforce server-side access. The server-side rules—not hidden menu buttons—are the authorization boundary. The first administrator is created only by a trusted Firebase project owner.

## Firestore data model

| Path | Purpose and fields |
|---|---|
| users/{uid} | name, email, phone, district, role, requestedRole, requestStatus, facilitatorId |
| users/{uid}/farms/{farmId} | name, area (acres), district, village, notes, timestamps |
| users/{uid}/crops/{cropId} | farmId, farmName snapshot, name, area, season, planting date, status, notes, photoPath, timestamps |
| users/{uid}/irrigation/{scheduleId} | farmId, farmName, date, water method, planned litres, status, notes, timestamps |
| users/{uid}/water/{logId} | farmId, farmName, date, water method, actual litres, notes, timestamps |
| users/{uid}/expenses/{transactionId} | farmId, farmName, title, type (Income or Expense), amount (PKR), date, notes, timestamps |
| users/{uid}/activities/{activityId} | farmId, farmName, title, date, category, notes, timestamps |
| staff/{advisorUid} | minimal approved advisor directory: name, district, role |
| consultations/{id} | farmerId, farmerName, advisorId, advisorName, subject, status, createdAt, updatedAt |
| consultations/{id}/messages/{id} | senderId, text, createdAt |
| Storage farmPhotos/{farmerUid}/{generatedFilename} | private crop images |

All record dates are date-only ISO strings (YYYY-MM-DD), making planned dates consistent across time zones. Audit timestamps use Firestore server timestamps. Numeric values in records are numbers, not formatted strings. The dashboard derives counts and sums from the user's live snapshots. Water logs reflect actual usage; irrigation plans reflect intended usage.

## Authorization matrix

| Action | Farmer | Advisor | Facilitator | Admin |
|---|---|---|---|---|
| Own profile contact fields | Yes | Yes | Yes | Yes |
| Own agriculture records | Yes | No | No | No |
| Assigned farmer records | No | No | Yes | No |
| Own consultation participant messages | Yes | Yes | No | No |
| Read approved advisor directory | Yes | Yes | Yes | Yes |
| Read other users' private profiles | No | No | Assigned only | Yes |
| Approve/revoke staff roles | No | No | No | Yes |
| Assign farmer to facilitator | No | No | No | Yes |
| Promote user to administrator via client | No | No | No | No |

An auth account creation requires a profile with initial role farmer; requestedRole is separately stored. Role changes are administrator-only and cannot create administrator access. Staff directory writes require the resulting user profile to genuinely be an approved advisor. No broad wildcard permissions are granted. Farm write rules validate allowable fields, number bounds, date structure, statuses, ownership, and immutable creation timestamps. Conversation writes validate membership and sender identity.

## Offline synchronization

Text record writes and conversation writes are enqueued through Firestore's SDK. Snapshots show pending/local state; failed server writes are reverted by the SDK and an error is reported. Record forms do not assume a write received server acknowledgement. Existing data can display from cache; unavailable uncached records cannot be invented. Photos, role changes, password resets and initial registration need connectivity. Browser persistence requires supported IndexedDB and is intended for a trusted device.

## University viva notes

- Dart: typed classes, enums, extensions, asynchronous Futures and Streams, null safety.
- Flutter: stateful/stateless widgets, Material 3, ThemeData, responsive LayoutBuilder, dialogs, form validation, StreamBuilder and FutureBuilder.
- Firebase: authentication, Firestore CRUD and real-time snapshots, server timestamps, Storage images, role-based Security Rules.
- A repository contract separates platform data access from the UI and supports classroom demo and production modes without pretending local data is in Firebase.
- Normalization: farms, crops, logs, conversations and messages are separated into collections; farmName and display names are intentional snapshots for historical context. PKR and litres are explicit units.
- Security: Firestore and Storage rules are checked server-side. Access is scoped to a UID, an approved facilitator assignment or a consultation participant.
