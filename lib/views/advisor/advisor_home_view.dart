import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/advice_labels.dart';
import '../../models/advice_model.dart';
import '../../models/user_model.dart';
import '../../repositories/advisor_repository.dart';
import '../../repositories/content_repository.dart';
import '../../repositories/user_repository.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/live_list.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/navigation/section_scaffold.dart';
import '../shared/content_list.dart';

class AdvisorHomeView extends StatelessWidget {
  const AdvisorHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final profile = auth.profile;
    if (profile == null || profile.role != UserRole.advisor ||
        auth.status != SessionStatus.active) {
      return const Scaffold();
    }
    final uid = profile.uid;
    return MultiProvider(key: ValueKey(uid), providers: [
      ChangeNotifierProvider(create: (_) => LiveList<AdviceRequest>(
        locator<AdvisorRepository>().watchRequests('advisorId', uid))),
      ChangeNotifierProvider(create: (_) => LiveList<UserModel>(
        locator<UserRepository>().watchUsers('advisorId', uid))),
    ], child: AdvisorWorkspace(
      profile: profile, content: locator<ContentRepository>(),
      onOpenRequest: (id) => context.goNamed(AppRoutes.advisorRequest,
        pathParameters: {'requestId': id}),
      onOpenFarmer: (id) => context.goNamed(AppRoutes.advisorFarmer,
        pathParameters: {'farmerId': id}),
    ));
  }
}

/// Advisor operations remain tied to the authenticated advisor's filtered
/// Firestore streams; the charts and counters never use seeded values.
class AdvisorWorkspace extends StatefulWidget {
  const AdvisorWorkspace({super.key, required this.profile, required this.content,
    required this.onOpenRequest, required this.onOpenFarmer});
  final UserModel profile;
  final ContentRepository content;
  final ValueChanged<String> onOpenRequest;
  final ValueChanged<String> onOpenFarmer;

  @override
  State<AdvisorWorkspace> createState() => _AdvisorWorkspaceState();
}

class _AdvisorWorkspaceState extends State<AdvisorWorkspace> {
  int _section = 0;
  RequestStatus? _filter;
  int _queueVersion = 0;

