import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/di/service_locator.dart';
import 'core/localization/generated/app_localizations.dart';
import 'core/theme/app_theme.dart';
import 'viewmodels/acting_farmer.dart';
import 'viewmodels/sync_viewmodel.dart';
import 'viewmodels/app_startup_viewmodel.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/connectivity_viewmodel.dart';
import 'viewmodels/settings_viewmodel.dart';

/// Root widget: provides the app-wide ViewModels and configures MaterialApp.
class ZaraiSaathiApp extends StatelessWidget {
  const ZaraiSaathiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      // ".value" because GetIt owns these objects, not the widget tree.
      providers: [
        ChangeNotifierProvider.value(value: locator<SettingsViewModel>()),
        ChangeNotifierProvider.value(value: locator<AppStartupViewModel>()),
        ChangeNotifierProvider.value(value: locator<AuthViewModel>()),
        ChangeNotifierProvider.value(value: locator<ConnectivityViewModel>()),
        ChangeNotifierProvider.value(value: locator<ActingFarmer>()),
        ChangeNotifierProvider.value(value: locator<SyncViewModel>()),
      ],
      child: Consumer<SettingsViewModel>(
        builder: (context, settings, _) => MaterialApp.router(
          onGenerateTitle: (context) => AppLocalizations.of(context).appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settings.themeMode,
          locale: settings.locale,
          // Choosing the Urdu locale also switches the layout to right-to-left.
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: locator<GoRouter>(),
        ),
      ),
    );
  }
}
