import '../models/crop_model.dart';
import '../repositories/crop_repository.dart';
import 'list_viewmodel.dart';

class CropViewModel extends ListViewModel<CropModel> {
  CropViewModel(this._repository, this.userId)
      : super(_repository.watchCrops(userId));

  final CropRepository _repository;
  final String userId;

  bool _showHistory = false;
  bool get showHistory => _showHistory;

  List<CropModel> get visibleCrops =>
      items.where((crop) => crop.isActive != _showHistory).toList();

  List<CropModel> forFarm(String farmId) =>
      items.where((crop) => crop.farmId == farmId).toList();

  CropModel? byId(String id) {
    for (final crop in items) {
      if (crop.id == id) return crop;
    }
    return null;
  }

  void setShowHistory(bool value) {
    _showHistory = value;
    notifyListeners();
  }

  Future<bool> save(CropModel crop) => write(() => _repository.save(crop));

  Future<bool> advanceStage(CropModel crop) {
    if (!crop.isActive) return Future.value(false);
    final next = GrowthStage.values[crop.stage.index + 1];
    return save(crop.withStage(next, DateTime.now()));
  }

  Future<bool> delete(String cropId) =>
      write(() => _repository.delete(cropId));
}
