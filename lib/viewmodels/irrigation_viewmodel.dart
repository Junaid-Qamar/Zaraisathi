import 'dart:async';

import '../models/irrigation_model.dart';
import '../repositories/irrigation_repository.dart';
import 'list_viewmodel.dart';

/// Schedules are the main list; water records are a second stream.
class IrrigationViewModel extends ListViewModel<ScheduleModel> {
  IrrigationViewModel(this._repository, this.userId)
      : super(_repository.watchSchedules(userId)) {
    _recordSubscription = _repository.watchRecords(userId).listen(
      (records) {
        _records = records;
        _recordsLoading = false;
        _recordsHasError = false;
        notifyListeners();
      },
      onError: (Object error) {
        _recordsLoading = false;
        _recordsHasError = true;
        notifyListeners();
      },
    );
  }

  final IrrigationRepository _repository;
  final String userId;

  late final StreamSubscription<List<WaterRecordModel>> _recordSubscription;
  List<WaterRecordModel> _records = [];
  bool _recordsLoading = true;
  bool _recordsHasError = false;
  bool get recordsLoading => _recordsLoading;
  bool get recordsHasError => _recordsHasError;

  /// Newest first.
  List<WaterRecordModel> get records => _records;

  /// Planned and not yet done, soonest first.
  List<ScheduleModel> get upcoming =>
      items.where((s) => !s.completed).toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  ScheduleModel? scheduleById(String id) {
    for (final plan in items) { if (plan.id == id) return plan; }
    return null;
  }

  DateTime? lastIrrigation(String cropId) {
    for (final record in _records) {
      if (record.cropId == cropId) return record.date;
    }
    return null;
  }

  Future<bool> saveSchedule(ScheduleModel schedule) =>
      write(() => _repository.saveSchedule(schedule));

  Future<bool> advise(ScheduleModel schedule,
          {required DateTime date, required String note}) =>
      write(() => _repository.advise(schedule.id, date, note));

  Future<bool> deleteSchedule(String id) =>
      write(() => _repository.deleteSchedule(id));

  Future<bool> addRecord(WaterRecordModel record, {ScheduleModel? schedule}) =>
      write(() => _repository.addRecord(record, schedule: schedule));

  /// Marks a plan as done using the estimated amount.
  Future<bool> complete(ScheduleModel schedule) => addRecord(
        WaterRecordModel(
          userId: userId,
          farmId: schedule.farmId,
          cropId: schedule.cropId,
          date: DateTime.now(),
          litres: schedule.estimatedLitres,
          isEstimate: true,
        ),
        schedule: schedule,
      );

  Future<bool> deleteRecord(String id) =>
      write(() => _repository.deleteRecord(id));

  @override
  void dispose() {
    _recordSubscription.cancel();
    super.dispose();
  }
}
