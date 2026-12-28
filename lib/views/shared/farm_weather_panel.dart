import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../models/farm_model.dart';
import '../../models/crop_model.dart';
import '../../services/location/farm_location.dart';
import '../../services/weather/weather_service.dart';
import '../../services/irrigation/weather_water_balance.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/charts/weather_temperature_chart.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../core/utils/farm_labels.dart';

/// Shared by farmers and advisors; never fetches a location until requested.
class FarmWeatherPanel extends StatefulWidget {
  const FarmWeatherPanel({super.key, required this.farm, required this.crops,
    this.service, this.onEditLocation, this.onAsk, this.onGemini, this.onSchedule, this.initialCropId});
  final FarmModel farm;
  final List<CropModel> crops;
  final WeatherService? service;
  final VoidCallback? onEditLocation;
  final ValueChanged<String>? onAsk, onGemini;
  final ValueChanged<String>? onSchedule;
  final String? initialCropId;

  @override
  State<FarmWeatherPanel> createState() => _FarmWeatherPanelState();
}

class _FarmWeatherPanelState extends State<FarmWeatherPanel> {
  late final WeatherService _service = widget.service ?? OpenMeteoWeatherService();
  FarmForecast? _forecast;
  bool _loading = false, _error = false;
  int _generation = 0;
  String? _cropId;
  @override
  void didUpdateWidget(covariant FarmWeatherPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.farm.id != widget.farm.id ||
      oldWidget.farm.latitude != widget.farm.latitude ||
      oldWidget.farm.longitude != widget.farm.longitude) {
      _generation++;
      _forecast = null; _error = false; _loading = false; _cropId = null;
    }
  }

  Future<void> _load(FarmCoordinates point) async {
    final generation = ++_generation;
    setState(() { _loading = true; _error = false; _forecast = null; });
    try {
      final forecast = await _service.fetch(point);
      if (mounted && generation == _generation) setState(() => _forecast = forecast);
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _error = true);
    } finally {
      if (mounted && generation == _generation) setState(() => _loading = false);
    }
  }

  (IconData, String) _condition(int code, AppLocalizations t) {
    if (code == 0) return (Icons.wb_sunny_outlined, t.weatherClear);
    if (code <= 3) return (Icons.cloud_outlined, t.weatherCloudy);
    if (code <= 48) return (Icons.foggy, t.weatherFog);
    if (code >= 95) return (Icons.thunderstorm_outlined, t.weatherThunder);
    if (code >= 71 && code <= 77 || code == 85 || code == 86) {
      return (Icons.ac_unit, t.weatherSnow);
    }
    return (Icons.grain, t.weatherRainy);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final n = NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: 1);
    final integer = NumberFormat.decimalPattern(locale);
    final point = FarmCoordinates.fromValues(widget.farm.latitude, widget.farm.longitude);
    final usable = widget.crops.where((r) => r.isActive && r.farmId == widget.farm.id).toList();
    final selected = usable.isEmpty ? null : usable.firstWhere(
      (r) => r.id == (_cropId ?? widget.initialCropId), orElse: () => usable.first);
    final forecast = _forecast;
    final balance = selected != null && forecast != null
      ? WeatherWaterBalance.estimate(widget.farm, selected, forecast.days) : null;
    String reviewPrompt() {
      final crop = selected!;
      final b = balance;
      final rows = forecast?.days.take(3).map((d) =>
        '${DateFormat('yyyy-MM-dd').format(d.date)}: rain ${d.rainMm} mm, ET0 ${d.et0Mm} mm').join('; ') ?? '';
      final prompt = '${t.waterAskIntro} ${t.cropTitle(crop)}. ${t.stageName(crop.stage)}. '
        '${t.soilName(widget.farm.soil)}. $rows. '
        '${b == null ? '' : '${t.waterNetDemand}: ${b.litres.round()} L. '}'
        '${t.waterDryReview}';
      return prompt.length > 480 ? prompt.substring(0, 480) : prompt;
    }
    Widget metric(String label, String value, IconData icon) => Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: c.surface, border: Border.all(color: c.outlineVariant),
        borderRadius: BorderRadius.circular(13)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(
          color: const Color(0xFF397E9C).withAlpha(25), borderRadius: BorderRadius.circular(9)),
          child: Icon(icon, color: theme.brightness == Brightness.dark ? c.primary : const Color(0xFF397E9C), size: 21)),
        const SizedBox(height: 9),
        Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4), Text(label, style: theme.textTheme.bodySmall),
      ]));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias, child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Stack(children: [
          const Positioned.fill(child: FarmPhoto(FarmPhotos.landscape, radius: 0, alignment: Alignment(0, -.4))),
          const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
            colors: [Color(0xE0184A6B), Color(0x88184A6B)])))),
          Padding(padding: const EdgeInsets.all(20), child: Column(
            mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.cloud_outlined, color: Colors.white, size: 30),
              const SizedBox(height: 6),
              Text(t.weatherForecast, style: theme.textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
              Text('${widget.farm.name} · ${widget.farm.district}',
                style: const TextStyle(color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis),
            ])),
        ]),
        Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (point == null) ...[
            Text(t.weatherNoLocation),
            if (widget.onEditLocation != null) FilledButton.icon(onPressed: widget.onEditLocation,
              icon: const Icon(Icons.add_location_alt_outlined), label: Text(t.locationSaveAction)),
          ] else ...[
            if (forecast == null) Text(t.weatherConsent, style: theme.textTheme.bodySmall),
            if (_error) Padding(padding: const EdgeInsets.only(top: 8), child: Text(t.weatherFailed,
              style: TextStyle(color: c.error))),
            if (_loading) const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator()),
            if (forecast == null) const SizedBox(height: 12),
            if (forecast != null) ...[
              Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(
                color: const Color(0xFFE3F1F7), borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  Icon(_condition(forecast.days.first.code, t).$1, size: 48, color: const Color(0xFF236487)),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.dashboardWeatherToday, style: const TextStyle(color: Color(0xFF24576D))),
                    Text('${forecast.days.first.high.round()}° / ${forecast.days.first.low.round()}° C',
                      style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: const Color(0xFF143F57))),
                    Text(_condition(forecast.days.first.code, t).$2, style: const TextStyle(color: Color(0xFF24576D))),
                  ])),
                ])),
              const SizedBox(height: 12),
              WorkspaceGrid(minWidth: 130, maxColumns: 3, children: [
                metric(t.weatherRainChanceLabel, '${forecast.days.first.rainProbability.round()}%', Icons.umbrella_outlined),
                metric(t.weatherRainAmountLabel, '${n.format(forecast.days.first.rainMm)} mm', Icons.water_drop_outlined),
                metric(t.weatherWind, '${n.format(forecast.days.first.windKmh)} km/h', Icons.air),
              ]),
              const SizedBox(height: 20),
              Text(t.dashboardWeatherReady, style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              WeatherTemperatureChart(key: const ValueKey('temperature-range-chart'), days: forecast.days),
              const SizedBox(height: 14),
              SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
                for (final day in forecast.days)
                  Container(width: 108, margin: const EdgeInsetsDirectional.only(end: 8),
                    padding: const EdgeInsets.all(10), decoration: BoxDecoration(
                      color: c.surfaceContainerLow, borderRadius: BorderRadius.circular(12)),
                    child: Column(children: [
                      Text(DateFormat('EEE, d MMM', locale).format(day.date), maxLines: 1,
                        overflow: TextOverflow.ellipsis, style: theme.textTheme.labelMedium),
                      const SizedBox(height: 6), Icon(_condition(day.code, t).$1, color: c.primary),
                      const SizedBox(height: 6), Text('${n.format(day.rainMm)} mm', style: theme.textTheme.titleSmall),
                      Text('${day.rainProbability.round()}% · ${n.format(day.et0Mm)} ET₀',
                        style: theme.textTheme.bodySmall, maxLines: 2, textAlign: TextAlign.center),
                    ])),
              ])),
              const SizedBox(height: 10),
              Text(t.weatherForecastNote, style: theme.textTheme.bodySmall),
              Text('${t.weatherUpdated}: ${DateFormat.yMMMd(locale).add_jm().format(forecast.fetchedAt)}',
                style: theme.textTheme.bodySmall),
            ],
            Align(alignment: AlignmentDirectional.centerStart, child: FilledButton.tonalIcon(
              key: const ValueKey('load-farm-weather'), onPressed: _loading ? null : () => _load(point),
              icon: Icon(forecast == null ? Icons.cloud_download_outlined : Icons.refresh),
              label: Text(forecast == null ? t.loadForecast : t.retry))),
          ],
        ])),
      ])),
      if (selected != null) ...[
        const SizedBox(height: 14),
        Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(t.waterDemandTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(value: selected.id, isExpanded: true,
              decoration: InputDecoration(labelText: t.cropLabel),
              items: [for (final crop in usable) DropdownMenuItem(value: crop.id,
                child: Text(t.cropTitle(crop), overflow: TextOverflow.ellipsis))],
              onChanged: (id) => setState(() => _cropId = id)),
            const SizedBox(height: 14),
            if (forecast == null) Text(t.loadForecast)
            else if (balance == null) Text(t.waterUnsupported)
            else ...[
              LayoutBuilder(builder: (context, box) {
                final width = box.maxWidth >= 560 ? (box.maxWidth - 20) / 3 : box.maxWidth;
                return Wrap(spacing: 10, runSpacing: 10, children: [
                  SizedBox(width: width, child: metric(t.waterCropET, '${n.format(balance.cropEtMm)} mm', Icons.grass)),
                  SizedBox(width: width, child: metric(t.waterRainContribution, '${n.format(balance.rainMm)} mm', Icons.water_drop_outlined)),
                  SizedBox(width: width, child: metric(t.waterNetDemand, '${integer.format(balance.litres.round())} ${t.litres}', Icons.opacity)),
                ]);
              }),
              const SizedBox(height: 12),
              Text(forecast.days.take(3).any((d) => d.rainMm >= 3) ? t.waterRainReview : t.waterDryReview,
                style: theme.textTheme.titleSmall),
            ],
            const SizedBox(height: 10),
            Text(t.waterDemandNote, style: theme.textTheme.bodySmall),
            if (widget.onAsk != null || widget.onSchedule != null || widget.onGemini != null) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (widget.onAsk != null) OutlinedButton.icon(onPressed: () => widget.onAsk!(reviewPrompt()),
                  icon: const Icon(Icons.support_agent), label: Text(t.askAdvisor)),
                if (widget.onGemini != null) OutlinedButton.icon(onPressed: () => widget.onGemini!(reviewPrompt()),
                  icon: const Icon(Icons.auto_awesome), label: Text(t.waterGeminiReview)),
                if (widget.onSchedule != null) FilledButton.tonalIcon(
                  onPressed: () => widget.onSchedule!(selected.id), icon: const Icon(Icons.event_outlined),
                  label: Text(t.scheduleIrrigation)),
              ]),
              Text(t.waterForecastPrivacy, style: theme.textTheme.bodySmall),
            ],
          ]))),
      ],
    ]);
  }
}
