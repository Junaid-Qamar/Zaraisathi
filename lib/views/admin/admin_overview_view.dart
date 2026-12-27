import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/messages.dart';
import '../../models/user_model.dart';
import '../../repositories/content_repository.dart';
import '../../viewmodels/live_list.dart';
import '../../widgets/common/farm_photos.dart';
import 'admin_widgets.dart';

class AdminOverview extends StatefulWidget {
  const AdminOverview({super.key, required this.repository,
    required this.onUsers, required this.onContent, required this.onActivity,
    required this.onOpenUser});
  final ContentRepository repository;
  final void Function(AccountStatus? status) onUsers;
  final VoidCallback onContent;
  final VoidCallback onActivity;
  final ValueChanged<UserModel> onOpenUser;

  @override
  State<AdminOverview> createState() => _AdminOverviewState();
}

class _AdminOverviewState extends State<AdminOverview> {
  static const _collections = ['farms', 'crops', 'advisor_requests'];
  late Map<String, Future<int?>> _counts = _load();

  Map<String, Future<int?>> _load() => {
    for (final name in _collections) name: _count(name),
  };

  Future<int?> _count(String name) async {
    try {
      return await widget.repository.count(name).timeout(const Duration(seconds: 15));
    } catch (error) {
      debugPrint('Admin count ($name): $error');
      return null;
    }
  }

  void _refresh() => setState(() => _counts = _load());

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final list = context.watch<LiveList<UserModel>>();
    final users = list.items;
    final pending = users.where((u) => u.status == AccountStatus.pending).toList();
    int count(AccountStatus status) => users.where((u) => u.status == status).length;
    final ready = !list.isLoading && !list.hasError;
    final distribution = _RoleDistribution(users: users,
      loading: list.isLoading, error: list.hasError);
    final approval = _ApprovalQueue(users: pending,
      loading: list.isLoading, error: list.hasError,
      onOpenUser: widget.onOpenUser, onViewAll: () => widget.onUsers(AccountStatus.pending));

    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 800;
      final padding = box.maxWidth >= 700 ? 28.0 : 16.0;
      return ListView(padding: EdgeInsets.all(padding), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(text.adminOverview, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(DateFormat.yMMMMd(Localizations.localeOf(context).toLanguageTag()).format(DateTime.now()),
              style: TextStyle(color: colors.onSurfaceVariant)),
          ])),
          const SizedBox(width: 8),
          if (wide) OutlinedButton.icon(key: const ValueKey('admin-refresh-counts'),
            onPressed: _refresh, icon: const Icon(Icons.refresh), label: Text(text.adminRefresh))
          else IconButton(key: const ValueKey('admin-refresh-counts'),
            tooltip: text.adminRefresh, onPressed: _refresh, icon: const Icon(Icons.refresh)),
        ]),
        const SizedBox(height: 18),
        _OverviewHero(onUsers: () => widget.onUsers(null), onContent: widget.onContent),
        const SizedBox(height: 22),
        Text(text.adminAccounts, style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        AdminGrid(minWidth: 135, children: [
          for (final (label, icon, tint, value, status) in <(String, IconData, Color, int, AccountStatus?)>[
            (text.adminTotalUsers, Icons.people_outline, AppTheme.deepGreen, users.length, null),
            (text.adminActive, Icons.verified_user_outlined, AppTheme.jade, count(AccountStatus.active), AccountStatus.active),
            (text.approvalPending, Icons.pending_actions_outlined, AppTheme.harvestGold, pending.length, AccountStatus.pending),
            (text.adminSuspended, Icons.block_outlined, colors.error, count(AccountStatus.suspended), AccountStatus.suspended),
          ]) AdminMetric(key: ValueKey('admin-accounts-${status?.name ?? 'all'}'),
            label: label, icon: icon, tint: tint, value: ready ? value : null,
            loading: list.isLoading, error: list.hasError, onTap: () => widget.onUsers(status)),
        ]),
        const SizedBox(height: 22),
        if (wide)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: distribution), const SizedBox(width: 14),
            Expanded(child: approval),
          ])
        else ...[distribution, const SizedBox(height: 12), approval],
        const SizedBox(height: 22),
        Text(text.adminRecords, style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        AdminGrid(minWidth: 140, maxColumns: 3, children: [
          for (final (name, label, icon, tint) in [
            ('farms', text.farms, Icons.landscape_outlined, AppTheme.deepGreen),
            ('crops', text.crops, Icons.grass_outlined, AppTheme.jade),
            ('advisor_requests', text.requests, Icons.question_answer_outlined, AppTheme.waterBlue),
          ]) FutureBuilder<int?>(future: _counts[name], builder: (context, snapshot) {
            final waiting = snapshot.connectionState != ConnectionState.done;
            return AdminMetric(key: ValueKey('admin-records-$name'),
              label: label, icon: icon, tint: tint,
              value: waiting ? null : snapshot.data, loading: waiting,
              error: !waiting && (snapshot.hasError || snapshot.data == null));
          }),
        ]),
        const SizedBox(height: 18),
        Card(margin: EdgeInsets.zero, child: ListTile(
          leading: Icon(Icons.history, color: colors.primary),
          title: Text(text.logs), subtitle: Text(text.adminActivityIntro),
          trailing: const Icon(Icons.chevron_right), onTap: widget.onActivity,
        )),
      ]);
    });
  }
}

