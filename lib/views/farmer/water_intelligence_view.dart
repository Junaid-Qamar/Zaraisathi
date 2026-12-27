import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/farm_labels.dart';
import '../../models/farm_model.dart';
import '../../models/crop_model.dart';
import '../../services/irrigation/weather_water_balance.dart';
import '../../services/location/farm_location.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/irrigation_viewmodel.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/navigation/farmer_scaffold.dart';
import '../shared/farm_weather_panel.dart';

class WaterIntelligenceView extends StatefulWidget {
  const WaterIntelligenceView({super.key, this.farmId});
  final String? farmId;
  @override
  State<WaterIntelligenceView> createState() => _WaterIntelligenceViewState();
}
class _WaterIntelligenceViewState extends State<WaterIntelligenceView> {
  String? _farmId, _comparisonCropId;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final farms = context.watch<FarmViewModel>();
    final crops = context.watch<CropViewModel>();
    final irrigation = context.watch<IrrigationViewModel>();
    final n = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    final FarmModel? farm = farms.items.isEmpty ? null : farms.items.firstWhere(
      (item) => item.id == (_farmId ?? widget.farmId), orElse: () => farms.items.first);
    final options = farm == null ? <CropModel>[] : crops.forFarm(farm.id);
    final comparisonCrop = options.isEmpty ? null : options.firstWhere(
      (crop) => crop.id == _comparisonCropId, orElse: () => options.first);
    final comparison = comparisonCrop == null || irrigation.recordsLoading || irrigation.recordsHasError
      ? null : RecordedWaterComparison.forCrop(irrigation.records, comparisonCrop.id, DateTime.now());

