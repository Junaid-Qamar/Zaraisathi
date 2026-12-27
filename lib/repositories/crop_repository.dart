import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/crop_model.dart';
import 'firestore_write.dart';
import 'stamps.dart';

abstract class CropRepository {
  Stream<List<CropModel>> watchCrops(String userId);
  Future<void> save(CropModel crop);
  Future<void> delete(String cropId);
}

class FirestoreCropRepository implements CropRepository {
  CollectionReference<Map<String, dynamic>> get _crops =>
      FirebaseFirestore.instance.collection('crops');

  @override
  Stream<List<CropModel>> watchCrops(String userId) => _crops
      .where('userId', isEqualTo: userId)
      .snapshots()
      .map((result) => result.docs.map(_fromDoc).toList()
        // Newest planting first.
        ..sort((a, b) => b.plantingDate.compareTo(a.plantingDate)));

  CropModel _fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    DateTime date(Object? value) =>
        value is Timestamp ? value.toDate() : DateTime.now();
    final history = data['stageDates'] as Map<String, dynamic>? ?? {};

    return CropModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      farmId: data['farmId'] as String? ?? '',
      type: CropType.values.asNameMap()[data['type']] ?? CropType.other,
      customName: data['customName'] as String? ?? '',
      area: (data['area'] as num?)?.toDouble() ?? 0,
      plantingDate: date(data['plantingDate']),
      harvestDate: date(data['harvestDate']),
      stage:
          GrowthStage.values.asNameMap()[data['stage']] ?? GrowthStage.sowing,
      stageDates: {
        for (final entry in history.entries)
          if (GrowthStage.values.asNameMap()[entry.key] case final stage?)
            stage: date(entry.value),
      },
      irrigationNeeds: data['irrigationNeeds'] as String? ?? '',
      notes: data['notes'] as String? ?? '',
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  @override
  Future<void> save(CropModel crop) {
    final isNew = crop.id.isEmpty;
    final doc = _crops.doc(isNew ? null : crop.id);
    final data = <String, dynamic>{
      'userId': crop.userId,
      'farmId': crop.farmId,
      'type': crop.type.name,
      'customName': crop.customName,
      'category': crop.category.name,
      'area': crop.area,
      'plantingDate': Timestamp.fromDate(crop.plantingDate),
      'harvestDate': Timestamp.fromDate(crop.harvestDate),
      'stage': crop.stage.name,
      'stageDates': {
        for (final entry in crop.stageDates.entries)
          entry.key.name: Timestamp.fromDate(entry.value),
      },
      'irrigationNeeds': crop.irrigationNeeds,
      'notes': crop.notes,
      ...stamps(isNew: isNew),
    };
    return finishWrite(isNew ? doc.set(data) : doc.update(data));
  }

  @override
  Future<void> delete(String cropId) => finishWrite(_crops.doc(cropId).delete());
}
