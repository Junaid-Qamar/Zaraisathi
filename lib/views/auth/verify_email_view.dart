import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/common/account_actions.dart';
import '../../widgets/forms/app_fields.dart';
import '../../widgets/forms/form_page.dart';

class VerifyEmailView extends StatelessWidget {
  const VerifyEmailView({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final email = context.watch<AuthViewModel>().user?.email ?? '';
    return FormPage(
      title: text.verifyEmail,
      children: [
        const Icon(Icons.mark_email_unread_outlined, size: 56),
        const SizedBox(height: 16),
        Text(text.verifyEmailMessage, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(email, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        SubmitButton(
          label: text.iHaveVerified,
          onPressed: () => runAccountAction(
            context,
            (auth) => auth.checkVerification(),
          ),
        ),
        TextButton(
          onPressed: () => runAccountAction(
            context,
            (auth) => auth.resendVerification(),
            success: text.verificationSent,
          ),
          child: Text(text.resendEmail),
        ),
        TextButton(
          onPressed: () => confirmSignOut(context),
          child: Text(text.logout),
        ),
      ],
    );
  }
}
