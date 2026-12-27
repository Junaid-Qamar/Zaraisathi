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
import '../../widgets/cards/list_state.dart';
import '../../widgets/navigation/section_scaffold.dart';
import '../shared/content_list.dart';

/// Farmers without smartphones who are assigned to this facilitator.
class FacilitatorHomeView extends StatelessWidget {
  const FacilitatorHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final uid = context.watch<AuthViewModel>().user?.uid;
    if (uid == null) return const Scaffold();

    return ChangeNotifierProvider(
      create: (_) => LiveList<UserModel>(
          locator<UserRepository>().watchUsers('facilitatorId', uid)),
      child: SectionScaffold(
        role: 'facilitator',
        title: text.roleFacilitator,
        sections: [
          (
            Icons.people,
            text.farmers,
            Consumer<LiveList<UserModel>>(
              builder: (context, list, _) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: FilledButton.icon(
                      onPressed: () =>
                          context.goNamed(AppRoutes.registerManaged),
                      icon: const Icon(Icons.person_add),
                      label: Text(text.registerFarmer),
                    ),
                  ),
                  Expanded(
                    child: ListState(
                      isLoading: list.isLoading,
                      hasError: list.hasError,
                      isEmpty: list.items.isEmpty,
                      emptyText: text.nothingYet,
                      child: ListView(
                        children: [
                          for (final farmer in list.items)
                            ListTile(
                              leading: const Icon(Icons.person),
                              title: Text(farmer.name),
                              subtitle:
                                  Text('${farmer.village} · ${farmer.phone}'),
                              onTap: () {
                                context.read<ActingFarmer>().select(farmer);
                                context.goNamed(
                                    AppRoutes.homeName('farmer'));
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          (
            Icons.water_drop_outlined,
            text.waterVillage,
            Consumer<LiveList<UserModel>>(builder: (context, list, _) => ListState(
              isLoading: list.isLoading, hasError: list.hasError, isEmpty: list.items.isEmpty,
              emptyText: text.nothingYet, child: ListView(padding: const EdgeInsets.all(16), children: [
                Text(text.waterVillageIntro),
                const SizedBox(height: 12),
                for (final farmer in list.items) Card(child: ListTile(
                  leading: const Icon(Icons.water_outlined), title: Text(farmer.name),
                  subtitle: Text('${farmer.village} · ${farmer.district}'),
                  trailing: const Icon(Icons.chevron_right), onTap: () {
                    context.read<ActingFarmer>().select(farmer);
                    context.goNamed(AppRoutes.villageWater);
                  })),
              ]))),
          ),
          (
            Icons.menu_book,
            text.guidance,
            const ContentList(collection: 'announcements'),
          ),
        ],
      ),
    );
  }
}
