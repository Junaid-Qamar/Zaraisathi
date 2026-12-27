import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../widgets/common/account_actions.dart';
import '../../widgets/forms/form_page.dart';

/// Shown to accounts waiting for approval, or suspended.
class AccountStatusView extends StatelessWidget {
  const AccountStatusView({super.key, required this.suspended});

  final bool suspended;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return FormPage(
      title: suspended ? text.accountSuspended : text.approvalPending,
      children: [
        Icon(suspended ? Icons.block : Icons.hourglass_top, size: 56),
        const SizedBox(height: 16),
        Text(
          suspended ? text.suspendedMessage : text.pendingMessage,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => confirmSignOut(context),
          child: Text(text.logout),
        ),
      ],
    );
  }
}
