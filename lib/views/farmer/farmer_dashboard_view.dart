import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/farm_labels.dart';
import '../../services/irrigation/water_analytics.dart';
import '../../viewmodels/acting_farmer.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/crop_viewmodel.dart';
import '../../viewmodels/farm_viewmodel.dart';
import '../../viewmodels/farmer_dashboard_viewmodel.dart';
import '../../viewmodels/irrigation_viewmodel.dart';
import '../../widgets/navigation/farmer_scaffold.dart';
import '../../widgets/cards/crop_card.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/common/gemini_badge.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../widgets/charts/dashboard_charts.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../services/location/farm_location.dart';
import '../../models/crop_model.dart';
import '../../models/farm_model.dart';
import '../../services/weather/weather_service.dart';

class FarmerDashboardView extends StatelessWidget {
  const FarmerDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final farms = context.watch<FarmViewModel>();
    final crops = context.watch<CropViewModel>();
    final irrigation = context.watch<IrrigationViewModel>();
    final name = context.watch<ActingFarmer>().farmer?.name ??
        context.watch<AuthViewModel>().profile?.name ??
        '';
    final summary = FarmerDashboardViewModel(farms.items, crops.items);
    final activeCrops = crops.items.where((crop) => crop.isActive).take(3).toList();
    final colors = Theme.of(context).colorScheme;
    final headline = Theme.of(context).textTheme.titleLarge;

    final upcoming = irrigation.upcoming
        .where((s) => crops.byId(s.cropId) != null).toList()
        ..sort((a, b) => a.date.compareTo(b.date));
    // In-app reminder: anything planned for today or earlier.
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final due = upcoming.where((s) => s.date.isBefore(tomorrow)).length;
    final monthWater = WaterAnalytics.inRange(irrigation.records,
            DateTime(now.year, now.month, now.day - 29), now)
        .fold(0.0, (sum, r) => sum + r.litres);

