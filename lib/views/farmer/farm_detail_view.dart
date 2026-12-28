import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/farm_labels.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../widgets/cards/crop_card.dart';
import '../../widgets/common/confirm_delete.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/common/image_banner.dart';
import '../../widgets/forms/form_page.dart';
import '../../widgets/maps/farm_location_panel.dart';
import '../../services/location/farm_location.dart';

class FarmDetailView extends StatelessWidget {
  const FarmDetailView({super.key, required this.farmId});

  final String farmId;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final farms = context.watch<FarmViewModel>();
    final crops = context.watch<CropViewModel>();
    final farm = farms.byId(farmId);

    if (farm == null) {
      return FormPage(
        title: text.farms,
        children: [
          if (farms.isLoading)
            const Center(child: CircularProgressIndicator())
          else
            Text(text.notFound, textAlign: TextAlign.center),
        ],
      );
    }
    final farmCrops = crops.forFarm(farm.id);

    Future<void> delete() async {
      if (!await confirmDelete(context, text.deleteFarmQuestion)) return;
      if (!context.mounted) return;
      final router = GoRouter.of(context);
      final messenger = ScaffoldMessenger.of(context);
      final ok =
          await farms.delete(farm.id, [for (final c in farmCrops) c.id]);
      if (ok) {
        router.goNamed(AppRoutes.farms);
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
      title: farm.name,
      children: [
        const ImageBanner(FarmPhotos.landscape, height: 200),
        const SizedBox(height: 10),
        row(text.village, farm.village),
        row(text.district, farm.district),
        row(text.province, farm.province),
        row(text.landArea, '${farm.area} ${text.unitName(farm.unit)}'),
        row(text.soilType, text.soilName(farm.soil)),
        row(text.waterSource, text.sourceName(farm.waterSource)),
        FarmLocationSummary(
          point: FarmCoordinates.fromValues(farm.latitude, farm.longitude),
          onEdit: () => context.goNamed(AppRoutes.farmLocation, pathParameters: {'farmId': farm.id}),
        ),
        OutlinedButton.icon(onPressed: () => context.goNamed(AppRoutes.waterIntelligence, queryParameters: {'farmId': farm.id}),
          icon: const Icon(Icons.cloud_queue), label: Text(text.weatherForecast)),
        if (farm.createdAt != null)
          row(text.createdOn, formatDate(farm.createdAt!)),
        const Divider(),
        for (final crop in farmCrops)
          CropCard(crop: crop, farmName: farm.name),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => context.goNamed(
            AppRoutes.cropNew,
            queryParameters: {'farmId': farm.id},
          ),
          icon: const Icon(Icons.add),
          label: Text(text.addCrop),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => context.goNamed(
            AppRoutes.farmEdit,
            pathParameters: {'farmId': farm.id},
          ),
          icon: const Icon(Icons.edit),
          label: Text(text.edit),
        ),
        TextButton.icon(
          onPressed: farms.isSaving ? null : delete,
          icon: const Icon(Icons.delete),
          label: Text(text.delete),
        ),
      ],
    );
  }
}