  void _openQueue(RequestStatus? status) => setState(() {
    _filter = status;
    _queueVersion++;
    _section = 1;
  });

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return SectionScaffold(role: 'advisor', title: text.roleAdvisor,
      maxContentWidth: 1440, selectedIndex: _section,
      onSectionSelected: (i) => setState(() {
        _section = i;
        if (i == 1) { _filter = null; _queueVersion++; }
      }),
      sections: [
        (Icons.dashboard_outlined, text.dashboard, _Overview(
          profile: widget.profile, onQueue: _openQueue,
          onFarmers: () => setState(() => _section = 2),
          onGuidance: () => setState(() => _section = 3),
          onOpen: widget.onOpenRequest)),
        (Icons.question_answer_outlined, text.requests, _Requests(
          key: ValueKey(_queueVersion), initialStatus: _filter, onOpen: widget.onOpenRequest)),
        (Icons.people_outline, text.farmers, _Farmers(onOpen: widget.onOpenFarmer)),
        (Icons.menu_book_outlined, text.guidance, _Guidance(profile: widget.profile, repository: widget.content)),
      ]);
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.profile, required this.onQueue, required this.onFarmers,
    required this.onGuidance, required this.onOpen});
  final UserModel profile;
  final ValueChanged<RequestStatus?> onQueue;
  final VoidCallback onFarmers;
  final VoidCallback onGuidance;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final requests = context.watch<LiveList<AdviceRequest>>();
    final farmers = context.watch<LiveList<UserModel>>();
    final number = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    final pending = requests.items.where((r) => r.status == RequestStatus.pending).toList();
    String count(int value, bool loading, bool error) => loading || error ? '—' : number.format(value);
    final metrics = <(String, String, IconData, Color, VoidCallback)>[
      (text.advisorAssignedFarmers, count(farmers.items.length, farmers.isLoading, farmers.hasError),
        Icons.people_outline, colors.primary, onFarmers),
      (text.statusPending, count(pending.length, requests.isLoading, requests.hasError),
        Icons.pending_actions_outlined, colors.tertiary, () => onQueue(RequestStatus.pending)),
      (text.statusUnderReview, count(requests.items.where((r) => r.status == RequestStatus.underReview).length,
        requests.isLoading, requests.hasError), Icons.manage_search_outlined, colors.secondary, () => onQueue(RequestStatus.underReview)),
      (text.statusAnswered, count(requests.items.where((r) => r.status == RequestStatus.answered).length,
        requests.isLoading, requests.hasError), Icons.task_alt, colors.primary, () => onQueue(RequestStatus.answered)),
    ];
    return LayoutBuilder(builder: (context, box) {
      final padding = box.maxWidth >= 700 ? 26.0 : 16.0;
      return ListView(padding: EdgeInsets.all(padding), children: [
        Text('${text.welcomeUser}, ${profile.name}', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text(text.advisorDashboardIntro, style: TextStyle(color: colors.onSurfaceVariant)),
        const SizedBox(height: 18),
        ClipRRect(borderRadius: BorderRadius.circular(20), child: Stack(children: [
          const Positioned.fill(child: FarmPhoto(FarmPhotos.landscape, radius: 0, alignment: Alignment(0, -.25))),
          const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
            begin: AlignmentDirectional.centerStart, end: AlignmentDirectional.centerEnd,
            colors: [Color(0xF010382C), Color(0xBA10382C), Color(0x8010382C)])))),
          Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(text.advisorSupportTitle, style: const TextStyle(color: Colors.white,
              fontSize: 25, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(text.advisorSupportIntro, style: const TextStyle(color: Colors.white, height: 1.4)),
            const SizedBox(height: 16),
            Wrap(spacing: 10, runSpacing: 8, children: [
              FilledButton.icon(onPressed: () => onQueue(RequestStatus.pending),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE6F3DD),
                  foregroundColor: const Color(0xFF174933)),
                icon: const Icon(Icons.forum_outlined), label: Text(text.advisorReviewQuestions)),
              OutlinedButton.icon(onPressed: onGuidance,
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white70)),
                icon: const Icon(Icons.campaign_outlined), label: Text(text.publish)),
            ]),
          ])),
        ])),
        const SizedBox(height: 12),
        Card(child: ListTile(leading: const Icon(Icons.notifications_outlined), title: Text(text.waterAlerts),
          trailing: const Icon(Icons.chevron_right), onTap: () => context.goNamed(AppRoutes.advisorAlerts))),
        const SizedBox(height: 20),
        if (requests.hasError || farmers.hasError)
          Card(child: ListTile(leading: const Icon(Icons.cloud_off_outlined), title: Text(text.errorUnknown))),
        LayoutBuilder(builder: (context, grid) {
          final columns = ((grid.maxWidth + 12) / 150).floor().clamp(1, 4).toInt();
          final width = (grid.maxWidth - (columns - 1) * 12) / columns;
          return Wrap(spacing: 12, runSpacing: 12, children: [
            for (final (label, value, icon, tint, action) in metrics)
              SizedBox(width: width, child: Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias,
                child: InkWell(onTap: action, child: Padding(padding: const EdgeInsets.all(15),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(icon, color: tint, size: 27), const SizedBox(height: 12),
                    Text(value, style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 4), Text(label, style: theme.textTheme.bodyMedium),
                  ])))),
              ),
          ]);
        }),
        const SizedBox(height: 22),
        Row(children: [
          Expanded(child: Text(text.advisorAwaitingReply, style: theme.textTheme.titleLarge)),
          TextButton(onPressed: () => onQueue(RequestStatus.pending), child: Text(text.viewAll)),
        ]),
        const SizedBox(height: 8),
        if (requests.isLoading) const Center(child: CircularProgressIndicator())
        else if (requests.hasError) Text(text.errorUnknown)
        else if (pending.isEmpty) Card(child: ListTile(leading: const Icon(Icons.check_circle_outline),
          title: Text(text.advisorNoQuestions)))
        else for (final request in pending.take(4)) _QuestionCard(request: request, onOpen: onOpen),
      ]);
    });
  }
}

