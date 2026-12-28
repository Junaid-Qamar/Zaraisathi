import 'dart:async';
import 'dart:typed_data';
import 'dart:math' as math;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/advice_labels.dart';
import '../../models/advice_model.dart';
import '../../repositories/advisor_repository.dart';
import '../../services/conversation_activity.dart';
import '../../viewmodels/live_list.dart';
import '../../viewmodels/connectivity_viewmodel.dart';
import '../../widgets/common/offline_banner.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../widgets/forms/form_page.dart';
import '../../widgets/navigation/workspace_toolbar.dart';

/// A private live conversation between the original two parties.
class RequestView extends StatelessWidget {
  const RequestView({super.key, required this.requestId, required this.field,
    required this.viewerId, this.repository});
  final String requestId, field, viewerId;
  final AdvisorRepository? repository;

  @override
  Widget build(BuildContext context) {
    final store = repository ?? locator<AdvisorRepository>();
    return MultiProvider(key: ValueKey('$field:$viewerId:$requestId'), providers: [
      ChangeNotifierProvider(create: (_) => LiveList<AdviceRequest>(store.watchRequests(field, viewerId))),
      ChangeNotifierProvider(create: (_) => LiveList<AdviceResponse>(store.watchResponses(requestId, field, viewerId))),
    ], child: _Conversation(requestId: requestId, viewerId: viewerId,
      isAdvisor: field == 'advisorId', repository: store));
  }
}

class _Conversation extends StatefulWidget {
  const _Conversation({required this.requestId, required this.viewerId, required this.isAdvisor, required this.repository});
  final String requestId, viewerId;
  final bool isAdvisor;
  final AdvisorRepository repository;
  @override
  State<_Conversation> createState() => _ConversationState();
}

class _ConversationState extends State<_Conversation> {
  final _reply = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late final _directory = widget.repository.watchDirectory();
  String? _seenVersion;
  Object? _sendError;
  String? _photoPath;
  Future<Uint8List?>? _photo;

