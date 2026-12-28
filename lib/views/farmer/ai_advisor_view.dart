import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/routes/app_routes.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../services/ai/ai_photo.dart';
import '../../services/ai/ai_service.dart';
import '../../services/ai/farm_context.dart';
import '../../viewmodels/ai_viewmodel.dart';
import '../../viewmodels/connectivity_viewmodel.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../viewmodels/irrigation_viewmodel.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/common/gemini_badge.dart';
import '../../widgets/navigation/farmer_scaffold.dart';

/// Ask the AI about crops, with an optional validated photo of a sick plant.
class AiAdvisorView extends StatefulWidget {
  const AiAdvisorView({super.key, this.service, this.photoPicker, this.initialQuestion});
  final String? initialQuestion;

  /// Dependency injection makes the real screen testable without live Gemini.
  final AiService? service;
  final AiPhotoPicker? photoPicker;

  @override
  State<AiAdvisorView> createState() => _AiAdvisorViewState();
}

class _AiAdvisorViewState extends State<AiAdvisorView> {
  late final _question = TextEditingController(text: widget.initialQuestion);
  late final AiViewModel _viewModel;
  AiPhoto? _photo;
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    _viewModel = AiViewModel(widget.service ?? locator<AiService>());
  }

  @override
  void dispose() {
    _question.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    if (_picking || _viewModel.isLoading) return;
    final text = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _picking = true);
    try {
      final photo = await (widget.photoPicker ?? pickAiPhoto)(source);
      if (photo == null || !mounted) return;
      if (mounted) setState(() => _photo = photo);
    } on AiPhotoException catch (error) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(
          error.problem == AiPhotoProblem.tooLarge
              ? text.aiPhotoTooLarge : text.aiPhotoUnsupported,
        )));
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(text.aiPhotoUnsupported)));
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _send(String question) {
    final text = AppLocalizations.of(context);
    final asked = question.trim().isEmpty ? text.aiCheckPhoto : question.trim();
    if (question.trim().isEmpty && _photo == null) return;
    _viewModel.ask(
      buildAiPrompt(
        question: asked,
        farms: context.read<FarmViewModel>().items,
        crops: context.read<CropViewModel>().items,
        records: context.read<IrrigationViewModel>().records,
        today: DateTime.now(),
        urdu: Localizations.localeOf(context).languageCode == 'ur',
      ),
      image: _photo?.bytes,
      mimeType: _photo?.mimeType,
      online: context.read<ConnectivityViewModel>().isOnline,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isOnline = context.watch<ConnectivityViewModel>().isOnline;
    return FarmerScaffold(
      title: text.geminiAdvisor,
      selected: null,
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final busy = _viewModel.isLoading || _picking;
          final canSend = isOnline && !busy;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Row(children: [
                    const FarmPhoto('assets/images/photos/other.jpg', width: 88, height: 90),
                    const SizedBox(width: 13),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(text.geminiAdvisor, style: theme.textTheme.titleLarge),
                      const SizedBox(height: 8),
                      const GeminiBadge(),
                    ])),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              Text(text.aiIntro, style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              )),
              const SizedBox(height: 12),
              if (!isOnline) ...[
                Card(
                  margin: EdgeInsets.zero,
                  color: colors.errorContainer,
                  child: ListTile(
                    leading: Icon(Icons.wifi_off, color: colors.onErrorContainer),
                    title: Text(text.aiOffline, style: TextStyle(color: colors.onErrorContainer)),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final prompt in [
                    text.aiPromptWeek,
                    text.aiPromptWater,
                    text.aiPromptPest,
                  ])
                    ActionChip(
                      avatar: const GeminiMark(size: 17),
                      label: Text(prompt),
                      onPressed: canSend ? () { _question.text = prompt; _send(prompt); } : null,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _question,
                        enabled: !_viewModel.isLoading,
                        minLines: 3,
                        maxLines: 5,
                        maxLength: 500,
                        decoration: InputDecoration(labelText: text.question),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                            onPressed: busy ? null : () => _pick(ImageSource.camera),
                            icon: const Icon(Icons.photo_camera_outlined),
                            label: Text(text.camera),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                            onPressed: busy ? null : () => _pick(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: Text(text.gallery),
                          ),
                        ],
                      ),
                      if (_picking) ...[
                        const SizedBox(height: 12),
                        const LinearProgressIndicator(),
                      ],
                      if (_photo != null) ...[
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Stack(
                            children: [
                              Image.memory(
                                _photo!.bytes, width: double.infinity,
                                height: 160, fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => SizedBox(
                                  height: 160,
                                  child: Center(child: Text(text.aiPhotoUnsupported)),
                                ),
                              ),
                              PositionedDirectional(
                                top: 6, end: 6,
                                child: IconButton.filledTonal(
                                  tooltip: text.removePhoto,
                                  onPressed: busy ? null : () => setState(() => _photo = null),
                                  icon: const Icon(Icons.close),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        key: const ValueKey('ai-submit'),
                        onPressed: canSend ? () => _send(_question.text) : null,
                        icon: _viewModel.isLoading
                            ? SizedBox(
                                width: 19, height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2, color: colors.onSurfaceVariant,
                                ),
                              )
                            : const Icon(Icons.auto_awesome),
                        label: Text(text.askAi),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_viewModel.failed)
                Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.info_outline, color: colors.error),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_viewModel.needsSetup ? text.aiSetupRequired : text.aiError,
                        style: TextStyle(color: colors.onSurface))),
                    ]),
                    const SizedBox(height: 10),
                    Wrap(spacing: 8, runSpacing: 6, children: [
                      OutlinedButton.icon(onPressed: canSend ? () => _send(_question.text) : null,
                        icon: const Icon(Icons.refresh), label: Text(text.chatRetry)),
                      TextButton.icon(onPressed: () => context.goNamed(AppRoutes.askAdvisor, extra: _question.text),
                        icon: const Icon(Icons.support_agent), label: Text(text.askAdvisor)),
                    ]),
                  ])),
                ),
              if (_viewModel.answer.isNotEmpty)
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const GeminiMark(),
                          const SizedBox(width: 8),
                          Expanded(child: Text(text.geminiAdvisor,
                              style: theme.textTheme.titleMedium)),
                        ]),
                        const SizedBox(height: 12),
                        SelectableText(_viewModel.answer,
                            style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Text(text.aiDisclaimer, style: theme.textTheme.bodySmall),
            ],
          );
        },
      ),
    );
  }
}
