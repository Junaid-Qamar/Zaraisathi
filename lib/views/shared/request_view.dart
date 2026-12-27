import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/advice_labels.dart';
import '../../core/utils/farm_labels.dart';
import '../../models/advice_model.dart';
import '../../repositories/advisor_repository.dart';
import '../../viewmodels/live_list.dart';
import '../../widgets/common/text_dialog.dart';
import '../../widgets/forms/form_page.dart';

/// One question and its replies, seen by the farmer side or the advisor.
class RequestView extends StatelessWidget {
  const RequestView({
    super.key,
    required this.requestId,
    required this.field,
    required this.viewerId,
  });

  final String requestId;

  /// "farmerId" or "advisorId".
  final String field;
  final String viewerId;

  @override
  Widget build(BuildContext context) {
    final repository = locator<AdvisorRepository>();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => LiveList<AdviceRequest>(
              repository.watchRequests(field, viewerId)),
        ),
        ChangeNotifierProvider(
          create: (_) => LiveList<AdviceResponse>(
              repository.watchResponses(requestId, field, viewerId)),
        ),
      ],
      child: Builder(builder: (context) {
        final text = AppLocalizations.of(context);
        final requests = context.watch<LiveList<AdviceRequest>>();
        final replies = context.watch<LiveList<AdviceResponse>>();
        final matches = requests.items.where((r) => r.id == requestId);
        if (matches.isEmpty) {
          return FormPage(title: text.question, children: [
            if (requests.isLoading)
              const Center(child: CircularProgressIndicator())
            else
              Text(requests.hasError ? text.errorUnknown : text.notFound),
          ]);
        }
        final request = matches.first;
        final isAdvisor = field == 'advisorId';
        final open = request.status != RequestStatus.closed;

        return FormPage(
          title: text.categoryName(request.category),
          maxWidth: 760,
          children: [
            Text('${request.farmerName} · ${text.statusName(request.status)}'),
            const SizedBox(height: 8),
            Text(request.question),
            const Divider(height: 32),
            for (final reply in replies.items)
              Card(
                child: ListTile(
                  title: Text(reply.message),
                  subtitle: reply.createdAt == null
                      ? null
                      : Text(formatDate(reply.createdAt!)),
                ),
              ),
            if (replies.hasError) Text(text.errorUnknown),
            const SizedBox(height: 12),
            if (requests.isSaving || replies.isSaving) const LinearProgressIndicator(),
            if (isAdvisor && open)
              FilledButton(
                onPressed: replies.isSaving || requests.isSaving ? null : () async {
                  final input = await askText(context,
                      title: text.reply, label: text.reply, firstMaxLength: 1000);
                  if (input != null && context.mounted) {
                    await reportLiveWrite(context, replies,
                      () => repository.respond(request, input.$1), success: text.saved);
                  }
                },
                child: Text(text.reply),
              ),
            if (isAdvisor && request.status == RequestStatus.pending)
              TextButton(
                onPressed: requests.isSaving || replies.isSaving ? null : () => reportLiveWrite(
                  context, requests, () => repository.setStatus(
                    request.id, RequestStatus.underReview), success: text.saved),
                child: Text(text.startReview),
              ),
            if (!isAdvisor && open)
              OutlinedButton(
                onPressed: requests.isSaving || replies.isSaving ? null : () => reportLiveWrite(
                  context, requests, () => repository.setStatus(
                    request.id, RequestStatus.closed), success: text.saved),
                child: Text(text.closeQuestion),
              ),
          ],
        );
      }),
    );
  }
}
