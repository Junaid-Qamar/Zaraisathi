import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zarai_saathi/core/localization/generated/app_localizations.dart';
import 'package:zarai_saathi/core/theme/app_theme.dart';
import 'package:zarai_saathi/models/community_model.dart';
import 'package:zarai_saathi/models/user_model.dart';
import 'package:zarai_saathi/repositories/community_repository.dart';
import 'package:zarai_saathi/services/ai/ai_photo.dart';
import 'package:zarai_saathi/services/connectivity_service.dart';
import 'package:zarai_saathi/viewmodels/connectivity_viewmodel.dart';
import 'package:zarai_saathi/viewmodels/live_list.dart';
import 'package:zarai_saathi/views/farmer/community_view.dart';

const _user = UserModel(uid: 'farmer', name: 'Ali Farmer', email: 'a@example.test',
  phone: '', village: '', district: 'Sahiwal', role: UserRole.farmer, status: AccountStatus.active);
class _Online implements ConnectivityService {
  @override Future<bool> isConnected() async => true;
  @override Stream<bool> get changes => const Stream.empty();
}
class _Repo implements CommunityRepository {
  final posts = StreamController<List<CommunityPost>>.broadcast();
  final reactions = StreamController<Set<String>>.broadcast();
  final comments = StreamController<List<CommunityComment>>.broadcast();
  final data = <CommunityPost>[];
  bool fail = true;
  bool liked = false;
  String? lastComment;
  @override Stream<List<CommunityPost>> watchPosts() async* { yield data.toList(); yield* posts.stream; }
  @override Stream<Set<String>> watchReactions(String postId) async* { yield {}; yield* reactions.stream; }
  @override Stream<List<CommunityComment>> watchComments(String postId) async* { yield []; yield* comments.stream; }
  @override Future<void> publish(UserModel author, String body, {AiPhoto? photo}) async {
    if (fail) throw StateError('denied');
    data.add(CommunityPost(id: 'post1', authorId: author.uid, authorName: author.name, text: body, photoPath: ''));
    posts.add(data.toList());
  }
  @override Future<void> react(String postId, String uid, bool liked) async {
    this.liked = liked; reactions.add(liked ? {uid} : {});
  }
  @override Future<void> comment(String postId, UserModel author, String body) async {
    lastComment = body;
    comments.add([CommunityComment(id: 'comment', authorId: author.uid, authorName: author.name, text: body)]);
  }
  @override Future<void> deletePost(CommunityPost post) async { data.remove(post); posts.add(data.toList()); }
  @override Future<Uint8List?> loadPhoto(String path) async => null;
}
void main() {
  testWidgets('community publish preserves rejected draft and supports likes and comments', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = _Repo();
    final list = LiveList<CommunityPost>(repo.watchPosts());
    final connectivity = ConnectivityViewModel(_Online());
    addTearDown(() async { list.dispose(); connectivity.dispose(); await repo.posts.close();
      await repo.reactions.close(); await repo.comments.close(); });
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider.value(value: list),
      ChangeNotifierProvider.value(value: connectivity),
    ], child: MaterialApp(theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: CommunityPanel(profile: _user, repository: repo)))));
    await tester.pumpAndSettle();
    final t = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.byKey(const ValueKey('community-create')));
    await tester.pumpAndSettle();
    final draft = find.byKey(const ValueKey('community-post-draft'));
    final publish = find.byKey(const ValueKey('community-publish'));
    await tester.enterText(draft, 'When should I irrigate my wheat?');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(publish);
    await tester.tap(publish);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(draft).controller!.text, 'When should I irrigate my wheat?');
    repo.fail = false;
    await tester.tap(publish);
    await tester.pumpAndSettle();
    expect(find.text('When should I irrigate my wheat?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('community-like-post1')));
    await tester.pumpAndSettle();
    expect(repo.liked, isTrue);
    await tester.tap(find.text(t.communityComments));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('community-comment-draft')), 'Check soil moisture.');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('community-send-comment')));
    await tester.pumpAndSettle();
    expect(repo.lastComment, 'Check soil moisture.');
    expect(find.text('Check soil moisture.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
