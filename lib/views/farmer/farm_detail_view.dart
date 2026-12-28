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
import '../../widgets/common/workspace_panels.dart';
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

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    Widget fact(String label, String value, IconData icon) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(children: [
        Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(
          color: colors.surfaceContainerHighest, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: colors.primary, size: 21)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: theme.textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant)),
          Text(value.isEmpty ? '—' : value, style: theme.textTheme.titleMedium),
        ])),
      ]),
    );
    final edit = FilledButton.icon(
      onPressed: () => context.goNamed(AppRoutes.farmEdit, pathParameters: {'farmId': farm.id}),
      icon: const Icon(Icons.edit_outlined), label: Text(text.edit),
      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD9EDBD), foregroundColor: const Color(0xFF174933)));
    return FormPage(
      maxWidth: 1160,
      alignTop: true,
      title: farm.name,
      children: [
        WorkspaceHero(asset: FarmPhotos.landscape, title: farm.name,
          subtitle: [farm.village, farm.district, farm.province].where((s) => s.isNotEmpty).join(' · '),
          action: edit),
        const SizedBox(height: 18),
        WorkspaceSplit(breakpoint: 750,
          main: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            WorkspaceSection(icon: Icons.landscape_outlined, title: text.farmOverview,
              child: Column(children: [
                fact(text.landArea, '${farm.area} ${text.unitName(farm.unit)}', Icons.square_foot),
                fact(text.soilType, text.soilName(farm.soil), Icons.terrain_outlined),
                fact(text.waterSource, text.sourceName(farm.waterSource), Icons.water_drop_outlined),
                if (farm.createdAt != null) fact(text.createdOn, formatDate(farm.createdAt!), Icons.calendar_today_outlined),
              ])),
            const SizedBox(height: 16),
            WorkspaceSection(icon: Icons.grass, title: text.crops,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (farmCrops.isEmpty)
                  Padding(padding: const EdgeInsets.only(bottom: 16), child: Text(text.noCrops)),
                for (final crop in farmCrops) CropCard(crop: crop, farmName: farm.name),
                FilledButton.icon(onPressed: () => context.goNamed(AppRoutes.cropNew,
                  queryParameters: {'farmId': farm.id}), icon: const Icon(Icons.add), label: Text(text.addCrop)),
              ])),
          ]),
          support: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            WorkspaceSection(icon: Icons.location_on_outlined, title: text.farmLocationManage,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                fact(text.village, farm.village, Icons.home_work_outlined),
                fact(text.district, farm.district, Icons.location_city_outlined),
                fact(text.province, farm.province, Icons.map_outlined),
                FarmLocationSummary(
                  point: FarmCoordinates.fromValues(farm.latitude, farm.longitude),
                  onEdit: () => context.goNamed(AppRoutes.farmLocation, pathParameters: {'farmId': farm.id}),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(onPressed: () => context.goNamed(AppRoutes.waterIntelligence, queryParameters: {'farmId': farm.id}),
                  icon: const Icon(Icons.cloud_queue), label: Text(text.weatherForecast)),
              ])),
            const SizedBox(height: 14),
            TextButton.icon(onPressed: farms.isSaving ? null : delete,
              icon: const Icon(Icons.delete_outline), label: Text(text.delete),
              style: TextButton.styleFrom(foregroundColor: colors.error)),
          ])),
      ],
    );
  }
}
