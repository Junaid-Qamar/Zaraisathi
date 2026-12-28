
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarai_saathi/core/localization/generated/app_localizations.dart';
import 'package:zarai_saathi/core/routes/app_routes.dart';
import 'package:zarai_saathi/core/theme/app_theme.dart';
import 'package:zarai_saathi/models/user_model.dart';
import 'package:zarai_saathi/models/irrigation_model.dart';
import 'package:zarai_saathi/repositories/auth_repository.dart';
import 'package:zarai_saathi/repositories/user_repository.dart';
import 'package:zarai_saathi/services/connectivity_service.dart';
import 'package:zarai_saathi/services/location/farm_location.dart';
import 'package:zarai_saathi/viewmodels/auth_viewmodel.dart';
import 'package:zarai_saathi/viewmodels/connectivity_viewmodel.dart';
import 'package:zarai_saathi/viewmodels/settings_viewmodel.dart';
import 'package:zarai_saathi/views/auth/welcome_view.dart';
import 'package:zarai_saathi/views/auth/register_view.dart';
import 'package:zarai_saathi/widgets/charts/dashboard_charts.dart';
import 'package:zarai_saathi/widgets/common/farm_photos.dart';
import 'package:zarai_saathi/widgets/maps/farm_location_panel.dart';

class _Online implements ConnectivityService {
  @override
  Stream<bool> get changes => const Stream.empty();
  @override
  Future<bool> isConnected() async => true;
}

