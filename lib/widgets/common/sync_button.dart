import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../viewmodels/sync_viewmodel.dart';

/// Shows the sync state; tapping it syncs now.
class SyncButton extends StatelessWidget {
  const SyncButton({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final sync = context.watch<SyncViewModel>();
    final (icon, label) = switch (sync.status) {
      SyncStatus.synced => (Icons.cloud_done, text.syncDone),
      SyncStatus.syncing => (Icons.sync, text.syncing),
      SyncStatus.waiting => (Icons.cloud_off, text.syncWaiting),
    };
    return IconButton(
      tooltip: label,
      icon: Icon(icon),
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        final strings = text;
        await sync.sync();
        messenger.showSnackBar(SnackBar(
          content: Text(sync.status == SyncStatus.synced
              ? strings.syncDone
              : strings.syncWaiting),
        ));
      },
    );
  }
}
