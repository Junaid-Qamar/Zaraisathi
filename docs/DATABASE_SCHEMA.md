# Firestore schema

Most documents carry `createdAt`, `createdBy`, `updatedAt`, `updatedBy`.
The `advisors` directory does not.

| Collection | Main fields |
|---|---|
| users/{uid} | name, phone, village, district, email, role, status, advisorId, facilitatorId, consent |
| farms | userId, name, location, area, unit, soil, water source |
| crops | userId, farmId, type, area, planting date, stage |
| irrigation_schedules | userId, farmId, cropId, date, estimatedLitres, status, advisorNote |
| irrigation_records | userId, farmId, cropId, date, litres, isEstimate, notes |
| advisor_requests | farmerId, farmerName, advisorId, category, question, status |
| advisor_responses | requestId, farmerId, advisorId, message |
| advisors/{uid} | name, district |
| announcements, villages, guidance_categories, activity_logs | title, detail, tag |

The exact field names for farms and crops are in their repository files.
Relations: user 1-N farms, farm 1-N crops, crop 1-N schedules and records.
No composite indexes are needed because queries use equality filters only.
Access rules are in `firebase/firestore.rules`.
