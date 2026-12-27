import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarai_saathi/viewmodels/settings_viewmodel.dart';
import 'package:zarai_saathi/views/auth/welcome_view.dart';
import 'package:zarai_saathi/widgets/charts/dashboard_charts.dart';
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
import 'package:zarai_saathi/views/farmer/farm_list_view.dart';
import 'package:zarai_saathi/views/farmer/farmer_dashboard_view.dart';
import 'package:zarai_saathi/views/farmer/irrigation_view.dart';
import 'package:zarai_saathi/views/farmer/water_view.dart';
import 'package:zarai_saathi/widgets/cards/crop_card.dart';
import 'package:zarai_saathi/widgets/common/farm_photos.dart';

final _previewKey = GlobalKey();
bool _fontsReady = false;
Future<void> _loadPreviewFonts(WidgetTester tester) async {
  if (_fontsReady) return;
  await tester.runAsync(() async {
    final family = FontLoader('PreviewSans');
    final normal = Platform.environment['PREVIEW_FONT_PATH']!;
    family.addFont(Future.value(ByteData.sublistView(File(normal).readAsBytesSync())));
    final bold = Platform.environment['PREVIEW_BOLD_PATH'];
    if (bold != null && bold.isNotEmpty && bold != normal) {
      family.addFont(Future.value(ByteData.sublistView(File(bold).readAsBytesSync())));
    }
    await family.load();
    final root = Platform.environment['FLUTTER_ROOT']!;
    final material = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (material.existsSync()) {
      final icons = FontLoader('MaterialIcons');
      icons.addFont(Future.value(ByteData.sublistView(material.readAsBytesSync())));
      await icons.load();
    }
  });
  _fontsReady = true;
}
ThemeData _previewTheme() {
  final base = AppTheme.light;
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'PreviewSans'),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'PreviewSans'),
    appBarTheme: base.appBarTheme.copyWith(titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(fontFamily:'PreviewSans')),
  );
}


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
  @override
  Stream<List<FarmModel>> watchFarms(String userId) => Stream.value([_farm]);
  @override
  Future<void> save(FarmModel farm) async {}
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
  Future<void> addRecord(WaterRecordModel record, {ScheduleModel? schedule}) async {}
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
  final farms = FarmViewModel(_FarmRepo(), 'farmer-1');
  final crops = CropViewModel(_CropRepo(), 'farmer-1');
  final irrigation = IrrigationViewModel(_IrrigationRepo(), 'farmer-1');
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
      GoRoute(path: '/farmer/crops', name: AppRoutes.crops,
          builder: (_, _) => const CropListView()),
      GoRoute(path: '/farmer/crops/:cropId', name: AppRoutes.cropDetail,
          builder: (_, state) => CropDetailView(cropId: state.pathParameters['cropId']!)),
      GoRoute(path: '/farmer/irrigation', name: AppRoutes.irrigation,
          builder: (_, _) => const IrrigationView()),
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

  await tester.pumpWidget(RepaintBoundary(key: _previewKey, child: MultiProvider(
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
      debugShowCheckedModeBanner: false,
      locale: locale,
      theme: _previewTheme(),
      darkTheme: AppTheme.dark,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  )));
  await tester.pumpAndSettle();
  return _Harness(connection, ai, router);
}

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  final list = find.byType(ListView).last;
  final scroll = find.descendant(of: list, matching: find.byType(Scrollable)).first;
  await tester.scrollUntilVisible(target, 220, scrollable: scroll);
  await tester.pumpAndSettle();
}


Future<void> _capture(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    // Allow asset decoding outside the fake clock.
    await Future<void>.delayed(const Duration(milliseconds: 400));
  });
  await tester.pump();
  await tester.runAsync(() async {
    final boundary = _previewKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: .75);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('preview-$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
void main() {
  testWidgets('capture dashboard and analytics', (tester) async {
    await _loadPreviewFonts(tester);
    await _open(tester, size: const Size(1280, 850));
    await _capture(tester, 'dashboard');
    await _scrollTo(tester, find.byType(DashboardWaterChart));
    await _capture(tester, 'analytics');
  });
  testWidgets('capture mobile sign-in', (tester) async {
    await _loadPreviewFonts(tester);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsViewModel(await SharedPreferences.getInstance());
    final auth = AuthViewModel(FirebaseAuthRepository(), FirestoreUserRepository());
    final service = _Connection(true);
    final connectivity = ConnectivityViewModel(service);
    final router = GoRouter(initialLocation: '/welcome', routes: [
      GoRoute(name: AppRoutes.welcome, path:'/welcome',builder: (_,_)=>const WelcomeView()),
    ]);
    addTearDown(() async { router.dispose(); auth.dispose(); settings.dispose(); connectivity.dispose(); await service.controller.close(); });
    await tester.pumpWidget(RepaintBoundary(key: _previewKey, child: MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: connectivity),
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: auth),
      ],
      child: MaterialApp.router(routerConfig: router, debugShowCheckedModeBanner: false, theme:_previewTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales),
    )));
    await tester.pumpAndSettle();
    await _capture(tester, 'login');
  });
}
