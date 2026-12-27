import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../viewmodels/app_startup_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/common/account_actions.dart';
import '../../widgets/common/brand_header.dart';
import '../../widgets/common/offline_banner.dart';

/// Shown while Firebase starts and the profile loads.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final startup = context.watch<AppStartupViewModel>();
    final auth = context.watch<AuthViewModel>();
    final text = AppLocalizations.of(context);
    final failed = startup.status == StartupStatus.failed;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      children: [
                        const BrandHeader(),
                        const SizedBox(height: 32),
                        if (failed) ...[
                          Text(text.startupFailed,
                              textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: startup.start,
                            icon: const Icon(Icons.refresh),
                            label: Text(text.retry),
                          ),
                        ] else ...[
                          const CircularProgressIndicator(),
                          const SizedBox(height: 16),
                          Text(text.startingUp),
                          // A way out if the profile cannot be loaded.
                          if (auth.user != null)
                            TextButton(
                              onPressed: () => confirmSignOut(context),
                              child: Text(text.logout),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
