import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../viewmodels/settings_viewmodel.dart';

/// Theme and language pickers. Reused by the Settings screen later.
class PreferenceSelectors extends StatelessWidget {
  const PreferenceSelectors({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsViewModel>();
    final text = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text.theme),
        const SizedBox(height: 8),
        LayoutBuilder(builder: (context, box) {
          if (box.maxWidth < 310 || MediaQuery.textScalerOf(context).scale(14) > 17) {
            return Wrap(spacing: 6, runSpacing: 4, children: [
              for (final (mode, label) in [(ThemeMode.system, text.themeSystem),
                (ThemeMode.light, text.themeLight), (ThemeMode.dark, text.themeDark)])
                ChoiceChip(label: Text(label), selected: settings.themeMode == mode,
                  onSelected: (_) => settings.setThemeMode(mode)),
            ]);
          }
          return SizedBox(width: double.infinity, child: SegmentedButton<ThemeMode>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
                value: ThemeMode.system, label: Text(text.themeSystem)),
            ButtonSegment(value: ThemeMode.light, label: Text(text.themeLight)),
            ButtonSegment(value: ThemeMode.dark, label: Text(text.themeDark)),
          ],
          selected: {settings.themeMode},
          onSelectionChanged: (value) => settings.setThemeMode(value.first),
        )); }),
        const SizedBox(height: 16),
        Text(text.language),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: SegmentedButton<String>(
          showSelectedIcon: false,
          // Each language is written in its own script.
          segments: const [
            ButtonSegment(value: 'en', label: Text('English')),
            ButtonSegment(value: 'ur', label: Text('اردو')),
          ],
          selected: {settings.locale.languageCode},
          onSelectionChanged: (value) => settings.setLanguage(value.first),
        )),
      ],
    );
  }
}
