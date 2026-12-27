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
import '../../models/crop_model.dart';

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
        .where((s) => crops.byId(s.cropId) != null);
    // In-app reminder: anything planned for today or earlier.
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final due = upcoming.where((s) => s.date.isBefore(tomorrow)).length;
    final monthWater = WaterAnalytics.inRange(irrigation.records,
            now.subtract(const Duration(days: 30)), now)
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
    ];
    final metrics = <(IconData, String, String, String)>[
      (Icons.agriculture_outlined, text.totalFarms, number.format(summary.totalFarms), AppRoutes.farms),
      (Icons.square_foot, text.cultivatedArea, '${area.format(summary.cultivatedAcres)} ${text.unitAcre}', AppRoutes.farms),
      (Icons.grass, text.activeCrops, number.format(summary.activeCrops), AppRoutes.crops),
      (Icons.event_outlined, text.upcoming,
        irrigation.isLoading || irrigation.hasError || upcoming.isEmpty
            ? '—' : DateFormat.yMMMd(locale).format(upcoming.first.date),
        AppRoutes.irrigation),
      (Icons.water_drop_outlined, text.water30Days,
        irrigation.recordsLoading || irrigation.recordsHasError
            ? '—' : '${number.format(monthWater.round())} ${text.litres}',
        AppRoutes.water),
    ];

    return FarmerScaffold(
      title: text.dashboard,
      selected: 0,
      body: farms.isLoading || crops.isLoading
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(builder: (context, constraints) {
              final desktop = constraints.maxWidth >= 700;
              return ListView(
                padding: EdgeInsets.symmetric(horizontal: desktop ? 28 : 16, vertical: 20),
                children: [
                  DashboardHero(
                    title: name.isEmpty ? text.welcomeUser : '${text.welcomeUser}, $name',
                    subtitle: text.tagline,
                    date: DateFormat.yMMMMd(locale).format(now),
                  ),
                  const SizedBox(height: 22),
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
                  Text(text.farmOverview, style: headline?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  DashboardTileGrid(
                    minTileWidth: 142,
                    stretchLast: true,
                    children: [
                      for (final (icon, label, value, route) in metrics)
                        DashboardMetricTile(
                          icon: icon, label: label, value: value,
                          onTap: () => context.goNamed(route),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DashboardAiPanel(
                    title: text.aiAdvisor,
                    subtitle: text.aiIntro,
                    onTap: () => context.goNamed(AppRoutes.ai),
                  ),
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
                  const SizedBox(height: 22),
                  Text(text.quickActions, style: headline?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  DashboardTileGrid(
                    minTileWidth: 142,
                    children: [
                      for (final (icon, label, route) in actions)
                        Card(
                          margin: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => context.goNamed(route),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 17),
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: colors.primaryContainer,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(icon, size: 24, color: colors.onPrimaryContainer),
                                  ),
                                  const SizedBox(height: 9),
                                  Text(label, textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.labelLarge),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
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
                  else
                    for (final crop in activeCrops)
                      CropCard(crop: crop, farmName: farms.byId(crop.farmId)?.name ?? ''),
                  const SizedBox(height: 22),
                  Text(text.recentActivity, style: headline?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Card(
                    margin: EdgeInsets.zero,
                    child: summary.recent.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                Icon(Icons.history, size: 28, color: colors.outline),
                                const SizedBox(height: 8),
                                Text(text.noActivity, textAlign: TextAlign.center),
                              ],
                            ),
                          )
                        : Column(children: [
                            for (final item in summary.recent)
                              ListTile(
                                leading: FarmPhoto(
                                  item.crop == null ? FarmPhotos.landscape : FarmPhotos.crop(item.crop!.type),
                                  width: 48, height: 48, radius: 10,
                                ),
                                title: Text(item.farm?.name ?? text.cropTitle(item.crop!)),
                                subtitle: Text(DateFormat.yMMMd(locale).format(item.time)),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => item.farm != null
                                    ? context.goNamed(AppRoutes.farmDetail, pathParameters: {'farmId': item.farm!.id})
                                    : context.goNamed(AppRoutes.cropDetail, pathParameters: {'cropId': item.crop!.id}),
                              ),
                          ]),
                  ),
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
    super.key,
    required this.title,
    required this.subtitle,
    required this.date,
  });

  final String title;
  final String subtitle;
  final String date;

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white);
    final scale = (MediaQuery.textScalerOf(context).scale(14) / 14)
        .clamp(1.0, 1.8);
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 680;
      return ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: (wide ? 250.0 : 222.0) + (scale - 1) * 95,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const FarmPhoto(FarmPhotos.landscape, radius: 0),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.05, 0.45, 1],
                    colors: [Color(0x40081C13), Color(0x60081C13), Color(0xEF081C13)],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(wide ? 26 : 18),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xB0113625),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Text(date, style: white.copyWith(fontSize: 13)),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: white.copyWith(fontSize: wide ? 32 : 25, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 5),
                        Text(subtitle, style: white.copyWith(fontSize: 14),
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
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
      color: colors.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.auto_awesome, color: colors.onPrimaryContainer),
                  const SizedBox(height: 8),
                  Text(title, style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700, color: colors.onPrimaryContainer)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onPrimaryContainer)),
                ],
              )),
              const SizedBox(width: 12),
              const FarmPhoto('assets/images/photos/other.jpg',
                  width: 80, height: 94, radius: 14),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: colors.onPrimaryContainer),
            ],
          ),
        ),
      ),
    );
  }
}

/// Responsive wrap that grows with text size instead of forcing a fixed height.
class DashboardTileGrid extends StatelessWidget {
  const DashboardTileGrid({super.key, required this.children, required this.minTileWidth, this.stretchLast = false});

  final List<Widget> children;
  final double minTileWidth;
  final bool stretchLast;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 12.0;
      final width = constraints.maxWidth;
      final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final minimum = minTileWidth * textScale.clamp(1.0, 1.6);
      final columns = ((width + gap) / (minimum + gap)).floor().clamp(1, 5).toInt();
      final tileWidth = (width - (columns - 1) * gap) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (var i = 0; i < children.length; i++)
            SizedBox(
              width: stretchLast && i == children.length - 1 &&
                  children.length % columns == 1 ? width : tileWidth,
              child: children[i],
            ),
        ],
      );
    });
  }
}

class DashboardMetricTile extends StatelessWidget {
  const DashboardMetricTile({
    super.key, required this.icon, required this.label,
    required this.value, required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 21, color: colors.onPrimaryContainer),
                ),
                const Spacer(),
                Icon(Icons.chevron_right, color: colors.outline, size: 18),
              ]),
              const SizedBox(height: 12),
              Text(value, style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              )),
              const SizedBox(height: 4),
              Text(label, style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              )),
            ],
          ),
        ),
      ),
    );
  }
}
