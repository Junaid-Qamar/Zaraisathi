import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../viewmodels/app_startup_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/common/account_actions.dart';
import '../../widgets/common/brand_header.dart';
import '../../widgets/common/farm_photos.dart';
import '../../core/theme/app_colors.dart';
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
            Expanded(child: Stack(fit: StackFit.expand, children: [
              const FarmPhoto(FarmPhotos.landscape, radius: 0, alignment: Alignment(0, .35)),
              const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0xF8F8F8F1), Color(0xA8F8F8F1), Color(0x30103D2B), AppColors.forest],
                stops: [0, .37, .65, 1]))),
              SafeArea(child: Center(child: SingleChildScrollView(
                padding: const EdgeInsets.all(24), child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Column(children: [
                    Card(color: Theme.of(context).colorScheme.surface, margin: EdgeInsets.zero,
                      child: Padding(padding: const EdgeInsets.all(24), child: Column(children: [
                        const BrandHeader(markSize: 58),
                        const SizedBox(height: 22),
                        if (failed) ...[
                          Text(text.startupFailed, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          FilledButton.icon(onPressed: startup.start,
                            icon: const Icon(Icons.refresh), label: Text(text.retry)),
                        ] else ...[
                          const CircularProgressIndicator(),
                          const SizedBox(height: 12),
                          Text(text.startingUp, textAlign: TextAlign.center),
                          if (auth.user != null)
                            TextButton(onPressed: () => confirmSignOut(context), child: Text(text.logout)),
                        ],
                      ]))),
                  ]),
                ),
              ))),
            ])),

          ],
        ),
      ),
    );
  }
}
