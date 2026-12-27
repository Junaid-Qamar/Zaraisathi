import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zarai_saathi/core/localization/generated/app_localizations.dart';
import 'package:zarai_saathi/core/theme/app_theme.dart';
import 'package:zarai_saathi/models/advice_model.dart';
import 'package:zarai_saathi/models/user_model.dart';
import 'package:zarai_saathi/repositories/content_repository.dart';
import 'package:zarai_saathi/repositories/user_repository.dart';
import 'package:zarai_saathi/services/connectivity_service.dart';
import 'package:zarai_saathi/services/synchronization/sync_service.dart';
import 'package:zarai_saathi/viewmodels/connectivity_viewmodel.dart';
import 'package:zarai_saathi/viewmodels/live_list.dart';
import 'package:zarai_saathi/viewmodels/sync_viewmodel.dart';
import 'package:zarai_saathi/views/admin/admin_home_view.dart';
import 'package:zarai_saathi/views/admin/admin_overview_view.dart';
import 'package:zarai_saathi/views/admin/admin_users_view.dart';
import 'package:zarai_saathi/views/admin/admin_widgets.dart';

const _admin = UserModel(uid: 'admin', name: 'Admin Person', email: 'admin@example.test',
  phone: '', village: 'Chak 10', district: 'Lahore', role: UserRole.admin, status: AccountStatus.active);
const _farmer = UserModel(uid: 'farmer', name: 'Ali Farmer', email: 'ali@example.test',
  phone: '03001234567', village: 'Chak 12', district: 'Sahiwal', role: UserRole.farmer, status: AccountStatus.active);
const _pending = UserModel(uid: 'pending', name: 'Sara Advisor', email: 'sara@example.test',
  phone: '03001234568', village: 'Chak 11', district: 'Multan', role: UserRole.advisor, status: AccountStatus.pending);
const _suspended = UserModel(uid: 'suspended', name: 'Imran Facilitator', email: 'imran@example.test',
  phone: '', village: 'Chak 13', district: 'Sahiwal', role: UserRole.facilitator, status: AccountStatus.suspended);

class _Users extends FirestoreUserRepository {
  final changes = StreamController<List<UserModel>>();
  List<UserModel> data = [_admin, _farmer, _pending, _suspended];
  String? changedUid;
  AccountStatus? changedStatus;
  @override
  Stream<List<UserModel>> watchUsers(String? field, String? value) => changes.stream;
  @override
  Future<void> setAccountStatus(UserModel user, AccountStatus status) async {
    changedUid = user.uid;
    changedStatus = status;
    data = [for (final u in data) if (u.uid == user.uid)
      UserModel(uid: u.uid, name: u.name, email: u.email, phone: u.phone,
        village: u.village, district: u.district, role: u.role, status: status)
      else u];
    changes.add(data);
  }
}

class _Content extends FirestoreContentRepository {
  bool failCrops = false;
  int countCalls = 0;
  @override
  Future<int> count(String collection) async {
    countCalls++;
    if (collection == 'crops' && failCrops) throw StateError('offline');
    return {'farms': 12, 'crops': 18, 'advisor_requests': 7}[collection]!;
  }
  @override
  Stream<List<ContentItem>> watch(String collection) => Stream.value([
    if (collection == 'announcements') const ContentItem(id: 'a', title: 'Irrigation advisory'),
    if (collection == 'villages') const ContentItem(id: 'v', title: 'Chak 21'),
    if (collection == 'guidance_categories') const ContentItem(id: 'g', title: 'Water management'),
    if (collection == 'activity_logs') ContentItem(id: 'l', title: 'Account active', detail: 'Sara Advisor', createdAt: DateTime(2026, 12, 27)),
  ]);
}

class _Online implements ConnectivityService {
  @override
  Stream<bool> get changes => const Stream.empty();
  @override
  Future<bool> isConnected() async => true;
}
class _Sync implements SyncService {
  @override
  Future<bool> waitForUpload() async => true;
}

