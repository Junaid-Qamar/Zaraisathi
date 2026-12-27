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
                Text(text.notFound),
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
  late final _profile = ProfileControllers(widget.user);

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) =>
      report(context, widget.list.run(action));

  Widget _person(String label, String value, UserRole role,
      void Function(String) onChanged) {
    final options = widget.list.items.where(
        (u) => u.role == role && u.status == AccountStatus.active).toList();
    final current = options.any((u) => u.uid == value) ? value : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        key: ValueKey('$label $current ${options.length}'),
        initialValue: current,
        decoration: InputDecoration(labelText: label),
        items: [
          const DropdownMenuItem(value: '', child: Text('-')),
          for (final u in options)
            DropdownMenuItem(value: u.uid, child: Text(u.name)),
        ],
        onChanged: (id) {
          if (id != null) onChanged(id);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final user = widget.user;
    final repository = locator<UserRepository>();
    final isSelf = context.read<AuthViewModel>().user?.uid == user.uid;

    return FormPage(
      title: user.name,
      formKey: _formKey,
      children: [
        Text(user.email.isEmpty ? user.phone : user.email),
        const SizedBox(height: 12),
        ProfileFields(controllers: _profile),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            _run(() => repository.adminUpdate(
                user.uid, _profile.details.toMap()));
          },
          child: Text(text.save),
        ),
        if (!isSelf) ...[
          const Divider(height: 32),
          DropdownButtonFormField<UserRole>(
            key: ValueKey(user.role),
            initialValue: user.role,
            decoration: InputDecoration(labelText: text.roleLabel),
            items: [
              for (final role in UserRole.values)
                DropdownMenuItem(value: role, child: Text(text.role(role))),
            ],
            onChanged: (role) {
              if (role != null) {
                _run(() => repository.setRole(user, role));
              }
            },
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            title: Text(text.activate),
            value: user.status == AccountStatus.active,
            onChanged: (on) => _run(() => repository.setAccountStatus(
                user, on ? AccountStatus.active : AccountStatus.suspended)),
          ),
        ],
        if (user.role == UserRole.farmer) ...[
          _person(
              text.roleAdvisor,
              user.advisorId,
              UserRole.advisor,
              (id) => _run(() => repository.setAdvisor(user.uid, id))),
          _person(
              text.roleFacilitator,
              user.facilitatorId,
              UserRole.facilitator,
              (id) =>
                  _run(() => repository.assignFacilitator(user.uid, id))),
          OutlinedButton.icon(
            icon: const Icon(Icons.agriculture),
            label: Text(text.manageFarm),
            onPressed: () {
              context.read<ActingFarmer>().select(user);
              context.goNamed(AppRoutes.homeName('farmer'));
            },
          ),
        ],
        if (!isSelf) ...[
          const SizedBox(height: 12),
          TextButton.icon(
            icon: const Icon(Icons.delete_forever),
            label: Text(text.deleteUserData),
            onPressed: () async {
              final router = GoRouter.of(context);
              if (!await confirmDelete(context, user.name)) return;
              if (!context.mounted) return;
              final done = widget.list
                  .run(() => repository.deleteUserData(user.uid));
              await report(context, done);
              if (await done) router.goNamed(AppRoutes.homeName('admin'));
            },
          ),
        ],
      ],
    );
  }
}
