import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/farm_labels.dart';
import '../../models/irrigation_model.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../viewmodels/irrigation_viewmodel.dart';
import '../../viewmodels/connectivity_viewmodel.dart';
import '../../widgets/common/confirm_delete.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../widgets/navigation/farmer_scaffold.dart';

/// Plans and actual use, kept separate to avoid mistaking estimates for measurements.
class IrrigationView extends StatefulWidget {
  const IrrigationView({super.key});
  @override
  State<IrrigationView> createState() => _IrrigationViewState();
}
class _IrrigationViewState extends State<IrrigationView> {
  bool _history = false;
  String? _farmId;
  bool _dueOnly = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final vm = context.watch<IrrigationViewModel>();
    final crops = context.watch<CropViewModel>();
    final farms = context.watch<FarmViewModel>();
    final online = context.watch<ConnectivityViewModel>().isOnline;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final number = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    final selected = farms.byId(_farmId ?? '')?.id;
    final upcoming = vm.upcoming.where((s) => crops.byId(s.cropId) != null &&
      farms.byId(s.farmId) != null && (selected == null || s.farmId == selected)).toList();
    final due = upcoming.where((s) => s.date.isBefore(tomorrow)).length;
    final records = vm.records.where((r) => selected == null || r.farmId == selected).toList();
    final plans = upcoming.where((s) => !_dueOnly || s.date.isBefore(tomorrow)).toList();
    String cropName(String id) {
      final c = crops.byId(id); return c == null ? t.deletedItem : t.cropTitle(c);
    }
    String farmName(String id) => farms.byId(id)?.name ?? t.deletedItem;
    Future<void> run(Future<bool> Function() action, {bool completion = false}) async {
      if (vm.isSaving) return;
      final messenger = ScaffoldMessenger.of(context);
      final ok = await action();
      if (mounted) messenger.showSnackBar(SnackBar(content: Text(ok
        ? completion ? t.irrigationCompleted : t.saved
        : completion ? t.linkedRecordFailed : t.errorUnknown)));
    }
    Future<void> move(ScheduleModel s) async {
      final date = await showDatePicker(context: context, initialDate: s.date,
        firstDate: DateTime(2000), lastDate: DateTime(2100));
      if (date != null && mounted) await run(() => vm.saveSchedule(s.rescheduled(date)));
    }
    Future<void> completeEstimate(ScheduleModel s) async {
      final yes = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
        title: Text(t.completeWithEstimate), content: Text(t.completeEstimateNote),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(t.cancel)),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(t.markDone)),
        ]));
      if (yes == true && mounted) await run(() => vm.complete(s), completion: true);
    }
    final busy = vm.isSaving;
    final mobile = MediaQuery.sizeOf(context).width < 900;
    final next = upcoming.isEmpty ? null : upcoming.first;
    return FarmerScaffold(title: t.irrigation, selected: 3,
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
        if (mobile) ...[
          Text(t.irrigationWorkspace, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 10),
          Card(color: theme.colorScheme.primaryContainer, margin: EdgeInsets.zero, child: Padding(
            padding: const EdgeInsets.all(14), child: Row(children: [
              Icon(Icons.water_drop_outlined, size: 36, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t.upcomingIrrigation, style: theme.textTheme.titleMedium),
                Text(next == null ? (vm.hasError ? t.errorUnknown : vm.isLoading ? '—' : t.nothingScheduled)
                  : '${formatDate(next.date)} · ${cropName(next.cropId)}', style: theme.textTheme.bodyMedium),
                if (next != null) Text('${number.format(next.estimatedLitres.round())} ${t.litres} · ${t.estimated}', style: theme.textTheme.bodySmall),
              ])),
            ]))),
          const SizedBox(height: 10),
          FilledButton.icon(onPressed: () => context.goNamed(AppRoutes.scheduleNew),
            icon: const Icon(Icons.add), label: Text(t.scheduleIrrigation)),
        ] else WorkspaceHero(asset: FarmPhotos.irrigation, title: t.irrigationWorkspace,
          subtitle: t.irrigationWorkspaceIntro, tint: const Color(0xFF154D65),
          action: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE7F5FB), foregroundColor: const Color(0xFF17465C)),
            onPressed: () => context.goNamed(AppRoutes.scheduleNew),
            icon: const Icon(Icons.add), label: Text(t.scheduleIrrigation))),
        const SizedBox(height: 12),
        if (!mobile && !vm.isLoading && !crops.isLoading && !farms.isLoading && !vm.hasError && !crops.hasError && !farms.hasError)
          WorkspaceGrid(minWidth: 130, children: [
            WorkspaceStat(icon: Icons.event_available_outlined, label: t.upcoming, value: number.format(upcoming.length)),
            WorkspaceStat(icon: Icons.schedule, label: t.dueTodayOrEarlier, value: number.format(due), tint: const Color(0xFFA46A25)),
            WorkspaceStat(icon: Icons.water_drop_outlined, label: t.history,
              value: vm.recordsLoading || vm.recordsHasError ? '—' : number.format(records.length), tint: const Color(0xFF24769A)),
          ]),
        const SizedBox(height: 12),
        WorkspaceGrid(minWidth: 260, maxColumns: 2, children: [
          DropdownButtonFormField<String>(key: ValueKey(selected), value: selected, isExpanded: true,
            decoration: InputDecoration(labelText: t.farmName, prefixIcon: const Icon(Icons.landscape_outlined)),
            items: [DropdownMenuItem<String>(value: null, child: Text(t.all)),
              for (final f in farms.items) DropdownMenuItem(value: f.id, child: Text(f.name, overflow: TextOverflow.ellipsis))],
            onChanged: (id) => setState(() => _farmId = id)),
          FilledButton.tonalIcon(onPressed: () => context.goNamed(AppRoutes.recordNew),
            icon: const Icon(Icons.water_drop_outlined), label: Text(t.recordWater)),
        ]),
        const SizedBox(height: 14),
        SegmentedButton<bool>(segments: [
          ButtonSegment(value: false, icon: const Icon(Icons.event_outlined), label: Text(t.upcoming)),
          ButtonSegment(value: true, icon: const Icon(Icons.history), label: Text(t.history)),
        ], selected: {_history}, onSelectionChanged: (s) => setState(() => _history = s.first)),
        if (!_history) Align(alignment: AlignmentDirectional.centerStart,
          child: FilterChip(label: Text(t.dueTodayOrEarlier), selected: _dueOnly, onSelected: (v) => setState(() => _dueOnly = v))),
        if (busy) const LinearProgressIndicator(),
        const SizedBox(height: 10),
        if (crops.isLoading || farms.isLoading || (_history ? vm.recordsLoading : vm.isLoading))
          const Center(child: CircularProgressIndicator())
        else if (crops.hasError || farms.hasError || (_history ? vm.recordsHasError : vm.hasError))
          WorkspaceEmpty(icon: Icons.cloud_off_outlined, text: t.errorUnknown)
        else if (!_history) ...[
          if (!online) Text(t.linkedRecordOnline, style: TextStyle(color: theme.colorScheme.error)),
          if (plans.isEmpty) WorkspaceEmpty(icon: Icons.event_available_outlined, text: t.nothingScheduled)
          else WorkspaceGrid(minWidth: 340, maxColumns: 2, children: [
            for (final s in plans)
              Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(14), child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 13),
                      decoration: BoxDecoration(color: theme.colorScheme.primaryContainer, borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        Text('${s.date.day}', style: theme.textTheme.headlineSmall),
                        Text(DateFormat.MMM(Localizations.localeOf(context).toLanguageTag()).format(s.date), style: theme.textTheme.labelMedium),
                      ])),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(cropName(s.cropId), style: theme.textTheme.titleLarge),
                      Text(farmName(s.farmId), style: theme.textTheme.bodySmall),
                      if (s.date.isBefore(today)) Text(t.overdue, style: TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.bold))
                      else if (s.date.isBefore(tomorrow)) Text(t.dueTodayOrEarlier, style: TextStyle(color: theme.colorScheme.primary)),
                      Text('${t.estimated}: ${number.format(s.estimatedLitres.round())} ${t.litres}'),
                    ])),
                    PopupMenuButton<String>(enabled: !busy,
                      onSelected: (choice) async {
                        if (choice == 'estimate') await completeEstimate(s);
                        if (choice == 'move') await move(s);
                        if (choice == 'delete' && await confirmDelete(context, t.deleteScheduleConfirm) && mounted) {
                          await run(() => vm.deleteSchedule(s.id));
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(value: 'move', enabled: online, child: Text(t.reschedule)),
                        PopupMenuItem(value: 'estimate', enabled: online && s.estimatedLitres.isFinite && s.estimatedLitres > 0,
                          child: Text(t.completeWithEstimate)),
                        PopupMenuItem(value: 'delete', child: Text(t.delete)),
                      ]),
                  ]),
                  if (s.advisorNote.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text('${t.advisorNote}: ${s.advisorNote}'),
                  ],
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(key: ValueKey('record-schedule-${s.id}'),
                    onPressed: busy || !online ? null : () => context.goNamed(AppRoutes.recordNew,
                      queryParameters: {'scheduleId': s.id, 'cropId': s.cropId}),
                    icon: const Icon(Icons.check_circle_outline), label: Text(t.recordActualWater)),
                ],
              ))),
          ]),
        ] else ...[
          if (records.isEmpty) WorkspaceEmpty(icon: Icons.water_drop_outlined, text: t.noWaterData)
          else WorkspaceGrid(minWidth: 320, maxColumns: 2, children: [
            for (final r in records)
              Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(14), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.water_drop_outlined, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${number.format(r.litres.round())} ${t.litres}', style: theme.textTheme.titleLarge)),
                    IconButton(tooltip: t.delete, onPressed: busy ? null : () async {
                      if (await confirmDelete(context, t.deleteRecordQuestion) && mounted) await run(() => vm.deleteRecord(r.id));
                    }, icon: const Icon(Icons.delete_outline)),
                  ]),
                  Text('${cropName(r.cropId)} · ${farmName(r.farmId)}'),
                  Text('${formatDate(r.date)} · ${r.isEstimate ? t.estimated : t.recorded}', style: theme.textTheme.bodySmall),
                  if (r.notes.isNotEmpty) ...[const SizedBox(height: 6), Text(r.notes)],
                ],
              ))),
          ]),
        ],
      ]));
  }
}
