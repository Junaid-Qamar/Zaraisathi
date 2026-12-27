import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zarai_saathi/core/localization/generated/app_localizations.dart';
import 'package:zarai_saathi/core/routes/startup_redirect.dart';
import 'package:zarai_saathi/models/user_model.dart';
import 'package:zarai_saathi/viewmodels/auth_viewmodel.dart';
import 'package:zarai_saathi/views/farmer/farmer_dashboard_view.dart';

void main() {
  test('role guard prevents unauthorized admin route', () {
    expect(appRedirect(isReady: true, session: SessionStatus.active,
      role: UserRole.farmer, location: Uri.parse('/admin')), '/farmer');
    expect(appRedirect(isReady: true, session: SessionStatus.active,
      role: UserRole.facilitator, location: Uri.parse('/farmer'),
      actingForFarmer: true), isNull);
    expect(appRedirect(isReady: true, session: SessionStatus.signedOut,
      role: null, location: Uri.parse('/farmer')), '/welcome');
  });

  for (final width in [320.0, 390.0, 1024.0]) {
    for (final locale in [const Locale('en'), const Locale('ur')]) {
      testWidgets('dashboard metrics at $width / ${locale.languageCode}', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 850);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var clicks = 0;
        await tester.pumpWidget(MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(
            child: Padding(padding: const EdgeInsets.all(16),
              child: DashboardTileGrid(minTileWidth: 142, children: [
                for (var i = 0; i < 5; i++)
                  DashboardMetricTile(icon: Icons.agriculture,
                    label: locale.languageCode == 'ur' ? 'کل کاشت کی گئی زمین' : 'Total cultivated acreage',
                    value: '1,250.5', onTap: () => clicks++),
              ]),
            ),
          )),
        ));
        await tester.pumpAndSettle();
        expect(find.byType(DashboardMetricTile), findsNWidgets(5));
        expect(tester.takeException(), isNull);
        await tester.tap(find.byType(DashboardMetricTile).first);
        expect(clicks, 1);
      });
    }
  }
}
