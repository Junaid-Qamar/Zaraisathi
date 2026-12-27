import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/farm_labels.dart';
import '../../models/crop_model.dart';
import '../common/farm_photos.dart';

/// A crop with an illustrative photograph and its recorded growth stage.
class CropCard extends StatelessWidget {
  const CropCard({super.key, required this.crop, required this.farmName});

  final CropModel crop;
  final String farmName;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.goNamed(
          AppRoutes.cropDetail,
          pathParameters: {'cropId': crop.id},
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              FarmPhoto(FarmPhotos.crop(crop.type),
                  width: 78, height: 84, radius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(text.cropTitle(crop),
                        style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700)),
                    if (farmName.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(farmName,
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant)),
                    ],
                    const SizedBox(height: 6),
                    Text(text.stageName(crop.stage),
                        style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: crop.progress,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(4),
                      semanticsLabel: text.growthStage,
                      backgroundColor: colors.surfaceContainerHighest,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: colors.outline),
            ],
          ),
        ),
      ),
    );
  }
}
