import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/farm_model.dart';
import '../services/location/farm_location.dart';
import 'firestore_write.dart';
import 'stamps.dart';

abstract class FarmRepository {
  Stream<List<FarmModel>> watchFarms(String userId);
  Future<void> save(FarmModel farm, {bool confirmLocation = false});
  Future<void> saveLocation(String farmId, FarmCoordinates point);

  /// Deletes the farm together with its crops.
  Future<void> delete(String farmId, List<String> cropIds);
}

class FirestoreFarmRepository implements FarmRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  @override
  Stream<List<FarmModel>> watchFarms(String userId) => _db
      .collection('farms')
      .where('userId', isEqualTo: userId)
      .snapshots()
      .map((result) => result.docs.map(_fromDoc).toList()
        ..sort((a, b) => a.name.compareTo(b.name)));

  FarmModel _fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return FarmModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      name: data['name'] as String? ?? '',
      village: data['village'] as String? ?? '',
      district: data['district'] as String? ?? '',
      province: data['province'] as String? ?? '',
      area: (data['area'] as num?)?.toDouble() ?? 0,
      unit: LandUnit.values.asNameMap()[data['unit']] ?? LandUnit.acre,
      soil: SoilType.values.asNameMap()[data['soil']] ?? SoilType.unknown,
      waterSource: WaterSource.values.asNameMap()[data['waterSource']] ??
          WaterSource.other,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      // Null for a moment while the server timestamp is pending.
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  @override
  Future<void> save(FarmModel farm, {bool confirmLocation = false}) {
    if ((farm.latitude != null || farm.longitude != null) &&
        FarmCoordinates.fromValues(farm.latitude, farm.longitude) == null) {
      throw ArgumentError('Invalid coordinate pair');
    }
    final isNew = farm.id.isEmpty;
    final doc = _db.collection('farms').doc(isNew ? null : farm.id);
    final data = <String, dynamic>{
      'userId': farm.userId,
      'name': farm.name,
      'village': farm.village,
      'district': farm.district,
      'province': farm.province,
      'area': farm.area,
      'unit': farm.unit.name,
      'soil': farm.soil.name,
      'waterSource': farm.waterSource.name,
      'latitude': farm.latitude,
      'longitude': farm.longitude,
      ...stamps(isNew: isNew),
    };
    // New/changed coordinates require an acknowledged server write, not merely
    // a local pending write. Other farm edits retain offline synchronization.
    if (confirmLocation) {
      return _db.runTransaction<void>((transaction) async {
        if (isNew) {
          transaction.set(doc, data);
        } else {
          final existing = await transaction.get(doc);
          if (!existing.exists) throw StateError('Farm no longer exists');
          transaction.update(doc, data);
        }
      }, timeout: const Duration(seconds: 20), maxAttempts: 1);
    }
    return finishWrite(isNew ? doc.set(data) : doc.update(data));
  }

  @override
  Future<void> saveLocation(String farmId, FarmCoordinates point) {
    final doc = _db.collection('farms').doc(farmId);
    return _db.runTransaction<void>((transaction) async {
      final existing = await transaction.get(doc);
      if (!existing.exists) throw StateError('Farm no longer exists');
      transaction.update(doc, {
        'latitude': point.latitude,
        'longitude': point.longitude,
        ...stamps(isNew: false),
      });
    }, timeout: const Duration(seconds: 20), maxAttempts: 1);
  }

  @override
  Future<void> delete(String farmId, List<String> cropIds) {
    // A batch: everything is deleted, or nothing is.
    final batch = _db.batch();
    for (final cropId in cropIds) {
      batch.delete(_db.collection('crops').doc(cropId));
    }
    batch.delete(_db.collection('farms').doc(farmId));
    return finishWrite(batch.commit());
  }
}
