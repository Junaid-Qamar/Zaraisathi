import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../models/advice_model.dart';
import '../../models/user_model.dart';
import '../../repositories/advisor_repository.dart';
import '../../repositories/notification_repository.dart';
import 'workspace_panels.dart';
import '../../services/conversation_activity.dart';

/// An accessible notification shortcut with an actual live unread count.
class ConversationBell extends StatefulWidget {
  const ConversationBell({super.key, required this.profile});
  final UserModel profile;
  @override
  State<ConversationBell> createState() => _ConversationBellState();
}
class _ConversationBellState extends State<ConversationBell> {
  bool get advisor => widget.profile.role == UserRole.advisor;
  late final Stream<List<AdviceRequest>>? _stream = locator.isRegistered<AdvisorRepository>()
    ? locator<AdvisorRepository>().watchRequests(advisor ? 'advisorId' : 'farmerId', widget.profile.uid) : null;
  late final Stream<List<WaterAlertItem>>? _water = locator.isRegistered<NotificationRepository>()
    ? locator<NotificationRepository>().watchWaterAlerts(widget.profile.uid) : null;
  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    void open() => context.goNamed(advisor ? AppRoutes.advisorAlerts : AppRoutes.waterAlerts);
    final state = locator.isRegistered<ConversationReadState>() ? locator<ConversationReadState>() : null;
    Widget button(int count) => IconButton(
      tooltip: text.chatNotifications, onPressed: open,
      icon: Badge(isLabelVisible: count > 0, label: Text(count > 99 ? '99+' : '$count'),
        child: const Icon(Icons.notifications_none_rounded)));
    if (_stream == null || state == null) return button(0);
    return StreamBuilder<List<AdviceRequest>>(stream: _stream, builder: (context, snap) =>
      ListenableBuilder(listenable: state, builder: (context, _) {
        final events = ConversationActivity.fromRequests(snap.hasError ? [] : snap.data ?? [], advisor);
        final chatCount = events.where((e) => state.isUnread(widget.profile.uid, e)).length;
        if (_water == null) return button(chatCount);
        return StreamBuilder<List<WaterAlertItem>>(stream: _water, builder: (context, water) {
          final waterCount = (water.hasError ? <WaterAlertItem>[] : water.data ?? [])
            .where((item) => !item.read).length;
          return button(chatCount + waterCount);
        });
      }));
  }
}

class ConversationActivityPanel extends StatefulWidget {
  const ConversationActivityPanel({super.key, required this.profile, this.repository, this.readState});
  final UserModel profile;
  final AdvisorRepository? repository;
  final ConversationReadState? readState;
  @override
  State<ConversationActivityPanel> createState() => _ConversationActivityPanelState();
}
class _ConversationActivityPanelState extends State<ConversationActivityPanel> {
  bool get advisor => widget.profile.role == UserRole.advisor;
  late final _stream = (widget.repository ?? locator<AdvisorRepository>()).watchRequests(advisor ? 'advisorId' : 'farmerId', widget.profile.uid);
  late final _state = widget.readState ?? locator<ConversationReadState>();
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return WorkspaceSection(icon: Icons.forum_outlined, title: t.chatActivity, child:
    StreamBuilder<List<AdviceRequest>>(stream: _stream, builder: (context, snap) {
      if (snap.hasError) return Text(t.errorUnknown);
      if (!snap.hasData) return const LinearProgressIndicator();
      final items = ConversationActivity.fromRequests(snap.data!, advisor);
      return ListenableBuilder(listenable: _state, builder: (context, _) {
        final unread = items.where((e) => _state.isUnread(widget.profile.uid, e)).length;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (unread > 0) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
            Expanded(child: Text('$unread / ${items.length}', style: Theme.of(context).textTheme.labelLarge)),
            TextButton.icon(key: const ValueKey('mark-conversations-read'),
              onPressed: () => _state.markAllRead(widget.profile.uid, items),
              icon: const Icon(Icons.done_all), label: Text(t.waterMarkRead)),
          ])),
          if (items.isEmpty) Card(margin: EdgeInsets.zero, child: ListTile(
            leading: const Icon(Icons.chat_bubble_outline), title: Text(t.chatNoActivity)))
          else for (final event in items.take(30))
            Card(margin: const EdgeInsets.only(bottom: 8),
              color: _state.isUnread(widget.profile.uid, event) ? colors.primaryContainer : colors.surface,
              child: ListTile(
                leading: CircleAvatar(backgroundColor: colors.surface,
                  child: Icon(event.fromAdvisor ? Icons.support_agent_outlined : Icons.chat_bubble_outline, color: colors.primary)),
                title: Text(event.fromAdvisor ? t.waterAlertAdvisor : t.waterAlertQuestion,
                  style: TextStyle(fontWeight: _state.isUnread(widget.profile.uid, event) ? FontWeight.w700 : FontWeight.w500)),
                subtitle: Text([
                  if (advisor) event.request.farmerName,
                  event.request.question,
                  if (event.date != null) DateFormat.yMMMd(locale).add_jm().format(event.date!.toLocal()),
                ].join('\n'), maxLines: 3, overflow: TextOverflow.ellipsis),
                trailing: _state.isUnread(widget.profile.uid,event)
                  ? IconButton(key: ValueKey('read-conversation-${event.request.id}'), tooltip: t.waterMarkRead, icon: const Icon(Icons.done_all),
                    onPressed: () => _state.markRead(widget.profile.uid,event))
                  : const Icon(Icons.chevron_right),
                onTap: () {
                  _state.markRead(widget.profile.uid,event);
                  context.goNamed(advisor ? AppRoutes.advisorRequest : AppRoutes.farmerRequest,
                    pathParameters: {'requestId': event.request.id});
                },
              )),
        ]);
      });
    }));
  }
}