    final locale = Localizations.localeOf(context).toLanguageTag();
    final number = NumberFormat.decimalPattern(locale);
    final area = NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: 1);
    final actions = <(IconData, String, String)>[
      (Icons.add_location_alt_outlined, text.addFarm, AppRoutes.farmNew),
      (Icons.grass, text.addCrop, AppRoutes.cropNew),
      (Icons.event_outlined, text.scheduleIrrigation, AppRoutes.scheduleNew),
      (Icons.water_drop_outlined, text.recordWater, AppRoutes.recordNew),
      (Icons.support_agent, text.askAdvisor, AppRoutes.askAdvisor),
      (Icons.menu_book_outlined, text.guidance, AppRoutes.guidance),
      if (context.watch<ActingFarmer>().farmer == null) (Icons.groups_2_outlined, text.communityTitle, AppRoutes.community),
    ];
    final metrics = <(IconData, String, String, String, Color)>[
      (Icons.landscape_outlined, text.totalFarms, farms.hasError ? '—' : number.format(summary.totalFarms), AppRoutes.farms, AppTheme.deepGreen),
      (Icons.square_foot, text.cultivatedArea, farms.hasError || crops.hasError ? '—' : '${area.format(summary.cultivatedAcres)} ${text.unitAcre}', AppRoutes.farms, AppTheme.harvestGold),
      (Icons.grass, text.activeCrops, crops.hasError ? '—' : number.format(summary.activeCrops), AppRoutes.crops, AppTheme.jade),
      (Icons.water_drop_outlined, text.water30Days,
        irrigation.recordsLoading || irrigation.recordsHasError
            ? '—' : '${number.format(monthWater.round())} ${text.litres}',
        AppRoutes.water, AppTheme.waterBlue),
    ];
    final mapped = farms.items.where((farm) => FarmCoordinates.fromValues(farm.latitude, farm.longitude) != null).length;
    final greeting = name.isEmpty ? text.welcomeUser : '${text.welcomeUser}, $name';
    final aiPanel = DashboardAiPanel(title: text.geminiAdvisor, subtitle: text.aiIntro,
      onTap: () => context.goNamed(AppRoutes.ai));
    Widget waterChart(bool featured) => DashboardWaterChart(featured: featured,
      records: irrigation.records, now: now,
      loading: irrigation.recordsLoading, error: irrigation.recordsHasError,
      onOpen: () => context.goNamed(AppRoutes.water),
      onRecord: () => context.goNamed(AppRoutes.recordNew),
    );
    final cropChart = DashboardCropChart(
      crops: crops.items, onOpen: () => context.goNamed(AppRoutes.crops),
      onAdd: () => context.goNamed(AppRoutes.cropNew),
    );
    final locationPanel = _FarmMapCard(
      count: farms.hasError ? '—' : number.format(mapped),
      onTap: () => context.goNamed(farms.items.isEmpty ? AppRoutes.farmNew : AppRoutes.farms),
    );
    final upcomingPanel = Card(
      margin: EdgeInsets.zero,
      child: Padding(padding: const EdgeInsets.all(12), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(text.upcomingIrrigation, style: headline)),
            IconButton(tooltip: text.viewAll, onPressed: () => context.goNamed(AppRoutes.irrigation),
              icon: const Icon(Icons.arrow_outward, size: 19)),
          ]),
          if (irrigation.isLoading || irrigation.hasError)
            Text(irrigation.hasError ? text.errorUnknown : '—')
          else if (upcoming.isEmpty) ...[
            Text(text.nothingScheduled, style: TextStyle(color: colors.onSurfaceVariant)),
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: () => context.goNamed(AppRoutes.scheduleNew),
              icon: const Icon(Icons.add), label: Text(text.scheduleIrrigation)),
          ] else for (final plan in upcoming.take(1))
            Padding(padding: const EdgeInsets.only(top: 9), child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => context.goNamed(AppRoutes.irrigation),
              child: Row(children: [
                Container(width: 54, padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(11)),
                  child: Column(children: [
                    Text(DateFormat.d(locale).format(plan.date), style: Theme.of(context).textTheme.titleLarge?.copyWith(color: colors.onPrimaryContainer)),
                    Text(DateFormat.MMM(locale).format(plan.date), style: TextStyle(color: colors.onPrimaryContainer, fontSize: 11)),
                  ])),
                const SizedBox(width: 11),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(text.cropTitle(crops.byId(plan.cropId)!), style: Theme.of(context).textTheme.titleMedium),
                  Text('${DateFormat.yMMMd(locale).format(plan.date)} · ${number.format(plan.estimatedLitres.round())} ${text.litres}', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.primary)),
                ])),
                Icon(Icons.chevron_right, size: 18, color: colors.onSurfaceVariant),
              ]),
            )),
        ],
      )),
    );
    final hero = DashboardHero(title: text.tagline,
      subtitle: text.dashboardWaterSubtitle,
      date: DateFormat.yMMMMd(locale).format(now),
      onOpen: () => context.goNamed(AppRoutes.waterIntelligence));

    final activity = Card(margin: EdgeInsets.zero, child: Padding(
      padding: const EdgeInsets.all(14), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text.recentActivity, style: headline),
          const SizedBox(height: 12),
          if (summary.recent.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(text.noActivity, style: TextStyle(color: colors.onSurfaceVariant)))
          else for (final item in summary.recent.take(4)) ...[
            InkWell(borderRadius: BorderRadius.circular(12),
              onTap: () => item.farm != null
                ? context.goNamed(AppRoutes.farmDetail, pathParameters: {'farmId': item.farm!.id})
                : context.goNamed(AppRoutes.cropDetail, pathParameters: {'cropId': item.crop!.id}),
              child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
                CircleAvatar(radius: 16, backgroundColor: colors.primaryContainer,
                  child: Icon(item.farm != null ? Icons.landscape_outlined : Icons.grass, size: 18, color: colors.primary)),
                const SizedBox(width: 9),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.farm?.name ?? text.cropTitle(item.crop!), style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                  Text(DateFormat.yMMMd(locale).format(item.time), style: Theme.of(context).textTheme.bodySmall),
                ])),
              ]))),
          ],
      ])));
    Widget quickActions(bool desktop) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(text.quickActions, style: headline),
      const SizedBox(height: 9),
      LayoutBuilder(builder: (context, box) {
        final cols = desktop ? 7 : box.maxWidth >= 345 ? 4 : 3;
        final width = (box.maxWidth - (cols - 1) * 8) / cols;
        return Wrap(spacing: 8, runSpacing: 10, children: [
          for (final (icon, label, route) in actions)
            SizedBox(width: width, child: InkWell(borderRadius: BorderRadius.circular(12),
              onTap: () => context.goNamed(route),
              child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Column(children: [
                Container(width: 48, height: 44, decoration: BoxDecoration(
                  color: colors.primaryContainer, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: colors.primary, size: 23)),
                const SizedBox(height: 6),
                Text(label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall),
              ])))),
        ]);
      }),
    ]);
    return FarmerScaffold(
      title: text.dashboard,
      selected: 0,
      body: farms.isLoading || crops.isLoading
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(builder: (context, constraints) {
              final desktop = constraints.maxWidth >= 760;
              return ListView(
                padding: EdgeInsets.symmetric(horizontal: desktop ? AppSpacing.xl : AppSpacing.md, vertical: AppSpacing.lg),
                children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(DateFormat.yMMMMd(locale).format(now), style: Theme.of(context).textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant)),
                      const SizedBox(height: 5),
                      Text(greeting, style: desktop ? Theme.of(context).textTheme.headlineMedium : Theme.of(context).textTheme.titleLarge,
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                      Text(text.dashboardIntro, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                    ])),
                    if (desktop) ...[
                      const SizedBox(width: 16),
                      FilledButton.icon(onPressed: () => context.goNamed(AppRoutes.farmNew),
                        icon: const Icon(Icons.add), label: Text(text.addFarm)),
                    ],
                  ]),
                  const SizedBox(height: 16),
                  if (farms.hasError || crops.hasError || irrigation.hasError || irrigation.recordsHasError)
                    Card(
                      color: colors.errorContainer,
                      child: ListTile(
                        leading: Icon(Icons.cloud_off_outlined, color: colors.onErrorContainer),
                        title: Text(text.errorUnknown, style: TextStyle(color: colors.onErrorContainer)),
                      ),
                    ),
                  if (due > 0) ...[
                    Card(
                      margin: EdgeInsets.zero,
                      color: colors.tertiaryContainer,
                      child: ListTile(
                        leading: const Icon(Icons.notifications_active_outlined),
                        title: Text('${text.irrigationDue}: ${number.format(due)}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.goNamed(AppRoutes.irrigation),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (desktop) ...[hero, const SizedBox(height: 16)],
                  DashboardTileGrid(
                    minTileWidth: desktop ? 125 : 79,
                    maxColumns: desktop ? 4 : 3,
                    stretchLast: false,
                    children: [
                      for (final (icon, label, value, route, tint) in desktop ? metrics : metrics.take(3))
                        DashboardMetricTile(icon: icon, label: label, value: value,
                          tint: tint, compact: !desktop, onTap: () => context.goNamed(route)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (desktop) ...[
                    // Independent desktop columns: actual chart, activity, weather.
                    LayoutBuilder(builder: (context, box) {
                      final weather = DashboardWeatherOverview(farms: farms.items);
                      if (box.maxWidth >= 1050) return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(flex: 5, child: waterChart(false)),
                        const SizedBox(width: 12),
                        Expanded(flex: 3, child: activity),
                        const SizedBox(width: 12),
                        Expanded(flex: 3, child: weather),
                      ]);
                      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(flex: 5, child: waterChart(false)),
                        const SizedBox(width: 12),
                        Expanded(flex: 4, child: Column(children: [activity, const SizedBox(height: 12), weather])),
                      ]);
                    }),
                    const SizedBox(height: 16),
                    WorkspaceSplit(breakpoint: 735, mainFlex: 3, supportFlex: 2,
                      main: upcomingPanel, support: aiPanel),
                    const SizedBox(height: 18),
                    quickActions(true),
                    const SizedBox(height: 16),
                    WorkspaceSplit(breakpoint: 735, main: cropChart, support: locationPanel),
                  ] else ...[
                    upcomingPanel,
                    const SizedBox(height: 12),
                    waterChart(true),
                    const SizedBox(height: 14),
                    quickActions(false),
                    const SizedBox(height: 14),
                    hero,
                    const SizedBox(height: 14),
                    aiPanel,
                    const SizedBox(height: 14),
                    DashboardWeatherOverview(farms: farms.items),
                    const SizedBox(height: 14),
                    cropChart,
                    const SizedBox(height: 14),
                    locationPanel,
                  ],
                  if (summary.totalFarms == 0 && !farms.hasError) ...[
                    const SizedBox(height: 12),
                    Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: const Icon(Icons.lightbulb_outline),
                        title: Text(text.startHere),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.goNamed(AppRoutes.farmNew),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(child: Text(text.activeCrops,
                        style: headline?.copyWith(fontWeight: FontWeight.w700))),
                      TextButton(
                        onPressed: () => context.goNamed(AppRoutes.crops),
                        child: Text(text.viewAll),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (activeCrops.isEmpty)
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            FarmPhoto(FarmPhotos.crop(CropType.other), width: 72, height: 72),
                            const SizedBox(width: 14),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(text.noCrops),
                                TextButton(
                                  onPressed: () => context.goNamed(AppRoutes.cropNew),
                                  child: Text(text.addCrop),
                                ),
                              ],
                            )),
                          ],
                        ),
                      ),
                    )
                  else if (desktop)
                    DashboardTileGrid(minTileWidth: 205, maxColumns: 3, children: [
                      for (final crop in activeCrops)
                        CropCard(crop: crop, farmName: farms.byId(crop.farmId)?.name ?? '', featured: true),
                    ])
                  else
                    for (final crop in activeCrops)
                      CropCard(crop: crop, farmName: farms.byId(crop.farmId)?.name ?? ''),
                  const SizedBox(height: 22),
                  if (!desktop) ...[
                    const SizedBox(height: 14),
                    activity,
                  ],
                  const SizedBox(height: 12),
                ],
              );
            }),
    );
  }
}

