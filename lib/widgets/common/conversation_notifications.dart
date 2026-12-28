import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../models/advice_model.dart';
import '../../models/user_model.dart';
import '../../repositories/advisor_repository.dart';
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
        return button(events.where((e) => state.isUnread(widget.profile.uid, e)).length);
      }));
  }
}

class ConversationActivityPanel extends StatefulWidget {
  const ConversationActivityPanel({super.key, required this.profile});
  final UserModel profile;
  @override
  State<ConversationActivityPanel> createState() => _ConversationActivityPanelState();
}
class _ConversationActivityPanelState extends State<ConversationActivityPanel> {
  bool get advisor => widget.profile.role == UserRole.advisor;
  late final _stream = locator<AdvisorRepository>().watchRequests(advisor ? 'advisorId' : 'farmerId', widget.profile.uid);
  late final _state = locator<ConversationReadState>();
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return StreamBuilder<List<AdviceRequest>>(stream: _stream, builder: (context, snap) {
      if (snap.hasError) return Text(t.errorUnknown);
      if (!snap.hasData) return const LinearProgressIndicator();
      final items = ConversationActivity.fromRequests(snap.data!, advisor);
      return ListenableBuilder(listenable: _state, builder: (context, _) {
        final unread = items.where((e) => _state.isUnread(widget.profile.uid, e)).length;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(t.chatActivity, style: theme.textTheme.titleLarge)),
            if (unread > 0) Badge(label: Text('$unread')),
          ]),
          const SizedBox(height: 8),
          if (items.isEmpty) Card(margin: EdgeInsets.zero, child: ListTile(
            leading: const Icon(Icons.chat_bubble_outline), title: Text(t.chatNoActivity)))
          else for (final event in items.take(30))
            Card(margin: const EdgeInsets.only(bottom: 8),
              color: _state.isUnread(widget.profile.uid, event) ? colors.primaryContainer : colors.surface,
              child: ListTile(
                leading: CircleAvatar(backgroundColor: colors.surface,
                  child: Icon(event.fromAdvisor ? Icons.support_agent_outlined : Icons.chat_bubble_outline, color: colors.primary)),
                title: Text(event.fromAdvisor ? t.waterAlertAdvisor : t.waterAlertQuestion),
                subtitle: Text([
                  if (advisor) event.request.farmerName,
                  event.request.question,
                  if (event.date != null) DateFormat.yMMMd(locale).add_jm().format(event.date!.toLocal()),
                ].join('\n'), maxLines: 3, overflow: TextOverflow.ellipsis),
                trailing: _state.isUnread(widget.profile.uid,event)
                  ? IconButton(tooltip: t.waterMarkRead, icon: const Icon(Icons.done_all),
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
    });
  }
}
