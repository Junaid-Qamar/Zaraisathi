import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/advice_labels.dart';
import '../../core/utils/messages.dart';
import '../../models/user_model.dart';
import '../../repositories/user_repository.dart';
import '../../viewmodels/live_list.dart';
import 'admin_widgets.dart';

class AdminUsersPanel extends StatefulWidget {
  const AdminUsersPanel({super.key, required this.repository, required this.currentUserId,
    required this.onOpenUser, this.initialStatus});
  final UserRepository repository;
  final String currentUserId;
  final ValueChanged<UserModel> onOpenUser;
  final AccountStatus? initialStatus;

  @override
  State<AdminUsersPanel> createState() => _AdminUsersPanelState();
}

class _AdminUsersPanelState extends State<AdminUsersPanel> {
  String _query = '';
  UserRole? _role;
  bool _pendingFirst = true;
  late AccountStatus? _status = widget.initialStatus;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
    _query = '';
    _role = null;
    _status = null;
    _pendingFirst = true;
    _search.clear();
  });

  Future<void> _changeStatus(UserModel user, AccountStatus status, LiveList<UserModel> list) async {
    final text = AppLocalizations.of(context);
    final label = status == AccountStatus.active ? text.activate : text.suspend;
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(label), content: Text(user.name), actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(text.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(label)),
      ],
    ));
    if (confirmed != true || !mounted) return;
    await reportLiveWrite(context, list, () => widget.repository.setAccountStatus(user, status),
      success: status == AccountStatus.active ? text.accountApproved : text.saved);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final list = context.watch<LiveList<UserModel>>();
    final facilitators = list.items.where((u) =>
      u.role == UserRole.facilitator && u.status == AccountStatus.active).toList();
    final found = list.items.where((u) =>
      (_role == null || u.role == _role) && (_status == null || u.status == _status) &&
      '${u.name} ${u.email} ${u.phone} ${u.village} ${u.district}'.toLowerCase().contains(_query.trim().toLowerCase())).toList()
      ..sort((a, b) {
        if (_pendingFirst && (a.status == AccountStatus.pending) != (b.status == AccountStatus.pending)) {
          return a.status == AccountStatus.pending ? -1 : 1;
        }
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    final filters = _query.isNotEmpty || _role != null || _status != null;

    Widget actions(UserModel user) => user.uid == widget.currentUserId
      ? const SizedBox(width: 48)
      : PopupMenuButton<String>(
          tooltip: text.adminUserActions, enabled: !list.isSaving,
          onSelected: (choice) async {
            if (choice == 'activate' || choice == 'suspend') {
              await _changeStatus(user, choice == 'activate' ? AccountStatus.active : AccountStatus.suspended, list);
            } else {
              await reportLiveWrite(context, list, () => widget.repository.assignFacilitator(user.uid, choice), success: text.saved);
            }
          },
          itemBuilder: (_) => [
            if (user.status != AccountStatus.active)
              PopupMenuItem(value: 'activate', child: Text(text.activate))
            else if (user.role == UserRole.advisor)
              PopupMenuItem(value: 'activate', child: Text(text.restoreAdvisorDirectory)),
            if (user.status != AccountStatus.suspended)
              PopupMenuItem(value: 'suspend', child: Text(text.suspend)),
            if (user.role == UserRole.farmer)
              for (final facilitator in facilitators)
                PopupMenuItem(value: facilitator.uid,
                  child: Text('${text.assignTo}: ${facilitator.name}')),
          ],
        );

    return LayoutBuilder(builder: (context, box) {
      final desktop = box.maxWidth >= 780;
      final padding = box.maxWidth >= 700 ? 28.0 : 16.0;
      return CustomScrollView(slivers: [
        SliverPadding(padding: EdgeInsets.fromLTRB(padding, padding, padding, 12),
          sliver: SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(text.adminUserDirectory, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 5),
            Text(text.adminUsersIntro, style: TextStyle(color: colors.onSurfaceVariant)),
            const SizedBox(height: 20),
            Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                LayoutBuilder(builder: (context, constraints) {
                  final search = TextField(key: const ValueKey('admin-user-search'), controller: _search,
                    decoration: InputDecoration(labelText: text.adminSearchUsers, prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isEmpty ? null : IconButton(icon: const Icon(Icons.clear),
                        tooltip: text.cancel, onPressed: () { _search.clear(); setState(() => _query = ''); })),
                    onChanged: (q) => setState(() => _query = q));
                  final role = DropdownButtonFormField<UserRole>(key: ValueKey('admin-role-${_role?.name ?? 'all'}'),
                    value: _role, isExpanded: true,
                    decoration: InputDecoration(labelText: text.roleLabel), hint: Text(text.all),
                    items: [DropdownMenuItem<UserRole>(value: null, child: Text(text.all)),
                      for (final r in UserRole.values) DropdownMenuItem(value: r,
                        child: Text(text.role(r), overflow: TextOverflow.ellipsis))],
                    onChanged: (v) => setState(() => _role = v));
                  if (constraints.maxWidth >= 550) return Row(children: [
                    Expanded(flex: 3, child: search), const SizedBox(width: 12), Expanded(flex: 2, child: role),
                  ]);
                  return Column(children: [search, const SizedBox(height: 10), role]);
                }),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 7, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  for (final status in [null, ...AccountStatus.values])
                    ChoiceChip(key: ValueKey('admin-filter-${status?.name ?? 'all'}'),
                      label: Text(status == null ? text.all : accountStatusLabel(text, status)),
                      selected: _status == status, onSelected: (_) => setState(() => _status = status)),
                  FilterChip(key: const ValueKey('admin-sort-pending'), selected: _pendingFirst,
                    avatar: const Icon(Icons.swap_vert, size: 18),
                    label: Text(_pendingFirst ? text.staffPendingFirst : text.staffNameOrder),
                    onSelected: (value) => setState(() => _pendingFirst = value)),
                  if (filters || !_pendingFirst) TextButton(onPressed: _reset, child: Text(text.adminClearFilters)),
                ]),
              ]),
            )),
            const SizedBox(height: 16),
            if (list.isSaving) const LinearProgressIndicator(),
            if (!list.isLoading && !list.hasError)
              Text('${text.users}: ${adminNumber(context, found.length)} / ${adminNumber(context, list.items.length)}',
                style: theme.textTheme.titleMedium),
            if (desktop && found.isNotEmpty && !list.isLoading && !list.hasError) ...[
              const SizedBox(height: 12),
              Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: colors.surfaceContainerHighest.withAlpha(130),
                  borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  Expanded(flex: 4, child: Text(text.fullName, style: theme.textTheme.labelLarge)),
                  Expanded(flex: 3, child: Text(text.roleLabel, style: theme.textTheme.labelLarge)),
                  Expanded(flex: 2, child: Text(text.adminAccountStatus, style: theme.textTheme.labelLarge)),
                  const SizedBox(width: 48),
                ])),
            ],
          ]))),
        if (list.isLoading || list.hasError || found.isEmpty)
          SliverPadding(padding: EdgeInsets.symmetric(horizontal: padding), sliver: SliverToBoxAdapter(
            child: Card(margin: EdgeInsets.zero, child: list.isLoading
              ? const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
              : AdminEmpty(icon: list.hasError ? Icons.cloud_off_outlined : Icons.person_search_outlined,
                  label: list.hasError ? text.errorUnknown : text.adminNoUsers)),
          ))
        else
          SliverPadding(padding: EdgeInsets.fromLTRB(padding, 0, padding, padding), sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, i) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _UserRow(user: found[i], desktop: desktop, actions: actions(found[i]),
                onTap: () => widget.onOpenUser(found[i])),
            ), childCount: found.length),
          )),
      ]);
    });
  }
}

class _UserRow extends StatelessWidget {
  const _UserRow({required this.user, required this.desktop, required this.actions, required this.onTap});
  final UserModel user;
  final bool desktop;
  final Widget actions;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = AppLocalizations.of(context);
    final contact = user.email.isEmpty ? user.phone : user.email;
    final location = [user.village, user.district].where((s) => s.isNotEmpty).join(' · ');
    final person = Row(children: [
      AdminAvatar(user), const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(user.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
        if (contact.isNotEmpty) Text(contact, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        if (location.isNotEmpty) Text(location, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ])),
    ]);
    return Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.all(14),
        child: desktop ? Row(children: [
          Expanded(flex: 4, child: person),
          Expanded(flex: 3, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text(text.role(user.role)))),
          Expanded(flex: 2, child: Align(alignment: AlignmentDirectional.centerStart, child: AdminStatusBadge(user.status))),
          SizedBox(width: 48, child: actions),
        ]) : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: person), actions]),
          const SizedBox(height: 10),
          Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            AdminStatusBadge(user.status), Text(text.role(user.role), style: theme.textTheme.bodySmall),
          ]),
        ]),
      )),
    );
  }
}
