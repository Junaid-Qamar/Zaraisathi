import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../core/utils/farm_labels.dart';
import '../../services/irrigation/water_analytics.dart';
import '../../services/irrigation/water_predictor.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/irrigation_viewmodel.dart';
import '../../widgets/charts/water_bar_chart.dart';
import '../../widgets/navigation/farmer_scaffold.dart';

/// Water analytics for a chosen date range.
class WaterView extends StatefulWidget {
  const WaterView({super.key});

  @override
  State<WaterView> createState() => _WaterViewState();
}

class _WaterViewState extends State<WaterView> {
  DateTimeRange _range = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 29)),
    end: DateTime.now(),
  );
  Period _period = Period.week;
  String? _farmId;
  int? _days = 30;
  void _quickRange(int days) => setState(() {
    final today = DateTime.now();
    _range = DateTimeRange(start: today.subtract(Duration(days: days - 1)), end: today);
    _days = days;
  });

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _range,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) setState(() { _range = picked; _days = null; });
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final irrigation = context.watch<IrrigationViewModel>();
    final farms = context.watch<FarmViewModel>();
    final crops = context.watch<CropViewModel>();
    final selected = farms.byId(_farmId ?? '')?.id;
    final farmRecords = irrigation.records.where((record) => selected == null || record.farmId == selected).toList();
    final records = WaterAnalytics.inRange(farmRecords, _range.start, _range.end);
    final periods = WaterAnalytics.byPeriod(records, _period);
    final byFarm = WaterAnalytics.byFarm(records);
    final byCrop = WaterAnalytics.byCrop(records);
    final recorded = periods.values.fold(0.0, (sum, t) => sum + t.recorded);
    final estimated = periods.values.fold(0.0, (sum, t) => sum + t.estimated);
    final headline = Theme.of(context).textTheme.titleLarge;
    final colors = Theme.of(context).colorScheme;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final prediction =
        WaterPredictor.nextWeekLitres(farmRecords, DateTime.now());

    return FarmerScaffold(
      title: text.water,
      selected: 4,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          WorkspaceHero(asset: FarmPhotos.irrigation, title: text.waterReportTitle,
            subtitle: text.waterReportIntro, tint: const Color(0xFF123D59),
            action: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE7F5FB), foregroundColor: const Color(0xFF17465C)),
              onPressed: () => context.goNamed(AppRoutes.waterIntelligence, queryParameters: {if (selected != null) 'farmId': selected}),
              icon: const Icon(Icons.cloud_outlined), label: Text(text.dashboardWeatherOpen))),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(key: ValueKey(selected), value: selected, isExpanded: true,
            decoration: InputDecoration(labelText: text.farmName, prefixIcon: const Icon(Icons.landscape_outlined)),
            items: [DropdownMenuItem<String>(value: null, child: Text(text.all)),
              for (final f in farms.items) DropdownMenuItem(value: f.id, child: Text(f.name, overflow: TextOverflow.ellipsis))],
            onChanged: (id) => setState(() => _farmId = id)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final (days, label) in [(7, text.lastSevenDays), (30, text.lastThirtyDays), (90, text.lastNinetyDays)])
              ChoiceChip(key: ValueKey('water-period-$days'), label: Text(label), selected: _days == days, onSelected: (_) => _quickRange(days)),
          ]),
          const SizedBox(height: 12),
          if (!irrigation.recordsLoading && !irrigation.recordsHasError)
            Card(
            color: colors.primaryContainer,
            child: ListTile(
              iconColor: colors.onPrimaryContainer,
              textColor: colors.onPrimaryContainer,
              leading: const Icon(Icons.auto_graph),
              title: Text(prediction == null
                  ? text.predictionNeedsData
                  : '${text.predictionTitle}: ${prediction.round()} ${text.litres}'),
              subtitle: Text(text.predictionNote),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickRange,
            icon: const Icon(Icons.date_range),
            label: Text(
                '${formatDate(_range.start)} - ${formatDate(_range.end)}'),
          ),
          const SizedBox(height: 12),
          SegmentedButton<Period>(
            segments: [
              ButtonSegment(value: Period.day, label: Text(text.daily)),
              ButtonSegment(value: Period.week, label: Text(text.weekly)),
              ButtonSegment(value: Period.month, label: Text(text.monthly)),
            ],
            selected: {_period},
            onSelectionChanged: (v) => setState(() => _period = v.first),
          ),
          const SizedBox(height: 12),
          if (irrigation.recordsLoading)
            const LinearProgressIndicator()
          else if (irrigation.recordsHasError)
            Card(
              color: colors.errorContainer,
              child: ListTile(
                leading: Icon(Icons.error_outline, color: colors.onErrorContainer),
                title: Text(text.errorUnknown,
                    style: TextStyle(color: colors.onErrorContainer)),
              ),
            )
          else ...[
            LayoutBuilder(builder: (context, constraints) {
              final width = constraints.maxWidth;
              final tile = width >= 280 ? (width - 12) / 2 : width;
              return Wrap(
                spacing: 12, runSpacing: 12,
                children: [
                  for (final (icon, label, value, color) in [
                    (Icons.water_drop_outlined, text.recorded, recorded, colors.primary),
                    (Icons.calculate_outlined, text.estimated, estimated, colors.tertiary),
                  ])
                    SizedBox(
                      width: tile,
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(icon, color: color),
                              const SizedBox(height: 8),
                              Text(number.format(value.round()),
                                  style: headline?.copyWith(fontWeight: FontWeight.w800)),
                              Text(text.litres),
                              const SizedBox(height: 4),
                              Text(label, style: Theme.of(context).textTheme.labelMedium),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            }),
            const SizedBox(height: 16),
            if (records.isEmpty) WorkspaceEmpty(icon: Icons.water_drop_outlined, text: text.noWaterData,
              action: TextButton(onPressed: () => context.goNamed(AppRoutes.recordNew), child: Text(text.recordWater))),
          ],
          if (!irrigation.recordsLoading && !irrigation.recordsHasError &&
              records.isNotEmpty) ...[
            WorkspaceGrid(minWidth: 460, maxColumns: 2, children: [
              Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(text.waterUsageTrend, style: headline), const SizedBox(height: 12),
                  WaterBarChart(data: [for (final entry in periods.entries)
                    (formatDate(entry.key), entry.value)]),
                ]))),
              Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(text.byFarm, style: headline), const SizedBox(height: 12),
                  WaterBarChart(data: [for (final entry in byFarm.entries)
                    (farms.byId(entry.key)?.name ?? text.deletedItem, entry.value)]),
                ]))),
              Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(text.waterByCrop, style: headline), const SizedBox(height: 12),
                  WaterBarChart(data: [for (final entry in byCrop.entries)
                    (crops.byId(entry.key) == null ? text.deletedItem : text.cropTitle(crops.byId(entry.key)!), entry.value)]),
                ]))),
            ]),
          ],
          const SizedBox(height: 24),
          Text(text.tipGeneral),
        ],
      ),
    );
  }
}
