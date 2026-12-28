import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarai_saathi/core/di/service_locator.dart';
import 'package:zarai_saathi/core/localization/generated/app_localizations.dart';
import 'package:zarai_saathi/core/theme/app_theme.dart';
import 'package:zarai_saathi/models/advice_model.dart';
import 'package:zarai_saathi/models/user_model.dart';
import 'package:zarai_saathi/repositories/advisor_repository.dart';
import 'package:zarai_saathi/repositories/notification_repository.dart';
import 'package:zarai_saathi/services/conversation_activity.dart';
import 'package:zarai_saathi/views/shared/water_alerts_view.dart';
import 'package:zarai_saathi/widgets/common/conversation_notifications.dart';

const user = UserModel(uid: 'farmer', name: 'Farmer', email: 'farmer@example.test',
  phone: '', village: '', district: '', role: UserRole.farmer, status: AccountStatus.active);

class _Chats extends FirestoreAdvisorRepository {
  final events = StreamController<List<AdviceRequest>>.broadcast();
  @override
  Stream<List<AdviceRequest>> watchRequests(String field, String id) => events.stream;
}

class _Notifications implements NotificationRepository {
  final alerts = StreamController<List<WaterAlertItem>>.broadcast();
  final preferences = StreamController<Map<String, dynamic>>.broadcast();
  bool marked = false;
  bool enabled = false;
  @override
  Stream<List<WaterAlertItem>> watchWaterAlerts(String uid) => alerts.stream;
  @override
  Stream<Map<String, dynamic>> watchPreferences(String uid) => preferences.stream;
  @override
  Future<void> markWaterRead(String uid, String alertId) async {
    expect(uid, 'farmer'); expect(alertId, 'water');
    marked = true;
    alerts.add([const WaterAlertItem('water', {'type':'due', 'read':true})]);
  }
  @override
  Future<void> savePreferences(String uid, {required bool enabled, required bool email, required String language}) async {
    this.enabled = enabled;
    preferences.add({'enabled':enabled, 'email':email, 'language':language});
  }
}

AdviceRequest reply(DateTime stamp) => AdviceRequest(id: 'thread', farmerId:'farmer', farmerName:'Farmer',
  advisorId:'advisor', category: QuestionCategory.soil, question:'Review soil',
  updatedAt:stamp, status:RequestStatus.answered);

void main() {
  for (final width in [360.0, 1280.0]) {
    testWidgets('bell combines actual unread activity and water alerts at $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 1000);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      SharedPreferences.setMockInitialValues({});
      final state = ConversationReadState(await SharedPreferences.getInstance());
      final chats = _Chats();
      final notifications = _Notifications();
      locator.registerSingleton<AdvisorRepository>(chats);
      locator.registerSingleton<NotificationRepository>(notifications);
      locator.registerSingleton<ConversationReadState>(state);
      addTearDown(() async {
        await locator.reset();
        state.dispose();
        unawaited(chats.events.close());
        unawaited(notifications.alerts.close());
        unawaited(notifications.preferences.close());
      });
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(appBar: AppBar(actions: const [ConversationBell(profile: user)]),
          body: const SingleChildScrollView(child: Padding(padding: EdgeInsets.all(12),
            child: WaterAlertsPanel(profile:user))))));
      final now = DateTime(2026,12,28);
      chats.events.add([reply(now)]);
      notifications.alerts.add([const WaterAlertItem('water', {'type':'due', 'read':false})]);
      notifications.preferences.add({'enabled':false,'email':false});
      await tester.pumpAndSettle();
      String count() => (tester.widget<Badge>(find.byType(Badge)).label! as Text).data!;
      expect(count(), '2');
      final markAll = find.byKey(const ValueKey('mark-conversations-read'));
      await tester.ensureVisible(markAll); await tester.tap(markAll); await tester.pumpAndSettle();
      expect(count(), '1');
      expect(state.isUnread('farmer', ConversationActivity.forRequest(reply(now), false)!), isFalse);
      final strings = lookupAppLocalizations(const Locale('en'));
      final waterRead = find.byTooltip(strings.waterMarkRead);
      await tester.ensureVisible(waterRead); await tester.tap(waterRead); await tester.pumpAndSettle();
      expect(notifications.marked, isTrue);
      expect(count(), '0');
      chats.events.add([reply(now.add(const Duration(minutes: 1)))]);
      await tester.pumpAndSettle();
      expect(count(), '1');
      final toggle = find.widgetWithText(SwitchListTile, strings.waterAlertsEnable);
      await tester.ensureVisible(toggle); await tester.tap(toggle); await tester.pumpAndSettle();
      expect(notifications.enabled, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
