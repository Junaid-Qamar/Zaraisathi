import '../models/crop_model.dart';
import '../models/farm_model.dart';

/// One line of the "recent activity" list.
class Activity {
  const Activity({this.farm, this.crop, required this.time});

  final FarmModel? farm;
  final CropModel? crop;
  final DateTime time;
}

/// The numbers shown on the dashboard, calculated from farms and crops.
class FarmerDashboardViewModel {
  const FarmerDashboardViewModel(this.farms, this.crops);

  final List<FarmModel> farms;
  final List<CropModel> crops;

  int get totalFarms => farms.length;

  int get activeCrops => crops.where((crop) => crop.isActive).length;

  /// Land under crops that are not yet harvested, in acres.
  double get cultivatedAcres {
    final farmsById = {for (final farm in farms) farm.id: farm};
    var total = 0.0;
    for (final crop in crops.where((crop) => crop.isActive)) {
      final farm = farmsById[crop.farmId];
      if (farm == null || farm.area == 0) continue;
      total += farm.areaInAcres * (crop.area / farm.area);
    }
    return total;
  }

  List<Activity> get recent {
    final now = DateTime.now();
    final all = [
      for (final farm in farms)
        Activity(farm: farm, time: farm.updatedAt ?? now),
      for (final crop in crops)
        Activity(crop: crop, time: crop.updatedAt ?? now),
    ]..sort((a, b) => b.time.compareTo(a.time));
    return all.take(5).toList();
  }
}