class _Requests extends StatefulWidget {
  const _Requests({super.key, required this.initialStatus, required this.onOpen});
  final RequestStatus? initialStatus;
  final ValueChanged<String> onOpen;
  @override
  State<_Requests> createState() => _RequestsState();
}
class _RequestsState extends State<_Requests> {
  late RequestStatus? _status = widget.initialStatus;
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final list = context.watch<LiveList<AdviceRequest>>();
    final filtered = list.items.where((r) => (_status == null || r.status == _status) &&
      '${r.farmerName} ${r.question}'.toLowerCase().contains(_query.trim().toLowerCase())).toList();
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(text.advisorInbox, style: theme.textTheme.headlineMedium),
      const SizedBox(height: 6),
      Text(text.advisorInboxIntro, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
      const SizedBox(height: 18),
      TextField(key: const ValueKey('advisor-inbox-search'),
        decoration: InputDecoration(labelText: text.search, prefixIcon: const Icon(Icons.search)),
        onChanged: (v) => setState(() => _query = v)),
      const SizedBox(height: 12),
      Wrap(spacing: 7, runSpacing: 7, children: [
        for (final status in [null, ...RequestStatus.values])
          ChoiceChip(key: ValueKey('advisor-inbox-${status?.name ?? 'all'}'),
            label: Text(status == null ? text.all : text.statusName(status)), selected: status == _status,
            onSelected: (_) => setState(() => _status = status)),
      ]),
      const SizedBox(height: 14),
      if (list.isLoading) const Center(child: CircularProgressIndicator())
      else if (list.hasError) Text(text.errorUnknown)
      else if (filtered.isEmpty) Card(child: Padding(padding: const EdgeInsets.all(20), child: Text(text.nothingYet)))
      else for (final request in filtered) _QuestionCard(request: request, onOpen: widget.onOpen),
    ]);
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.request, required this.onOpen});
  final AdviceRequest request;
  final ValueChanged<String> onOpen;
  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (ink, fill) = switch (request.status) {
      RequestStatus.pending => (colors.onTertiaryContainer, colors.tertiaryContainer),
      RequestStatus.underReview => (colors.onSecondaryContainer, colors.secondaryContainer),
      RequestStatus.answered => (colors.onPrimaryContainer, colors.primaryContainer),
      RequestStatus.closed => (colors.onSurfaceVariant, colors.surfaceContainerHighest),
    };
    return Card(child: InkWell(onTap: () => onOpen(request.id), borderRadius: BorderRadius.circular(18),
      child: Padding(padding: const EdgeInsets.all(16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 42, height: 42, decoration: BoxDecoration(color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(12)), child: Icon(Icons.forum_outlined, color: colors.primary)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(request.question, style: theme.textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 6), Text('${request.farmerName} · ${text.categoryName(request.category)}'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            DecoratedBox(decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(14)),
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: Text(text.statusName(request.status), style: TextStyle(color: ink, fontWeight: FontWeight.w600)))),
            if (request.createdAt != null) Text(DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag()).format(request.createdAt!),
              style: theme.textTheme.bodySmall),
          ]),
        ])),
        const Icon(Icons.chevron_right),
      ])),
    ));
  }
}

class _Farmers extends StatefulWidget {
  const _Farmers({required this.onOpen});
  final ValueChanged<String> onOpen;
  @override
  State<_Farmers> createState() => _FarmersState();
}
class _FarmersState extends State<_Farmers> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final list = context.watch<LiveList<UserModel>>();
    final found = list.items.where((f) => '${f.name} ${f.village} ${f.district}'.toLowerCase().contains(_query.trim().toLowerCase())).toList();
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(text.advisorAssignedFarmers, style: theme.textTheme.headlineMedium),
      const SizedBox(height: 6),
      Text(text.advisorFarmersIntro, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
      const SizedBox(height: 16),
      TextField(decoration: InputDecoration(labelText: text.search, prefixIcon: const Icon(Icons.search)),
        onChanged: (v) => setState(() => _query = v)),
      const SizedBox(height: 12),
      if (list.isLoading) const Center(child: CircularProgressIndicator())
      else if (list.hasError) Text(text.errorUnknown)
      else if (found.isEmpty) Text(text.nothingYet)
      else for (final farmer in found) Card(child: ListTile(
        leading: CircleAvatar(backgroundColor: theme.colorScheme.primaryContainer,
          child: const Icon(Icons.agriculture_outlined)),
        title: Text(farmer.name), subtitle: Text('${farmer.village} · ${farmer.district}'),
        trailing: const Icon(Icons.chevron_right), onTap: () => widget.onOpen(farmer.uid),
      )),
    ]);
  }
}

class _Guidance extends StatelessWidget {
  const _Guidance({required this.profile, required this.repository});
  final UserModel profile;
  final ContentRepository repository;
  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text.guidance, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 5),
          Text(text.advisorGuidanceIntro, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
        ])),
      Expanded(child: ContentList(collection: 'announcements', canEdit: true,
        addLabel: text.publish, detailLabel: text.details, tag: profile.name,
        repository: repository, editorUid: profile.uid, managementStyle: true)),
    ]);
  }
}