MaterialApp _app(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale, theme: AppTheme.light,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  for (final size in [
    const Size(320, 740),
    const Size(1280, 850),
    const Size(1920, 900),
    const Size(2560, 1080),
  ]) {
    testWidgets('compact entry and registration switch at ${size.width}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsViewModel(await SharedPreferences.getInstance());
      final auth = AuthViewModel(FirebaseAuthRepository(), FirestoreUserRepository());
      final connection = ConnectivityViewModel(_Online());
      final router = GoRouter(initialLocation: '/welcome', routes: [
        GoRoute(name: AppRoutes.welcome, path: '/welcome', builder: (_, _) => const WelcomeView()),
        GoRoute(name: AppRoutes.registerFarmer, path: '/register', builder: (_, _) => const RegisterView(role: UserRole.farmer)),
        GoRoute(name: AppRoutes.applyAdvisor, path: '/advisor', builder: (_, _) => const RegisterView(role: UserRole.advisor)),
        GoRoute(name: AppRoutes.applyFacilitator, path: '/facilitator', builder: (_, _) => const RegisterView(role: UserRole.facilitator)),
        GoRoute(name: AppRoutes.forgotPassword, path: '/forgot', builder: (_, _) => const Scaffold()),
      ]);
      addTearDown(() { router.dispose(); settings.dispose(); auth.dispose(); connection.dispose(); });
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: connection),
        ],
        child: MaterialApp.router(routerConfig: router, theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales),
      ));
      await tester.pumpAndSettle();
      final text = lookupAppLocalizations(const Locale('en'));
      expect(find.text(text.signInWelcome), findsOneWidget);
      expect(find.text(text.theme), findsNothing);
      expect(find.text(text.applyAdvisor), findsNothing);
      final photoFinder = find.byWidgetPredicate(
        (widget) => widget is FarmPhoto && widget.asset == FarmPhotos.onboarding,
      );
      final photo = tester.widget<FarmPhoto>(photoFinder);
      if (size.width >= 850) {
        // The face spans this region of the bundled 960x1440 portrait.
        // Verify the actual desktop panel's cover crop keeps it in frame.
        const source = Size(960, 1440);
        final fitted = applyBoxFit(BoxFit.cover, source, tester.getSize(photoFinder));
        final visible = photo.alignment.inscribe(fitted.source, Offset.zero & source);
        expect(visible.contains(const Offset(630, 175)), isTrue);
        expect(visible.contains(const Offset(848, 400)), isTrue);
      } else {
        expect(photo.alignment, const Alignment(0, -0.55));
      }
      await tester.tap(find.byKey(const ValueKey('auth-signup-tab')));
      await tester.pumpAndSettle();
      expect(find.text(text.signUpTitle), findsOneWidget);
      final join = find.text(text.joinTeam);
      await tester.scrollUntilVisible(join, 250, scrollable: find.descendant(of: find.byType(SingleChildScrollView).first, matching: find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      await tester.tap(join);
      await tester.pumpAndSettle();
      expect(find.text(text.roleAdvisor), findsOneWidget);
      await tester.tap(find.text(text.roleAdvisor));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/advisor');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('GPS result populates paired coordinates without backend calls', (tester) async {
    final lat = TextEditingController();
    final lon = TextEditingController();
    addTearDown(lat.dispose);
    addTearDown(lon.dispose);
    await tester.pumpWidget(_app(FarmLocationEditor(
      latitude: lat, longitude: lon, searchQuery: () => 'Sahiwal, Pakistan',
      locate: () async => FarmCoordinates.parsePair('31.5204,74.3587')!,
    )));
    final locate = find.byKey(const ValueKey('locate-farm'));
    await tester.ensureVisible(locate);
    await tester.tap(locate);
    await tester.pumpAndSettle();
    expect(lat.text, '31.520400');
    expect(lon.text, '74.358700');
    expect(find.byKey(const ValueKey('farm-satellite')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Google Maps links use explicit coordinates and reject short links', () {
    expect(FarmCoordinates.parsePair('https://www.google.com/maps/@31.52,74.35,17z')?.display, '31.520000, 74.350000');
    expect(FarmCoordinates.parsePair('https://www.google.com/maps/place/Field/@30.0,70.0,17z/data=!3d31.52!4d74.35')?.display, '31.520000, 74.350000');
    expect(FarmCoordinates.parsePair('https://www.google.com/maps/search/?api=1&query=31.52%2C74.35')?.display, '31.520000, 74.350000');
    expect(FarmCoordinates.parsePair('https://maps.app.goo.gl/abc'), isNull);
    expect(FarmCoordinates.parsePair('91,74'), isNull);
  });

  testWidgets('saving location applies pending paste without separate confirmation', (tester) async {
    final lat = TextEditingController(), lon = TextEditingController();
    final key = GlobalKey<FarmLocationEditorState>();
    addTearDown(lat.dispose);
    addTearDown(lon.dispose);
    await tester.pumpWidget(_app(FarmLocationEditor(key: key,
      latitude: lat, longitude: lon, searchQuery: () => 'Pakistan')));
    final paste = find.byKey(const ValueKey('farm-coordinate-paste'));
    await tester.ensureVisible(paste);
    await tester.enterText(paste, '31.5204,74.3587');
    expect(key.currentState!.prepareForSave(), isTrue);
    await tester.pump();
    expect(lat.text, '31.520400');
    expect(lon.text, '74.358700');
    await tester.ensureVisible(paste);
    await tester.enterText(paste, 'invalid location');
    expect(key.currentState!.prepareForSave(), isFalse);
    await tester.pump();
    expect(lat.text, '31.520400');
    expect(tester.takeException(), isNull);
  });

  testWidgets('water range selection recalculates displayed real records', (tester) async {
    final today = DateTime(2026, 12, 27);
    await tester.pumpWidget(_app(DashboardWaterChart(
      records: [
        WaterRecordModel(userId:'u', farmId:'f', cropId:'c', date: today, litres: 300, isEstimate:false),
        WaterRecordModel(userId:'u', farmId:'f', cropId:'c', date: DateTime(2026,12,10), litres: 200, isEstimate:true),
      ], now: today, onOpen: () {}, onRecord: () {},
    )));
    expect(find.text('300 litres'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('water-range-30')));
    await tester.pumpAndSettle();
    expect(find.text('500 litres'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
