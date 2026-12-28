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
import '../../widgets/common/workspace_panels.dart';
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
    return SectionScaffold(role: 'advisor', title: text.roleAdvisor, profile: widget.profile,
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
    final pending = requests.items.where((r) => r.status == RequestStatus.pending).toList()
      ..sort(_oldestFirst);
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
        const SizedBox(height: 20),
        if (requests.hasError || farmers.hasError)
          Card(child: ListTile(leading: const Icon(Icons.cloud_off_outlined), title: Text(text.errorUnknown))),
        WorkspaceGrid(minWidth: 145, maxColumns: 4, children: [
          for (final (label, value, icon, tint, action) in metrics)
            Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias,
              child: InkWell(onTap: action, child: Padding(padding: const EdgeInsets.all(15),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    DecoratedBox(decoration: BoxDecoration(color: tint.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(12)),
                      child: Padding(padding: const EdgeInsets.all(10), child: Icon(icon, color: tint, size: 23))),
                    const Spacer(), Icon(Icons.arrow_outward, size: 16, color: colors.onSurfaceVariant),
                  ]),
                  const SizedBox(height: 13),
                  Text(value, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                  Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                ])))),
        ]),
        const SizedBox(height: 20),
        LayoutBuilder(builder: (context, layout) {
          final queue = Card(margin: EdgeInsets.zero, child: Padding(
            padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text(text.advisorAwaitingReply, style: theme.textTheme.titleLarge)),
                TextButton(onPressed: () => onQueue(RequestStatus.pending), child: Text(text.viewAll)),
              ]),
              const SizedBox(height: 8),
              if (requests.isLoading) const Center(child: CircularProgressIndicator())
              else if (requests.hasError) Text(text.errorUnknown)
              else if (pending.isEmpty) WorkspaceEmpty(icon: Icons.check_circle_outline, text: text.advisorNoQuestions)
              else for (final request in pending.take(4)) _QuestionCard(request: request, onOpen: onOpen),
            ])));
          final insights = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _RequestDistribution(requests: requests, onQueue: onQueue),
            const SizedBox(height: 12),
            Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias,
              child: InkWell(onTap: () => context.goNamed(AppRoutes.advisorAlerts), child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const FarmPhoto(FarmPhotos.irrigation, height: 108, radius: 0),
                  ListTile(leading: Icon(Icons.notifications_outlined, color: colors.primary),
                    title: Text(text.waterAlerts, style: theme.textTheme.titleMedium),
                    trailing: const Icon(Icons.chevron_right)),
                ]))),
          ]);
          return layout.maxWidth >= 780
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 3, child: queue), const SizedBox(width: 14), Expanded(flex: 2, child: insights),
              ])
            : Column(children: [queue, const SizedBox(height: 12), insights]);
        }),
      ]);
    });
  }
}

// Put the oldest unanswered requests first; undated records follow dated ones.
int _oldestFirst(AdviceRequest a, AdviceRequest b) {
  if (a.createdAt == null) return b.createdAt == null ? a.id.compareTo(b.id) : 1;
  if (b.createdAt == null) return -1;
  final result = a.createdAt!.compareTo(b.createdAt!);
  return result == 0 ? a.id.compareTo(b.id) : result;
}

