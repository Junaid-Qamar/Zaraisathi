import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/advice_labels.dart';
import '../../core/utils/messages.dart';
import '../../models/user_model.dart';
import '../../repositories/content_repository.dart';
import '../../repositories/user_repository.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/live_list.dart';
import '../../widgets/navigation/section_scaffold.dart';
import '../shared/content_list.dart';

class AdminHomeView extends StatelessWidget {
  const AdminHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    if (context.watch<AuthViewModel>().user == null) return const Scaffold();

    return ChangeNotifierProvider(
      create: (_) => LiveList<UserModel>(
          locator<UserRepository>().watchUsers(null, null)),
      child: SectionScaffold(
        role: 'admin',
        title: text.roleAdmin,
        sections: [
          (Icons.dashboard, text.dashboard, const _Overview()),
          (Icons.people, text.users, const _Users()),
          (Icons.category, text.content, const _Content()),
          (
            Icons.history,
            text.logs,
            const ContentList(collection: 'activity_logs'),
          ),
        ],
      ),
    );
  }
}

class _Overview extends StatefulWidget {
  const _Overview();

  @override
  State<_Overview> createState() => _OverviewState();
}

class _OverviewState extends State<_Overview> {
  // Created once, so rebuilding does not query the server again.
  late final Future<List<int>> _counts = Future.wait([
    for (final name in ['farms', 'crops', 'advisor_requests'])
      locator<ContentRepository>().count(name),
  ]);

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final users = context.watch<LiveList<UserModel>>().items;

    Widget stat(String label, String value) => Card(
          child: ListTile(title: Text(label), trailing: Text(value)),
        );

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final role in UserRole.values)
          stat(text.role(role),
              '${users.where((u) => u.role == role).length}'),
        stat(text.approvalPending,
            '${users.where((u) => u.status == AccountStatus.pending).length}'),
        FutureBuilder<List<int>>(
          future: _counts,
          builder: (context, snapshot) {
            String value(int i) => snapshot.data?[i].toString() ?? '-';
            return Column(
              children: [
                stat(text.farms, value(0)),
                stat(text.crops, value(1)),
                stat(text.requests, value(2)),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Users extends StatefulWidget {
  const _Users();

  @override
  State<_Users> createState() => _UsersState();
}

class _UsersState extends State<_Users> {
  String _query = '';
  UserRole? _role;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final list = context.watch<LiveList<UserModel>>();
    final repository = locator<UserRepository>();
    final me = context.read<AuthViewModel>().user?.uid;
    final facilitators = list.items.where((u) =>
        u.role == UserRole.facilitator && u.status == AccountStatus.active);
    final found = list.items
        .where((u) =>
            (_role == null || u.role == _role) &&
            '${u.name} ${u.email} ${u.phone}'
                .toLowerCase()
                .contains(_query.toLowerCase()))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        TextField(
          decoration: InputDecoration(
              labelText: text.search, prefixIcon: const Icon(Icons.search)),
          onChanged: (v) => setState(() => _query = v),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final role in [null, ...UserRole.values])
              ChoiceChip(
                label: Text(role == null ? text.all : text.role(role)),
                selected: _role == role,
                onSelected: (_) => setState(() => _role = role),
              ),
          ],
        ),
        if (list.hasError) Text(text.errorUnknown),
        for (final user in found)
          Card(
            child: ListTile(
              title: Text(user.name),
              subtitle: Text(
                  '${text.role(user.role)} · ${user.status.name}\n${user.email.isEmpty ? user.phone : user.email}'),
              isThreeLine: true,
              onTap: () => context.goNamed(AppRoutes.adminUser,
                  pathParameters: {'userId': user.uid}),
              trailing: user.uid == me
                  ? null
                  : PopupMenuButton<String>(
                      onSelected: (choice) => report(
                        context,
                        list.run(() => switch (choice) {
                              'activate' => repository.setAccountStatus(
                                  user, AccountStatus.active),
                              'suspend' => repository.setAccountStatus(
                                  user, AccountStatus.suspended),
                              _ => repository.assignFacilitator(
                                  user.uid, choice),
                            }),
                      ),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                            value: 'activate', child: Text(text.activate)),
                        PopupMenuItem(
                            value: 'suspend', child: Text(text.suspend)),
                        if (user.role == UserRole.farmer)
                          for (final f in facilitators)
                            PopupMenuItem(
                                value: f.uid,
                                child:
                                    Text('${text.assignTo}: ${f.name}')),
                      ],
                    ),
            ),
          ),
      ],
    );
  }
}

class _Content extends StatelessWidget {
  const _Content();

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          TabBar(tabs: [
            Tab(text: text.announcements),
            Tab(text: text.villages),
            Tab(text: text.categories),
          ]),
          Expanded(
            child: TabBarView(children: [
              ContentList(
                collection: 'announcements',
                canEdit: true,
                addLabel: text.publish,
                detailLabel: text.details,
                tag: text.roleAdmin,
              ),
              ContentList(
                collection: 'villages',
                canEdit: true,
                addLabel: text.addVillage,
                detailLabel: text.district,
              ),
              ContentList(
                collection: 'guidance_categories',
                canEdit: true,
                addLabel: text.addCategory,
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
