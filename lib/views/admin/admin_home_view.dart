import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../models/user_model.dart';
import '../../repositories/content_repository.dart';
import '../../repositories/user_repository.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/live_list.dart';
import '../../widgets/common/account_actions.dart';
import '../../widgets/common/brand_header.dart';
import '../../widgets/common/offline_banner.dart';
import '../../widgets/common/sync_button.dart';
import '../../widgets/navigation/workspace_rail.dart';
import '../../widgets/navigation/workspace_toolbar.dart';
import '../shared/content_list.dart';
import 'admin_overview_view.dart';
import 'admin_users_view.dart';
import 'admin_widgets.dart';

class AdminHomeView extends StatelessWidget {
  const AdminHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    if (auth.user == null || auth.profile?.role != UserRole.admin ||
        auth.status != SessionStatus.active) return const Scaffold();
    return ChangeNotifierProvider(
      create: (_) => LiveList<UserModel>(locator<UserRepository>().watchUsers(null, null)),
      child: AdminWorkspace(profile: auth.profile!, users: locator<UserRepository>(),
        content: locator<ContentRepository>()),
    );
  }
}

/// Presentation only. The router, authenticated profile and repositories still
/// enforce the same administrator access and Firestore data operations.
class AdminWorkspace extends StatefulWidget {
  const AdminWorkspace({super.key, required this.profile, required this.users,
    required this.content});
  final UserModel profile;
  final UserRepository users;
  final ContentRepository content;

  @override
  State<AdminWorkspace> createState() => _AdminWorkspaceState();
}

class _AdminWorkspaceState extends State<AdminWorkspace> {
  int _section = 0;
  AccountStatus? _initialStatus;
  int _directoryVersion = 0;

  void _select(int section) => setState(() {
    if (section == 1 && (_section != 1 || _initialStatus != null)) {
      _initialStatus = null;
      _directoryVersion++;
    }
    _section = section;
  });

  void _openUsers(AccountStatus? status) => setState(() {
    _initialStatus = status;
    _directoryVersion++;
    _section = 1;
  });

