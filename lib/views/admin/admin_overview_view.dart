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
import '../../widgets/common/workspace_panels.dart';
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
        _OverviewHero(onUsers: () => widget.onUsers(null), onContent: widget.onContent,
          pendingCount: ready ? pending.length : null, onApprovals: () => widget.onUsers(AccountStatus.pending)),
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
            Expanded(flex: 5, child: approval), const SizedBox(width: 14),
            Expanded(flex: 4, child: Column(children: [
              _NewRegistrations(users: users, loading: list.isLoading, error: list.hasError),
              const SizedBox(height: 12),
              distribution,
            ])),
          ])
        else ...[approval, const SizedBox(height: 12), distribution, const SizedBox(height: 12),
          _NewRegistrations(users: users, loading: list.isLoading, error: list.hasError)],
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
  const _OverviewHero({required this.onUsers, required this.onContent,
    required this.pendingCount, required this.onApprovals});
  final VoidCallback onUsers, onContent, onApprovals;
  final int? pendingCount;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return WorkspaceHero(asset: FarmPhotos.aerial, title: text.adminManageTitle,
      subtitle: text.adminManageIntro,
      action: Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.icon(key: const ValueKey('admin-manage-users'), onPressed: onUsers,
          style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF103D2B)),
          icon: const Icon(Icons.people_outline), label: Text(text.adminManageUsers)),
        OutlinedButton.icon(onPressed: onContent,
          style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white70)),
          icon: const Icon(Icons.campaign_outlined), label: Text(text.announcements)),
        if (pendingCount != null && pendingCount! > 0)
          TextButton.icon(onPressed: onApprovals,
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFE7F3D9)),
            icon: const Icon(Icons.pending_actions_outlined), label: Text('$pendingCount · ${text.approvalPending}')),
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
        else ...[
          ClipRRect(borderRadius: BorderRadius.circular(9), child: Row(children: [
            for (final role in UserRole.values)
              if (users.any((u) => u.role == role))
                Expanded(flex: users.where((u) => u.role == role).length,
                  child: Container(height: 16, color: roleColor(role))),
          ])),
          const SizedBox(height: 20),
          for (final role in UserRole.values) ...[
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
        else LayoutBuilder(builder: (context, box) {
          if (box.maxWidth >= 440) return Column(children: [
            Row(children: [
              Expanded(flex: 4, child: Text(text.fullName, style: theme.textTheme.labelSmall)),
              Expanded(flex: 3, child: Text(text.accountType, style: theme.textTheme.labelSmall)),
              Expanded(flex: 2, child: Text(text.statusPending, style: theme.textTheme.labelSmall)),
            ]),
            const Divider(),
            for (final user in users.take(4)) ...[
              InkWell(onTap: () => onOpenUser(user), child: Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Row(children: [
                Expanded(flex: 4, child: Row(children: [AdminAvatar(user, size: 30), const SizedBox(width: 8),
                  Expanded(child: Text(user.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium))])),
                Expanded(flex: 3, child: Text(text.role(user.role), style: theme.textTheme.bodySmall)),
                Expanded(flex: 2, child: AdminStatusBadge(user.status)),
                const Icon(Icons.chevron_right, size: 17),
              ]))),
              const Divider(height: 1),
            ],
          ]);
          return Column(children: [
           for (final user in users.take(4)) ...[
          ListTile(contentPadding: EdgeInsets.zero, leading: AdminAvatar(user),
            title: Text(user.name, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text([text.role(user.role), if (user.district.isNotEmpty) user.district].join(' · ')), trailing: const Icon(Icons.chevron_right),
            onTap: () => onOpenUser(user)),
          const Divider(height: 1),
          ],
          ]);
        }),
        const SizedBox(height: 12),
        OutlinedButton.icon(key: const ValueKey('admin-review-approvals'),
          onPressed: onViewAll, icon: const Icon(Icons.fact_check_outlined),
          label: Text(text.adminReviewApprovals)),
      ]),
    ));
  }
}

class _NewRegistrations extends StatelessWidget {
  const _NewRegistrations({required this.users, required this.loading, required this.error});
  final List<UserModel> users;
  final bool loading, error;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final now = DateTime.now();
    final months = [for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i)];
    final counts = [for (final month in months) users.where((u) =>
      u.createdAt?.year == month.year && u.createdAt?.month == month.month).length];
    final max = counts.fold(1, (a, b) => a > b ? a : b);
    return Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t.adminNewUsers, style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        if (loading) const LinearProgressIndicator()
        else if (error) Text(t.errorUnknown)
        else if (users.every((u) => u.createdAt == null)) Text(t.adminRegistrationUnavailable,
          style: theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant))
        else SizedBox(height: 125, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (var i = 0; i < months.length; i++) Expanded(child: Tooltip(
            message: '${DateFormat.yMMM(Localizations.localeOf(context).toLanguageTag()).format(months[i])}: ${counts[i]}',
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: Column(
              mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('${counts[i]}', style: theme.textTheme.labelSmall),
                const SizedBox(height: 4),
                AnimatedContainer(duration: const Duration(milliseconds: 260), curve: Curves.easeOut,
                  height: 4 + 72 * counts[i] / max,
                  width: 22, decoration: BoxDecoration(borderRadius: BorderRadius.circular(5),
                    gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter,
                      colors: [c.primary, const Color(0xFF78C580)]))),
                const SizedBox(height: 6),
                Text(DateFormat.MMM(Localizations.localeOf(context).toLanguageTag()).format(months[i]),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelSmall),
              ])))),
        ])),
      ]))));
  }
}
