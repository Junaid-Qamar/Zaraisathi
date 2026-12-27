import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarai_saathi/data/demo_backend.dart';
import 'package:zarai_saathi/ui/auth.dart';
import 'package:zarai_saathi/ui/design.dart';
import 'package:zarai_saathi/core/localization/generated/app_localizations.dart';
import 'package:zarai_saathi/records_app.dart';

void main() {
  test('English and Urdu resources are loadable', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final ur = lookupAppLocalizations(const Locale('ur'));
    expect(en.appName, 'ZaraiSaathi');
    expect(ur.dashboard, isNotEmpty);
    expect(ur.dashboard, isNot(en.dashboard));
  });
  testWidgets('demo login opens farmer dashboard', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final backend = DemoBackend(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      MaterialApp(theme: appTheme(), home: SessionGate(backend: backend)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
    await tester.ensureVisible(find.text('Farmer').last);
    await tester.tap(find.text('Farmer').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Assalam-o-Alaikum'), findsOneWidget);
    expect(find.text('Total acreage'), findsOneWidget);
  });
}
