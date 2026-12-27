import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/advice_labels.dart';
import '../../models/advice_model.dart';
import '../../models/user_model.dart';
import '../../repositories/advisor_repository.dart';
import '../../repositories/user_repository.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/live_list.dart';
import '../../widgets/cards/list_state.dart';
import '../../widgets/navigation/section_scaffold.dart';
import '../shared/content_list.dart';

class AdvisorHomeView extends StatefulWidget {
  const AdvisorHomeView({super.key});

  @override
  State<AdvisorHomeView> createState() => _AdvisorHomeViewState();
}

class _AdvisorHomeViewState extends State<AdvisorHomeView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final auth = context.watch<AuthViewModel>();
    final uid = auth.user?.uid;
    if (uid == null) return const Scaffold();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => LiveList<AdviceRequest>(
              locator<AdvisorRepository>().watchRequests('advisorId', uid)),
        ),
        ChangeNotifierProvider(
          create: (_) => LiveList<UserModel>(
              locator<UserRepository>().watchUsers('advisorId', uid)),
        ),
      ],
      child: SectionScaffold(
        role: 'advisor',
        title: text.roleAdvisor,
        sections: [
          (
            Icons.question_answer,
            text.requests,
            Consumer<LiveList<AdviceRequest>>(
              builder: (context, list, _) => ListState(
                isLoading: list.isLoading,
                hasError: list.hasError,
                isEmpty: list.items.isEmpty,
                emptyText: text.nothingYet,
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (final r in list.items)
                      Card(
                        child: ListTile(
                          title: Text(r.question),
                          subtitle: Text(
                              '${r.farmerName} · ${text.statusName(r.status)}'),
                          onTap: () => context.goNamed(
                            AppRoutes.advisorRequest,
                            pathParameters: {'requestId': r.id},
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          (
            Icons.people,
            text.farmers,
            Consumer<LiveList<UserModel>>(
              builder: (context, list, _) {
                final found = list.items
                    .where((f) => '${f.name} ${f.village}'
                        .toLowerCase()
                        .contains(_query.toLowerCase()))
                    .toList();
                return ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    TextField(
                      decoration: InputDecoration(
                          labelText: text.search,
                          prefixIcon: const Icon(Icons.search)),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                    if (list.hasError) Text(text.errorUnknown),
                    if (!list.isLoading && found.isEmpty)
                      Text(text.nothingYet),
                    for (final farmer in found)
                      ListTile(
                        leading: const Icon(Icons.person),
                        title: Text(farmer.name),
                        subtitle:
                            Text('${farmer.village}, ${farmer.district}'),
                        onTap: () => context.goNamed(
                          AppRoutes.advisorFarmer,
                          pathParameters: {'farmerId': farmer.uid},
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          (
            Icons.menu_book,
            text.guidance,
            ContentList(
              collection: 'announcements',
              canEdit: true,
              addLabel: text.publish,
              detailLabel: text.details,
              tag: auth.profile?.name ?? '',
            ),
          ),
        ],
      ),
    );
  }
}
