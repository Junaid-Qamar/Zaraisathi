import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/farm_labels.dart';
import '../../models/crop_model.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../widgets/common/confirm_delete.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../widgets/forms/form_page.dart';

class CropDetailView extends StatelessWidget {
  const CropDetailView({super.key, required this.cropId});

  final String cropId;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final crops = context.watch<CropViewModel>();
    final farms = context.watch<FarmViewModel>();
    final crop = crops.byId(cropId);

    if (crop == null) {
      return FormPage(
        title: text.crops,
        children: [
          if (crops.isLoading)
            const Center(child: CircularProgressIndicator())
          else
            Text(text.notFound, textAlign: TextAlign.center),
        ],
      );
    }
    final farm = farms.byId(crop.farmId);

    Future<void> delete() async {
      if (!await confirmDelete(context, text.deleteCropQuestion)) return;
      if (!context.mounted) return;
      final router = GoRouter.of(context);
      final messenger = ScaffoldMessenger.of(context);
      if (await crops.delete(crop.id)) {
        router.goNamed(AppRoutes.crops);
      } else {
        messenger.showSnackBar(SnackBar(content: Text(text.errorUnknown)));
      }
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    Widget fact(String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: theme.textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant)),
        const SizedBox(height: 3),
        Text(value, style: theme.textTheme.titleMedium),
      ]),
    );
    final advance = FilledButton.icon(
      onPressed: crops.isSaving ? null : () async {
        final messenger = ScaffoldMessenger.of(context);
        if (!await crops.advanceStage(crop)) {
          messenger.showSnackBar(SnackBar(content: Text(text.errorUnknown)));
        }
      },
      icon: const Icon(Icons.arrow_upward),
      label: Text('${text.moveTo}: ${text.stageName(GrowthStage.values[(crop.stage.index + 1).clamp(0, GrowthStage.values.length - 1).toInt()])}'),
    );
    return FormPage(
      maxWidth: 1160,
      alignTop: true,
      title: text.cropTitle(crop),
      children: [
        WorkspaceHero(asset: FarmPhotos.crop(crop.type), title: text.cropTitle(crop),
          subtitle: [if (farm != null) farm.name, text.stageName(crop.stage)].join(' · '),
          action: FilledButton.icon(
            onPressed: () => context.goNamed(AppRoutes.cropEdit, pathParameters: {'cropId': crop.id}),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD9EDBD), foregroundColor: const Color(0xFF174933)),
            icon: const Icon(Icons.edit_outlined), label: Text(text.edit))),
        const SizedBox(height: 18),
        WorkspaceSplit(breakpoint: 720,
          main: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            WorkspaceSection(icon: Icons.grass, title: text.growthStage,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(text.stageName(crop.stage), style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                LinearProgressIndicator(value: crop.progress, minHeight: 12,
                  borderRadius: BorderRadius.circular(8), semanticsLabel: text.growthStage),
                const SizedBox(height: 16),
                if (crop.isActive) advance,
              ])),
            const SizedBox(height: 16),
            WorkspaceSection(icon: Icons.landscape_outlined, title: text.cropTitle(crop),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (farm != null) ...[
                  fact(text.farmName, farm.name),
                  fact(text.cultivatedArea, '${crop.area} ${text.unitName(farm.unit)}'),
                  fact(text.soilType, text.soilName(farm.soil)),
                ],
                fact(text.plantingDate, formatDate(crop.plantingDate)),
                fact(text.harvestDate, formatDate(crop.harvestDate)),
                if (crop.irrigationNeeds.isNotEmpty) fact(text.irrigationNeeds, crop.irrigationNeeds),
                if (crop.notes.isNotEmpty) fact(text.notes, crop.notes),
              ])),
          ]),
          support: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            WorkspaceSection(icon: Icons.history, title: text.history,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (crop.stageDates.isEmpty) Text(text.noActivity),
                for (final stage in GrowthStage.values)
                  if (crop.stageDates[stage] case final date?)
                    Padding(padding: const EdgeInsets.only(bottom: 14), child: Row(children: [
                      Container(width: 36, height: 36, decoration: BoxDecoration(
                        color: colors.primaryContainer, borderRadius: BorderRadius.circular(11)),
                        child: Icon(Icons.check, color: colors.onPrimaryContainer, size: 20)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(text.stageName(stage), style: theme.textTheme.titleMedium),
                        Text(formatDate(date), style: theme.textTheme.bodySmall),
                      ])),
                    ])),
              ])),
            const SizedBox(height: 14),
            TextButton.icon(onPressed: crops.isSaving ? null : delete,
              icon: const Icon(Icons.delete_outline), label: Text(text.delete),
              style: TextButton.styleFrom(foregroundColor: colors.error)),
          ])),
      ],
    );
  }
}