  void _userDetails(UserModel user) => context.goNamed(AppRoutes.adminUser,
    pathParameters: {'userId': user.uid});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final sections = <(IconData, IconData, String)>[
      (Icons.dashboard_outlined, Icons.dashboard, text.dashboard),
      (Icons.people_outline, Icons.people, text.users),
      (Icons.campaign_outlined, Icons.campaign, text.content),
      (Icons.history_outlined, Icons.history, text.logs),
    ];
    final body = switch (_section) {
      0 => AdminOverview(repository: widget.content,
        onUsers: _openUsers, onContent: () => _select(2), onActivity: () => _select(3),
        onOpenUser: _userDetails),
      1 => AdminUsersPanel(key: ValueKey(_directoryVersion), repository: widget.users,
        currentUserId: widget.profile.uid, initialStatus: _initialStatus, onOpenUser: _userDetails),
      2 => _Content(repository: widget.content),
      _ => _Activity(repository: widget.content),
    };
    final toolbar = AppBar(
      primary: !wide, automaticallyImplyLeading: false,
      backgroundColor: wide ? colors.surface : workspaceMobileBarBackground,
      foregroundColor: wide ? colors.onSurface : Colors.white,
      systemOverlayStyle: wide ? null : workspaceMobileBarOverlay,
      titleTextStyle: wide ? null : workspaceMobileBarStyle,
      title: wide ? Text(sections[_section].$3, overflow: TextOverflow.ellipsis)
        : WorkspaceToolbarTitle(text.roleAdmin),
      actions: [
        const SyncButton(),
        PopupMenuButton<String>(
          tooltip: text.accountType,
          icon: wide ? AdminAvatar(widget.profile, size: 36) : const Icon(Icons.account_circle_outlined),
          onSelected: (action) {
            if (action == 'profile') context.goNamed(AppRoutes.profileName('admin'));
            if (action == 'password') context.goNamed(AppRoutes.passwordName('admin'));
            if (action == 'logout') confirmSignOut(context);
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'profile', child: ListTile(contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_outline), title: Text(text.editProfile))),
            PopupMenuItem(value: 'password', child: ListTile(contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_outline), title: Text(text.changePassword))),
            const PopupMenuDivider(),
            PopupMenuItem(value: 'logout', child: ListTile(contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.logout), title: Text(text.logout))),
          ],
        ),
        const SizedBox(width: 12),
      ],
    );
    final content = Column(children: [
      if (wide) SizedBox(height: 65, child: toolbar),
      if (wide) const Divider(height: 1),
      const OfflineBanner(),
      Expanded(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1500), child: body))),
    ]);

    return Scaffold(
      appBar: wide ? null : toolbar,
      body: SafeArea(top: wide, bottom: false, child: wide
        ? Row(children: [
          SizedBox(width: 230, child: WorkspaceRail(child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Padding(padding: EdgeInsets.fromLTRB(18, 25, 18, 12),
                child: BrandHeader(markSize: 35, showTagline: false, light: true)),
              Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Text(text.adminWorkspace, style: theme.textTheme.labelMedium?.copyWith(color: WorkspaceRail.subtle))),
              Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                for (var i = 0; i < sections.length; i++) Padding(padding: const EdgeInsets.only(bottom: 5),
                  child: ListTile(key: ValueKey('admin-nav-$i'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                    selected: _section == i, leading: Icon(_section == i ? sections[i].$2 : sections[i].$1),
                    title: Text(sections[i].$3, style: TextStyle(fontWeight: _section == i ? FontWeight.w700 : FontWeight.w500)),
                    onTap: () => _select(i))),
              ])),
              const Divider(height: 1),
              Padding(padding: const EdgeInsets.all(12), child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 7),
                leading: AdminAvatar(widget.profile),
                title: Text(widget.profile.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(text.roleAdmin, maxLines: 2, overflow: TextOverflow.ellipsis),
                onTap: () => context.goNamed(AppRoutes.profileName('admin')),
              )),
            ],
          ))),
          Expanded(child: content),
        ]) : content),
      bottomNavigationBar: wide ? null : NavigationBar(
        selectedIndex: _section, onDestinationSelected: _select,
        destinations: [for (var i = 0; i < sections.length; i++)
          NavigationDestination(key: ValueKey('admin-nav-$i'), icon: Icon(sections[i].$1),
            selectedIcon: Icon(sections[i].$2), label: sections[i].$3)],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.repository});
  final ContentRepository repository;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return DefaultTabController(length: 3, child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 12), child: Align(
        alignment: AlignmentDirectional.centerStart, child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(text.adminContentTitle, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(text.adminContentIntro, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      )),
      Material(color: theme.colorScheme.surface, child: TabBar(
        isScrollable: true, tabAlignment: TabAlignment.start,
        tabs: [Tab(text: text.announcements), Tab(text: text.villages), Tab(text: text.categories)],
      )),
      Expanded(child: TabBarView(children: [
        ContentList(collection: 'announcements', canEdit: true, addLabel: text.publish,
          detailLabel: text.details, tag: text.roleAdmin, managementStyle: true, repository: repository),
        ContentList(collection: 'villages', canEdit: true, addLabel: text.addVillage,
          detailLabel: text.district, managementStyle: true, repository: repository),
        ContentList(collection: 'guidance_categories', canEdit: true, addLabel: text.addCategory,
          managementStyle: true, repository: repository),
      ])),
    ]));
  }
}

class _Activity extends StatelessWidget {
  const _Activity({required this.repository});
  final ContentRepository repository;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 12), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text.logs, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(text.adminActivityIntro, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
        ],
      )),
      Expanded(child: ContentList(collection: 'activity_logs', managementStyle: true, repository: repository)),
    ]);
  }
}
