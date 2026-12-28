import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:zarai_saathi/core/localization/generated/app_localizations.dart';
import 'package:zarai_saathi/core/routes/app_routes.dart';
import 'package:zarai_saathi/core/theme/app_theme.dart';
import 'package:zarai_saathi/models/crop_model.dart';
import 'package:zarai_saathi/models/farm_model.dart';
import 'package:zarai_saathi/models/irrigation_model.dart';
import 'package:zarai_saathi/repositories/auth_repository.dart';
import 'package:zarai_saathi/repositories/crop_repository.dart';
import 'package:zarai_saathi/repositories/farm_repository.dart';
import 'package:zarai_saathi/services/location/farm_location.dart';
import 'package:zarai_saathi/repositories/irrigation_repository.dart';
import 'package:zarai_saathi/repositories/user_repository.dart';
import 'package:zarai_saathi/services/ai/ai_photo.dart';
import 'package:zarai_saathi/services/ai/ai_service.dart';
import 'package:zarai_saathi/services/connectivity_service.dart';
import 'package:zarai_saathi/services/synchronization/sync_service.dart';
import 'package:zarai_saathi/viewmodels/acting_farmer.dart';
import 'package:zarai_saathi/viewmodels/auth_viewmodel.dart';
import 'package:zarai_saathi/viewmodels/connectivity_viewmodel.dart';
import 'package:zarai_saathi/viewmodels/crop_viewmodel.dart';
import 'package:zarai_saathi/viewmodels/farm_viewmodel.dart';
import 'package:zarai_saathi/viewmodels/irrigation_viewmodel.dart';
import 'package:zarai_saathi/viewmodels/sync_viewmodel.dart';
import 'package:zarai_saathi/views/farmer/ai_advisor_view.dart';
import 'package:zarai_saathi/views/farmer/crop_detail_view.dart';
import 'package:zarai_saathi/views/farmer/crop_list_view.dart';
import 'package:zarai_saathi/views/farmer/farm_detail_view.dart';
import 'package:zarai_saathi/views/farmer/farm_form_view.dart';
import 'package:zarai_saathi/views/farmer/farm_list_view.dart';
import 'package:zarai_saathi/views/farmer/farmer_dashboard_view.dart';
import 'package:zarai_saathi/views/farmer/irrigation_view.dart';
import 'package:zarai_saathi/views/farmer/irrigation_form_view.dart';
import 'package:zarai_saathi/views/farmer/water_view.dart';
import 'package:zarai_saathi/widgets/cards/crop_card.dart';
import 'package:zarai_saathi/widgets/common/farm_photos.dart';
import 'package:zarai_saathi/widgets/navigation/workspace_rail.dart';

const _farm = FarmModel(
  id: 'farm-1', userId: 'farmer-1', name: 'Sahiwal Field',
  village: 'Chak 18', district: 'Sahiwal', province: 'Punjab',
  area: 4, unit: LandUnit.acre, soil: SoilType.loam,
  waterSource: WaterSource.canal,
);

final _crop = CropModel(
  id: 'crop-1', userId: 'farmer-1', farmId: _farm.id, type: CropType.wheat,
  area: 2, plantingDate: DateTime(2026, 11, 1),
  harvestDate: DateTime(2027, 4, 1), stage: GrowthStage.vegetative,
);

// In-memory repositories exercise the actual farmer widgets, not the
// alternative records/demo application or a live Firebase project.
class _FarmRepo implements FarmRepository {
  bool failLocation = false;
  FarmCoordinates? lastLocation;
  @override
  Stream<List<FarmModel>> watchFarms(String userId) => Stream.value([_farm]);
  @override
  Future<void> saveLocation(String farmId, FarmCoordinates point) async {
    if (failLocation) throw StateError('denied');
    lastLocation = point;
  }
  @override
  Future<void> save(FarmModel farm, {bool confirmLocation = false}) async {}
  @override
  Future<void> delete(String farmId, List<String> cropIds) async {}
}