    return FarmerScaffold(title: t.waterIntelligence, selected: null,
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Text(t.waterIntelligence, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 6), Text(t.waterIntelligenceIntro),
        const SizedBox(height: 16),
        if (farms.isLoading || crops.isLoading) const LinearProgressIndicator()
        else if (farms.hasError || crops.hasError) Text(t.errorUnknown)
        else if (farm == null) Card(child: Padding(padding: const EdgeInsets.all(16),
          child: Column(children: [
            Text(t.waterNoFarm),
            FilledButton.icon(onPressed: () => context.goNamed(AppRoutes.farmNew),
              icon: const Icon(Icons.add), label: Text(t.addFarm)),
          ])))
        else ...[
          DropdownButtonFormField<String>(value: farm.id, isExpanded: true,
            decoration: InputDecoration(labelText: t.farms, prefixIcon: const Icon(Icons.landscape_outlined)),
            items: [for (final item in farms.items) DropdownMenuItem(value: item.id,
              child: Text(item.name, overflow: TextOverflow.ellipsis))],
            onChanged: (id) => setState(() { _farmId = id; _comparisonCropId = null; })),
          const SizedBox(height: 14),
          FarmWeatherPanel(key: ValueKey(farm.id), farm: farm, crops: crops.forFarm(farm.id),
            onEditLocation: () => context.goNamed(AppRoutes.farmEdit, pathParameters: {'farmId': farm.id}),
            onAsk: (prompt) => context.goNamed(AppRoutes.askAdvisor, extra: prompt),
            onGemini: (prompt) => context.goNamed(AppRoutes.ai, extra: prompt),
            onSchedule: (cropId) => context.goNamed(AppRoutes.scheduleNew, queryParameters: {'cropId': cropId})),
          const SizedBox(height: 16),
          Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(t.waterComparison, style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              if (comparisonCrop != null) DropdownButtonFormField<String>(value: comparisonCrop.id,
                isExpanded: true, decoration: InputDecoration(labelText: t.cropLabel),
                items: [for (final crop in crops.forFarm(farm.id)) DropdownMenuItem(value: crop.id,
                  child: Text(t.cropTitle(crop), overflow: TextOverflow.ellipsis))],
                onChanged: (id) => setState(() => _comparisonCropId = id)),
              const SizedBox(height: 12),
              if (irrigation.recordsLoading) const LinearProgressIndicator()
              else if (irrigation.recordsHasError) Text(t.errorUnknown)
              else if (comparison == null) Text(t.waterComparisonEmpty)
              else ...[
                for (final (label, value, count) in [(t.waterPrevious14, comparison.previous, comparison.previousCount),
                  (t.waterRecent14, comparison.current, comparison.currentCount)]) ...[
                  Row(children: [Expanded(child: Text(label)), Flexible(child: Text(
                    '${n.format(value.round())} ${t.litres}', textAlign: TextAlign.end,
                    style: theme.textTheme.titleMedium))]),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(value: value / (comparison.previous > comparison.current
                    ? comparison.previous : comparison.current), minHeight: 10, borderRadius: BorderRadius.circular(8)),
                  Text('${n.format(count)} ${t.recorded}', style: theme.textTheme.bodySmall),
                  const SizedBox(height: 10),
                ],
                Text('${comparison.difference >= 0 ? t.waterRecordedLower : t.waterRecordedHigher}: '
                  '${n.format(comparison.difference.abs().round())} ${t.litres} '
                  '(${comparison.percent.abs().toStringAsFixed(1)}%)',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ],
              const SizedBox(height: 8), Text(t.waterComparisonNote, style: theme.textTheme.bodySmall),
              TextButton.icon(onPressed: () => context.goNamed(AppRoutes.water), icon: const Icon(Icons.insights_outlined),
                label: Text(t.water)),
            ]))),
          const SizedBox(height: 16),
          _FeaturePhoto(asset: FarmPhotos.aerial, title: t.waterSat, subtitle: t.waterSatNote,
            icon: Icons.satellite_alt_outlined, action: FarmCoordinates.fromValues(farm.latitude, farm.longitude) == null
              ? () => context.goNamed(AppRoutes.farmEdit, pathParameters: {'farmId': farm.id})
              : () async {
                final p = FarmCoordinates.fromValues(farm.latitude, farm.longitude)!;
                if (!await launchUrl(p.satelliteUrl) && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.errorUnknown)));
                }
              }),
        ],
        const SizedBox(height: 16),
        _FeaturePhoto(asset: FarmPhotos.irrigation, title: t.waterVillage, subtitle: t.waterVillageIntro,
          icon: Icons.groups_outlined, action: () => context.goNamed(AppRoutes.villageWater)),
        const SizedBox(height: 12),
        _FeaturePhoto(asset: FarmPhotos.crop(CropType.wheat), title: t.waterIot, subtitle: t.waterIotNote,
          icon: Icons.sensors, badge: t.waterIotSoon),
        const SizedBox(height: 12),
        Card(child: ListTile(leading: const Icon(Icons.notifications_active_outlined), title: Text(t.waterAlerts),
          subtitle: Text(t.waterAlertsIntro), trailing: const Icon(Icons.chevron_right),
          onTap: () => context.goNamed(AppRoutes.waterAlerts))),
      ]));
  }
}

class _FeaturePhoto extends StatelessWidget {
  const _FeaturePhoto({required this.asset, required this.title, required this.subtitle,
    required this.icon, this.action, this.badge});
  final String asset, title, subtitle;
  final String? badge;
  final IconData icon;
  final VoidCallback? action;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    Widget content = Padding(padding: const EdgeInsets.all(16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        Row(children: [Icon(icon, color: c.primary), const SizedBox(width: 8),
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
          if (action != null) const Icon(Icons.chevron_right)]),
        if (badge != null) ...[const SizedBox(height: 6), Chip(label: Text(badge!))],
        const SizedBox(height: 6), Text(subtitle),
      ]));
    return Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: action, child: LayoutBuilder(builder: (context, box) {
        if (box.maxWidth < 520) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FarmPhoto(asset, width: double.infinity, height: 125, radius: 0), content,
        ]);
        return Row(children: [
          FarmPhoto(asset, width: 180, height: 150, radius: 0), Expanded(child: content),
        ]);
      })));
  }
}
