import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../widgets/common/brand_header.dart';
import '../../widgets/common/offline_banner.dart';
import '../../widgets/common/image_banner.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/forms/preference_selectors.dart';
import '../common/privacy_view.dart';

/// First screen. One column on phones, two columns on wide screens.
class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});

  static const _wideBreakpoint = 840.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= _wideBreakpoint;
                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(maxWidth: wide ? 1000 : 420),
                        child: wide
                            ? const Row(
                                children: [
                                  Expanded(child: _Introduction()),
                                  SizedBox(width: 48),
                                  Expanded(
                                    child: Card(
                                      child: Padding(
                                        padding: EdgeInsets.all(32),
                                        child: _Actions(),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : const Column(
                                children: [
                                  _Introduction(),
                                  SizedBox(height: 32),
                                  _Actions(),
                                ],
                              ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Introduction extends StatelessWidget {
  const _Introduction();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ImageBanner(FarmPhotos.landscape, height: 240),
        const SizedBox(height: 16),
        const BrandHeader(),
        const SizedBox(height: 16),
        Text(
          AppLocalizations.of(context).welcomeMessage,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions();

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: () => context.goNamed(AppRoutes.login),
          child: Text(text.login),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => context.goNamed(AppRoutes.registerFarmer),
          child: Text(text.registerFarmer),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => context.goNamed(AppRoutes.applyAdvisor),
          child: Text(text.applyAdvisor),
        ),
        TextButton(
          onPressed: () => context.goNamed(AppRoutes.applyFacilitator),
          child: Text(text.applyFacilitator),
        ),
        const Divider(height: 32),
        const PreferenceSelectors(),
        TextButton(
          onPressed: () => openPrivacy(context),
          child: Text(text.privacyPolicy),
        ),
      ],
    );
  }
}
