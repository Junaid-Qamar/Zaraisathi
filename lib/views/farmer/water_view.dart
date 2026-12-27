import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/farm_labels.dart';
import '../../services/irrigation/water_analytics.dart';
import '../../services/irrigation/water_predictor.dart';
import '../../viewmodels/farm_viewmodel.dart';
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
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );
  Period _period = Period.week;

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _range,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) setState(() => _range = picked);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final irrigation = context.watch<IrrigationViewModel>();
    final farms = context.watch<FarmViewModel>();
    final records = WaterAnalytics.inRange(
        irrigation.records, _range.start, _range.end);
    final periods = WaterAnalytics.byPeriod(records, _period);
    final byFarm = WaterAnalytics.byFarm(records);
    final recorded = periods.values.fold(0.0, (sum, t) => sum + t.recorded);
    final estimated = periods.values.fold(0.0, (sum, t) => sum + t.estimated);
    final headline = Theme.of(context).textTheme.titleLarge;
    final prediction =
        WaterPredictor.nextWeekLitres(irrigation.records, DateTime.now());

    return FarmerScaffold(
      title: text.water,
      selected: 4,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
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
          Text('${text.recorded}: ${recorded.round()} ${text.litres}'),
          Text('${text.estimated}: ${estimated.round()} ${text.litres}'),
          const SizedBox(height: 16),
          if (records.isEmpty)
            Text(text.noWaterData)
          else ...[
            WaterBarChart(data: [
              for (final entry in periods.entries)
                ('${entry.key.day}/${entry.key.month}', entry.value),
            ]),
            const SizedBox(height: 24),
            Text(text.byFarm, style: headline),
            const SizedBox(height: 8),
            WaterBarChart(data: [
              for (final entry in byFarm.entries)
                (farms.byId(entry.key)?.name ?? text.deletedItem, entry.value),
            ]),
          ],
          const SizedBox(height: 24),
          Text(text.tipGeneral),
        ],
      ),
    );
  }
}
