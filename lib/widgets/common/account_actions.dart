import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/messages.dart';
import '../../viewmodels/auth_viewmodel.dart';

/// Runs an account action, then reports success or the error in a snack bar.
Future<void> runAccountAction(
  BuildContext context,
  Future<bool> Function(AuthViewModel auth) action, {
  String? success,
}) async {
  // Read these before "await": the screen may be gone afterwards.
  final auth = context.read<AuthViewModel>();
  final messenger = ScaffoldMessenger.of(context);
  final text = AppLocalizations.of(context);

  if (auth.isBusy) return;
  final ok = await action(auth);
  final message = ok ? success : text.failure(auth.failure);
  if (message != null) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

/// Asks before logging out.
Future<void> confirmSignOut(BuildContext context) async {
  final text = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(text.logout),
      content: Text(text.logoutQuestion),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(text.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(text.logout),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
    await runAccountAction(context, (auth) => auth.signOut());
  }
}
