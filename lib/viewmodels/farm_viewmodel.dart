import '../models/farm_model.dart';
import '../services/location/farm_location.dart';
import '../repositories/farm_repository.dart';
import 'list_viewmodel.dart';

class FarmViewModel extends ListViewModel<FarmModel> {
  FarmViewModel(this._repository, this.userId)
      : super(_repository.watchFarms(userId));

  final FarmRepository _repository;
  final String userId;

  String _query = '';
  SoilType? _soilFilter;
  SoilType? get soilFilter => _soilFilter;

  List<FarmModel> get visibleFarms {
    final query = _query.trim().toLowerCase();
    return items.where((farm) {
      final matchesText = query.isEmpty ||
          farm.name.toLowerCase().contains(query) ||
          farm.village.toLowerCase().contains(query);
      return matchesText && (_soilFilter == null || farm.soil == _soilFilter);
    }).toList();
  }

  FarmModel? byId(String id) {
    for (final farm in items) {
      if (farm.id == id) return farm;
    }
    return null;
  }

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  void filterBySoil(SoilType? soil) {
    _soilFilter = soil;
    notifyListeners();
  }

  Future<bool> save(FarmModel farm, {bool confirmLocation = false}) =>
      write(() => _repository.save(farm, confirmLocation: confirmLocation));

  Future<bool> saveLocation(String farmId, FarmCoordinates point) =>
      write(() => _repository.saveLocation(farmId, point));

  Future<bool> delete(String farmId, List<String> cropIds) =>
      write(() => _repository.delete(farmId, cropIds));
}
