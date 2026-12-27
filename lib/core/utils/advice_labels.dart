import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../models/advice_model.dart';
import '../../viewmodels/live_list.dart';
import '../localization/generated/app_localizations.dart';

extension AdviceLabels on AppLocalizations {
  String categoryName(QuestionCategory value) => switch (value) {
        QuestionCategory.irrigation => irrigation,
        QuestionCategory.pest => categoryPest,
        QuestionCategory.soil => categorySoil,
        QuestionCategory.fertilizer => categoryFertilizer,
        QuestionCategory.other => sourceOther,
      };

  String statusName(RequestStatus value) => switch (value) {
        RequestStatus.pending => statusPending,
        RequestStatus.underReview => statusUnderReview,
        RequestStatus.answered => statusAnswered,
        RequestStatus.closed => statusClosed,
      };
}

/// Shows a message if an action failed.
Future<void> report(BuildContext context, Future<bool> action) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = AppLocalizations.of(context).errorUnknown;
  if (!await action) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

/// For online-only administrative and consultation operations, display the
/// actual acknowledgement or a useful, non-sensitive error message.
Future<bool> reportLiveWrite<T>(BuildContext context, LiveList<T> list,
    Future<void> Function() action, {String? success}) async {
  if (list.isSaving) return false;
  final text = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final ok = await list.run(action);
  final error = list.lastWriteError;
  final String? message;
  if (ok) {
    message = success;
  } else if (error is FirebaseException && error.code == 'permission-denied') {
    message = text.writePermissionDenied;
  } else if (error is TimeoutException ||
      (error is FirebaseException && ['unavailable', 'deadline-exceeded', 'aborted'].contains(error.code))) {
    message = text.writeConnectionRequired;
  } else if (error is StateError) {
    message = text.workflowChanged;
  } else {
    message = text.errorUnknown;
  }
  if (message != null && messenger.mounted) {
    // Replace a previous success message so an immediate failure is visible.
    messenger.clearSnackBars();
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
  return ok;
}
