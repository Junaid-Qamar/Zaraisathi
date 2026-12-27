import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../common/account_actions.dart';
import '../common/offline_banner.dart';
import '../common/sync_button.dart';
import '../common/brand_header.dart';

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
  });

  final String role;
  final String title;
  final List<(IconData, String, Widget)> sections;
  final int? selectedIndex;
  final ValueChanged<int>? onSectionSelected;
  final double maxContentWidth;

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

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          const SyncButton(),
          IconButton(
            tooltip: text.editProfile,
            icon: const Icon(Icons.person),
            onPressed: () =>
                context.goNamed(AppRoutes.profileName(widget.role)),
          ),
          IconButton(
            tooltip: text.changePassword,
            icon: const Icon(Icons.lock),
            onPressed: () =>
                context.goNamed(AppRoutes.passwordName(widget.role)),
          ),
          IconButton(
            tooltip: text.logout,
            icon: const Icon(Icons.logout),
            onPressed: () => confirmSignOut(context),
          ),
        ],
      ),
      body: wide && several
          ? Row(
              children: [
                NavigationRail(
                  extended: true,
                  leading: const SizedBox(width: 200, child: Padding(padding: EdgeInsets.all(12), child: BrandHeader(markSize: 34, showTagline: false))),
                  selectedIndex: selected,
                  onDestinationSelected: select,
                  destinations: [
                    for (final (icon, label, _) in widget.sections)
                      NavigationRailDestination(
                          icon: Icon(icon), label: Text(label)),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
            )
          : content,
      bottomNavigationBar: wide || !several
          ? null
          : NavigationBar(
              selectedIndex: selected,
              onDestinationSelected: select,
              destinations: [
                for (final (icon, label, _) in widget.sections)
                  NavigationDestination(icon: Icon(icon), label: label),
              ],
            ),
    );
  }
}
