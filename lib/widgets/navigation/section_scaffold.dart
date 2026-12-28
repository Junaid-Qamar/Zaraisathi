import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../common/account_actions.dart';
import '../common/offline_banner.dart';
import '../common/sync_button.dart';
import '../common/brand_header.dart';
import '../common/conversation_notifications.dart';
import '../../models/user_model.dart';
import 'workspace_rail.dart';
import 'workspace_toolbar.dart';

/// Advisor, facilitator and admin homes: sidebar on desktop, bottom bar on phones.
class SectionScaffold extends StatefulWidget {
  const SectionScaffold({
    super.key,
    required this.role,
    required this.title,
    required this.sections,
    this.selectedIndex,
    this.onSectionSelected,
    this.maxContentWidth = 1000,
    this.profile,
  });

  final String role;
  final String title;
  final List<(IconData, String, Widget)> sections;
  final int? selectedIndex;
  final ValueChanged<int>? onSectionSelected;
  final double maxContentWidth;
  final UserModel? profile;

  @override
  State<SectionScaffold> createState() => _SectionScaffoldState();
}

class _SectionScaffoldState extends State<SectionScaffold> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final several = widget.sections.length > 1;
    final selected = widget.selectedIndex ?? _index;
    void select(int i) {
      if (widget.onSectionSelected != null) {
        widget.onSectionSelected!(i);
      } else {
        setState(() => _index = i);
      }
    }

    final content = Column(
      children: [
        const OfflineBanner(),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: widget.maxContentWidth),
              child: widget.sections[selected].$3,
            ),
          ),
        ),
      ],
    );

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final desktop = wide && several;
    final toolbar = AppBar(
      primary: !desktop,
      automaticallyImplyLeading: false,
      backgroundColor: desktop ? colors.surface : workspaceMobileBarBackground,
      foregroundColor: desktop ? colors.onSurface : Colors.white,
      systemOverlayStyle: desktop ? null : workspaceMobileBarOverlay,
      titleTextStyle: desktop ? null : workspaceMobileBarStyle,
      title: desktop ? Text(widget.sections[selected].$2, overflow: TextOverflow.ellipsis)
        : WorkspaceToolbarTitle(widget.title),
      actions: [
        const SyncButton(),
        if (widget.profile?.role == UserRole.advisor) ConversationBell(
          key: ValueKey(widget.profile!.uid), profile: widget.profile!),
        PopupMenuButton<String>(
          tooltip: text.accountType,
          icon: const Icon(Icons.account_circle_outlined),
          onSelected: (action) {
            if (action == 'profile') context.goNamed(AppRoutes.profileName(widget.role));
            if (action == 'password') context.goNamed(AppRoutes.passwordName(widget.role));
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
        const SizedBox(width: 8),
      ],
    );

    return Scaffold(
      appBar: desktop ? null : toolbar,
      body: SafeArea(top: desktop, bottom: false,
        child: desktop ? Row(children: [
          SizedBox(width: 230, child: WorkspaceRail(child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Padding(padding: EdgeInsets.fromLTRB(18, 25, 18, 12),
                child: BrandHeader(markSize: 35, showTagline: false, light: true)),
              Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                child: Text(widget.title, style: theme.textTheme.labelMedium?.copyWith(color: WorkspaceRail.subtle))),
              Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                for (var i = 0; i < widget.sections.length; i++)
                  Padding(padding: const EdgeInsets.only(bottom: 5), child: ListTile(
                    key: ValueKey('staff-nav-$i'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                    selected: selected == i,
                    leading: Icon(widget.sections[i].$1),
                    title: Text(widget.sections[i].$2, style: TextStyle(
                      fontWeight: selected == i ? FontWeight.w700 : FontWeight.w500)),
                    onTap: () => select(i),
                  )),
              ])),
              const Divider(height: 1),
              Padding(padding: const EdgeInsets.all(12), child: ListTile(
                leading: const Icon(Icons.account_circle_outlined), title: Text(text.editProfile),
                onTap: () => context.goNamed(AppRoutes.profileName(widget.role)),
              )),
            ],
          ))),
          Expanded(child: Column(children: [
            SizedBox(height: 65, child: toolbar),
            const Divider(height: 1),
            Expanded(child: content),
          ])),
        ]) : content),
      bottomNavigationBar: desktop || !several ? null : NavigationBar(
        selectedIndex: selected, onDestinationSelected: select,
        destinations: [
          for (var i = 0; i < widget.sections.length; i++)
            NavigationDestination(key: ValueKey('staff-nav-$i'), icon: Icon(widget.sections[i].$1),
              label: widget.sections[i].$2),
        ],
      ),
    );
  }
}
