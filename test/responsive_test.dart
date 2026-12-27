import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarai_saathi/data/demo_backend.dart';
import 'package:zarai_saathi/core/localization/generated/app_localizations.dart';
import 'package:zarai_saathi/records_app.dart';
import 'package:zarai_saathi/ui/design.dart';

Future<DemoBackend> openRole(
  WidgetTester tester,
  String role,
  Size size,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  final backend = DemoBackend(await SharedPreferences.getInstance());
  await backend.login('$role@demo.local', 'Demo1234!');
  await tester.pumpWidget(
    MaterialApp(
      theme: appTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: SessionGate(backend: backend),
    ),
  );
  await tester.pumpAndSettle();
  return backend;
}

void main() {
  testWidgets('mobile farmer can navigate and save a farm', (tester) async {
    await openRole(tester, 'farmer', const Size(390, 844));
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Farms'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add farm').first);
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Mobile test farm');
    await tester.enterText(fields.at(1), '3.5');
    await tester.enterText(fields.at(2), 'Sahiwal');
    await tester.ensureVisible(find.text('Save record'));
    await tester.tap(find.text('Save record'));
    await tester.pumpAndSettle();
    expect(find.text('Mobile test farm'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop admin opens user management', (tester) async {
    await openRole(tester, 'admin', const Size(1280, 800));
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Registered users'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'User management'));
    await tester.pumpAndSettle();
    expect(find.text('Only pending staff requests'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop advisor opens consultations', (tester) async {
    await openRole(tester, 'advisor', const Size(1280, 800));
    await tester.tap(find.widgetWithText(ListTile, 'Consultations'));
    await tester.pumpAndSettle();
    expect(find.text('Farmer consultations'), findsOneWidget);
    expect(find.text('Wheat leaf yellowing'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('facilitator can open an assigned farmer workspace', (
    tester,
  ) async {
    await openRole(tester, 'facilitator', const Size(1280, 800));
    await tester.tap(find.widgetWithText(ListTile, 'Assigned farmers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open farm records').first);
    await tester.pumpAndSettle();
    expect(find.text('Farmer workspace'), findsOneWidget);
    expect(find.text('Green Valley Farm'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('farmer dashboard survives responsive resizing', (tester) async {
    await openRole(tester, 'farmer', const Size(1280, 800));
    expect(find.text('Total acreage'), findsOneWidget);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Total acreage'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
