import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/farm_labels.dart';
import '../../models/irrigation_model.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/irrigation_viewmodel.dart';
import '../../widgets/common/confirm_delete.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/common/image_banner.dart';
import '../../widgets/navigation/farmer_scaffold.dart';

/// Upcoming irrigations and history.
class IrrigationView extends StatelessWidget {
  const IrrigationView({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final irrigation = context.watch<IrrigationViewModel>();
    final crops = context.watch<CropViewModel>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final headline = Theme.of(context).textTheme.titleLarge;

    String cropName(String id) {
      final crop = crops.byId(id);
      return crop == null ? text.deletedItem : text.cropTitle(crop);
    }

    Future<void> run(Future<bool> Function() action) async {
      final messenger = ScaffoldMessenger.of(context);
      if (!await action()) {
        messenger.showSnackBar(SnackBar(content: Text(text.errorUnknown)));
      }
    }

    Future<void> reschedule(ScheduleModel schedule) async {
      final date = await showDatePicker(
        context: context,
        initialDate: schedule.date,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (date != null && context.mounted) {
        await run(() => irrigation.saveSchedule(schedule.rescheduled(date)));
      }
    }

    // Plans for deleted crops are not shown.
    final upcoming =
        irrigation.upcoming.where((s) => crops.byId(s.cropId) != null).toList();

    return FarmerScaffold(
      title: text.irrigation,
      selected: 3,
      body: irrigation.isLoading || crops.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const ImageBanner(FarmPhotos.irrigation, height: 168),
                const SizedBox(height: 16),
                if (irrigation.hasError) Text(text.errorUnknown),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                      onPressed: () =>
                          context.goNamed(AppRoutes.scheduleNew),
                      icon: const Icon(Icons.event),
                      label: Text(text.scheduleIrrigation),
                    ),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                      onPressed: () => context.goNamed(AppRoutes.recordNew),
                      icon: const Icon(Icons.water_drop),
                      label: Text(text.recordWater),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(text.reminderNotice),
                const SizedBox(height: 16),
                Text(text.upcoming, style: headline),
                if (upcoming.isEmpty) Text(text.nothingScheduled),
                for (final schedule in upcoming)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        schedule.date.isBefore(today)
                            ? Icons.warning_amber
                            : Icons.schedule,
                      ),
                      title: Text(cropName(schedule.cropId)),
                      subtitle: Text(
                        '${formatDate(schedule.date)}'
                        '${schedule.date.isBefore(today) ? ' · ${text.overdue}' : ''}\n'
                        '${text.estimated}: ${schedule.estimatedLitres.round()} ${text.litres}'
                        '${schedule.advisorNote.isEmpty ? '' : '\n${text.advisorNote}: ${schedule.advisorNote}'}',
                      ),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        enabled: !irrigation.isSaving,
                        onSelected: (choice) {
                          switch (choice) {
                            case 'done':
                              run(() => irrigation.complete(schedule));
                            case 'move':
                              reschedule(schedule);
                            case 'delete':
                              run(() =>
                                  irrigation.deleteSchedule(schedule.id));
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                              value: 'done', child: Text(text.markDone)),
                          PopupMenuItem(
                              value: 'move', child: Text(text.reschedule)),
                          PopupMenuItem(
                              value: 'delete', child: Text(text.delete)),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Text(text.history, style: headline),
                if (irrigation.records.isEmpty) Text(text.noWaterData),
                for (final record in irrigation.records)
                  ListTile(
                    leading: const Icon(Icons.water_drop),
                    title: Text(cropName(record.cropId)),
                    subtitle: Text(
                      '${formatDate(record.date)} · ${record.litres.round()} ${text.litres} · '
                      '${record.isEstimate ? text.estimated : text.recorded}',
                    ),
                    trailing: IconButton(
                      tooltip: text.delete,
                      icon: const Icon(Icons.delete),
                      onPressed: () async {
                        if (await confirmDelete(
                            context, text.deleteRecordQuestion)) {
                          if (context.mounted) {
                            await run(
                                () => irrigation.deleteRecord(record.id));
                          }
                        }
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}
