import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/advice_labels.dart';
import '../../core/utils/farm_labels.dart';
import '../../models/irrigation_model.dart';
import '../../repositories/crop_repository.dart';
import '../../repositories/farm_repository.dart';
import '../../repositories/irrigation_repository.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../viewmodels/irrigation_viewmodel.dart';
import '../../widgets/common/text_dialog.dart';
import '../shared/farm_weather_panel.dart';
import '../../widgets/forms/form_page.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/common/workspace_panels.dart';

/// An authorized farmer's records. The advisor can adjust planned irrigation.
class AdvisorFarmerView extends StatelessWidget {
  const AdvisorFarmerView({super.key, required this.farmerId});

  final String farmerId;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (_) =>
                FarmViewModel(locator<FarmRepository>(), farmerId)),
        ChangeNotifierProvider(
            create: (_) =>
                CropViewModel(locator<CropRepository>(), farmerId)),
        ChangeNotifierProvider(
            create: (_) => IrrigationViewModel(
                locator<IrrigationRepository>(), farmerId)),
      ],
      child: const _FieldReview(),
    );
  }
}

class _FieldReview extends StatefulWidget {
  const _FieldReview();

  @override
  State<_FieldReview> createState() => _FieldReviewState();
}

class _FieldReviewState extends State<_FieldReview> {
  String? _farmId;

  @override
  Widget build(BuildContext context) {
        final text = AppLocalizations.of(context);
        final farms = context.watch<FarmViewModel>();
        final crops = context.watch<CropViewModel>();
        final irrigation = context.watch<IrrigationViewModel>();
        final headline = Theme.of(context).textTheme.titleLarge;
        final selectedId = farms.items.any((f) => f.id == _farmId) ? _farmId
          : (farms.items.isEmpty ? null : farms.items.first.id);
        final selectedFarms = farms.items.where((f) => f.id == selectedId).toList();
        final selectedCrops = crops.items.where((c) => c.farmId == selectedId).toList();
        final schedules = irrigation.upcoming.where((s) => s.farmId == selectedId).toList();
        final records = irrigation.records.where((r) => r.farmId == selectedId).toList();

        String cropName(String id) {
          final crop = crops.byId(id);
          return crop == null ? text.deletedItem : text.cropTitle(crop);
        }

        Future<void> adjust(ScheduleModel schedule) async {
          final date = await showDatePicker(
            context: context,
            initialDate: schedule.date,
            firstDate: DateTime(2000),
            lastDate: DateTime(2100),
          );
          if (date == null || !context.mounted) return;
          final note = await askText(context,
              title: text.advisorNote, label: text.advisorNote);
          if (note == null || !context.mounted) return;
          await report(context,
              irrigation.advise(schedule, date: date, note: note.$1));
        }

        return FormPage(
          title: text.farmers,
          maxWidth: 1000,
          children: [
            WorkspaceHero(asset: FarmPhotos.landscape, title: text.advisorFieldReview,
              subtitle: text.advisorFieldReviewIntro),
            const SizedBox(height: 14),
            WorkspaceGrid(minWidth: 135, children: [
              WorkspaceStat(icon: Icons.landscape_outlined, label: text.farms,
                value: farms.isLoading || farms.hasError ? '—' : '${farms.items.length}'),
              WorkspaceStat(icon: Icons.grass_outlined, label: text.activeCrops,
                value: crops.isLoading || crops.hasError ? '—' : '${selectedCrops.where((c) => c.isActive).length}'),
              WorkspaceStat(icon: Icons.event_available_outlined, label: text.upcoming,
                value: irrigation.isLoading || irrigation.hasError ? '—' : '${schedules.length}'),
            ]),
            const SizedBox(height: 16),
            if (farms.hasError || crops.hasError || irrigation.hasError || irrigation.recordsHasError) Text(text.errorUnknown),
            if (farms.isLoading || crops.isLoading || irrigation.isLoading || irrigation.recordsLoading)
              const LinearProgressIndicator(),
            if (farms.items.isNotEmpty && !farms.hasError) ...[
              DropdownButtonFormField<String>(
                key: ValueKey('review-field-$selectedId'),
                value: selectedId, isExpanded: true,
                decoration: InputDecoration(labelText: text.staffSelectField, prefixIcon: const Icon(Icons.landscape_outlined)),
                items: [for (final farm in farms.items)
                  DropdownMenuItem(value: farm.id, child: Text(farm.name, overflow: TextOverflow.ellipsis))],
                onChanged: (id) => setState(() => _farmId = id),
              ),
              const SizedBox(height: 12),
              for (final farm in selectedFarms) ...[
                Card(clipBehavior: Clip.antiAlias, child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const FarmPhoto(FarmPhotos.aerial, height: 130, radius: 0),
                    ListTile(leading: const Icon(Icons.landscape_outlined), title: Text(farm.name),
                      subtitle: Text('${farm.area} ${text.unitName(farm.unit)} · ${text.soilName(farm.soil)} · ${text.sourceName(farm.waterSource)}')),
                  ])),
                const SizedBox(height: 12),
                FarmWeatherPanel(key: ValueKey(farm.id), farm: farm, crops: selectedCrops),
                const SizedBox(height: 18),
              ],
            ] else if (!farms.isLoading && !farms.hasError)
              WorkspaceEmpty(icon: Icons.landscape_outlined, text: text.noFarms),
            Text(text.crops, style: headline),
            if (!crops.isLoading && selectedCrops.isEmpty && !crops.hasError) Text(text.noCrops),
            for (final crop in selectedCrops)
              Card(child: ListTile(
                leading: FarmPhoto(FarmPhotos.crop(crop.type), width: 58, height: 58, radius: 10),
                title: Text(text.cropTitle(crop)),
                subtitle: Text(
                    '${text.stageName(crop.stage)} · ${formatDate(crop.plantingDate)}'),
              )),
            const SizedBox(height: 12),
            Text(text.upcoming, style: headline),
            if (!irrigation.isLoading && schedules.isEmpty && !irrigation.hasError) Text(text.nothingScheduled),
            for (final s in schedules)
              Card(child: ListTile(
                leading: const Icon(Icons.event_available_outlined),
                title: Text(cropName(s.cropId)),
                subtitle: Text('${formatDate(s.date)} · ${s.estimatedLitres.round()} ${text.litres}\n${s.advisorNote}'),
                trailing: IconButton(
                  tooltip: text.advisorNote,
                  icon: const Icon(Icons.edit_calendar),
                  onPressed: irrigation.isSaving ? null : () => adjust(s),
                ),
              )),
            const SizedBox(height: 12),
            Text(text.history, style: headline),
            if (!irrigation.recordsLoading && records.isEmpty && !irrigation.recordsHasError) Text(text.noWaterData),
            for (final r in records)
              Card(child: ListTile(
                leading: const Icon(Icons.water_drop_outlined),
                title: Text(cropName(r.cropId)),
                subtitle: Text(
                    '${formatDate(r.date)} · ${r.litres.round()} ${text.litres} · ${r.isEstimate ? text.estimated : text.recorded}'),
              )),
          ],
        );
  }
}