class _CropRepo implements CropRepository {
  @override
  Stream<List<CropModel>> watchCrops(String userId) => Stream.value([_crop]);
  @override
  Future<void> save(CropModel crop) async {}
  @override
  Future<void> delete(String cropId) async {}
}

class _IrrigationRepo implements IrrigationRepository {
  WaterRecordModel? lastRecord;
  ScheduleModel? lastSchedule;
  bool failRecord = false;
  @override
  Stream<List<ScheduleModel>> watchSchedules(String userId) => Stream.value([
    ScheduleModel(
      id: 'schedule-1', userId: userId, farmId: _farm.id, cropId: _crop.id,
      date: DateTime.now().add(const Duration(days: 2)), estimatedLitres: 300,
    ),
  ]);
  @override
  Stream<List<WaterRecordModel>> watchRecords(String userId) => Stream.value([
    WaterRecordModel(
      id: 'record-1', userId: userId, farmId: _farm.id, cropId: _crop.id,
      date: DateTime.now().subtract(const Duration(days: 1)),
      litres: 275, isEstimate: false,
    ),
  ]);
  @override
  Future<void> saveSchedule(ScheduleModel schedule) async {}
  @override
  Future<void> deleteSchedule(String id) async {}
  @override
  Future<void> advise(String scheduleId, DateTime date, String note) async {}
  @override
  Future<void> addRecord(WaterRecordModel record, {ScheduleModel? schedule}) async {
    if (failRecord) throw StateError('denied');
    lastRecord = record; lastSchedule = schedule;
  }
  @override
  Future<void> deleteRecord(String id) async {}
}

class _Connection implements ConnectivityService {
  _Connection(this.online);
  bool online;
  final controller = StreamController<bool>.broadcast();
  @override
  Stream<bool> get changes => controller.stream;
  @override
  Future<bool> isConnected() async => online;
  void setOnline(bool value) {
    online = value;
    controller.add(value);
  }
}

class _Sync implements SyncService {
  @override
  Future<bool> waitForUpload() async => true;
}

class _Ai implements AiService {
  int requests = 0;
  String? prompt;
  Uint8List? image;
  String? mimeType;
  @override
  Future<String> ask(String prompt, {Uint8List? image, String? mimeType}) async {
    requests++;
    this.prompt = prompt;
    this.image = image;
    this.mimeType = mimeType;
    return prompt.contains('Answer in Urdu.')
        ? 'مٹی کی نمی چیک کریں۔'
        : 'Check the soil moisture.';
  }
}

class _Harness {
  const _Harness(this.connection, this.ai, this.router);
  final _Connection connection;
  final _Ai ai;
  final GoRouter router;
}