class _OverviewHero extends StatelessWidget {
  const _OverviewHero({required this.onUsers, required this.onContent});
  final VoidCallback onUsers;
  final VoidCallback onContent;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return ClipRRect(borderRadius: BorderRadius.circular(20), child: Stack(children: [
      const Positioned.fill(child: FarmPhoto(FarmPhotos.landscape, radius: 0,
        alignment: Alignment(0, -.25))),
      const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xF010382C), Color(0xCC10382C), Color(0x8A10382C)],
          begin: AlignmentDirectional.centerStart, end: AlignmentDirectional.centerEnd),
      ))),
      Padding(padding: const EdgeInsets.all(22), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text.adminManageTitle, style: const TextStyle(color: Colors.white,
            fontSize: 25, fontWeight: FontWeight.w800, height: 1.15)),
          const SizedBox(height: 8),
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 540),
            child: Text(text.adminManageIntro, style: const TextStyle(color: Colors.white, height: 1.4))),
          const SizedBox(height: 17),
          Wrap(spacing: 10, runSpacing: 8, children: [
            FilledButton.icon(key: const ValueKey('admin-manage-users'), onPressed: onUsers,
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE6F3DD), foregroundColor: const Color(0xFF174933)),
              icon: const Icon(Icons.people_outline), label: Text(text.adminManageUsers)),
            OutlinedButton.icon(onPressed: onContent,
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white70)),
              icon: const Icon(Icons.campaign_outlined), label: Text(text.announcements)),
          ]),
        ],
      )),
    ]));
  }
}

class _RoleDistribution extends StatelessWidget {
  const _RoleDistribution({required this.users, required this.loading, required this.error});
  final List<UserModel> users;
  final bool loading;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = AppLocalizations.of(context);
    return Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(text.adminRoleDistribution, style: theme.textTheme.titleLarge),
        const SizedBox(height: 5),
        Text(text.adminRoleIntro, style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
        const SizedBox(height: 18),
        if (loading) const Center(child: CircularProgressIndicator())
        else if (error) AdminEmpty(icon: Icons.cloud_off_outlined, label: text.errorUnknown)
        else if (users.isEmpty) AdminEmpty(icon: Icons.people_outline, label: text.nothingYet)
        else for (final role in UserRole.values) ...[
          Builder(builder: (context) {
            final count = users.where((u) => u.role == role).length;
            final fraction = count / users.length;
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(roleIcon(role), size: 19, color: colors.onSurfaceVariant), const SizedBox(width: 8),
                Expanded(child: Text(text.role(role), style: theme.textTheme.bodyMedium)),
                Text(adminNumber(context, count), style: theme.textTheme.titleMedium),
              ]),
              const SizedBox(height: 7),
              Semantics(label: text.role(role), value: '${(fraction * 100).round()}%',
                child: ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(
                  value: fraction, minHeight: 8, color: roleColor(role), backgroundColor: colors.surfaceContainerHighest))),
            ]);
          }),
          const SizedBox(height: 14),
        ],
      ]),
    ));
  }
}

class _ApprovalQueue extends StatelessWidget {
  const _ApprovalQueue({required this.users, required this.loading, required this.error,
    required this.onOpenUser, required this.onViewAll});
  final List<UserModel> users;
  final bool loading;
  final bool error;
  final ValueChanged<UserModel> onOpenUser;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = AppLocalizations.of(context);
    return Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(text.adminApprovalQueue, style: theme.textTheme.titleLarge)),
          Icon(Icons.pending_actions_outlined, color: theme.colorScheme.tertiary),
        ]),
        const SizedBox(height: 8),
        if (loading) const Center(child: CircularProgressIndicator())
        else if (error) AdminEmpty(icon: Icons.cloud_off_outlined, label: text.errorUnknown)
        else if (users.isEmpty) AdminEmpty(icon: Icons.check_circle_outline, label: text.adminNoPending)
        else for (final user in users.take(4)) ...[
          ListTile(contentPadding: EdgeInsets.zero, leading: AdminAvatar(user),
            title: Text(user.name, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(text.role(user.role)), trailing: const Icon(Icons.chevron_right),
            onTap: () => onOpenUser(user)),
          const Divider(height: 1),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(key: const ValueKey('admin-review-approvals'),
          onPressed: onViewAll, icon: const Icon(Icons.fact_check_outlined),
          label: Text(text.adminReviewApprovals)),
      ]),
    ));
  }
}
