import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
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
import '../../services/ai/ai_photo.dart';
import '../../viewmodels/acting_farmer.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/connectivity_viewmodel.dart';
import '../../viewmodels/live_list.dart';
import '../../widgets/navigation/farmer_scaffold.dart';
import '../../widgets/common/workspace_panels.dart';

/// Select an approved advisor and explicitly submit a question.
class AskAdvisorView extends StatelessWidget {
  const AskAdvisorView({super.key, this.initialQuestion});
  final String? initialQuestion;

  @override
  Widget build(BuildContext context) {
    final repository = locator<AdvisorRepository>();
    final acting = context.watch<ActingFarmer>().farmer;
    final farmerId = acting?.uid ??
        context.watch<AuthViewModel>().user?.uid;
    if (farmerId == null) return const Scaffold();
    final text = AppLocalizations.of(context);
    return MultiProvider(
      key: ValueKey(farmerId),
      providers: [
        ChangeNotifierProvider(create: (_) => LiveList<AdvisorEntry>(repository.watchDirectory())),
        ChangeNotifierProvider(create: (_) => LiveList<AdviceRequest>(repository.watchRequests('farmerId', farmerId))),
      ],
      child: FarmerScaffold(title: text.chatConversations, selected: null,
        body: AdvisorQuestionPanel(farmerId: farmerId, users: locator<UserRepository>(),
          repository: repository, initialQuestion: initialQuestion, allowPhotos: acting == null, onOpenRequest: (id) => context.goNamed(
            AppRoutes.farmerRequest, pathParameters: {'requestId': id}))),
    );
  }
}

/// The draft remains on screen when an assignment or request is rejected.
class AdvisorQuestionPanel extends StatefulWidget {
  const AdvisorQuestionPanel({super.key, required this.farmerId,
    required this.users, required this.repository, required this.onOpenRequest, this.initialQuestion, this.allowPhotos = true});
  final bool allowPhotos;
  final String? initialQuestion;
  final String farmerId;
  final UserRepository users;
  final AdvisorRepository repository;
  final ValueChanged<String> onOpenRequest;

  @override
  State<AdvisorQuestionPanel> createState() => _AdvisorQuestionPanelState();
}

class _AdvisorQuestionPanelState extends State<AdvisorQuestionPanel> {
  late final Stream<UserModel?> _profile = widget.users.watchProfile(widget.farmerId);
  late final _question = TextEditingController(text: widget.initialQuestion);
  final _form = GlobalKey<FormState>();
  AiPhoto? _photo;
  bool _photoError = false;
  QuestionCategory _category = QuestionCategory.irrigation;
  late bool _composing = widget.initialQuestion?.trim().isNotEmpty ?? false;

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final advisors = context.watch<LiveList<AdvisorEntry>>();
    final requests = context.watch<LiveList<AdviceRequest>>();
    final online = context.watch<ConnectivityViewModel>().isOnline;