Future<_Harness> _open(
  WidgetTester tester, {
  required Size size,
  Locale locale = const Locale('en'),
  bool dark = false,
  bool online = true,
  String path = '/farmer',
  AiPhotoPicker? photoPicker,
  _FarmRepo? farmRepo,
  _IrrigationRepo? irrigationRepo,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final connection = _Connection(online);
  final connectivity = ConnectivityViewModel(connection);
  final sync = SyncViewModel(_Sync(), connectivity);
  final acting = ActingFarmer();
  // These repository implementations are lazy; no Firebase calls occur
  // until AuthViewModel.start(), which is not needed for the screen tests.
  final auth = AuthViewModel(FirebaseAuthRepository(), FirestoreUserRepository());
  final farms = FarmViewModel(farmRepo ?? _FarmRepo(), 'farmer-1');
  final crops = CropViewModel(_CropRepo(), 'farmer-1');
  final irrigation = IrrigationViewModel(irrigationRepo ?? _IrrigationRepo(), 'farmer-1');
  final ai = _Ai();
  final router = GoRouter(
    initialLocation: path,
    routes: [
      GoRoute(path: '/farmer', name: AppRoutes.homeName('farmer'),
          builder: (_, _) => const FarmerDashboardView()),
      GoRoute(path: '/farmer/farms', name: AppRoutes.farms,
          builder: (_, _) => const FarmListView()),
      GoRoute(path: '/farmer/farms/:farmId', name: AppRoutes.farmDetail,
          builder: (_, state) => FarmDetailView(farmId: state.pathParameters['farmId']!)),
      GoRoute(path: '/farmer/farms/:farmId/location', name: AppRoutes.farmLocation,
          builder: (_, state) => FarmFormView(farmId: state.pathParameters['farmId'], locationOnly: true)),
      GoRoute(path: '/farmer/crops', name: AppRoutes.crops,
          builder: (_, _) => const CropListView()),
      GoRoute(path: '/farmer/crops/:cropId', name: AppRoutes.cropDetail,
          builder: (_, state) => CropDetailView(cropId: state.pathParameters['cropId']!)),
      GoRoute(path: '/farmer/irrigation', name: AppRoutes.irrigation,
          builder: (_, _) => const IrrigationView()),
      GoRoute(path: '/farmer/irrigation/record', name: AppRoutes.recordNew,
          builder: (_, state) => IrrigationFormView(isRecord: true,
            cropId: state.uri.queryParameters['cropId'], scheduleId: state.uri.queryParameters['scheduleId'])),
      GoRoute(path: '/farmer/water', name: AppRoutes.water,
          builder: (_, _) => const WaterView()),
      GoRoute(path: '/farmer/ai', name: AppRoutes.ai,
          builder: (_, _) => AiAdvisorView(service: ai, photoPicker: photoPicker)),
    ],
  );
  addTearDown(() async {
    router.dispose();
    irrigation.dispose();
    crops.dispose();
    farms.dispose();
    auth.dispose();
    acting.dispose();
    sync.dispose();
    connectivity.dispose();
    await connection.controller.close();
  });

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: connectivity),
      ChangeNotifierProvider.value(value: sync),
      ChangeNotifierProvider.value(value: acting),
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: farms),
      ChangeNotifierProvider.value(value: crops),
      ChangeNotifierProvider.value(value: irrigation),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      locale: locale,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  ));
  await tester.pumpAndSettle();
  return _Harness(connection, ai, router);
}

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  final list = find.byType(ListView).last;
  final scroll = find.descendant(of: list, matching: find.byType(Scrollable)).first;
  await tester.scrollUntilVisible(target, 220, scrollable: scroll);
  await tester.pumpAndSettle();
}

