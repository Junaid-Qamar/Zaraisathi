import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../viewmodels/connectivity_viewmodel.dart';

/// A strip that appears only while there is no network.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (context.watch<ConnectivityViewModel>().isOnline) {
      return const SizedBox.shrink();
    }
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: colors.errorContainer,
      padding: const EdgeInsets.all(8),
      child: Text(
        AppLocalizations.of(context).offlineNotice,
        textAlign: TextAlign.center,
        style: TextStyle(color: colors.onErrorContainer),
      ),
    );
  }
}
