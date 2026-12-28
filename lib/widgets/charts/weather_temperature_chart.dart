import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/weather/weather_service.dart';
import '../../core/theme/app_theme.dart';

/// Forecast highs and lows rendered as actual temperature ranges. No sensor
/// readings or artificial crop health figures are inferred from weather.
class WeatherTemperatureChart extends StatelessWidget {
  const WeatherTemperatureChart({super.key, required this.days});
  final List<ForecastDay> days;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final low = days.map((d) => d.low).reduce(math.min) - 2;
    final high = days.map((d) => d.high).reduce(math.max) + 2;
    final range = high - low;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return LayoutBuilder(builder: (context, box) {
      final width = math.max(box.maxWidth, days.length * 56.0);
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: width, child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final day in days) Expanded(child: Tooltip(
              message: '${DateFormat.yMMMd(locale).format(day.date)}: ${day.high.round()}° / ${day.low.round()}° C',
              child: Column(children: [
                Text('${day.high.round()}°', style: theme.textTheme.labelLarge),
                const SizedBox(height: 5),
                SizedBox(height: 88, child: LayoutBuilder(builder: (context, graph) {
                  final size = graph.maxHeight;
                  return Container(width: 14, height: size,
                    decoration: BoxDecoration(color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10)),
                    child: Stack(children: [
                      Positioned(left: 0, right: 0,
                        top: size * (high - day.high) / range,
                        height: math.max(3.0, size * (day.high - day.low) / range),
                        child: DecoratedBox(decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                            colors: [AppTheme.harvestGold, colors.primary, AppTheme.waterBlue]),
                        ))),
                    ]));
                })),
                const SizedBox(height: 5),
                Text('${day.low.round()}°', style: theme.textTheme.labelMedium),
                const SizedBox(height: 5),
                Text(DateFormat('EEE', locale).format(day.date),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall),
              ]),
            )),
          ],
        )),
      );
    });
  }
}