void main() {
  for (final (size, locale, dark) in [
    (const Size(320, 820), const Locale('en'), false),
    (const Size(390, 844), const Locale('ur'), true),
    (const Size(1280, 850), const Locale('en'), false),
  ]) {
    testWidgets('original photographic dashboard at ${size.width} / ${locale.languageCode}',
        (tester) async {
      final app = await _open(tester, size: size, locale: locale, dark: dark);
      final desktop = size.width >= 900;
      expect(find.byType(DashboardMetricTile), findsNWidgets(desktop ? 4 : 3));
      if (desktop) {
        expect(find.byType(DashboardHero), findsOneWidget);
        expect(tester.getTopLeft(find.byType(DashboardHero)).dy,
          lessThan(tester.getTopLeft(find.byType(DashboardMetricTile).first).dy));
        expect(find.byType(WorkspaceRail), findsOneWidget);
      } else {
        await _scrollTo(tester, find.byType(DashboardHero));
        expect(find.byType(DashboardHero), findsOneWidget);
      }
      await _scrollTo(tester, find.byType(DashboardAiPanel));
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(DashboardAiPanel));
      await tester.pumpAndSettle();
      expect(app.router.routeInformationProvider.value.uri.path, '/farmer/ai');
      expect(find.byType(AiAdvisorView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('location-only save keeps draft if denied and retries without farm edits', (tester) async {
    final repo = _FarmRepo()..failLocation = true;
    final app = await _open(tester, size: const Size(390, 844),
      path: '/farmer/farms/farm-1/location', farmRepo: repo);
    final paste = find.byKey(const ValueKey('farm-coordinate-paste'));
    await tester.ensureVisible(paste);
    await tester.enterText(paste, '31.52,74.35');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey('confirm-farm-location'));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repo.lastLocation, isNull);
    expect(app.router.routeInformationProvider.value.uri.path, '/farmer/farms/farm-1/location');
    expect(find.text('31.520000, 74.350000'), findsOneWidget);
    repo.failLocation = false;
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repo.lastLocation?.display, '31.520000, 74.350000');
    expect(app.router.routeInformationProvider.value.uri.path, '/farmer/farms/farm-1');
    expect(tester.takeException(), isNull);
  });

  testWidgets('original farmer navigation opens photo crop and farm details',
      (tester) async {
    final app = await _open(tester, size: const Size(390, 844));
    final strings = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.widgetWithText(NavigationDestination, strings.crops));
    await tester.pumpAndSettle();
    expect(find.byType(CropCard), findsOneWidget);
    await _scrollTo(tester, find.byType(CropCard));
    await tester.tap(find.byType(CropCard));
    await tester.pumpAndSettle();
    expect(find.byType(CropDetailView), findsOneWidget);
    expect(find.byType(FarmPhoto), findsWidgets);
    expect(tester.takeException(), isNull);

    app.router.goNamed(AppRoutes.farms);
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text(_farm.name));
    await tester.tap(find.text(_farm.name));
    await tester.pumpAndSettle();
    expect(find.byType(FarmDetailView), findsOneWidget);
    expect(tester.takeException(), isNull);

    app.router.goNamed(AppRoutes.irrigation);
    await tester.pumpAndSettle();
    expect(find.byType(IrrigationView), findsOneWidget);
    expect(tester.takeException(), isNull);
    app.router.goNamed(AppRoutes.water);
    await tester.pumpAndSettle();
    expect(find.byType(WaterView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('linked irrigation completion uses measured water and preserves a rejected draft', (tester) async {
    final repository = _IrrigationRepo()..failRecord = true;
    final app = await _open(tester, size: const Size(390, 844), path: '/farmer/irrigation', irrigationRepo: repository);
    final plan = find.byKey(const ValueKey('record-schedule-schedule-1'));
    await _scrollTo(tester, plan);
    await tester.tap(plan); await tester.pumpAndSettle();
    expect(app.router.routeInformationProvider.value.uri.queryParameters['scheduleId'], 'schedule-1');
    final input = find.byKey(const ValueKey('measured-litres'));
    final save = find.byKey(const ValueKey('save-irrigation-record'));
    await tester.ensureVisible(input);
    await tester.enterText(input, '475');
    FocusManager.instance.primaryFocus?.unfocus(); await tester.pumpAndSettle();
    await tester.tap(save); await tester.pumpAndSettle();
    expect(repository.lastRecord, isNull);
    expect(tester.widget<TextFormField>(input).controller!.text, '475');
    repository.failRecord = false;
    await tester.tap(save); await tester.pumpAndSettle();
    expect(repository.lastSchedule?.id, 'schedule-1');
    expect(repository.lastRecord?.litres, 475);
    expect(repository.lastRecord?.isEstimate, isFalse);
    expect(app.router.routeInformationProvider.value.uri.path, '/farmer/irrigation');
    expect(tester.takeException(), isNull);
  });

  testWidgets('field and crop searches filter actual repository records', (tester) async {
    final app = await _open(tester, size: const Size(1280, 900), path: '/farmer/farms');
    final search = find.byKey(const ValueKey('farm-search'));
    await tester.enterText(search, 'Sahiwal');
    await tester.pumpAndSettle();
    expect(find.text(_farm.name), findsOneWidget);
    await tester.enterText(search, 'no such field');
    await tester.pumpAndSettle();
    expect(find.text(_farm.name), findsNothing);
    app.router.goNamed(AppRoutes.crops); await tester.pumpAndSettle();
    final cropSearch = find.byKey(const ValueKey('crop-search'));
    await tester.enterText(cropSearch, 'wheat'); await tester.pumpAndSettle();
    expect(find.byType(CropCard), findsOneWidget);
    await tester.enterText(cropSearch, 'no such crop'); await tester.pumpAndSettle();
    expect(find.byType(CropCard), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AI photo-only Urdu request and offline reconnect use the chosen photo',
      (tester) async {
    final photo = AiPhoto.fromBytes(File(FarmPhotos.crop(CropType.wheat)).readAsBytesSync());
    ImageSource? selectedSource;
    final app = await _open(tester,
      size: const Size(390, 844), locale: const Locale('ur'), dark: true,
      online: false, path: '/farmer/ai',
      photoPicker: (source) async {
        selectedSource = source;
        return photo;
      },
    );
    final strings = lookupAppLocalizations(const Locale('ur'));
    expect(find.text(strings.aiOffline), findsOneWidget);
    await _scrollTo(tester, find.text(strings.gallery));
    await tester.tap(find.text(strings.gallery));
    await tester.pumpAndSettle();
    expect(selectedSource, ImageSource.gallery);
    expect(find.byTooltip(strings.removePhoto), findsOneWidget);
    final send = find.byKey(const ValueKey('ai-submit'));
    await _scrollTo(tester, send);
    expect(tester.widget<FilledButton>(send).onPressed, isNull);
    expect(app.ai.requests, 0);

    app.connection.setOnline(true);
    await tester.pumpAndSettle();
    await _scrollTo(tester, send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(app.ai.requests, 1);
    expect(app.ai.mimeType, 'image/jpeg');
    expect(app.ai.image, same(photo.bytes));
    expect(app.ai.prompt, contains('Answer in Urdu.'));
    expect(app.ai.prompt, contains('Question: ${strings.aiCheckPhoto}'));
    expect(app.ai.prompt, contains('Farm in Sahiwal'));
    await _scrollTo(tester, find.byType(SelectableText));
    expect(find.text('مٹی کی نمی چیک کریں۔'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The user can remove the photo and submit a normal text question.
    await tester.scrollUntilVisible(find.byTooltip(strings.removePhoto), -180,
        scrollable: find.descendant(of: find.byType(ListView).last,
            matching: find.byType(Scrollable)).first);
    await tester.tap(find.byTooltip(strings.removePhoto));
    await tester.pumpAndSettle();
    expect(find.byTooltip(strings.removePhoto), findsNothing);
  });

  testWidgets('camera selection is forwarded; invalid photos show a readable error',
      (tester) async {
    ImageSource? selectedSource;
    final app = await _open(tester, size: const Size(390, 844),
        path: '/farmer/ai', photoPicker: (source) async {
      selectedSource = source;
      throw const AiPhotoException(AiPhotoProblem.unsupported);
    });
    final strings = lookupAppLocalizations(const Locale('en'));
    await _scrollTo(tester, find.text(strings.camera));
    await tester.tap(find.text(strings.camera));
    await tester.pumpAndSettle();
    expect(selectedSource, ImageSource.camera);
    expect(find.text(strings.aiPhotoUnsupported), findsOneWidget);
    expect(app.ai.requests, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('English quick question reaches the test AI and displays its response',
      (tester) async {
    final app = await _open(tester, size: const Size(390, 844), path: '/farmer/ai');
    final strings = lookupAppLocalizations(const Locale('en'));
    await _scrollTo(tester, find.text(strings.aiPromptWater));
    await tester.tap(find.text(strings.aiPromptWater));
    await tester.pumpAndSettle();
    expect(app.ai.requests, 1);
    expect(app.ai.image, isNull);
    expect(app.ai.prompt, contains('Answer in English.'));
    expect(app.ai.prompt, contains(strings.aiPromptWater));
    await _scrollTo(tester, find.byType(SelectableText));
    expect(find.text('Check the soil moisture.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
