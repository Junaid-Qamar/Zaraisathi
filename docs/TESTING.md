# Validation record and acceptance checklist

## Checks performed in the delivery workspace

| Check | Result |
|---|---|
| Dart source parsing via Dart 3.7.2 formatter | Passed |
| Standalone domain checks (pure Dart) | 10 passed |
| JSON/YAML/XML and JavaScript syntax | Passed |
| ZIP integrity | Verified via archive integrity check during packaging |
| Flutter dependency resolution, flutter analyze, widget tests, Flutter Web build, Android APK build | Not executed successfully; execution environment security review blocked the Flutter process |
| Firestore and Storage rules deployment and live service tests | Not executed; no live Firebase project/credentials supplied |
| Firebase Emulator Rules tests | Provided; not executed in the delivery workspace |
| Comparison to original UI and logo | Original implementation and logo were not available; recreated the described green-and-white brand direction |

The source should be verified on the development computer before submission. The Flutter build and Firebase end-to-end workflow are not represented as passing tests. The included demo data is local sample data.

## Acceptance checklist

### Auth and access
- [ ] Create a farmer using a unique email, then sign out and sign back in.
- [ ] Confirm invalid email/password display helpful errors.
- [ ] Use forgot password with a configured email provider.
- [ ] Confirm sign-up as advisor/facilitator creates a pending staff request, not staff privileges.
- [ ] Bootstrap initial admin using trusted Firebase Console, approve the requested advisor and facilitator.
- [ ] Confirm attempting to assign role directly from a non-admin client fails under Security Rules.
- [ ] Confirm a second farmer cannot read or change the first farmer's records.

### Farm management
- [ ] Add, search, edit and delete a farm.
- [ ] Add a crop linked to an existing farm, change its status/season, and upload a small JPG/PNG.
- [ ] Validate empty text, negative acreage and invalid numeric input are rejected.
- [ ] Add irrigation schedule, mark completed, confirm due total changes.
- [ ] Log water consumption and verify seven-day chart and total litres.
- [ ] Record both income and expense, confirm net income and search all records.
- [ ] Add activity history, edit it, and delete an entry using confirmation.

### Consultation and administration
- [ ] Farmer opens a consultation with approved advisor; advisor signs in and sees that thread.
- [ ] Reply from each party and see message update without manual refresh.
- [ ] Resolve, confirm further messaging is disabled.
- [ ] Other farmers/advisors cannot read or post to that thread.
- [ ] Admin assigns farmer to approved facilitator; assigned facilitator opens and edits records.
- [ ] Revoke facilitator role or remove assignment; verify further server-side access denied.
- [ ] Confirm admin cannot directly read farmer record paths unless acting through a separately authorized trusted backend.

### Offline and responsive UI
- [ ] Sign in online, open farm records, disable connectivity and reopen cached records.
- [ ] Add or edit an existing record while offline, see pending indicator, then restore network and check Firebase.
- [ ] Reload the same trusted browser and verify persistent cache where supported.
- [ ] Confirm fresh sign-in without internet and photo upload without internet fail appropriately.
- [ ] Test Android 360dp, 412dp and tablet; web 375, 768, 1024 and 1440px widths.
- [ ] Inspect bottom nav/drawer/sidebar and dialogs for clipping, readable labels and usable buttons.
- [ ] Run the build commands and test on a real phone before presenting or distributing.

## Demo presentation script

1. Launch demo; choose Farmer. Point out the role-specific dashboard and record totals.
2. Add a farm, add a crop, set today's irrigation, then log water. Observe overview values update.
3. Add a financial transaction and see net income. Ask an advisor a question.
4. Sign out and choose Advisor. Reply to the consultation and resolve it.
5. Sign out and choose Village facilitator. Open Ali Hassan's assigned workspace and edit a record.
6. Sign out and choose Administrator. Approve Hina Ahmed's pending advisor request and inspect farmer assignment.
7. Explain that quick demo mode demonstrates the UI and local operations, while the Firebase project or emulator is needed to demonstrate genuine backend authentication, authorization and synchronized storage.
