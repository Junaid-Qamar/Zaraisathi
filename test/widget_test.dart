import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarai_saathi/data/demo_backend.dart';
import 'package:zarai_saathi/ui/auth.dart';
import 'package:zarai_saathi/ui/design.dart';
import 'package:zarai_saathi/main.dart';

void main() {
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
