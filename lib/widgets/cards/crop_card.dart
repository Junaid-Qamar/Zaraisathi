import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/farm_labels.dart';
import '../../models/crop_model.dart';

/// A crop with its growth progress. Tap to open it.
class CropCard extends StatelessWidget {
  const CropCard({super.key, required this.crop, required this.farmName});

  final CropModel crop;
  final String farmName;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Card(
      child: ListTile(
        leading: Image.asset('assets/images/crops/${crop.type.name}.png',
            width: 48, height: 48),
        title: Text(text.cropTitle(crop)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$farmName · ${text.stageName(crop.stage)}'),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: crop.progress),
          ],
        ),
        onTap: () => context.goNamed(
          AppRoutes.cropDetail,
          pathParameters: {'cropId': crop.id},
        ),
      ),
    );
  }
}
