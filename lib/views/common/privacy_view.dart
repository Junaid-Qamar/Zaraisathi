import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../widgets/forms/form_page.dart';

void openPrivacy(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const PrivacyView()));

class PrivacyView extends StatelessWidget {
  const PrivacyView({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return FormPage(
      title: text.privacyPolicy,
      children: [Text(text.privacyText)],
    );
  }
}