  @override
  void dispose() {
    _reply.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _markRead(AdviceRequest request) {
    final event = ConversationActivity.forRequest(request, widget.isAdvisor);
    if (event == null || _seenVersion == event.version ||
        !locator.isRegistered<ConversationReadState>()) return;
    _seenVersion = event.version;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        locator<ConversationReadState>().markRead(widget.viewerId, event);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final requests = context.watch<LiveList<AdviceRequest>>();
    final replies = context.watch<LiveList<AdviceResponse>>();
    final online = context.watch<ConnectivityViewModel>().isOnline;
    final found = requests.items.where((r) => r.id == widget.requestId);
    if (found.isEmpty) return FormPage(title: t.chatConversation, children: [
      if (requests.isLoading) const Center(child: CircularProgressIndicator())
      else WorkspaceEmpty(icon: Icons.forum_outlined, text: requests.hasError ? t.errorUnknown : t.notFound),
    ]);
    final r = found.first;
    if (r.photoPath.isNotEmpty && r.photoPath != _photoPath && widget.repository is AdvisorPhotoRepository) {
      _photoPath = r.photoPath;
      _photo = (widget.repository as AdvisorPhotoRepository).loadRequestPhoto(r.photoPath);
    }
    final open = r.status != RequestStatus.closed;
    final busy = requests.isSaving || replies.isSaving;
    final ready = online && !busy && !requests.isLoading && !replies.isLoading && !requests.hasError && !replies.hasError;
    if (!replies.isLoading && !replies.hasError) _markRead(r);
    final (ink, fill) = switch (r.status) {
      RequestStatus.pending => (colors.onTertiaryContainer, colors.tertiaryContainer),
      RequestStatus.underReview => (colors.onSecondaryContainer, colors.secondaryContainer),
      RequestStatus.answered => (colors.onPrimaryContainer, colors.primaryContainer),
      RequestStatus.closed => (colors.onSurfaceVariant, colors.surfaceContainerHighest),
    };
    Future<void> send() async {
      if (!ready || !open || !_form.currentState!.validate()) return;
      final draft = _reply.text.trim();
      setState(() => _sendError = null);
      // A snackbar at the bottom would cover the persistent send button.
      // Keep any rejection beside the composer, without losing the message.
      final ok = await replies.run(() => widget.repository.respond(r, draft));
      if (!mounted) return;
      if (ok) {
        _reply.clear();
        if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      } else {
        setState(() => _sendError = replies.lastWriteError ?? StateError('Message not sent'));
      }
    }

    Future<void> close() async {
      final yes = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
        title: Text(t.closeQuestion), content: Text(t.closeQuestionConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(t.cancel)),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(t.closeQuestion)),
        ]));
      if (yes == true && context.mounted) await reportLiveWrite(context, requests,
        () => widget.repository.setStatus(r.id, RequestStatus.closed), success: t.saved);
    }

    final mobile = MediaQuery.sizeOf(context).width < 900;
    Widget partner(String name) => Row(children: [
      CircleAvatar(radius: 21, backgroundColor: colors.primaryContainer, foregroundColor: colors.onPrimaryContainer,
        child: Icon(widget.isAdvisor ? Icons.person_outline : Icons.support_agent_outlined)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium?.copyWith(color: mobile ? Colors.white : colors.onSurface)),
        Text(t.categoryName(r.category), style: theme.textTheme.bodySmall?.copyWith(color: mobile ? Colors.white70 : colors.onSurfaceVariant),
          maxLines: 1, overflow: TextOverflow.ellipsis),
      ])),
    ]);

    final messages = [
      (r.question, r.createdAt, !widget.isAdvisor, t.roleFarmer),
      for (final reply in replies.items)
        (reply.message, reply.createdAt, reply.fromAdvisor == widget.isAdvisor,
          reply.fromAdvisor ? t.roleAdvisor : t.roleFarmer),
    ];
    final thread = Column(children: [
            Container(color: colors.surface, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                const Icon(Icons.forum_outlined, size: 19),
                const SizedBox(width: 8),
                Expanded(child: Text(t.chatConversation, style: theme.textTheme.labelLarge)),
                Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(20)),
                  child: Text(t.statusName(r.status), style: theme.textTheme.labelMedium?.copyWith(color: ink))),
              ])),
            const Divider(height: 1),
            if (replies.isLoading || busy) const LinearProgressIndicator(),
            if (replies.hasError || requests.hasError)
              Padding(padding: const EdgeInsets.all(12), child: Text(t.errorUnknown, style: TextStyle(color: colors.error))),
            Expanded(child: ColoredBox(color: theme.scaffoldBackgroundColor, child: ListView.builder(
              controller: _scroll, reverse: true, padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final position = messages.length - 1 - index;
                final m = messages[position];
                final stamp = m.$2?.toLocal();
                final previous = position > 0 ? messages[position - 1].$2?.toLocal() : null;
                final newDay = stamp != null && (previous == null || !DateUtils.isSameDay(stamp, previous));
                return Column(children: [
                  if (stamp != null && newDay) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Chip(
                    label: Text(DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag()).format(stamp)),
                    backgroundColor: colors.surface)),
                  if (position == 0 && _photo != null)
                    Padding(padding: const EdgeInsets.only(bottom: 8), child: Align(
                      alignment: m.$3 ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                      child: FutureBuilder<Uint8List?>(future: _photo, builder: (context, snap) {
                        if (snap.hasError || (snap.connectionState == ConnectionState.done && snap.data == null)) {
                          return Text(t.errorUnknown, style: theme.textTheme.bodySmall);
                        }
                        if (!snap.hasData) return const LinearProgressIndicator();
                        return ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.memory(
                          snap.data!, width: 250, height: 170, fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Text(t.errorUnknown)));
                      }),
                    )),
                  _Bubble(message: m.$1, own: m.$3, sender: m.$4,
                    timestamp: stamp == null ? null : DateFormat.jm(Localizations.localeOf(context).toLanguageTag()).format(stamp)),
                ]);
              },
            ))),
            if (_sendError != null && open)
              Container(width: double.infinity, color: colors.errorContainer,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Text(
                  _sendError is FirebaseException && (_sendError as FirebaseException).code == 'permission-denied'
                    ? t.writePermissionDenied
                    : _sendError is TimeoutException ||
                      (_sendError is FirebaseException && ['unavailable','deadline-exceeded','aborted'].contains((_sendError as FirebaseException).code))
                      ? t.writeConnectionRequired
                      : _sendError is StateError ? t.workflowChanged : t.errorUnknown,
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.onErrorContainer))),
            if (open)
              Material(color: colors.surface, child: Padding(padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: Form(key: _form, child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Expanded(child: TextFormField(
                    key: const ValueKey('advisor-reply-draft'), controller: _reply, enabled: !busy,
                    minLines: 1, maxLines: 5, maxLength: 1000,
                    decoration: InputDecoration(hintText: t.chatMessageHint,
                      counterText: '', filled: true, fillColor: colors.surfaceContainerLow,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
                    validator: (v) => (v ?? '').trim().isEmpty ? t.errorRequired : null,
                    textInputAction: TextInputAction.newline,
                  )),
                  const SizedBox(width: 8),
                  Tooltip(message: t.chatSend, child: FilledButton(
                    key: const ValueKey('advisor-send-reply'), onPressed: ready ? send : null,
                    style: FilledButton.styleFrom(minimumSize: const Size(48,48), padding: const EdgeInsets.all(12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    child: busy ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send_rounded),
                  )),
                ]))))
            else Padding(padding: const EdgeInsets.all(16), child: Text(t.statusClosed)),
          ]);
    return Scaffold(
      appBar: AppBar(backgroundColor: mobile ? workspaceMobileBarBackground : colors.surface,
        foregroundColor: mobile ? Colors.white : colors.onSurface, systemOverlayStyle: mobile ? workspaceMobileBarOverlay : null, titleSpacing: 0,
        title: widget.isAdvisor ? partner(r.farmerName) : StreamBuilder<List<AdvisorEntry>>(
          stream: _directory, builder: (context, snap) {
            final names = (snap.data ?? []).where((a) => a.id == r.advisorId);
            return partner(names.isEmpty ? t.roleAdvisor : names.first.name);
          }),
        actions: [
          if (open && (!widget.isAdvisor || r.status == RequestStatus.pending)) PopupMenuButton<String>(tooltip: t.details,
            enabled: ready, onSelected: (action) {
              if (action == 'review') {
                reportLiveWrite(context, requests, () => widget.repository.setStatus(r.id, RequestStatus.underReview), success: t.saved);
              } else if (action == 'close') { close(); }
            },
            itemBuilder: (_) => [
              if (widget.isAdvisor && r.status == RequestStatus.pending)
                PopupMenuItem(value: 'review', child: Text(t.startReview)),
              if (!widget.isAdvisor) PopupMenuItem(value: 'close', child: Text(t.closeQuestion)),
            ]),
          const SizedBox(width: 8),
        ]),
      body: SafeArea(top: false, child: Column(children: [
        const OfflineBanner(),
        Expanded(child: LayoutBuilder(builder: (context, box) {
          if (box.maxWidth < 900) return thread;
          return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1180), child: Padding(
            padding: const EdgeInsets.all(18), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 280, child: SingleChildScrollView(child: WorkspaceSection(
                icon: Icons.info_outline, title: t.details,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(r.farmerName, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(t.roleFarmer, style: theme.textTheme.bodySmall),
                  const Divider(height: 24),
                  Text(t.categoryName(r.category), style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Chip(label: Text(t.statusName(r.status)), backgroundColor: fill),
                  const Divider(height: 24),
                  Text(t.chatConversations, style: theme.textTheme.labelLarge),
                  const SizedBox(height: 6),
                  Text('${messages.length}', style: theme.textTheme.headlineSmall),
                ])))),
              const SizedBox(width: 16),
              Expanded(child: Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias, child: thread)),
            ]))));
        })),
      ])),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.own, required this.sender, this.timestamp});
  final String message, sender;
  final bool own;
  final String? timestamp;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = AppLocalizations.of(context);
    return LayoutBuilder(builder: (context, box) => Align(
      alignment: own ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: ConstrainedBox(constraints: BoxConstraints(maxWidth: math.min(540.0, box.maxWidth * .86)),
        child: Container(margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: own ? colors.primaryContainer : colors.surface,
            border: Border.all(color: own ? colors.primaryContainer : colors.outlineVariant),
            borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(17), topEnd: const Radius.circular(17),
              bottomStart: Radius.circular(own ? 17 : 4), bottomEnd: Radius.circular(own ? 4 : 17))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(own ? text.chatYou : sender, style: theme.textTheme.labelSmall?.copyWith(
              color: own ? colors.onPrimaryContainer : colors.primary, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            SelectableText(message, style: theme.textTheme.bodyLarge?.copyWith(
              color: own ? colors.onPrimaryContainer : colors.onSurface, height: 1.4)),
            if (timestamp != null) ...[
              const SizedBox(height: 5),
              Text(timestamp!, style: theme.textTheme.labelSmall?.copyWith(color: own ? colors.onPrimaryContainer : colors.onSurfaceVariant)),
            ],
          ]),
        ),
      ),
    ));
  }
}
