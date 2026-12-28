import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/routes/app_routes.dart';
import '../../core/di/service_locator.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../models/user_model.dart';
import '../../repositories/notification_repository.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../models/crop_model.dart';
import '../../core/utils/farm_labels.dart';
import '../../viewmodels/acting_farmer.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/forms/form_page.dart';
import '../../widgets/common/conversation_notifications.dart';
import '../../widgets/navigation/farmer_scaffold.dart';

class WaterAlertsView extends StatelessWidget {
  const WaterAlertsView({super.key, this.advisor = false});
  final bool advisor;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final auth = context.watch<AuthViewModel>();
    final acting = context.watch<ActingFarmer>().farmer;
    final profile = auth.profile;
    // A facilitator cannot consent to external communication on behalf of
    // another person, nor read their private notification inbox.
    final panel = profile == null || acting != null ? Text(t.writePermissionDenied) :
      WaterAlertsPanel(key: ValueKey(profile.uid), profile: profile);
    return advisor ? FormPage(title: t.chatNotifications, maxWidth: 1150, alignTop: true, children: [panel]) :
      FarmerScaffold(title: t.chatNotifications, selected: null,
        body: ListView(padding: const EdgeInsets.all(18), children: [panel]));
  }
}

class WaterAlertsPanel extends StatefulWidget {
  const WaterAlertsPanel({super.key, required this.profile, this.repository});
  final UserModel profile;
  final NotificationRepository? repository;
  @override
  State<WaterAlertsPanel> createState() => _WaterAlertsPanelState();
}
class _WaterAlertsPanelState extends State<WaterAlertsPanel> {
  late final NotificationRepository _repository = widget.repository ?? locator<NotificationRepository>();
  late final _preferences = _repository.watchPreferences(widget.profile.uid);
  late final _items = _repository.watchWaterAlerts(widget.profile.uid);
  bool _saving = false;

  Future<void> _save(bool enabled, bool email, String language) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _repository.savePreferences(widget.profile.uid, enabled: enabled, email: email, language: language);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).writePermissionDenied)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _read(String alertId) async {
    try {
      await _repository.markWaterRead(widget.profile.uid, alertId);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).errorUnknown)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final farmer = widget.profile.role == UserRole.farmer;
    final number = NumberFormat.decimalPattern(locale.toLanguageTag());
    List<String> forecastDetails(Map<String, dynamic> data) {
      final rain = data['forecastRainMm'];
      final estimates = data['estimates'];
      final rows = estimates is List ? estimates.whereType<Map>().where((row) {
        final value = row['litres'];
        return value is num && value.isFinite && value >= 0;
      }).take(3).toList() : <Map>[];
      return [
        if (rain is num && rain.isFinite) '${t.weatherRain} (3 days): ${rain.toStringAsFixed(1)} mm',
        for (final row in rows)
          '${t.cropName(CropType.values.asNameMap()[row['cropType']] ?? CropType.other)} — '
            '${t.waterNetDemand}: ${number.format((row['litres'] as num).round())} ${t.litres}',
      ];
    }
    String label(String? type) => switch(type) {
      'rain' => t.waterAlertRain, 'due' => t.waterAlertDue, 'review' => t.waterAlertReview,
      'reply' => t.waterAlertAdvisor, 'question' => t.waterAlertQuestion,
      'turn' => t.waterAlertTurn, _ => t.waterAlerts,
    };
    return WorkspaceSplit(
      main: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ConversationActivityPanel(key: ValueKey(widget.profile.uid), profile: widget.profile),
      const SizedBox(height: 22),
      WorkspaceSection(icon: Icons.water_drop_outlined, title: t.waterAlerts, child:
      StreamBuilder<List<WaterAlertItem>>(stream: _items, builder: (context, snap) {
        if (snap.hasError) return Text(t.errorUnknown);
        if (!snap.hasData) return const LinearProgressIndicator();
        final alerts = snap.data!;
        if (alerts.isEmpty) return Text(t.waterAlertEmpty);
        return Column(children: [for (final doc in alerts)
          Card(color: doc.read ? theme.colorScheme.surface : theme.colorScheme.primaryContainer, child: ListTile(
            leading: Icon(doc.read ? Icons.notifications_outlined : Icons.notifications_active, color: theme.colorScheme.primary),
            title: Text(label(doc.type)),
            subtitle: Text([
              if (doc.data['farmName'] is String) doc.data['farmName'] as String,
              if (doc.createdAt != null) DateFormat.yMMMd(locale.toLanguageTag()).add_jm().format(doc.createdAt!.toLocal()),
              if (doc.type == 'rain') t.waterRainReview,
              if (doc.type == 'due' || doc.type == 'review') t.waterDryReview,
              ...forecastDetails(doc.data),
            ].join('\n')),
            onTap: () {
              if (!doc.read) _read(doc.id);
              if (farmer && doc.type == 'turn') {
                context.goNamed(AppRoutes.villageWater);
              } else if (farmer && doc.data['farmId'] is String) {
                context.goNamed(AppRoutes.waterIntelligence, queryParameters: {'farmId': doc.data['farmId'] as String});
              }
            },
            trailing: doc.read ? null : IconButton(tooltip: t.waterMarkRead, icon: const Icon(Icons.done_all), onPressed: () => _read(doc.id)),
          )),
        ]);
      })),
      ]),
      support: WorkspaceSection(icon: Icons.tune_outlined, title: t.waterAlertPreferences,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (farmer) Padding(padding: const EdgeInsets.only(top: 8), child: Text(t.waterAlertsIntro)),
          StreamBuilder<Map<String, dynamic>>(stream: _preferences,
            builder: (context, snap) {
              if (snap.hasError) return Text(t.writePermissionDenied);
              if (!snap.hasData) return const LinearProgressIndicator();
              final data = snap.data!;
              final enabled = data['enabled'] == true;
              final email = data['email'] == true;
              return Column(children: [
                if (farmer) SwitchListTile(contentPadding: EdgeInsets.zero,
                  title: Text(t.waterAlertsEnable), value: enabled,
                  onChanged: _saving ? null : (value) => _save(value, email, locale.languageCode)),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(t.waterEmailEnable),
                  subtitle: Text(widget.profile.email), value: email,
                  onChanged: _saving || widget.profile.email.isEmpty ? null :
                    (value) => _save(farmer && enabled, value, locale.languageCode)),
                if (_saving) const LinearProgressIndicator(),
              ]);
            }),
          Text(t.waterEmailNote, style: theme.textTheme.bodySmall),
        ])),
    );
  }
}