/// Responsive photographic welcome panel using only real account data.
class DashboardHero extends StatelessWidget {
  const DashboardHero({
    super.key, required this.title, required this.subtitle,
    required this.date, required this.onOpen,
  });
  final String title, subtitle, date;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ClipRRect(borderRadius: BorderRadius.circular(AppRadius.hero), child: Stack(children: [
      const Positioned.fill(child: FarmPhoto(FarmPhotos.landscape, radius: 0, alignment: Alignment(0, .25))),
      const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
        gradient: LinearGradient(begin: AlignmentDirectional.centerStart, end: AlignmentDirectional.centerEnd,
          stops: [0, .4, 1], colors: [Color(0xF2103D2B), Color(0xE0103D2B), Color(0x33103D2B)])))),
      Padding(padding: const EdgeInsets.all(22), child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(subtitle, style: const TextStyle(color: Color(0xFFF0F5EA))),
            const SizedBox(height: 14),
            FilledButton.icon(key: const ValueKey('dashboard-water-intelligence'),
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.forest),
              onPressed: onOpen, icon: const Icon(Icons.water_drop_outlined), label: Text(t.dashboardWeatherOpen)),
          ])))),
      ]));

  }
}

/// Local forecast; only a deliberate tap transmits rounded coordinates.
class DashboardWeatherOverview extends StatefulWidget {
  const DashboardWeatherOverview({super.key, required this.farms, this.service});
  final List<FarmModel> farms;
  final WeatherService? service;
  @override
  State<DashboardWeatherOverview> createState() => _DashboardWeatherOverviewState();
}
class _DashboardWeatherOverviewState extends State<DashboardWeatherOverview> {
  String? _selectedId;
  FarmForecast? _forecast;
  bool _loading = false, _failed = false;
  int _request = 0;
  FarmModel? _selected(List<FarmModel> farms) {
    for (final f in farms) { if (f.id == _selectedId) return f; }
    for (final f in farms) {
      if (FarmCoordinates.fromValues(f.latitude, f.longitude) != null) return f;
    }
    return farms.isEmpty ? null : farms.first;
  }
  void _reset() { _request++; _forecast = null; _loading = false; _failed = false; }
  @override
  void didUpdateWidget(covariant DashboardWeatherOverview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = _selected(oldWidget.farms), after = _selected(widget.farms);
    if (before?.id != after?.id || before?.latitude != after?.latitude ||
        before?.longitude != after?.longitude) _reset();
  }
  Future<void> _load(FarmCoordinates point) async {
    final request = ++_request;
    setState(() { _loading = true; _failed = false; _forecast = null; });
    try {
      final result = await (widget.service ?? OpenMeteoWeatherService()).fetch(point);
      if (mounted && request == _request) setState(() => _forecast = result);
    } catch (_) {
      if (mounted && request == _request) setState(() => _failed = true);
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final farm = _selected(widget.farms);
    final point = FarmCoordinates.fromValues(farm?.latitude, farm?.longitude);
    final day = _forecast == null || _forecast!.days.isEmpty ? null : _forecast!.days.first;
    return Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias, child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(
            color: const Color(0xFFDDEFFC), borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.cloud_outlined, color: Color(0xFF22698C), size: 26)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.dashboardWeatherTitle, style: theme.textTheme.titleLarge),
            Text(t.dashboardWeatherReady, style: theme.textTheme.bodySmall),
          ])),
        ]),
        if (farm != null) ...[
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(key: ValueKey(farm.id), value: farm.id, isExpanded: true,
            decoration: InputDecoration(labelText: t.dashboardWeatherFarm, prefixIcon: const Icon(Icons.location_on_outlined)),
            items: [for (final f in widget.farms) DropdownMenuItem(value: f.id,
              child: Text(f.name, overflow: TextOverflow.ellipsis))],
            onChanged: (id) => setState(() { _selectedId = id; _reset(); })),
        ],
        const SizedBox(height: 12),
        if (point == null) ...[
          Text(t.dashboardWeatherEmpty, style: TextStyle(color: colors.onSurfaceVariant)),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(onPressed: () => farm == null
            ? context.goNamed(AppRoutes.farmNew)
            : context.goNamed(AppRoutes.farmLocation, pathParameters: {'farmId': farm.id}),
            icon: const Icon(Icons.add_location_alt_outlined), label: Text(farm == null ? t.addFarm : t.locationSaveAction)),
        ] else ...[
          if (day != null) Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFFE3F3FA), borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.dashboardWeatherToday, style: const TextStyle(color: Color(0xFF24576D))),
              Text('${day.high.round()}° / ${day.low.round()}° C', style: const TextStyle(
                color: Color(0xFF143F57), fontSize: 29, fontWeight: FontWeight.bold)),
              Text('${t.weatherRainChanceLabel}: ${day.rainProbability.round()}% · ${day.rainMm.toStringAsFixed(1)} mm',
                style: const TextStyle(color: Color(0xFF24576D))),
              Text('${t.weatherWind}: ${day.windKmh.round()} km/h', style: const TextStyle(color: Color(0xFF24576D))),
              Text('${t.weatherUpdated}: ${DateFormat.yMMMd().add_jm().format(_forecast!.fetchedAt)}',
                style: const TextStyle(color: Color(0xFF24576D), fontSize: 12)),
            ]),
          ) else Text(t.weatherConsent, style: theme.textTheme.bodySmall),
          if (_failed) Text(t.weatherFailed, style: TextStyle(color: colors.error)),
          if (_loading) const LinearProgressIndicator(),
          const SizedBox(height: 8),
          OutlinedButton.icon(key: const ValueKey('dashboard-load-weather'),
            onPressed: _loading ? null : () => _load(point),
            icon: Icon(day == null ? Icons.cloud_download_outlined : Icons.refresh),
            label: Text(day == null ? t.loadForecast : t.retry)),
        ],
        TextButton.icon(onPressed: () => context.goNamed(AppRoutes.waterIntelligence,
          queryParameters: {if (farm != null) 'farmId': farm.id}),
          icon: const Icon(Icons.arrow_forward), label: Text(t.dashboardWeatherOpen)),
      ]),
    ));
  }
}

