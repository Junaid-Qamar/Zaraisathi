/// A planned irrigation.
class ScheduleModel {
  const ScheduleModel({
    this.id = '',
    required this.userId,
    required this.farmId,
    required this.cropId,
    required this.date,
    required this.estimatedLitres,
    this.completed = false,
    this.advisorNote = '',
  });

  final String id;
  final String userId;
  final String farmId;
  final String cropId;
  final DateTime date;
  final double estimatedLitres;
  final bool completed;
  final String advisorNote;

  ScheduleModel rescheduled(DateTime newDate) => ScheduleModel(
        id: id,
        userId: userId,
        farmId: farmId,
        cropId: cropId,
        date: newDate,
        estimatedLitres: estimatedLitres,
        completed: completed,
        advisorNote: advisorNote,
      );
}

/// Water that was actually applied.
class WaterRecordModel {
  const WaterRecordModel({
    this.id = '',
    required this.userId,
    required this.farmId,
    required this.cropId,
    required this.date,
    required this.litres,
    required this.isEstimate,
    this.notes = '',
  });

  final String id;
  final String userId;
  final String farmId;
  final String cropId;
  final DateTime date;
  final double litres;

  /// True when the amount is the app's estimate, not the farmer's figure.
  final bool isEstimate;
  final String notes;
}
