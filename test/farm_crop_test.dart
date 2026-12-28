import 'package:flutter_test/flutter_test.dart';
import 'package:zarai_saathi/core/utils/validators.dart';
import 'package:zarai_saathi/models/crop_model.dart';
import 'package:zarai_saathi/models/farm_model.dart';
import 'package:zarai_saathi/repositories/farm_repository.dart';
import 'package:zarai_saathi/services/location/farm_location.dart';
import 'package:zarai_saathi/viewmodels/farm_viewmodel.dart';
import 'package:zarai_saathi/viewmodels/farmer_dashboard_viewmodel.dart';

const farm = FarmModel(
  id: 'f1',
  userId: 'u1',
  name: 'North field',
  village: 'Chak 5',
  district: 'D',
  province: 'Punjab',
  area: 16,
  unit: LandUnit.kanal,
  soil: SoilType.loam,
  waterSource: WaterSource.canal,
);

final crop = CropModel(
  id: 'c1',
  userId: 'u1',
  farmId: 'f1',
  type: CropType.wheat,
  area: 8,
  plantingDate: DateTime(2026, 11),
  harvestDate: DateTime(2027, 4),
  stage: GrowthStage.sowing,
);

class FakeFarmRepository implements FarmRepository {
  @override
  Stream<List<FarmModel>> watchFarms(String userId) => Stream.value([farm]);
  @override
  Future<void> saveLocation(String farmId, FarmCoordinates point) async {}
  @override
  Future<void> save(FarmModel farm, {bool confirmLocation = false}) async => throw Exception('denied');
  @override
  Future<void> delete(String farmId, List<String> cropIds) async {}
}

void main() {
  test('dashboard converts kanal to acres', () {
    final summary = FarmerDashboardViewModel(const [farm], [crop]);
    expect(farm.areaInAcres, 2);
    expect(summary.cultivatedAcres, 1);
    expect(summary.activeCrops, 1);
  });

  test('harvested crops are not active', () {
    final done = crop.withStage(GrowthStage.harvested, DateTime(2027, 4));
    expect(done.isActive, isFalse);
    expect(done.progress, 1);
  });

  test('crop cannot be larger than the farm', () {
    expect(Validators.cropArea('20', 16), ValidationError.areaTooLarge);
    expect(Validators.cropArea('0', 16), ValidationError.invalidNumber);
    expect(Validators.cropArea('16', 16), isNull);
  });

  test('farm search, soil filter and failed save', () async {
    final viewModel = FarmViewModel(FakeFarmRepository(), 'u1');
    await Future<void>.delayed(Duration.zero);
    viewModel.search('chak');
    expect(viewModel.visibleFarms, hasLength(1));
    viewModel.filterBySoil(SoilType.clay);
    expect(viewModel.visibleFarms, isEmpty);
    expect(await viewModel.save(farm), isFalse);
    viewModel.dispose();
  });
}
