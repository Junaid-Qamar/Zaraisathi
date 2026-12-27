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
import '../../widgets/common/image_banner.dart';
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

    Widget row(String label, String value) => ListTile(
          dense: true,
          title: Text(label),
          subtitle: Text(value),
        );

    return FormPage(
      maxWidth: 680,
      title: text.cropTitle(crop),
      children: [
        ImageBanner(FarmPhotos.crop(crop.type), height: 210),
        const SizedBox(height: 16),
        LinearProgressIndicator(
          value: crop.progress,
          minHeight: 8,
          borderRadius: BorderRadius.circular(6),
          semanticsLabel: text.growthStage,
        ),
        row(text.growthStage, text.stageName(crop.stage)),
        if (farm != null) ...[
          row(text.farmName, farm.name),
          row(text.cultivatedArea, '${crop.area} ${text.unitName(farm.unit)}'),
          row(text.soilType, text.soilName(farm.soil)),
        ],
        row(text.plantingDate, formatDate(crop.plantingDate)),
        row(text.harvestDate, formatDate(crop.harvestDate)),
        if (crop.irrigationNeeds.isNotEmpty)
          row(text.irrigationNeeds, crop.irrigationNeeds),
        if (crop.notes.isNotEmpty) row(text.notes, crop.notes),
        const Divider(),
        Text(text.history),
        for (final stage in GrowthStage.values)
          if (crop.stageDates[stage] case final date?)
            row(text.stageName(stage), formatDate(date)),
        if (crop.isActive)
          FilledButton.icon(
            onPressed: crops.isSaving
                ? null
                : () async {
                    final messenger = ScaffoldMessenger.of(context);
                    if (!await crops.advanceStage(crop)) {
                      messenger.showSnackBar(
                          SnackBar(content: Text(text.errorUnknown)));
                    }
                  },
            icon: const Icon(Icons.arrow_upward),
            label: Text(
                '${text.moveTo}: ${text.stageName(GrowthStage.values[crop.stage.index + 1])}'),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => context.goNamed(
            AppRoutes.cropEdit,
            pathParameters: {'cropId': crop.id},
          ),
          icon: const Icon(Icons.edit),
          label: Text(text.edit),
        ),
        TextButton.icon(
          onPressed: crops.isSaving ? null : delete,
          icon: const Icon(Icons.delete),
          label: Text(text.delete),
        ),
      ],
    );
  }
}
