import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/advice_labels.dart';
import '../../core/utils/messages.dart';
import '../../models/user_model.dart';
import '../../repositories/user_repository.dart';
import '../../viewmodels/acting_farmer.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/live_list.dart';
import '../../widgets/common/confirm_delete.dart';
import '../../widgets/forms/form_page.dart';
import '../../widgets/forms/profile_fields.dart';
import 'admin_widgets.dart';

/// Everything an administrator can do with one user.
class AdminUserView extends StatelessWidget {
  const AdminUserView({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LiveList<UserModel>(
          locator<UserRepository>().watchUsers(null, null)),
      child: Consumer<LiveList<UserModel>>(
        builder: (context, list, _) {
          final text = AppLocalizations.of(context);
          final found = list.items.where((u) => u.uid == userId);
          if (found.isEmpty) {
            return FormPage(title: text.users, children: [
              if (list.isLoading)
                const Center(child: CircularProgressIndicator())
              else
                Text(list.hasError ? text.errorUnknown : text.notFound),
            ]);
          }
          return _UserForm(user: found.first, list: list);
        },
      ),
    );
  }
}

class _UserForm extends StatefulWidget {
  const _UserForm({required this.user, required this.list});

  final UserModel user;
  final LiveList<UserModel> list;

  @override
  State<_UserForm> createState() => _UserFormState();
}

class _UserFormState extends State<_UserForm> {
  final _formKey = GlobalKey<FormState>();
  int _roleVersion = 0;
  late final _profile = ProfileControllers(widget.user);

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  Future<bool> _run(Future<void> Function() action) =>
      reportLiveWrite(context, widget.list, action, success: AppLocalizations.of(context).saved);

  Widget _person(String label, String value, UserRole role,
      void Function(String) onChanged) {
    final options = widget.list.items.where(
        (u) => u.role == role && u.status == AccountStatus.active).toList();
    final current = options.any((u) => u.uid == value) ? value : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        key: ValueKey('$label $current ${options.length}'),
        value: current,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          const DropdownMenuItem(value: '', child: Text('-')),
          for (final u in options)
            DropdownMenuItem(value: u.uid, child: Text(u.name, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: widget.list.isSaving ? null : (id) {
          if (id != null) onChanged(id);
        },
      ),
    );
  }

  Widget _panel(String title, List<Widget> children, {Color? titleColor}) => Card(
    margin: EdgeInsets.zero,
    child: Padding(padding: const EdgeInsets.all(18), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: titleColor)),
        const SizedBox(height: 16), ...children,
      ],
    )),
  );

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final user = widget.user;
    final repository = locator<UserRepository>();
    final isSelf = context.read<AuthViewModel>().user?.uid == user.uid;
    final saving = widget.list.isSaving;
    final contact = user.email.isEmpty ? user.phone : user.email;

    return FormPage(
      title: text.adminProfileDetails,
      formKey: _formKey,
      maxWidth: 760,
      children: [
        Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(18),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AdminAvatar(user, size: 62), const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(user.name, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              if (contact.isNotEmpty) Text(contact, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 10),
              Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                AdminStatusBadge(user.status), Text(text.role(user.role)),
              ]),
            ])),
          ]),
        )),
        const SizedBox(height: 14),
        if (saving) const LinearProgressIndicator(),
        _panel(text.adminProfileDetails, [
          ProfileFields(controllers: _profile),
          FilledButton.icon(
            icon: const Icon(Icons.save_outlined),
            onPressed: saving ? null : () {
              if (!_formKey.currentState!.validate()) return;
              _run(() => repository.adminUpdate(user.uid, _profile.details.toMap()));
            },
            label: Text(text.save),
          ),
        ]),
        if (!isSelf) ...[
          const SizedBox(height: 14),
          _panel(text.adminAccountAccess, [
            DropdownButtonFormField<UserRole>(
              key: ValueKey((user.role, _roleVersion)), value: user.role, isExpanded: true,
              decoration: InputDecoration(labelText: text.roleLabel),
              items: [for (final role in UserRole.values)
                DropdownMenuItem(value: role, child: Text(text.role(role), overflow: TextOverflow.ellipsis))],
              onChanged: saving ? null : (role) async {
                if (role == null || role == user.role) return;
                final yes = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
                  title: Text(text.confirmRoleChange),
                  content: Text('${user.name}: ${text.role(user.role)} → ${text.role(role)}'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(text.cancel)),
                    FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(text.save)),
                  ]));
                if (!mounted) return;
                if (yes == true) await _run(() => repository.setRole(user, role));
                if (mounted) setState(() => _roleVersion++);
              },
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(text.adminAccountStatus), AdminStatusBadge(user.status),
            ]),
            const SizedBox(height: 12),
            if (user.status != AccountStatus.active || user.role == UserRole.advisor)
              FilledButton.icon(icon: const Icon(Icons.check_circle_outline),
                label: Text(user.status == AccountStatus.active ? text.restoreAdvisorDirectory : text.activate),
                onPressed: saving ? null : () => _run(() => repository.setAccountStatus(user, AccountStatus.active))),
            if (user.status != AccountStatus.suspended) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(icon: const Icon(Icons.block), label: Text(text.suspend),
                style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
                onPressed: saving ? null : () async {
                  final confirmed = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
                    title: Text(text.suspend), content: Text(user.name), actions: [
                      TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(text.cancel)),
                      FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(text.suspend)),
                    ],
                  ));
                  if (confirmed == true && mounted) {
                    await _run(() => repository.setAccountStatus(user, AccountStatus.suspended));
                  }
                }),
            ],
          ]),
        ],
        if (user.role == UserRole.farmer) ...[
          const SizedBox(height: 14),
          _panel(text.adminAssignments, [
            _person(text.roleAdvisor, user.advisorId, UserRole.advisor,
              (id) => _run(() => repository.setAdvisor(user.uid, id))),
            _person(text.roleFacilitator, user.facilitatorId, UserRole.facilitator,
              (id) => _run(() => repository.assignFacilitator(user.uid, id))),
            OutlinedButton.icon(icon: const Icon(Icons.agriculture), label: Text(text.manageFarm),
              onPressed: saving ? null : () {
                context.read<ActingFarmer>().select(user);
                context.goNamed(AppRoutes.homeName('farmer'));
              }),
          ]),
        ],
        if (!isSelf) ...[
          const SizedBox(height: 14),
          _panel(text.adminDangerZone, [
            OutlinedButton.icon(icon: const Icon(Icons.delete_forever_outlined),
              label: Text(text.deleteUserData),
              style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
              onPressed: saving ? null : () async {
                final router = GoRouter.of(context);
                if (!await confirmDelete(context, user.name)) return;
                if (!context.mounted) return;
                final done = widget.list.run(() => repository.deleteUserData(user.uid));
                await report(context, done);
                if (await done) router.goNamed(AppRoutes.homeName('admin'));
              }),
          ], titleColor: theme.colorScheme.error),
        ],
      ],
    );
  }
}