/// Clear shortcut to the actual AI advisor; no fabricated intelligence status.
class DashboardAiPanel extends StatelessWidget {
  const DashboardAiPanel({super.key, required this.title, required this.subtitle,
    required this.onTap});

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: theme.brightness == Brightness.light ? const Color(0xFFF0F4FC) : colors.surface,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('dashboard-gemini'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Container(
                  decoration: BoxDecoration(color: const Color(0xFFE9F0FF), borderRadius: BorderRadius.circular(13)),
                  padding: const EdgeInsets.all(9), child: const GeminiMark(size: 24),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
                Icon(Icons.arrow_outward, color: colors.primary, size: 19),
              ]),
              const SizedBox(height: 9),
              const GeminiBadge(),
              const SizedBox(height: 8),
              Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
              const SizedBox(height: 12),
              Row(children: [
                const FarmPhoto('assets/images/photos/other.jpg', width: 82, height: 65, radius: 12),
                const SizedBox(width: 12),
                Expanded(child: Text(AppLocalizations.of(context).askGemini,
                  style: theme.textTheme.labelLarge?.copyWith(color: colors.primary, fontWeight: FontWeight.w800))),
                Icon(Icons.chevron_right, color: colors.primary),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// Responsive wrap that grows with text size instead of forcing a fixed height.
class DashboardTileGrid extends StatelessWidget {
  const DashboardTileGrid({super.key, required this.children, required this.minTileWidth, this.stretchLast = false, this.maxColumns = 5});

  final List<Widget> children;
  final double minTileWidth;
  final bool stretchLast;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 12.0;
      final width = constraints.maxWidth;
      final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final minimum = minTileWidth * textScale.clamp(1.0, 1.6);
      final columns = ((width + gap) / (minimum + gap)).floor().clamp(1, maxColumns).toInt();
      final tileWidth = (width - (columns - 1) * gap) / columns;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var start = 0; start < children.length; start += columns)
            Padding(
              padding: EdgeInsets.only(bottom: start + columns < children.length ? gap : 0),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = start; i < children.length && i < start + columns; i++) ...[
                      if (i > start) const SizedBox(width: gap),
                      SizedBox(
                        width: stretchLast && i == children.length - 1 && i == start
                            ? width : tileWidth,
                        child: children[i],
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }
}

class DashboardMetricTile extends StatelessWidget {
  const DashboardMetricTile({
    super.key, required this.icon, required this.label,
    required this.value, required this.onTap, this.tint = AppTheme.deepGreen, this.compact = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final Color tint;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final ink = theme.brightness == Brightness.dark ? colors.primary : tint;
    final icon = Container(width: 40, height: 40, decoration: BoxDecoration(
      color: tint.withAlpha(22), borderRadius: BorderRadius.circular(12)),
      child: Icon(this.icon, size: 24, color: ink));
    final details = Column(
      crossAxisAlignment: compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min, children: [
        Text(value, textAlign: compact ? TextAlign.center : TextAlign.start,
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -.4)),
        Text(label, textAlign: compact ? TextAlign.center : TextAlign.start,
          style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant)),
      ]);
    return DecoratedBox(decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadius.card), boxShadow: AppShadows.card),
      child: Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: EdgeInsets.all(compact ? 9 : 13),
          child: compact ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            icon, const SizedBox(height: 7), details,
          ]) : Row(children: [icon, const SizedBox(width: 10), Expanded(child: details)])))));

  }
}

class _FarmMapCard extends StatelessWidget {
  const _FarmMapCard({required this.count, required this.onTap});
  final String count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(children: [
            const FarmPhoto(FarmPhotos.aerial, width: 92, height: 105, radius: 12),
            const SizedBox(width: 13),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(text.farmLocationManage, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(text.farmLocationDesc, style: theme.textTheme.bodySmall),
              const SizedBox(height: 7),
              Text('$count · ${text.fieldCount}', style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary)),
            ])),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right),
          ]),
        ),
      ),
    );
  }
}
