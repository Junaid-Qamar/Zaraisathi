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
    final colors = Theme.of(context).colorScheme;
    final headline = Theme.of(context).textTheme.titleLarge;

    final upcoming =
        irrigation.upcoming.where((s) => crops.byId(s.cropId) != null);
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
                  _Hero(name.isEmpty ? text.welcomeUser : '${text.welcomeUser}, $name', text.tagline),
                  const SizedBox(height: 20),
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
                  DashboardTileGrid(
                    minTileWidth: 142,
                    children: [
                      for (final (icon, label, value, route) in metrics)
                        DashboardMetricTile(
                          icon: icon, label: label, value: value,
                          onTap: () => context.goNamed(route),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Card(
                    margin: EdgeInsets.zero,
                    color: colors.primary,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      textColor: colors.onPrimary,
                      iconColor: colors.onPrimary,
                      leading: const Icon(Icons.auto_awesome, size: 32),
                      title: Text(text.aiAdvisor, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(text.aiIntro),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.goNamed(AppRoutes.ai),
                    ),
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
                  const SizedBox(height: 20),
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
                                  Icon(icon, size: 27, color: colors.primary),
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
                                leading: CircleAvatar(
                                  backgroundColor: colors.primaryContainer,
                                  foregroundColor: colors.onPrimaryContainer,
                                  child: Icon(item.farm != null ? Icons.agriculture : Icons.grass),
                                ),
                                title: Text(item.farm?.name ?? text.cropTitle(item.crop!)),
                                subtitle: Text(DateFormat.yMMMd(locale).format(item.time)),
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

/// Village picture with the greeting on top.
class _Hero extends StatelessWidget {
  const _Hero(this.title, this.subtitle);

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white);
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 204,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/images/village.png', fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF1B5E20))),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x18000000), Color(0xE61B3D20)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: white.copyWith(
                          fontSize: 25, fontWeight: FontWeight.w700)),
                  Text(subtitle, style: white),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Responsive wrap that grows with text size instead of forcing a fixed height.
class DashboardTileGrid extends StatelessWidget {
  const DashboardTileGrid({super.key, required this.children, required this.minTileWidth});

  final List<Widget> children;
  final double minTileWidth;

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
          for (final child in children) SizedBox(width: tileWidth, child: child),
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
