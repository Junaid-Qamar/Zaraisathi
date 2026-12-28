import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zarai_saathi/core/localization/generated/app_localizations.dart';
import 'package:zarai_saathi/core/theme/app_theme.dart';
import 'package:zarai_saathi/models/advice_model.dart';
import 'package:zarai_saathi/models/user_model.dart';
import 'package:zarai_saathi/repositories/advisor_repository.dart';
import 'package:zarai_saathi/repositories/content_repository.dart';
import 'package:zarai_saathi/repositories/user_repository.dart';
import 'package:zarai_saathi/services/connectivity_service.dart';
import 'package:zarai_saathi/services/synchronization/sync_service.dart';
import 'package:zarai_saathi/viewmodels/connectivity_viewmodel.dart';
import 'package:zarai_saathi/viewmodels/live_list.dart';
import 'package:zarai_saathi/viewmodels/sync_viewmodel.dart';
import 'package:zarai_saathi/views/advisor/advisor_home_view.dart';
import 'package:zarai_saathi/views/farmer/ask_advisor_view.dart';
import 'package:zarai_saathi/views/shared/content_list.dart';
import 'package:zarai_saathi/views/shared/request_view.dart';

const _farmer = UserModel(uid: 'farmer', name: 'Ali Farmer', email: 'ali@example.test',
  phone: '', village: 'Chak 12', district: 'Sahiwal',
  role: UserRole.farmer, status: AccountStatus.active);
const _advisor = UserModel(uid: 'advisor', name: 'Sara Advisor', email: 'sara@example.test',
  phone: '', village: 'Chak 11', district: 'Multan',
  role: UserRole.advisor, status: AccountStatus.active);
const _entry = AdvisorEntry('advisor', 'Sara Advisor', 'Multan');
const _pending = AdviceRequest(id: 'pending', farmerId: 'farmer', farmerName: 'Ali Farmer',
  advisorId: 'advisor', category: QuestionCategory.irrigation, question: 'When should I irrigate?');
const _answered = AdviceRequest(id: 'answered', farmerId: 'farmer', farmerName: 'Ali Farmer',
  advisorId: 'advisor', category: QuestionCategory.soil, question: 'What about my soil?',
  status: RequestStatus.answered);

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

class _Users extends FirestoreUserRepository {
  final profiles = StreamController<UserModel?>.broadcast();
  String? chosen;
  @override
  Stream<UserModel?> watchProfile(String uid) => profiles.stream;
  @override
  Future<void> setAdvisor(String farmerId, String advisorId) async {
    chosen = advisorId;
    profiles.add(UserModel(uid: _farmer.uid, name: _farmer.name, email: _farmer.email,
      phone: _farmer.phone, village: _farmer.village, district: _farmer.district,
      role: _farmer.role, status: _farmer.status, advisorId: advisorId));
  }
}

class _Advisors extends FirestoreAdvisorRepository {
  final questions = StreamController<List<AdviceRequest>>.broadcast();
  bool fail = true;
  AdviceRequest? sent;
  String? reply;
  bool fromAdvisor = true;
  final responses = StreamController<List<AdviceResponse>>.broadcast();
  @override
  Stream<List<AdviceResponse>> watchResponses(String requestId, String field, String id) => responses.stream;
  @override
  Future<void> respond(AdviceRequest request, String message) async {
    if (fail) throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    reply = message; responses.add([AdviceResponse(message: message, fromAdvisor: fromAdvisor)]);
  }
  @override
  Stream<List<AdvisorEntry>> watchDirectory() => Stream.value([_entry]);
  @override
  Stream<List<AdviceRequest>> watchRequests(String field, String id) => questions.stream;
  @override
  Future<void> ask(AdviceRequest request) async {
    if (fail) throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    sent = request;
    questions.add([AdviceRequest(id: 'new', farmerId: request.farmerId,
      farmerName: request.farmerName, advisorId: request.advisorId,
      category: request.category, question: request.question)]);
  }
}

class _Content extends FirestoreContentRepository {
  bool reject = false;
  final changes = StreamController<List<ContentItem>>.broadcast();
  List<ContentItem> items = const [
    ContentItem(id: 'other', title: 'Admin announcement', createdBy: 'admin'),
  ];
  @override
  Stream<List<ContentItem>> watch(String collection) => changes.stream;
  @override
  Future<void> add(String collection, {required String title, String detail = '', String tag = ''}) async {
    if (reject) throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    items = [...items, ContentItem(id: 'new', title: title, detail: detail, tag: tag, createdBy: 'advisor')];
    changes.add(items);
  }
  @override
  Future<void> delete(String collection, String id) async {
    items = items.where((item) => item.id != id).toList();
    changes.add(items);
  }
}

