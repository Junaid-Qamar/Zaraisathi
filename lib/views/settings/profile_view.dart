import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/common/account_actions.dart';
import '../../widgets/common/brand_header.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/common/text_dialog.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../widgets/forms/app_fields.dart';
import '../../widgets/forms/form_page.dart';
import '../../widgets/forms/preference_selectors.dart';
import '../../widgets/forms/profile_fields.dart';
import '../common/privacy_view.dart';

/// Account workspace shared by all four roles. Role and status are read-only.
class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final _formKey = GlobalKey<FormState>();
  late final ProfileControllers _profile =
      ProfileControllers(context.read<AuthViewModel>().profile);

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final profile = context.watch<AuthViewModel>().profile;
    final role = switch (profile?.role) {
      UserRole.farmer => text.roleFarmer,
      UserRole.advisor => text.roleAdvisor,
      UserRole.facilitator => text.roleFacilitator,
      UserRole.admin => text.roleAdmin,
      null => text.editProfile,
    };
    final name = profile?.name.trim() ?? '';
    final initials = name.isEmpty ? '?' : name.split(RegExp(r'\s+'))
      .take(2).map((s) => s.characters.first.toUpperCase()).join();

    return FormPage(
      title: text.editProfile,
      maxWidth: 1100,
      alignTop: true,
      formKey: _formKey,
      children: [
        Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Stack(children: [
              const FarmPhoto(FarmPhotos.aerial, height: 120, width: double.infinity, radius: 0),
              const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xB0123829), Color(0x33123829)])))),
              PositionedDirectional(start: 20, bottom: 16, child: CircleAvatar(
                radius: 34, backgroundColor: Colors.white, foregroundColor: const Color(0xFF245B45),
                child: Text(initials, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              )),
            ]),
            Padding(padding: const EdgeInsets.all(18), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name.isEmpty ? text.editProfile : name, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 4),
                if (profile != null) Text(profile.email, style: TextStyle(color: c.onSurfaceVariant)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 6, children: [
                  Chip(avatar: const Icon(Icons.badge_outlined, size: 18), label: Text(role)),
                  if (profile?.status == AccountStatus.active)
                    Chip(avatar: Icon(Icons.check_circle_outline, size: 18, color: c.primary), label: Text(text.adminActive)),
                ]),
              ])),
          ])),
        const SizedBox(height: 16),
        WorkspaceSplit(
          main: WorkspaceSection(icon: Icons.manage_accounts_outlined, title: text.adminProfileDetails,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ProfileFields(controllers: _profile, responsive: true),
              Align(alignment: AlignmentDirectional.centerEnd, child: SubmitButton(
                label: text.save,
                onPressed: () {
                  if (!_formKey.currentState!.validate()) return;
                  runAccountAction(context, (auth) => auth.updateProfile(_profile.details), success: text.saved);
                },
              )),
            ])),
          support: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            WorkspaceSection(icon: Icons.tune_outlined, title: "${text.theme} · ${text.language}",
              child: const PreferenceSelectors()),
            const SizedBox(height: 12),
            WorkspaceSection(icon: Icons.shield_outlined, title: text.adminAccountAccess,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (profile != null) ListTile(contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.lock_outline), title: Text(text.changePassword),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.goNamed(AppRoutes.passwordName(profile.role.name))),
                ListTile(contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.policy_outlined), title: Text(text.privacyPolicy),
                  trailing: const Icon(Icons.chevron_right), onTap: () => openPrivacy(context)),
                ListTile(contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.info_outline), title: Text(text.aboutZaraiSaathi),
                  trailing: const Icon(Icons.chevron_right), onTap: () => showDialog<void>(
                    context: context, builder: (dialog) => AlertDialog(
                      title: const BrandHeader(), content: Text(text.aboutDescription),
                      actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: Text(text.cancel))],
                    ))),
                if (profile?.role == UserRole.farmer || profile?.role == UserRole.advisor)
                  ListTile(contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.notifications_outlined), title: Text(text.chatNotifications),
                    trailing: const Icon(Icons.chevron_right), onTap: () => context.goNamed(
                      profile?.role == UserRole.advisor ? AppRoutes.advisorAlerts : AppRoutes.waterAlerts)),
                const Divider(),
                FilledButton.icon(onPressed: () => confirmSignOut(context),
                  style: FilledButton.styleFrom(backgroundColor: c.error, foregroundColor: c.onError),
                  icon: const Icon(Icons.logout), label: Text(text.logout)),
                const SizedBox(height: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: c.error),
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: Text(text.deleteAccount),
                  onPressed: () async {
                    final password = await askText(context, title: text.deleteAccountWarning,
                      label: text.password, obscure: true);
                    if (password == null || !context.mounted) return;
                    await runAccountAction(context, (auth) => auth.deleteAccount(password.$1),
                      success: text.accountDeleted);
                  },
                ),
              ])),
          ]),
        ),
      ],
    );
  }
}