class _RequestDistribution extends StatelessWidget {
  const _RequestDistribution({required this.requests, required this.onQueue});
  final LiveList<AdviceRequest> requests;
  final ValueChanged<RequestStatus?> onQueue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = AppLocalizations.of(context);
    final colors = theme.colorScheme;
    final total = requests.items.length;
    final palette = [colors.tertiary, colors.secondary, colors.primary, colors.outline];
    return Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(text.staffRequestBreakdown, style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        if (requests.isLoading) const Center(child: CircularProgressIndicator())
        else if (requests.hasError) Text(text.errorUnknown)
        else ...[
          Text(NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag()).format(total),
            style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          Text(text.requests, style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: 8),
          for (final status in RequestStatus.values) ...[
            InkWell(borderRadius: BorderRadius.circular(10), onTap: () => onQueue(status),
              child: Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Column(children: [
                Row(children: [
                  Expanded(child: Text(text.statusName(status))),
                  Text('${requests.items.where((r) => r.status == status).length}',
                    style: theme.textTheme.titleSmall),
                  const SizedBox(width: 4), const Icon(Icons.chevron_right, size: 16),
                ]),
                const SizedBox(height: 7),
                LinearProgressIndicator(minHeight: 7, borderRadius: BorderRadius.circular(8),
                  value: total == 0 ? 0 : requests.items.where((r) => r.status == status).length / total,
                  color: palette[status.index], backgroundColor: colors.surfaceContainerHighest),
              ]))),
          ],
        ],
      ])));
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
  QuestionCategory? _category;
  bool _oldest = true;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final list = context.watch<LiveList<AdviceRequest>>();
    final filtered = list.items.where((r) => (_status == null || r.status == _status) &&
      (_category == null || r.category == _category) &&
      '${r.farmerName} ${r.question}'.toLowerCase().contains(_query.trim().toLowerCase())).toList()
      ..sort((a, b) {
        // Keep undated items last in either order.
        if (a.createdAt == null || b.createdAt == null) return _oldestFirst(a, b);
        return _oldest ? _oldestFirst(a, b) : _oldestFirst(b, a);
      });
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(text.advisorInbox, style: theme.textTheme.headlineMedium),
      const SizedBox(height: 6),
      Text(text.advisorInboxIntro, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
      const SizedBox(height: 18),
      Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(14), child:
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LayoutBuilder(builder: (context, box) {
        final search = TextField(key: const ValueKey('advisor-inbox-search'), controller: _search,
          decoration: InputDecoration(labelText: text.search, prefixIcon: const Icon(Icons.search)),
          onChanged: (v) => setState(() => _query = v));
        final category = DropdownButtonFormField<QuestionCategory>(
          key: ValueKey('advisor-category-filter-${_category?.name ?? 'all'}'),
          value: _category, isExpanded: true,
          decoration: InputDecoration(labelText: text.categories, prefixIcon: const Icon(Icons.filter_alt_outlined)),
          items: [
            DropdownMenuItem<QuestionCategory>(value: null, child: Text(text.all)),
            for (final c in QuestionCategory.values)
              DropdownMenuItem(value: c, child: Text(text.categoryName(c), overflow: TextOverflow.ellipsis)),
          ], onChanged: (v) => setState(() => _category = v));
        return box.maxWidth >= 550 ? Row(children: [
          Expanded(flex: 2, child: search), const SizedBox(width: 12), Expanded(child: category),
        ]) : Column(children: [search, const SizedBox(height: 8), category]);
      }),
      const SizedBox(height: 12),
      Wrap(spacing: 7, runSpacing: 7, children: [
        for (final status in [null, ...RequestStatus.values])
          ChoiceChip(key: ValueKey('advisor-inbox-${status?.name ?? 'all'}'),
            label: Text(status == null ? text.all : text.statusName(status)), selected: status == _status,
            onSelected: (_) => setState(() => _status = status)),
      ]),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        FilterChip(key: const ValueKey('advisor-sort-oldest'), selected: _oldest,
          avatar: const Icon(Icons.swap_vert, size: 18), label: Text(_oldest ? text.staffOldestFirst : text.staffNewestFirst),
          onSelected: (v) => setState(() => _oldest = v)),
        if (_status != null || _category != null || _query.isNotEmpty)
          TextButton(onPressed: () => setState(() {
            _status = null; _category = null; _query = ''; _search.clear();
          }), child: Text(text.clearFilters)),
      ]),
      ]))),
      const SizedBox(height: 14),
      if (!list.isLoading && !list.hasError)
        Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('${text.requests}: ${filtered.length} / ${list.items.length}',
          style: theme.textTheme.titleSmall)),
      if (list.isLoading) const Center(child: CircularProgressIndicator())
      else if (list.hasError) Text(text.errorUnknown)
      else if (filtered.isEmpty) WorkspaceEmpty(icon: Icons.search_off, text: list.items.isEmpty ? text.nothingYet : text.noFilterResults)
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
    final found = list.items.where((f) => '${f.name} ${f.village} ${f.district} ${f.phone}'.toLowerCase().contains(_query.trim().toLowerCase())).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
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
      else if (found.isEmpty) WorkspaceEmpty(icon: Icons.person_search_outlined,
        text: list.items.isEmpty ? text.nothingYet : text.noFilterResults)
      else WorkspaceGrid(minWidth: 300, children: [
        for (final farmer in found)
          Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias, child: InkWell(
            onTap: () => widget.onOpen(farmer.uid), child: Padding(padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  CircleAvatar(radius: 22, backgroundColor: theme.colorScheme.primaryContainer,
                    child: const Icon(Icons.agriculture_outlined)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(farmer.name, style: theme.textTheme.titleMedium)),
                ]),
                const SizedBox(height: 14),
                if (farmer.village.isNotEmpty || farmer.district.isNotEmpty)
                  Text([farmer.village, farmer.district].where((s) => s.isNotEmpty).join(' · ')),
                if (farmer.phone.isNotEmpty) Text(farmer.phone, style: theme.textTheme.bodySmall),
                const SizedBox(height: 14),
                const Divider(height: 1),
                TextButton.icon(onPressed: () => widget.onOpen(farmer.uid),
                  icon: const Icon(Icons.landscape_outlined), label: Text(text.advisorFieldReview)),
              ])))),
      ]),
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