MaterialApp _app(Widget child, [Locale locale = const Locale('en')]) => MaterialApp(
  theme: AppTheme.light, locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: child,
);
void _size(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('farmer selects approved advisor, retains a rejected draft, then sends', (tester) async {
    _size(tester, const Size(1280, 1100));
    final users = _Users();
    final repository = _Advisors();
    final directory = LiveList<AdvisorEntry>(repository.watchDirectory());
    final requests = LiveList<AdviceRequest>(repository.watchRequests('farmerId', _farmer.uid));
    final connection = ConnectivityViewModel(_Online());
    addTearDown(() {
      directory.dispose(); requests.dispose(); connection.dispose();
      unawaited(users.profiles.close()); unawaited(repository.questions.close()); unawaited(repository.responses.close());
    });
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider.value(value: directory),
      ChangeNotifierProvider.value(value: requests),
      ChangeNotifierProvider.value(value: connection),
    ], child: _app(Scaffold(body: AdvisorQuestionPanel(farmerId: _farmer.uid,
      users: users, repository: repository, onOpenRequest: (_) {})))));
    users.profiles.add(_farmer);
    repository.questions.add([]);
    await tester.pumpAndSettle();
    final send = find.byKey(const ValueKey('send-advisor-question'));
    expect(tester.widget<FilledButton>(send).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('advisor-directory-select')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sara Advisor · Multan').last);
    await tester.pumpAndSettle();
    expect(users.chosen, 'advisor');
    final input = find.byKey(const ValueKey('advisor-question-input'));
    await tester.enterText(input, 'When should I irrigate my wheat?');
    await tester.tap(find.byKey(const ValueKey('advisor-category-soil')));
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text(lookupAppLocalizations(const Locale('en')).writePermissionDenied), findsOneWidget);
    expect(tester.widget<TextFormField>(input).controller!.text, 'When should I irrigate my wheat?');
    repository.fail = false;
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(repository.sent?.advisorId, 'advisor');
    expect(repository.sent?.category, QuestionCategory.soil);
    expect(input, findsNothing);
    expect(find.text('When should I irrigate my wheat?'), findsOneWidget);
    await tester.tap(find.text(lookupAppLocalizations(const Locale('en')).advisorNewQuestion));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(input).controller!.text, isEmpty);
    expect(tester.takeException(), isNull);
  });

  for (final (size, locale) in [
    (const Size(390, 850), const Locale('en')),
    (const Size(1440, 1000), const Locale('ur')),
  ]) {
    testWidgets('advisor dashboard opens filtered inbox at ${size.width}', (tester) async {
      _size(tester, size);
      final requests = LiveList<AdviceRequest>(Stream.value([_pending, _answered]));
      final farmers = LiveList<UserModel>(Stream.value([_farmer]));
      final connection = ConnectivityViewModel(_Online());
      final sync = SyncViewModel(_Sync(), connection);
      String? opened;
      addTearDown(() { requests.dispose(); farmers.dispose(); sync.dispose(); connection.dispose(); });
      await tester.pumpWidget(MultiProvider(providers: [
        ChangeNotifierProvider.value(value: requests),
        ChangeNotifierProvider.value(value: farmers),
        ChangeNotifierProvider.value(value: connection),
        ChangeNotifierProvider.value(value: sync),
      ], child: _app(AdvisorWorkspace(profile: _advisor, content: _Content(),
        onOpenRequest: (id) => opened = id, onOpenFarmer: (_) {}), locale)));
      await tester.pumpAndSettle();
      final text = lookupAppLocalizations(locale);
      await tester.tap(find.text(text.advisorReviewQuestions));
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(find.byKey(const ValueKey('advisor-inbox-pending'))).selected, isTrue);
      final question = find.text(_pending.question);
      await tester.scrollUntilVisible(question, 160,
        scrollable: find.descendant(of: find.byType(AdvisorWorkspace), matching: find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      expect(question, findsOneWidget);
      expect(find.text(_answered.question), findsNothing);
      await tester.tap(question);
      expect(opened, 'pending');
      final search = find.byKey(const ValueKey('advisor-inbox-search'));
      await tester.ensureVisible(search);
      await tester.enterText(search, 'no-match-for-this-question');
      await tester.pumpAndSettle();
      expect(question, findsNothing);
      await tester.enterText(search, '');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('advisor reply stays editable after failure and appears after confirmed retry', (tester) async {
    _size(tester, const Size(1024, 1000));
    final repository = _Advisors();
    final connection = ConnectivityViewModel(_Online());
    addTearDown(() { connection.dispose(); unawaited(repository.questions.close()); unawaited(repository.responses.close()); });
    await tester.pumpWidget(ChangeNotifierProvider.value(value: connection, child: _app(
      RequestView(requestId: 'pending', field: 'advisorId', viewerId: 'advisor', repository: repository))));
    repository.questions.add([_pending]);
    repository.responses.add([]);
    await tester.pumpAndSettle();
    final input = find.byKey(const ValueKey('advisor-reply-draft'));
    final send = find.byKey(const ValueKey('advisor-send-reply'));
    await tester.ensureVisible(input); await tester.enterText(input, 'Check soil moisture.');
    await tester.ensureVisible(send); await tester.tap(send); await tester.pumpAndSettle();
    expect(repository.reply, isNull);
    expect(tester.widget<TextFormField>(input).controller!.text, 'Check soil moisture.');
    repository.fail = false;
    await tester.tap(send); await tester.pumpAndSettle();
    expect(repository.reply, 'Check soil moisture.');
    expect(tester.widget<TextFormField>(input).controller!.text, isEmpty);
    expect(find.text('Check soil moisture.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('farmer sends a follow-up on a narrow phone and draft survives rejection', (tester) async {
    _size(tester, const Size(320, 740));
    final repo = _Advisors()..fromAdvisor = false;
    final connection = ConnectivityViewModel(_Online());
    addTearDown(() { connection.dispose(); unawaited(repo.questions.close()); unawaited(repo.responses.close()); });
    await tester.pumpWidget(ChangeNotifierProvider.value(value: connection, child: _app(
      RequestView(requestId: 'answered', field: 'farmerId', viewerId: 'farmer', repository: repo))));
    repo.questions.add([_answered]);
    repo.responses.add([const AdviceResponse(message: 'Check your soil.')]);
    await tester.pumpAndSettle();
    final input = find.byKey(const ValueKey('advisor-reply-draft'));
    final send = find.byKey(const ValueKey('advisor-send-reply'));
    await tester.enterText(input, 'Thank you, when should I check?');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(repo.reply, isNull);
    expect(tester.widget<TextFormField>(input).controller!.text, 'Thank you, when should I check?');
    repo.fail = false;
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(repo.reply, 'Thank you, when should I check?');
    expect(tester.widget<TextFormField>(input).controller!.text, isEmpty);
    expect(find.text('Thank you, when should I check?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('content owner publishes and removes own guidance; cannot delete admin content', (tester) async {
    _size(tester, const Size(1000, 850));
    final repo = _Content()..reject = true;
    final text = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(_app(Scaffold(body: ContentList(collection: 'announcements',
      canEdit: true, editorUid: 'advisor', addLabel: text.publish, detailLabel: text.details,
      repository: repo, managementStyle: true))));
    repo.changes.add(repo.items);
    await tester.pumpAndSettle();
    expect(find.byTooltip(text.delete), findsNothing);
    await tester.tap(find.text(text.publish));
    await tester.pumpAndSettle();
    final fields = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
    await tester.enterText(fields.first, 'New guidance');
    await tester.enterText(fields.last, 'Check soil moisture');
    await tester.tap(find.text(text.save));
    await tester.pumpAndSettle();
    expect(find.text(text.contentDraftRetry), findsOneWidget);
    expect(tester.widget<TextField>(fields.first).controller!.text, 'New guidance');
    expect(tester.widget<TextField>(fields.last).controller!.text, 'Check soil moisture');
    repo.reject = false;
    await tester.tap(find.text(text.save));
    await tester.pumpAndSettle();
    expect(find.text('New guidance'), findsOneWidget);
    expect(find.byTooltip(text.delete), findsOneWidget);
    final search = find.byKey(const ValueKey('content-search-announcements'));
    await tester.enterText(search, 'Admin');
    await tester.pumpAndSettle();
    expect(find.text('New guidance'), findsNothing);
    expect(find.text('Admin announcement'), findsOneWidget);
    await tester.enterText(search, 'New guid');
    await tester.pumpAndSettle();
    expect(find.text('New guidance'), findsOneWidget);
    expect(find.text('Admin announcement'), findsNothing);
    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(text.delete));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, text.delete));
    await tester.pumpAndSettle();
    expect(find.text('New guidance'), findsNothing);
    expect(find.text('Admin announcement'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(repo.changes.close());
    await tester.pump();
  });
}

