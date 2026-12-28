import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../models/user_model.dart';
import '../../repositories/user_repository.dart';
import '../../viewmodels/acting_farmer.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/live_list.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../widgets/navigation/section_scaffold.dart';
import '../shared/content_list.dart';

/// Farmers without smartphones who are assigned to this facilitator.
class FacilitatorHomeView extends StatelessWidget {
  const FacilitatorHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final auth = context.watch<AuthViewModel>();
    final uid = auth.user?.uid;
    if (uid == null || auth.profile?.role != UserRole.facilitator ||
        auth.status != SessionStatus.active) return const Scaffold();

    return ChangeNotifierProvider(
      key: ValueKey(uid),
      create: (_) => LiveList<UserModel>(
          locator<UserRepository>().watchUsers('facilitatorId', uid)),
      child: SectionScaffold(
        role: 'facilitator',
        title: text.roleFacilitator,
        maxContentWidth: 1300,
        sections: [
          (Icons.people_outline, text.farmers, const FacilitatorDirectoryPanel()),
          (Icons.water_drop_outlined, text.waterVillage, const FacilitatorDirectoryPanel(key: ValueKey('village-water'), water: true)),
          (Icons.menu_book_outlined, text.guidance, const ContentList(collection: 'announcements')),
        ],
      ),
    );
  }
}

class FacilitatorDirectoryPanel extends StatefulWidget {
  const FacilitatorDirectoryPanel({super.key, this.water = false, this.onOpen, this.onRegister});
  final bool water;
  final void Function(UserModel farmer, String route)? onOpen;
  final VoidCallback? onRegister;

  @override
  State<FacilitatorDirectoryPanel> createState() => _FacilitatorDirectoryPanelState();
}

class _FacilitatorDirectoryPanelState extends State<FacilitatorDirectoryPanel> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final list = context.watch<LiveList<UserModel>>();
    final active = list.items.where((u) => u.role == UserRole.farmer && u.status == AccountStatus.active).toList();
    final filtered = active.where((farmer) =>
      '${farmer.name} ${farmer.phone} ${farmer.village} ${farmer.district}'
        .toLowerCase().contains(_search.trim().toLowerCase())).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    void open(UserModel farmer, [String? route]) {
      final target = route ?? (widget.water ? AppRoutes.villageWater : AppRoutes.homeName('farmer'));
      if (widget.onOpen != null) { widget.onOpen!(farmer, target); return; }
      context.read<ActingFarmer>().select(farmer);
      context.goNamed(target);
    }
    return ListView(key: const ValueKey('facilitator-directory-list'), padding: const EdgeInsets.all(20), children: [
      WorkspaceHero(asset: widget.water ? FarmPhotos.irrigation : FarmPhotos.landscape,
        title: widget.water ? text.waterVillage : text.staffManagedFarmers,
        subtitle: widget.water ? text.waterVillageIntro : text.facilitatorIntro,
        action: widget.water ? null : FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE6F3DD), foregroundColor: const Color(0xFF174933)),
          onPressed: widget.onRegister ?? () => context.goNamed(AppRoutes.registerManaged),
          icon: const Icon(Icons.person_add_outlined), label: Text(text.registerFarmer))),
      const SizedBox(height: 16),
      WorkspaceGrid(minWidth: 140, maxColumns: 2, children: [
        WorkspaceStat(icon: Icons.groups_outlined, label: text.staffAssignedFarmers,
          value: list.isLoading || list.hasError ? '—' : '${active.length}'),
        WorkspaceStat(icon: Icons.location_on_outlined, label: text.villages,
          value: list.isLoading || list.hasError ? '—' : '${active.map((u) => u.village.trim()).where((v) => v.isNotEmpty).toSet().length}'),
      ]),
      const SizedBox(height: 14),
      TextField(key: const ValueKey('facilitator-farmer-search'),
        decoration: InputDecoration(labelText: text.staffSearchFarmers, prefixIcon: const Icon(Icons.search)),
        onChanged: (value) => setState(() => _search = value)),
      const SizedBox(height: 14),
      if (list.isLoading) const Center(child: CircularProgressIndicator())
      else if (list.hasError) WorkspaceEmpty(icon: Icons.cloud_off_outlined, text: text.errorUnknown)
      else if (filtered.isEmpty) WorkspaceEmpty(icon: Icons.person_search_outlined,
        text: active.isEmpty ? text.nothingYet : text.noFilterResults)
      else WorkspaceGrid(minWidth: 285, children: [
        for (final farmer in filtered) Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: () => open(farmer), child: Padding(padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CircleAvatar(backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(widget.water ? Icons.water_drop_outlined : Icons.agriculture_outlined)),
                const SizedBox(width: 12), Expanded(child: Text(farmer.name, style: theme.textTheme.titleMedium)),
              ]),
              const SizedBox(height: 10),
              Text([farmer.village, farmer.district].where((s) => s.isNotEmpty).join(' · ')),
              if (farmer.phone.isNotEmpty) Text(farmer.phone, style: theme.textTheme.bodySmall),
              const SizedBox(height: 10),
              const Divider(height: 1),
              Wrap(spacing: 6, runSpacing: 4, children: [
                TextButton.icon(onPressed: () => open(farmer), icon: const Icon(Icons.landscape_outlined, size: 19),
                  label: Text(widget.water ? text.waterVillage : text.manageFarm)),
                if (!widget.water) ...[
                  TextButton.icon(onPressed: () => open(farmer, AppRoutes.villageWater),
                    icon: const Icon(Icons.water_drop_outlined, size: 19), label: Text(text.water)),
                  TextButton.icon(key: ValueKey('facilitator-chat-${farmer.uid}'), onPressed: () => open(farmer, AppRoutes.askAdvisor),
                    icon: const Icon(Icons.forum_outlined, size: 19), label: Text(text.chatConversations)),
                ],
              ]),
            ])))),
      ]),
    ]);
  }
}
