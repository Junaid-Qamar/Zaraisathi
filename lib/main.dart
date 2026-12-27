import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/service_locator.dart';
import 'records_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep the separate records workspace available without mixing its
  // Firestore schema with the original farmer/advisor application.
  if (const bool.fromEnvironment('DEMO_MODE') ||
      const bool.fromEnvironment('RECORDS_WORKSPACE')) {
    await runRecordsApp();
    return;
  }

  await setupDependencies();
  runApp(const ZaraiSaathiApp());
}
