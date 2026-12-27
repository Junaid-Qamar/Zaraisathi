import 'package:flutter/material.dart';

import '../../models/advice_model.dart';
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
