import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';

/// Compact wordmark: the mark never competes with the primary task.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.markSize = 42, this.showTagline = true, this.light = false});
  final double markSize;
  final bool showTagline;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/logo.png', width: markSize, height: markSize),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text.appName, style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 21, fontWeight: FontWeight.w800,
                color: light ? Colors.white : theme.colorScheme.onSurface,
              )),
              if (showTagline)
                Text(text.tagline, style: theme.textTheme.labelSmall?.copyWith(
                  color: light ? Colors.white70 : theme.colorScheme.onSurfaceVariant,
                )),
            ],
          ),
        ),
      ],
    );
  }
}
