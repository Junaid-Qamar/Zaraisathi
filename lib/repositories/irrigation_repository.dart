import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/irrigation_model.dart';
import 'firestore_write.dart';
import 'stamps.dart';

abstract class IrrigationRepository {
  Stream<List<ScheduleModel>> watchSchedules(String userId);
  Stream<List<WaterRecordModel>> watchRecords(String userId);
  Future<void> saveSchedule(ScheduleModel schedule);
  Future<void> deleteSchedule(String id);

  /// An advisor's change to a planned irrigation.
  Future<void> advise(String scheduleId, DateTime date, String note);

  /// Saves the record and, if given, marks [schedule] as done.
  Future<void> addRecord(WaterRecordModel record, {ScheduleModel? schedule});
  Future<void> deleteRecord(String id);
}

class FirestoreIrrigationRepository implements IrrigationRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _schedules =>
      _db.collection('irrigation_schedules');
  CollectionReference<Map<String, dynamic>> get _records =>
      _db.collection('irrigation_records');

  DateTime _date(Object? value) =>
      value is Timestamp ? value.toDate() : DateTime.now();

  @override
  Stream<List<ScheduleModel>> watchSchedules(String userId) => _schedules
      .where('userId', isEqualTo: userId)
      .snapshots()
      .map((result) => [
            for (final doc in result.docs)
              ScheduleModel(
                id: doc.id,
                userId: userId,
                farmId: doc.data()['farmId'] as String? ?? '',
                cropId: doc.data()['cropId'] as String? ?? '',
                date: _date(doc.data()['date']),
                estimatedLitres:
                    (doc.data()['estimatedLitres'] as num?)?.toDouble() ?? 0,
                completed: doc.data()['status'] == 'completed',
                advisorNote: doc.data()['advisorNote'] as String? ?? '',
              ),
          ]..sort((a, b) => a.date.compareTo(b.date)));

  @override
  Stream<List<WaterRecordModel>> watchRecords(String userId) => _records
      .where('userId', isEqualTo: userId)
      .snapshots()
      .map((result) => [
            for (final doc in result.docs)
              WaterRecordModel(
                id: doc.id,
                userId: userId,
                farmId: doc.data()['farmId'] as String? ?? '',
                cropId: doc.data()['cropId'] as String? ?? '',
                date: _date(doc.data()['date']),
                litres: (doc.data()['litres'] as num?)?.toDouble() ?? 0,
                isEstimate: doc.data()['isEstimate'] == true,
                notes: doc.data()['notes'] as String? ?? '',
              ),
          ]..sort((a, b) => b.date.compareTo(a.date)));

  @override
  Future<void> saveSchedule(ScheduleModel s) {
    final isNew = s.id.isEmpty;
    final doc = _schedules.doc(isNew ? null : s.id);
    final data = <String, dynamic>{
      'userId': s.userId,
      'farmId': s.farmId,
      'cropId': s.cropId,
      'date': Timestamp.fromDate(s.date),
      'estimatedLitres': s.estimatedLitres,
      'status': s.completed ? 'completed' : 'scheduled',
      ...stamps(isNew: isNew),
    };
    return finishWrite(isNew ? doc.set(data) : doc.update(data));
  }

  @override
  Future<void> advise(String scheduleId, DateTime date, String note) =>
      _db.runTransaction<void>((transaction) async {
        final ref = _schedules.doc(scheduleId);
        final schedule = await transaction.get(ref);
        if (!schedule.exists || schedule.data()?['status'] != 'scheduled') {
          throw StateError('Schedule no longer available');
        }
        transaction.update(ref, {'date': Timestamp.fromDate(date),
          'advisorNote': note, ...stamps(isNew: false)});
      }, timeout: const Duration(seconds: 20));

  @override
  Future<void> deleteSchedule(String id) =>
      finishWrite(_schedules.doc(id).delete());

  @override
  Future<void> addRecord(WaterRecordModel r, {ScheduleModel? schedule}) {
    final batch = _db.batch();
    batch.set(_records.doc(), <String, dynamic>{
      'userId': r.userId,
      'farmId': r.farmId,
      'cropId': r.cropId,
      'date': Timestamp.fromDate(r.date),
      'litres': r.litres,
      'isEstimate': r.isEstimate,
      'notes': r.notes,
      ...stamps(isNew: true),
    });
    if (schedule != null) {
      batch.update(_schedules.doc(schedule.id), {
        'status': 'completed',
        ...stamps(isNew: false),
      });
    }
    return finishWrite(batch.commit());
  }

  @override
  Future<void> deleteRecord(String id) =>
      finishWrite(_records.doc(id).delete());
}
