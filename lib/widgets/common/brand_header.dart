import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';

/// Logo, app name and tagline.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/images/logo.png', width: 96, height: 96),
        const SizedBox(height: 12),
        Text(text.appName, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(text.tagline, style: theme.textTheme.titleMedium),
      ],
    );
  }
}
