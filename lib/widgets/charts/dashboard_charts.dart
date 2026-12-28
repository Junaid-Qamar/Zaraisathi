import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/farm_labels.dart';
import '../../models/crop_model.dart';
import '../../models/irrigation_model.dart';
import '../../services/analytics/dashboard_analytics.dart';
import '../common/farm_photos.dart';

/// Range-selectable stacked chart; recorded and estimated water stay separate.
class DashboardWaterChart extends StatefulWidget {
  const DashboardWaterChart({
    super.key, required this.records, required this.now,
    required this.onOpen, required this.onRecord, this.loading = false, this.error = false, this.featured = false,
  });
  final List<WaterRecordModel> records;
  final DateTime now;
  final VoidCallback onOpen;
  final VoidCallback onRecord;
  final bool loading;
  final bool error;
  final bool featured;

  @override
  State<DashboardWaterChart> createState() => _DashboardWaterChartState();
}

class _DashboardWaterChartState extends State<DashboardWaterChart> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final theme = widget.featured ? AppTheme.dark.copyWith(
      colorScheme: AppTheme.dark.colorScheme.copyWith(surface: AppColors.forest, primary: const Color(0xFFC7EAC7)),
      cardTheme: AppTheme.dark.cardTheme.copyWith(color: AppColors.forest),
    ) : Theme.of(context);
    final colors = theme.colorScheme;
    final text = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final amount = NumberFormat.decimalPattern(locale);
    final values = dashboardWaterBuckets(widget.records, widget.now, days: _days);
    final total = values.fold(0.0, (sum, v) => sum + v.total.recorded + v.total.estimated);
    final maximum = values.fold(1.0, (maxValue, v) => math.max(maxValue, v.total.recorded + v.total.estimated));
    final recorded = widget.featured ? const Color(0xFF85D79B) : AppColors.waterInk;
    final estimated = colors.tertiary;
    return Theme(data: theme, child: Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(child: Text(text.waterTrend, style: theme.textTheme.titleLarge)),
              IconButton(tooltip: text.viewAll, visualDensity: VisualDensity.compact,
                onPressed: widget.onOpen, icon: const Icon(Icons.arrow_outward, size: 20)),
            ]),
            Text(text.waterTrendHelp, style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 6, children: [
              ChoiceChip(key: const ValueKey('water-range-7'), label: Text(text.last7Days),
                selected: _days == 7, onSelected: (_) => setState(() => _days = 7)),
              ChoiceChip(key: const ValueKey('water-range-30'), label: Text(text.last30Days),
                selected: _days == 30, onSelected: (_) => setState(() => _days = 30)),
            ]),
            const SizedBox(height: 8),
            if (widget.loading)
              const SizedBox(height: 166, child: Center(child: CircularProgressIndicator()))
            else if (widget.error)
              SizedBox(height: 166, child: Center(child: Text(text.errorUnknown)))
            else ...[
              Text('${amount.format(total.round())} ${text.litres}',
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              if (total <= 0)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
                  decoration: BoxDecoration(color: colors.surfaceContainerHighest.withAlpha(120), borderRadius: BorderRadius.circular(12)),
                  child: Column(children: [
                    Icon(Icons.water_drop_outlined, size: 32, color: recorded),
                    const SizedBox(height: 8),
                    Text(text.noWaterTrend, textAlign: TextAlign.center),
                    TextButton(onPressed: widget.onRecord, child: Text(text.recordWater)),
                  ]),
                )
              else
                SizedBox(
                  height: widget.featured ? 112 : 164,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final bucket in values)
                        Expanded(
                          child: Tooltip(
                            message: '${DateFormat.Md(locale).format(bucket.start)}: ${amount.format((bucket.total.recorded + bucket.total.estimated).round())} ${text.litres}\n${text.recorded}: ${amount.format(bucket.total.recorded.round())}\n${text.estimated}: ${amount.format(bucket.total.estimated.round())}',
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Column(
                                children: [
                                  Expanded(child: LayoutBuilder(builder: (context, box) {
                                    final h = box.maxHeight;
                                    return Align(
                                      alignment: Alignment.bottomCenter,
                                      child: Container(
                                        width: 27,
                                        height: h,
                                        clipBehavior: Clip.antiAlias,
                                        decoration: BoxDecoration(color: colors.surfaceContainerHighest.withAlpha(120), borderRadius: BorderRadius.circular(8)),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            Container(height: h * bucket.total.estimated / maximum, color: estimated),
                                            Container(height: h * bucket.total.recorded / maximum, color: recorded),
                                          ],
                                        ),
                                      ),
                                    );
                                  })),
                                  const SizedBox(height: 6),
                                  Text(DateFormat.Md(locale).format(bucket.start),
                                    maxLines: 1, overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 10, color: colors.onSurfaceVariant)),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              Wrap(spacing: 14, runSpacing: 7, children: [
                _Legend(recorded, text.recorded),
                _Legend(estimated, text.estimated),
              ]),
            ],
          ],
        ),
      ),
    ));
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label);
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
    const SizedBox(width: 6), Text(label, style: Theme.of(context).textTheme.bodySmall),
  ]);
}

/// A photographed crop mix with real count bars, readable in empty accounts.
class DashboardCropChart extends StatelessWidget {
  const DashboardCropChart({super.key, required this.crops, required this.onOpen, required this.onAdd});
  final List<CropModel> crops;
  final VoidCallback onOpen;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = AppLocalizations.of(context);
    final mix = activeCropMix(crops);
    final total = mix.values.fold(0, (sum, c) => sum + c);
    final format = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    const palette = [AppTheme.deepGreen, AppTheme.jade, AppTheme.waterBlue, AppTheme.harvestGold, Color(0xFF80964A)];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(text.cropMix, style: theme.textTheme.titleLarge)),
            IconButton(tooltip: text.viewAll, visualDensity: VisualDensity.compact, onPressed: onOpen, icon: const Icon(Icons.arrow_outward, size: 20)),
          ]),
          Text(text.cropMixHelp, style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: 12),
          if (mix.isEmpty) ...[
            const FarmPhoto('assets/images/photos/other.jpg', width: double.infinity, height: 106),
            const SizedBox(height: 12),
            Text(text.noCrops),
            TextButton(onPressed: onAdd, child: Text(text.addCrop)),
          ] else ...[
            Text(format.format(total), style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: SizedBox(height: 15, child: Row(children: [
                for (var i = 0; i < mix.length; i++)
                  Expanded(flex: mix.values.elementAt(i), child: ColoredBox(color: palette[i % palette.length])),
              ])),
            ),
            const SizedBox(height: 15),
            for (var i = 0; i < mix.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 11),
                child: Row(children: [
                  FarmPhoto(FarmPhotos.crop(mix.keys.elementAt(i)), width: 37, height: 37, radius: 8),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(text.cropName(mix.keys.elementAt(i)), style: theme.textTheme.labelLarge),
                    const SizedBox(height: 5),
                    ClipRRect(borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: mix.values.elementAt(i) / total, minHeight: 6,
                        color: palette[i % palette.length], backgroundColor: colors.surfaceContainerHighest,
                      )),
                  ])),
                  const SizedBox(width: 10),
                  Text(format.format(mix.values.elementAt(i)), style: theme.textTheme.titleMedium),
                ]),
              ),
          ],
        ]),
      ),
    );
  }
}
