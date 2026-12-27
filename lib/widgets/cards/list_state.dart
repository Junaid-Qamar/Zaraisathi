import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';

/// Loading, error and empty messages for lists.
class ListState extends StatelessWidget {
  const ListState({
    super.key,
    required this.isLoading,
    required this.hasError,
    required this.isEmpty,
    required this.emptyText,
    required this.child,
  });

  final bool isLoading;
  final bool hasError;
  final bool isEmpty;
  final String emptyText;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (hasError || isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            hasError ? AppLocalizations.of(context).errorUnknown : emptyText,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return child;
  }
}
