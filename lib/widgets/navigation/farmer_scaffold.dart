import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../viewmodels/acting_farmer.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../common/account_actions.dart';
import '../common/offline_banner.dart';
import '../common/sync_button.dart';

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
      (AppRoutes.homeName('farmer'), Icons.dashboard, text.dashboard),
      (AppRoutes.farms, Icons.agriculture, text.farms),
      (AppRoutes.crops, Icons.grass, text.crops),
      (AppRoutes.irrigation, Icons.water_drop, text.irrigation),
      (AppRoutes.water, Icons.bar_chart, text.water),
    ];
    // A facilitator sees "back" instead of the farmer's account links.
    final acting = context.watch<ActingFarmer>().farmer;

    final links = <(IconData, String, VoidCallback)>[
      (Icons.auto_awesome, text.aiAdvisor, () => context.goNamed(AppRoutes.ai)),
      (
        Icons.support_agent,
        text.askAdvisor,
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

    List<Widget> menu() => [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
            child: Row(children: [
              Image.asset('assets/images/logo.png', width: 42, height: 42,
                errorBuilder: (_, _, _) => const Icon(Icons.agriculture, size: 36)),
              const SizedBox(width: 10),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text.appName, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  Text(text.tagline, style: Theme.of(context).textTheme.bodySmall),
                ],
              )),
            ]),
          ),
          const Divider(),
          for (var i = 0; i < pages.length; i++)
            ListTile(
              selected: i == selected,
              leading: Icon(pages[i].$2),
              title: Text(pages[i].$3),
              onTap: () => invoke(() => open(i)),
            ),
          const Divider(),
          for (final (icon, label, onTap) in links)
            ListTile(leading: Icon(icon), title: Text(label), onTap: () => invoke(onTap)),
        ];

    final content = Column(
      children: [
        const OfflineBanner(),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: body,
            ),
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(acting == null ? title : '$title - ${acting.name}'),
        actions: const [SyncButton()],
      ),
      floatingActionButton: floatingActionButton,
      drawer: wide ? null : Drawer(child: ListView(children: menu())),
      body: wide
          ? Row(
              children: [
                SizedBox(width: 240, child: ListView(children: menu())),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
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
