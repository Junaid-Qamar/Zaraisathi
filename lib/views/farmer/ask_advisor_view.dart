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
import '../../viewmodels/acting_farmer.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/live_list.dart';
import '../../widgets/common/text_dialog.dart';
import '../../widgets/navigation/farmer_scaffold.dart';

/// Choose an advisor (which gives them access) and ask questions.
class AskAdvisorView extends StatelessWidget {
  const AskAdvisorView({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = locator<AdvisorRepository>();
    final acting = context.watch<ActingFarmer>().farmer;
    final farmerId =
        acting?.uid ?? context.read<AuthViewModel>().user!.uid;

    return StreamBuilder<UserModel?>(
      // Live, so a newly chosen advisor shows at once.
      stream: locator<UserRepository>().watchProfile(farmerId),
      builder: (context, snapshot) {
        final farmer = snapshot.data;
        return MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) =>
                  LiveList<AdvisorEntry>(repository.watchDirectory()),
            ),
            ChangeNotifierProvider(
              create: (_) => LiveList<AdviceRequest>(
                  repository.watchRequests('farmerId', farmerId)),
            ),
          ],
          child: Builder(builder: (context) {
            final text = AppLocalizations.of(context);
            final advisors = context.watch<LiveList<AdvisorEntry>>();
            final requests = context.watch<LiveList<AdviceRequest>>();
            final advisorId = farmer?.advisorId ?? '';
            final known = advisors.items.any((a) => a.id == advisorId);

            Future<void> ask(QuestionCategory category) async {
              final input = await askText(context,
                  title: text.categoryName(category), label: text.question);
              if (input == null || !context.mounted) return;
              await report(
                context,
                requests.run(() => repository.ask(AdviceRequest(
                      farmerId: farmerId,
                      farmerName: farmer!.name,
                      advisorId: advisorId,
                      category: category,
                      question: input.$1,
                    ))),
              );
            }

            return FarmerScaffold(
              title: text.askAdvisor,
              selected: null,
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  DropdownButtonFormField<String>(
                    key: ValueKey('$advisorId $known'),
                    initialValue: known ? advisorId : null,
                    decoration:
                        InputDecoration(labelText: text.chooseAdvisor),
                    items: [
                      for (final a in advisors.items)
                        DropdownMenuItem(
                            value: a.id,
                            child: Text('${a.name} - ${a.district}')),
                    ],
                    onChanged: (id) {
                      if (id == null) return;
                      report(
                        context,
                        advisors.run(() => locator<UserRepository>()
                            .setAdvisor(farmerId, id)),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(advisors.items.isEmpty
                      ? text.noAdvisors
                      : text.advisorConsent),
                  const SizedBox(height: 16),
                  if (farmer != null && known)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final category in QuestionCategory.values)
                          ActionChip(
                            avatar: const Icon(Icons.add),
                            label: Text(text.categoryName(category)),
                            onPressed: () => ask(category),
                          ),
                      ],
                    ),
                  const Divider(height: 32),
                  for (final request in requests.items)
                    Card(
                      child: ListTile(
                        title: Text(request.question),
                        subtitle: Text(
                            '${text.categoryName(request.category)} · ${text.statusName(request.status)}'),
                        onTap: () => context.goNamed(
                          AppRoutes.farmerRequest,
                          pathParameters: {'requestId': request.id},
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
        );
      },
    );
  }
}
