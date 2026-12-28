import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/advice_labels.dart';
import '../../models/advice_model.dart';
import '../../repositories/advisor_repository.dart';
import '../../viewmodels/live_list.dart';
import '../../viewmodels/connectivity_viewmodel.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../widgets/forms/form_page.dart';

/// A request and its authenticated advisor responses. A failed reply stays in
/// the composer: the user can retry without retyping it.
class RequestView extends StatelessWidget {
  const RequestView({super.key, required this.requestId, required this.field,
    required this.viewerId, this.repository});
  final String requestId;
  final String field;
  final String viewerId;
  final AdvisorRepository? repository;

  @override
  Widget build(BuildContext context) {
    final store = repository ?? locator<AdvisorRepository>();
    return MultiProvider(key: ValueKey('$field:$viewerId:$requestId'), providers: [
      ChangeNotifierProvider(create: (_) => LiveList<AdviceRequest>(store.watchRequests(field, viewerId))),
      ChangeNotifierProvider(create: (_) => LiveList<AdviceResponse>(store.watchResponses(requestId, field, viewerId))),
    ], child: _Conversation(requestId: requestId, isAdvisor: field == 'advisorId', repository: store));
  }
}

class _Conversation extends StatefulWidget {
  const _Conversation({required this.requestId, required this.isAdvisor, required this.repository});
  final String requestId;
  final bool isAdvisor;
  final AdvisorRepository repository;
  @override
  State<_Conversation> createState() => _ConversationState();
}

class _ConversationState extends State<_Conversation> {
  final _reply = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() { _reply.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final requests = context.watch<LiveList<AdviceRequest>>();
    final replies = context.watch<LiveList<AdviceResponse>>();
    final online = context.watch<ConnectivityViewModel>().isOnline;
    final found = requests.items.where((r) => r.id == widget.requestId);
    if (found.isEmpty) return FormPage(title: t.question, children: [
      if (requests.isLoading) const Center(child: CircularProgressIndicator())
      else WorkspaceEmpty(icon: Icons.forum_outlined, text: requests.hasError ? t.errorUnknown : t.notFound),
    ]);
    final r = found.first;
    final open = r.status != RequestStatus.closed;
    final busy = requests.isSaving || replies.isSaving;
    final ready = online && !busy && !requests.isLoading && !replies.isLoading && !requests.hasError && !replies.hasError;
    final date = DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag()).add_jm();
    final (ink, fill) = switch (r.status) {
      RequestStatus.pending => (colors.onTertiaryContainer, colors.tertiaryContainer),
      RequestStatus.underReview => (colors.onSecondaryContainer, colors.secondaryContainer),
      RequestStatus.answered => (colors.onPrimaryContainer, colors.primaryContainer),
      RequestStatus.closed => (colors.onSurfaceVariant, colors.surfaceContainerHighest),
    };
    Future<void> send() async {
      if (!ready || !_form.currentState!.validate()) return;
      final draft = _reply.text.trim();
      final ok = await reportLiveWrite(context, replies, () => widget.repository.respond(r, draft), success: t.saved);
      if (ok && mounted) _reply.clear();
    }

    return FormPage(title: t.categoryName(r.category), maxWidth: 850, formKey: _form,
      children: [
        Card(margin: EdgeInsets.zero, color: colors.primaryContainer, child: Padding(
          padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(backgroundColor: colors.primary, foregroundColor: colors.onPrimary, child: const Icon(Icons.person_outline)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.farmerName, style: theme.textTheme.titleLarge?.copyWith(color: colors.onPrimaryContainer)),
                Text(t.categoryName(r.category), style: TextStyle(color: colors.onPrimaryContainer)),
              ])),
            ]),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              DecoratedBox(decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(20)),
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  child: Text(t.statusName(r.status), style: TextStyle(color: ink, fontWeight: FontWeight.bold)))),
              if (r.createdAt != null) Text(date.format(r.createdAt!), style: TextStyle(color: colors.onPrimaryContainer)),
            ]),
            const SizedBox(height: 14),
            Text(t.question, style: theme.textTheme.labelLarge?.copyWith(color: colors.onPrimaryContainer)),
            const SizedBox(height: 6),
            SelectableText(r.question, style: theme.textTheme.bodyLarge?.copyWith(color: colors.onPrimaryContainer, height: 1.5)),
          ]),
        )),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: Text(t.advisorReplies, style: theme.textTheme.titleLarge)),
          if (widget.isAdvisor && r.status == RequestStatus.pending)
            TextButton.icon(onPressed: ready ? () => reportLiveWrite(context, requests,
              () => widget.repository.setStatus(r.id, RequestStatus.underReview), success: t.saved) : null,
              icon: const Icon(Icons.manage_search_outlined), label: Text(t.startReview)),
        ]),
        const SizedBox(height: 10),
        if (replies.isLoading) const LinearProgressIndicator()
        else if (replies.hasError) WorkspaceEmpty(icon: Icons.cloud_off_outlined, text: t.errorUnknown)
        else if (replies.items.isEmpty) WorkspaceEmpty(icon: Icons.chat_bubble_outline, text: t.noAdvisorReplies)
        else for (final reply in replies.items) Card(margin: const EdgeInsets.only(bottom: 10),
          child: Padding(padding: const EdgeInsets.all(15), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(backgroundColor: colors.secondaryContainer, foregroundColor: colors.onSecondaryContainer,
              child: const Icon(Icons.support_agent)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.roleAdvisor, style: theme.textTheme.labelLarge?.copyWith(color: colors.primary)),
              const SizedBox(height: 5),
              SelectableText(reply.message, style: theme.textTheme.bodyLarge?.copyWith(height: 1.4)),
              if (reply.createdAt != null) ...[const SizedBox(height: 8), Text(date.format(reply.createdAt!), style: theme.textTheme.bodySmall)],
            ])),
          ]))),
        const SizedBox(height: 12),
        if (!online && open) Text(t.writeConnectionRequired, style: TextStyle(color: colors.error)),
        if (busy) const LinearProgressIndicator(),
        if (widget.isAdvisor && open) Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(t.reply, style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            TextFormField(key: const ValueKey('advisor-reply-draft'), controller: _reply, enabled: !busy,
              minLines: 3, maxLines: 6, maxLength: 1000, decoration: InputDecoration(labelText: t.advisorReplyHint, alignLabelWithHint: true),
              validator: (v) => (v ?? '').trim().isEmpty ? t.errorRequired : null),
            FilledButton.icon(key: const ValueKey('advisor-send-reply'), onPressed: ready ? send : null,
              icon: const Icon(Icons.send_outlined), label: Text(t.reply)),
          ]))),
        if (!widget.isAdvisor && open) OutlinedButton.icon(
          onPressed: ready ? () async {
            final yes = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
              title: Text(t.closeQuestion), content: Text(t.closeQuestionConfirm),
              actions: [
                TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(t.cancel)),
                FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(t.closeQuestion)),
              ]));
            if (yes == true && context.mounted) await reportLiveWrite(context, requests,
              () => widget.repository.setStatus(r.id, RequestStatus.closed), success: t.saved);
          } : null, icon: const Icon(Icons.check_circle_outline), label: Text(t.closeQuestion)),
      ]);
  }
}
