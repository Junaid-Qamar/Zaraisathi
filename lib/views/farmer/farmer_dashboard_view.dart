import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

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

    final actions = <(IconData, String, String)>[
      (Icons.add_location_alt, text.addFarm, AppRoutes.farmNew),
      (Icons.grass, text.addCrop, AppRoutes.cropNew),
      (Icons.event, text.scheduleIrrigation, AppRoutes.scheduleNew),
      (Icons.water_drop, text.recordWater, AppRoutes.recordNew),
      (Icons.support_agent, text.askAdvisor, AppRoutes.askAdvisor),
      (Icons.menu_book, text.guidance, AppRoutes.guidance),
    ];

    return FarmerScaffold(
      title: text.dashboard,
      selected: 0,
      body: farms.isLoading || crops.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _Hero('${text.welcomeUser}, $name', text.tagline),
                const SizedBox(height: 12),
                if (farms.hasError || crops.hasError) Text(text.errorUnknown),
                if (due > 0)
                  Card(
                    color: colors.tertiaryContainer,
                    child: ListTile(
                      leading: const Icon(Icons.notifications_active),
                      title: Text('${text.irrigationDue}: $due'),
                      onTap: () => context.goNamed(AppRoutes.irrigation),
                    ),
                  ),
                Card(
                  color: colors.primary,
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    textColor: colors.onPrimary,
                    iconColor: colors.onPrimary,
                    leading: const Icon(Icons.auto_awesome, size: 36),
                    title: Text(text.aiAdvisor),
                    subtitle: Text(text.aiIntro),
                    onTap: () => context.goNamed(AppRoutes.ai),
                  ),
                ),
                const SizedBox(height: 8),
                if (summary.totalFarms == 0)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.lightbulb),
                      title: Text(text.startHere),
                      onTap: () => context.goNamed(AppRoutes.farmNew),
                    ),
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Stat(Icons.agriculture, text.totalFarms,
                        '${summary.totalFarms}'),
                    _Stat(Icons.square_foot, text.cultivatedArea,
                        '${summary.cultivatedAcres.toStringAsFixed(1)} ${text.unitAcre}'),
                    _Stat(Icons.grass, text.activeCrops,
                        '${summary.activeCrops}'),
                    _Stat(
                        Icons.event,
                        text.upcoming,
                        upcoming.isEmpty
                            ? '-'
                            : formatDate(upcoming.first.date)),
                    _Stat(Icons.water_drop, text.water30Days,
                        '${monthWater.round()} ${text.litres}'),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (icon, label, route) in actions)
                      SizedBox(
                        width: 110,
                        height: 104,
                        child: Card(
                          margin: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => context.goNamed(route),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(icon, size: 30, color: colors.primary),
                                const SizedBox(height: 8),
                                Text(label,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(text.recentActivity, style: headline),
                if (summary.recent.isEmpty) Text(text.noActivity),
                for (final item in summary.recent)
                  ListTile(
                    leading: Icon(
                        item.farm != null ? Icons.agriculture : Icons.grass),
                    title: Text(item.farm?.name ?? text.cropTitle(item.crop!)),
                    subtitle: Text(formatDate(item.time)),
                  ),
              ],
            ),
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
        height: 180,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/images/village.png', fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black87],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: white.copyWith(
                          fontSize: 22, fontWeight: FontWeight.bold)),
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

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 168,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(height: 6),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(value, style: theme.textTheme.titleLarge),
            ],
          ),
        ),
      ),
    );
  }
}
