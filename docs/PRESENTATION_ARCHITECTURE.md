# ZaraiSaathi — software architecture and viva guide

## Product goal

Help Pakistani farmers manage field records, crop cycles, irrigation and water use, communicate with approved agriculture advisors, and coordinate village water. English and Urdu are supported. No soil sensor is required; sensor integration is explicitly future work.

## Frontend (Dart / Flutter)

The real app starts at `lib/main.dart`, uses GoRouter and Provider with dependency injection via GetIt. Components are reused rather than duplicating entire screens.

| Module | Source | Responsibility |
| --- | --- | --- |
| Design system | `lib/core/theme/app_theme.dart`, `lib/widgets/common/workspace_panels.dart` | Color, typography, grids, sections and adaptive desktop/mobile panels |
| Authentication and account | `lib/views/auth`, `lib/views/settings`, `lib/viewmodels/auth_viewmodel.dart` | Registration, email verification, staff approval, profile, privacy, preferences |
| Farmer | `lib/views/farmer`, `lib/viewmodels`, `lib/widgets/charts` | Farms, crops, irrigation schedules, real water records, weather and graphs |
| Advisor | `lib/views/advisor`, `lib/views/shared/request_view.dart` | Approved-advisor selection, consultation inbox and two-way threads |
| Facilitator | `lib/views/facilitator` | Assigned-farmer workspace and shared village water coordination |
| Administrator | `lib/views/admin` | Staff approval, account role/access and content management |
| Notifications | `lib/widgets/common/conversation_notifications.dart`, `lib/views/shared/water_alerts_view.dart` | Live unread conversation activity, water alerts and opt-in settings |

## Backend and data flow

```text
Flutter screen → ViewModel / controller → repository → Firebase SDK
         ↑                                      ↓
         └────────── state + Firestore snapshot stream ──────────┘
```

- Firebase Authentication establishes identity; a user profile contains role and approval status. The Firestore security rules are the authoritative authorization boundary. Navigation checks alone are not relied on.
- Cloud Firestore stores structured farm/crop records, schedules, water logs, profiles, advisor requests and responses. Repositories encapsulate reads/writes; transactions enforce consistency in workflows.
- Advisor chat: a selected approved advisor receives a question; both authorized parties can reply. A message and its thread status update commit together. The conversation listens to snapshot streams, preserves an unsent draft on rejection and separates sender/time. A closed thread rejects subsequent messages.
- Notifications: in-app conversation activity is derived from the latest incoming thread status, independent of the optional Cloud Functions deployment. Device-local read markers are scoped to the signed-in UID. Persisted irrigation/village alerts are loaded through a separate notification repository, included in the bell and can be marked read. This is not a full message history or a push delivery guarantee.
- Cloud Functions in `functions/` optionally produce scheduled/app-triggered alerts; email requires deployed functions, the configured email extension and consent. SMS and physical IoT sensors are not implemented.
- Firebase AI Logic invokes Gemini for advisory questions/photos, protected by App Check. A registered local development token is reused by the Windows launcher; production uses real attestation. AI suggestions are not a diagnosis or measured soil moisture.
- Open-Meteo forecasts use a rounded coordinate after user consent. Actual forecast highs/lows, rain chance and ET₀ feed charts and estimated water balance; estimates remain distinct from water records. Satellite view opens the saved point in a map, not an NDVI or soil measurement.
- Firestore cache gives access to available cached data offline. Online-only administrative transactions, chat and Gemini indicate connection errors instead of claiming success.

## Demonstration sequence

1. Sign in as administrator, review/approve a test staff account.
2. Farmer: open dashboard, add farm, save location, add crop, schedule irrigation and record actual water.
3. Open Water intelligence, load forecast, show temperature ranges and compare water records.
4. Select an approved advisor and send a question. In a separate browser profile, sign in as that advisor, open notification, reply; return to farmer, read notification and send follow-up.
5. Test Gemini with existing stable launcher configuration; no secrets on the projector.
6. Facilitator: open an assigned farmer to review farm/water records, switch back to staff and review village water turns.
7. Edit profile, switch Urdu/dark mode, resize window.

## Testing scope

The Flutter CI performs localization generation, static analysis, widget/unit tests and web/Android builds. Firestore emulator tests exercise the actual rules for allowed and denied role workflows. Live Firebase project configuration (rules deployment, App Check registration and optional email delivery) must still be verified on the owner's device. The records demo workspace remains separate from the real application.
