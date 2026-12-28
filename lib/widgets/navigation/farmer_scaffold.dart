import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../viewmodels/acting_farmer.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../common/account_actions.dart';
import '../common/brand_header.dart';
import '../common/conversation_notifications.dart';
import '../../models/user_model.dart';
import '../common/gemini_badge.dart';
import '../common/offline_banner.dart';
import '../common/sync_button.dart';
import 'workspace_rail.dart';
import 'workspace_toolbar.dart';

/// Farmer pages: a sidebar on wide screens; a drawer and bottom bar on phones.
class FarmerScaffold extends StatelessWidget {
  const FarmerScaffold({
    super.key,
    required this.title,
    required this.selected,
    required this.body,
    this.floatingActionButton,
  });

  final String title;

  /// 0 = dashboard, 1 = farms, 2 = crops, 3 = irrigation, 4 = water.
  /// Null for pages that are not in the bottom bar.
  final int? selected;
  final Widget body;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final pages = [
      (AppRoutes.homeName('farmer'), Icons.space_dashboard_outlined, text.dashboard),
      (AppRoutes.farms, Icons.landscape_outlined, text.farms),
      (AppRoutes.crops, Icons.grass, text.crops),
      (AppRoutes.irrigation, Icons.water_drop_outlined, text.irrigation),
      (AppRoutes.water, Icons.insights_outlined, text.water),
    ];
    // A facilitator sees "back" instead of the farmer's account links.
    final acting = context.watch<ActingFarmer>().farmer;
    final colors = Theme.of(context).colorScheme;
    final profile = context.watch<AuthViewModel>().profile;

    final links = <(IconData, String, VoidCallback)>[
      if (acting == null) (Icons.groups_2_outlined, text.communityTitle, () => context.goNamed(AppRoutes.community)),
      (Icons.cloud_queue, text.waterIntelligence, () => context.goNamed(AppRoutes.waterIntelligence)),
      (Icons.groups_outlined, text.waterVillage, () => context.goNamed(AppRoutes.villageWater)),
      if (acting == null) (Icons.notifications_outlined, text.chatNotifications, () => context.goNamed(AppRoutes.waterAlerts)),
      (Icons.auto_awesome, text.aiAdvisor, () => context.goNamed(AppRoutes.ai)),
      (
        Icons.support_agent,
        text.chatConversations,
        () => context.goNamed(AppRoutes.askAdvisor)
      ),
      (
        Icons.menu_book,
        text.guidance,
        () => context.goNamed(AppRoutes.guidance)
      ),
      if (acting != null)
        (
          Icons.arrow_back,
          text.backToFarmers,
          () {
            final role = context.read<AuthViewModel>().profile?.role.name ?? 'facilitator';
            context.read<ActingFarmer>().select(null);
            context.goNamed(AppRoutes.homeName(role));
          }
        )
      else ...[
        (
          Icons.person,
          text.editProfile,
          () => context.goNamed(AppRoutes.profileName('farmer'))
        ),
        (
          Icons.lock,
          text.changePassword,
          () => context.goNamed(AppRoutes.passwordName('farmer'))
        ),
      ],
      (Icons.logout, text.logout, () => confirmSignOut(context)),
    ];

    void open(int index) => context.goNamed(pages[index].$1);

    void invoke(VoidCallback action) {
      if (!wide) Navigator.of(context).pop();
      action();
    }

    Widget caption(String value) => Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: Text(value, style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: WorkspaceRail.subtle, fontWeight: FontWeight.w700)));
    List<Widget> menu() => [
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 20, 12, 22),
            child: BrandHeader(markSize: 35, showTagline: false, light: true),
          ),
          caption(text.navFarmWorkspace),
          for (var i = 0; i < pages.length; i++)
            ListTile(
              selected: i == selected,
              leading: Icon(pages[i].$2),
              title: Text(pages[i].$3),
              onTap: () => invoke(() => open(i)),
            ),
          const Divider(),
          caption(text.navSupport),
          for (final (icon, label, onTap) in links)
            ListTile(selected: selected == null && (title == label || (icon == Icons.auto_awesome && title == text.geminiAdvisor)),
              leading: icon == Icons.auto_awesome ? const GeminiMark() : Icon(icon), title: Text(label), onTap: () => invoke(onTap)),
        ];

    final content = Column(
      children: [
        const OfflineBanner(),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1440),
              child: body,
            ),
          ),
        ),
      ],
    );

    Widget backToStaff() => IconButton(
      tooltip: text.backToFarmers, icon: const Icon(Icons.swap_horiz_rounded),
      onPressed: () {
        final role = context.read<AuthViewModel>().profile?.role.name ?? 'facilitator';
        context.read<ActingFarmer>().select(null);
        context.goNamed(AppRoutes.homeName(role));
      });
    Widget profileAction() => IconButton(
      tooltip: text.editProfile,
      onPressed: () => context.goNamed(AppRoutes.profileName('farmer')),
      icon: CircleAvatar(
        radius: 17,
        backgroundColor: colors.primaryContainer,
        child: Text((profile?.name.trim().isNotEmpty ?? false)
          ? profile!.name.trim().characters.first.toUpperCase() : 'F',
          style: TextStyle(color: colors.onPrimaryContainer, fontWeight: FontWeight.w800),
        ),
      ),
    );

    return Scaffold(
      appBar: wide ? null : AppBar(
        backgroundColor: workspaceMobileBarBackground, foregroundColor: Colors.white,
        systemOverlayStyle: workspaceMobileBarOverlay, titleTextStyle: workspaceMobileBarStyle,
        titleSpacing: 0,
        title: WorkspaceToolbarTitle(acting == null ? (selected == 0 ? text.appName : title) : '$title – ${acting.name}'),
        actions: [const SyncButton(),
          if (acting == null && profile != null && profile.role == UserRole.farmer) ConversationBell(key: ValueKey(profile.uid), profile: profile),
          if (acting == null) profileAction() else backToStaff()],
      ),
      floatingActionButton: floatingActionButton,
      drawer: wide ? null : Drawer(
        backgroundColor: WorkspaceRail.background,
        child: SafeArea(child: WorkspaceRail(child: ListView(padding: const EdgeInsets.all(12), children: menu()))),
      ),
      body: wide
          ? SafeArea(
              child: Row(
                children: [
                  SizedBox(width: 230, child: WorkspaceRail(
                    child: ListView(padding: const EdgeInsets.all(12), children: menu()),
                  )),
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          color: colors.surface,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                          child: Row(children: [
                            Expanded(child: Text(acting == null ? title : '$title – ${acting.name}',
                              style: Theme.of(context).textTheme.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis)),
                            const SyncButton(),
                            if (acting == null && profile != null && profile.role == UserRole.farmer) ConversationBell(key: ValueKey(profile.uid), profile: profile),
                            if (acting == null && profile != null && profile.name.trim().isNotEmpty) ...[
                              const SizedBox(width: 6),
                              ConstrainedBox(constraints: const BoxConstraints(maxWidth: 145),
                                child: Text(profile.name, overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelLarge)),
                            ],
                            if (acting == null) profileAction() else backToStaff(),
                          ]),
                        ),
                        const Divider(height: 1),
                        Expanded(child: content),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : content,
      bottomNavigationBar: wide || selected == null
          ? null
          : NavigationBar(
              selectedIndex: selected!,
              onDestinationSelected: open,
              destinations: [
                for (final (_, icon, label) in pages)
                  NavigationDestination(icon: Icon(icon), label: label),
              ],
            ),
    );
  }
}