    return StreamBuilder<UserModel?>(stream: _profile, builder: (context, snapshot) {
      final farmer = snapshot.data;
      final selected = farmer?.advisorId ?? '';
      final known = advisors.items.any((a) => a.id == selected);
      final ready = farmer != null && !snapshot.hasError && !advisors.hasError &&
          !advisors.isLoading && !requests.isLoading && !requests.hasError && online && !advisors.isSaving && !requests.isSaving;
      final inbox = WorkspaceSection(icon: Icons.forum_outlined, title: text.advisorInbox,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (requests.isLoading) const LinearProgressIndicator()
          else if (requests.hasError) Text(text.errorUnknown)
          else if (requests.items.isEmpty) WorkspaceEmpty(icon: Icons.chat_bubble_outline, text: text.chatNoActivity)
          else for (final request in requests.items)
            Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              leading: CircleAvatar(backgroundColor: colors.primaryContainer,
                child: Icon(Icons.support_agent_outlined, color: colors.onPrimaryContainer)),
              title: Text(request.question, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text([
                  for (final entry in advisors.items.where((a) => a.id == request.advisorId)) entry.name,
                  text.categoryName(request.category),
                  if ((request.updatedAt ?? request.createdAt) != null)
                    DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag()).format(
                      (request.updatedAt ?? request.createdAt)!.toLocal()),
                ].join(' · '), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 5),
                Text(text.statusName(request.status), style: theme.textTheme.labelMedium?.copyWith(
                  color: request.status == RequestStatus.pending ? colors.tertiary : colors.primary,
                  fontWeight: FontWeight.w700)),
              ]),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => widget.onOpenRequest(request.id),
            )),
        ]));
      final compose = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(text.chooseAdvisor, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            if (snapshot.connectionState == ConnectionState.waiting || advisors.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (snapshot.hasError || advisors.hasError || farmer == null)
              Text(text.writePermissionDenied, style: TextStyle(color: colors.error))
            else if (advisors.items.isEmpty)
              Text(text.noAdvisors)
            else ...[
              InputDecorator(
                decoration: InputDecoration(labelText: text.roleAdvisor),
                child: DropdownButtonHideUnderline(child: DropdownButton<String>(
                  key: const ValueKey('advisor-directory-select'), value: known ? selected : null,
                  hint: Text(text.chooseAdvisor), isExpanded: true,
                  items: [for (final a in advisors.items) DropdownMenuItem(
                    value: a.id, child: Text('${a.name} · ${a.district}', overflow: TextOverflow.ellipsis))],
                  onChanged: !ready ? null : (id) async {
                    if (id != null && id != selected) {
                      await reportLiveWrite(context, advisors,
                        () => widget.users.setAdvisor(widget.farmerId, id), success: text.advisorSelected);
                    }
                  },
                )),
              ),
              const SizedBox(height: 8),
              Text(text.advisorConsent, style: theme.textTheme.bodySmall),
            ],
            if (advisors.isSaving) ...[const SizedBox(height: 10), const LinearProgressIndicator()],
            if (!online) Text(text.writeConnectionRequired, style: TextStyle(color: colors.error)),
          ]),
        )),
        const SizedBox(height: 14),
        Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16),
          child: Form(key: _form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(text.advisorNewQuestion, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final category in QuestionCategory.values) ChoiceChip(
                key: ValueKey('advisor-category-${category.name}'),
                label: Text(text.categoryName(category)),
                selected: _category == category,
                onSelected: requests.isSaving ? null : (_) => setState(() => _category = category),
              ),
            ]),
            const SizedBox(height: 12),
            TextFormField(key: const ValueKey('advisor-question-input'), controller: _question,
              minLines: 3, maxLines: 6, maxLength: 1000,
              decoration: InputDecoration(labelText: text.question, alignLabelWithHint: true),
              enabled: !requests.isSaving,
              validator: (value) => (value ?? '').trim().isEmpty ? text.errorRequired : null),
            if (widget.allowPhotos && widget.repository is AdvisorPhotoRepository) ...[
              if (_photo != null) ...[
                ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(_photo!.bytes, height: 125, fit: BoxFit.cover)),
                TextButton.icon(onPressed: requests.isSaving ? null : () => setState(() => _photo = null),
                  icon: const Icon(Icons.close), label: Text(text.removePhoto)),
              ],
              OutlinedButton.icon(onPressed: requests.isSaving ? null : () async {
                try {
                  final picked = await pickAiPhoto(ImageSource.gallery);
                  if (!mounted || picked == null) return;
                  setState(() {
                    _photoError = picked.bytes.length > FirestoreAdvisorRepository.maxPhotoBytes;
                    if (!_photoError) _photo = picked;
                  });
                } catch (_) { if (mounted) setState(() => _photoError = true); }
              }, icon: const Icon(Icons.add_photo_alternate_outlined), label: Text(text.gallery)),
              Text(text.advisorPhotoPolicy, style: theme.textTheme.bodySmall),
              if (_photoError) Text(text.communityPhotoError, style: TextStyle(color: colors.error)),
              const SizedBox(height: 8),
            ],
            if (!known) Padding(padding: const EdgeInsets.only(bottom: 8),
              child: Text(text.selectAdvisorFirst, style: TextStyle(color: colors.onSurfaceVariant))),
            FilledButton.icon(key: const ValueKey('send-advisor-question'),
              onPressed: ready && known ? () async {
                if (!_form.currentState!.validate()) return;
                final draft = _question.text.trim();
                final request = AdviceRequest(farmerId: widget.farmerId, farmerName: farmer.name,
                  advisorId: selected, category: _category, question: draft);
                final repo = widget.repository;
                final photo = _photo;
                final ok = await reportLiveWrite(context, requests,
                  () => photo != null && repo is AdvisorPhotoRepository
                    ? (repo as AdvisorPhotoRepository).askWithPhoto(request, photo) : repo.ask(request),
                  success: text.questionSent);
                if (ok && mounted) { _question.clear(); setState(() { _composing = false; _photo = null; }); }
              } : null,
              icon: requests.isSaving
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send_outlined),
              label: Text(text.sendQuestion)),
          ])),
        )),
      ]);
      final showCompose = _composing || requests.items.isEmpty;
      return ListView(padding: const EdgeInsets.all(18), children: [
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12, runSpacing: 8, children: [
          Text(text.chatConversations, style: theme.textTheme.headlineMedium),
          if (requests.items.isNotEmpty) FilledButton.tonalIcon(
            onPressed: requests.isSaving ? null : () => setState(() => _composing = !_composing),
            icon: Icon(_composing ? Icons.close : Icons.edit_note),
            label: Text(_composing ? text.cancel : text.advisorNewQuestion)),
        ]),
        const SizedBox(height: 6),
        Text(text.advisorRequestIntro, style: TextStyle(color: colors.onSurfaceVariant)),
        const SizedBox(height: 16),
        if (!showCompose) inbox
        else LayoutBuilder(builder: (context, box) {
          if (box.maxWidth >= 820 && requests.items.isNotEmpty) {
            return WorkspaceSplit(main: inbox, support: compose);
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            compose,
            const SizedBox(height: 16),
            if (requests.items.isNotEmpty) inbox,
          ]);
        }),
      ]);
    });
  }
}
