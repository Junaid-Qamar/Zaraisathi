import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../services/irrigation/water_analytics.dart';
import '../../core/theme/app_colors.dart';

/// Two bars per label: entered by the farmer, and estimated by the app.
/// Values are shown in thousands of litres.
class WaterBarChart extends StatelessWidget {
  const WaterBarChart({super.key, required this.data});

  final List<(String, WaterTotal)> data;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;

    Widget legend(Color color, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.square, color: color, size: 14),
            const SizedBox(width: 4),
            Text(label),
          ],
        );

    return Column(
      children: [
        Wrap(
          spacing: 16,
          children: [
            legend(AppColors.waterInk, text.recorded),
            legend(colors.tertiary, text.estimated),
            Text(text.thousandLitres),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 240,
          child: LayoutBuilder(
            // Many bars scroll sideways instead of being squeezed.
            builder: (context, constraints) {
              final needed = data.length * 72.0;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: needed > constraints.maxWidth
                      ? needed
                      : constraints.maxWidth,
                  child: BarChart(
                    BarChartData(
                      barGroups: [
                        for (var i = 0; i < data.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: data[i].$2.recorded / 1000,
                                color: AppColors.waterInk,
                                width: 14,
                              ),
                              BarChartRodData(
                                toY: data[i].$2.estimated / 1000,
                                color: colors.tertiary,
                                width: 14,
                              ),
                            ],
                          ),
                      ],
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(
                              showTitles: true, reservedSize: 48),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 32,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (value != index || index < 0 || index >= data.length) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                              meta: meta,
                              child: SizedBox(
                                width: 67,
                                child: Text(
                                  data[index].$1,
                                  maxLines: 1, overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                            );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
