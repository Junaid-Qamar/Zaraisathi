import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';

/// Returns true only if the user chooses Delete.
Future<bool> confirmDelete(BuildContext context, String message) async {
  final text = AppLocalizations.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(text.delete),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(text.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(text.delete),
        ),
      ],
    ),
  );
  return result ?? false;
}
