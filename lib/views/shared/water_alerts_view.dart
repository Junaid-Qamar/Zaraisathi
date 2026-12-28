import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/routes/app_routes.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../models/user_model.dart';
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
    return advisor ? FormPage(title: t.chatNotifications, maxWidth: 760, children: [panel]) :
      FarmerScaffold(title: t.chatNotifications, selected: null,
        body: ListView(padding: const EdgeInsets.all(18), children: [panel]));
  }
}

class WaterAlertsPanel extends StatefulWidget {
  const WaterAlertsPanel({super.key, required this.profile});
  final UserModel profile;
  @override
  State<WaterAlertsPanel> createState() => _WaterAlertsPanelState();
}
class _WaterAlertsPanelState extends State<WaterAlertsPanel> {
  late final _settings = FirebaseFirestore.instance.collection('water_preferences').doc(widget.profile.uid);
  late final _preferences = _settings.snapshots();
  late final _items = FirebaseFirestore.instance.collection('users').doc(widget.profile.uid)
    .collection('water_alerts').orderBy('createdAt', descending: true).limit(50).snapshots();
  bool _saving = false;

  Future<void> _save(bool enabled, bool email, String language) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.runTransaction<void>((tx) async {
        tx.set(_settings, {'enabled': enabled, 'email': email, 'language': language,
          'updatedAt': FieldValue.serverTimestamp()});
      }, timeout: const Duration(seconds: 20));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).writePermissionDenied)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _read(DocumentReference<Map<String, dynamic>> ref) async {
    try {
      await FirebaseFirestore.instance.runTransaction<void>((tx) async {
        final doc = await tx.get(ref);
        if (doc.exists) tx.update(ref, {'read': true});
      }, timeout: const Duration(seconds: 20));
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
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ConversationActivityPanel(key: ValueKey(widget.profile.uid), profile: widget.profile),
      const SizedBox(height: 22),
      Text(t.waterAlerts, style: theme.textTheme.titleLarge),
      const SizedBox(height: 10),
      Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t.waterAlertPreferences, style: theme.textTheme.titleLarge),
          if (farmer) Padding(padding: const EdgeInsets.only(top: 8), child: Text(t.waterAlertsIntro)),
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(stream: _preferences,
            builder: (context, snap) {
              if (snap.hasError) return Text(t.writePermissionDenied);
              if (!snap.hasData) return const LinearProgressIndicator();
              final data = snap.data!.data() ?? {};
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
        ]))),
      const SizedBox(height: 20),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: _items, builder: (context, snap) {
        if (snap.hasError) return Text(t.errorUnknown);
        if (!snap.hasData) return const LinearProgressIndicator();
        final alerts = snap.data!.docs.where((doc) => !['reply','question'].contains(doc.data()['type'])).toList();
        if (alerts.isEmpty) return Text(t.waterAlertEmpty);
        return Column(children: [for (final doc in alerts)
          Card(child: ListTile(
            leading: Icon(doc.data()['read'] == true ? Icons.notifications_outlined : Icons.notifications_active,
              color: theme.colorScheme.primary),
            title: Text(label(doc.data()['type'] as String?)),
            subtitle: Text([
              if ((doc.data()['farmName'] as String? ?? '').isNotEmpty) doc.data()['farmName'] as String,
              if (doc.data()['createdAt'] is Timestamp)
                DateFormat.yMMMd(locale.toLanguageTag()).add_jm().format((doc.data()['createdAt'] as Timestamp).toDate().toLocal()),
              if (doc.data()['type'] == 'rain') t.waterRainReview,
              if (doc.data()['type'] == 'due' || doc.data()['type'] == 'review') t.waterDryReview,
              ...forecastDetails(doc.data()),
            ].join('\n')),
            onTap: () {
              if (doc.data()['read'] != true) _read(doc.reference);
              final data = doc.data();
              final request = data['requestId'];
              if (request is String && request.isNotEmpty && ['reply','question'].contains(data['type'])) {
                context.goNamed(farmer ? AppRoutes.farmerRequest : AppRoutes.advisorRequest,
                  pathParameters: {'requestId': request});
              } else if (farmer && data['type'] == 'turn') {
                context.goNamed(AppRoutes.villageWater);
              } else if (farmer && data['farmId'] is String) {
                context.goNamed(AppRoutes.waterIntelligence, queryParameters: {'farmId': data['farmId'] as String});
              }
            },
            trailing: doc.data()['read'] == true ? null : IconButton(
              tooltip: t.waterMarkRead, icon: const Icon(Icons.done_all), onPressed: () => _read(doc.reference)),
          )),
        ]);
      }),
    ]);
  }
}
