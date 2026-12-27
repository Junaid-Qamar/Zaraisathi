import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../services/ai/ai_service.dart';
import '../../services/ai/farm_context.dart';
import '../../viewmodels/ai_viewmodel.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../viewmodels/irrigation_viewmodel.dart';
import '../../widgets/common/image_banner.dart';
import '../../widgets/navigation/farmer_scaffold.dart';

/// Ask the AI about your crops, with an optional photo of a sick plant.
class AiAdvisorView extends StatefulWidget {
  const AiAdvisorView({super.key});

  @override
  State<AiAdvisorView> createState() => _AiAdvisorViewState();
}

class _AiAdvisorViewState extends State<AiAdvisorView> {
  final _question = TextEditingController();
  final _viewModel = AiViewModel(locator<AiService>());
  Uint8List? _image;
  String? _mimeType;

  @override
  void dispose() {
    _question.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).errorUnknown;
    try {
      final file = await ImagePicker()
          .pickImage(source: source, maxWidth: 1280, imageQuality: 80);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _image = bytes;
        _mimeType = file.mimeType;
      });
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  void _send(String question) {
    final text = AppLocalizations.of(context);
    final asked = question.trim().isEmpty ? text.aiCheckPhoto : question.trim();
    if (question.trim().isEmpty && _image == null) return;
    _viewModel.ask(
      buildAiPrompt(
        question: asked,
        farms: context.read<FarmViewModel>().items,
        crops: context.read<CropViewModel>().items,
        records: context.read<IrrigationViewModel>().records,
        today: DateTime.now(),
        urdu: Localizations.localeOf(context).languageCode == 'ur',
      ),
      image: _image,
      mimeType: _mimeType,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return FarmerScaffold(
      title: text.aiAdvisor,
      selected: null,
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const ImageBanner('assets/images/fields.png', height: 140),
            const SizedBox(height: 12),
            Text(text.aiIntro),
            const SizedBox(height: 12),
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
                    avatar: const Icon(Icons.auto_awesome, size: 18),
                    label: Text(prompt),
                    onPressed:
                        _viewModel.isLoading ? null : () => _send(prompt),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _question,
              minLines: 2,
              maxLines: 5,
              maxLength: 500,
              decoration: InputDecoration(labelText: text.question),
            ),
            Row(
              children: [
                IconButton.filledTonal(
                  tooltip: text.camera,
                  onPressed: () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: text.gallery,
                  onPressed: () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                ),
                const SizedBox(width: 12),
                if (_image != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(_image!,
                        width: 56, height: 56, fit: BoxFit.cover),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _image = null),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed:
                  _viewModel.isLoading ? null : () => _send(_question.text),
              icon: const Icon(Icons.send),
              label: Text(text.askAi),
            ),
            const SizedBox(height: 16),
            if (_viewModel.isLoading)
              const Center(child: CircularProgressIndicator()),
            if (_viewModel.failed)
              Text(_viewModel.needsSetup ? text.aiSetupRequired : text.aiError),
            if (_viewModel.answer.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SelectableText(_viewModel.answer),
                ),
              ),
            const SizedBox(height: 12),
            Text(text.aiDisclaimer,
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