Future<void> _mount(WidgetTester tester, Size size, Locale locale, _Users users,
    _Content content, {Widget? child}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final live = LiveList<UserModel>(users.watchUsers(null, null));
  final connection = ConnectivityViewModel(_Online());
  final sync = SyncViewModel(_Sync(), connection);
  addTearDown(() async { live.dispose(); sync.dispose(); connection.dispose(); await users.changes.close(); });
  await tester.pumpWidget(MultiProvider(providers: [
    ChangeNotifierProvider.value(value: live),
    ChangeNotifierProvider.value(value: connection),
    ChangeNotifierProvider.value(value: sync),
  ], child: MaterialApp(locale: locale, theme: AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child ?? AdminWorkspace(profile: _admin, users: users, content: content),
  )));
  users.changes.add(users.data);
  await tester.pumpAndSettle();
}

void main() {
  for (final (size, locale) in [
    (const Size(320, 740), const Locale('en')),
    (const Size(1440, 1000), const Locale('en')),
    (const Size(1920, 1000), const Locale('ur')),
  ]) {
    testWidgets('admin overview and filtered queue at ${size.width} ${locale.languageCode}', (tester) async {
      final users = _Users();
      final content = _Content();
      await _mount(tester, size, locale, users, content);
      final metric = find.byKey(const ValueKey('admin-accounts-pending'));
      final overviewScroll = find.descendant(of: find.byType(AdminOverview), matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(metric, 180, scrollable: overviewScroll);
      await tester.pumpAndSettle();
      expect(tester.widget<AdminMetric>(metric).value, 1);
      expect(tester.takeException(), isNull);
      await tester.tap(metric);
      await tester.pumpAndSettle();
      expect(find.byType(AdminUsersPanel), findsOneWidget);
      expect(tester.widget<ChoiceChip>(find.byKey(const ValueKey('admin-filter-pending'))).selected, isTrue);
      final directoryScroll = find.descendant(of: find.byType(AdminUsersPanel), matching: find.byType(Scrollable)).first;
      // The filtered directory contains the real pending account, not a demo row.
      final sara = find.text('Sara Advisor');
      await tester.scrollUntilVisible(sara, 180, scrollable: directoryScroll);
      await tester.pumpAndSettle();
      expect(sara, findsOneWidget);
      expect(find.text('Ali Farmer'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('record counts fail independently and refresh without inventing data', (tester) async {
    final users = _Users();
    final content = _Content()..failCrops = true;
    await _mount(tester, const Size(1600, 1200), const Locale('en'), users, content);
    final metric = find.byKey(const ValueKey('admin-records-crops'));
    final scroll = find.descendant(of: find.byType(AdminOverview), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(metric, 180, scrollable: scroll);
    await tester.pumpAndSettle();
    expect(tester.widget<AdminMetric>(metric).error, isTrue);
    expect(tester.widget<AdminMetric>(find.byKey(const ValueKey('admin-records-farms'))).value, 12);
    expect(content.countCalls, 3);
    content.failCrops = false;
    final refresh = find.byKey(const ValueKey('admin-refresh-counts'));
    await tester.scrollUntilVisible(refresh, -250, scrollable: scroll);
    await tester.pumpAndSettle();
    await tester.tap(refresh);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(metric, 200, scrollable: scroll);
    await tester.pumpAndSettle();
    expect(tester.widget<AdminMetric>(metric).error, isFalse);
    expect(tester.widget<AdminMetric>(metric).value, 18);
    expect(content.countCalls, 6);
  });

  testWidgets('approval uses existing repository and activity and content navigation work', (tester) async {
    final users = _Users();
    final content = _Content();
    await _mount(tester, const Size(1440, 1000), const Locale('en'), users, content);
    final text = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.byKey(const ValueKey('admin-nav-1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('admin-user-search')), 'multan');
    await tester.pumpAndSettle();
    expect(find.text('Sara Advisor'), findsOneWidget);
    expect(find.text('Ali Farmer'), findsNothing);
    await tester.tap(find.byTooltip(text.adminUserActions));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.activate));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, text.activate));
    await tester.pumpAndSettle();
    expect(users.changedUid, 'pending');
    expect(users.changedStatus, AccountStatus.active);
    expect(find.byWidgetPredicate((w) => w is AdminStatusBadge && w.status == AccountStatus.active), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('admin-nav-2')));
    await tester.pumpAndSettle();
    expect(find.text('Irrigation advisory'), findsOneWidget);
    await tester.tap(find.text(text.villages));
    await tester.pumpAndSettle();
    expect(find.text('Chak 21'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('admin-nav-3')));
    await tester.pumpAndSettle();
    expect(find.text('Account active'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
