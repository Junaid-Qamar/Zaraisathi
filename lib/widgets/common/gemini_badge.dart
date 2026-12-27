import 'package:flutter/material.dart';
import '../../core/localization/generated/app_localizations.dart';

/// Identifies the actual Gemini provider, not an account endorsement.
class GeminiMark extends StatelessWidget {
  const GeminiMark({super.key, this.size = 24});
  final double size;
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/gemini_mark.png', width: size, height: size,
    excludeFromSemantics: true,
  );
}

class GeminiBadge extends StatelessWidget {
  const GeminiBadge({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const GeminiMark(size: 17),
      const SizedBox(width: 7),
      Flexible(child: Text(AppLocalizations.of(context).geminiPowered,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      )),
    ],
  );
}
