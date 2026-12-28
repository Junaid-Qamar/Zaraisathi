import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/community_model.dart';
import '../models/user_model.dart';
import '../services/ai/ai_photo.dart';

abstract class CommunityRepository {
  Stream<List<CommunityPost>> watchPosts();
  Stream<List<CommunityComment>> watchComments(String postId);
  Stream<Set<String>> watchReactions(String postId);
  Future<void> publish(UserModel author, String body, {AiPhoto? photo});
  Future<void> comment(String postId, UserModel author, String body);
  Future<void> react(String postId, String uid, bool liked);
  Future<void> deletePost(CommunityPost post);
  Future<Uint8List?> loadPhoto(String path);
}

/// Authenticated-only storage reads and real Firestore streams. The reaction
/// document ID is the user's UID: double taps cannot inflate the count.
class FirestoreCommunityRepository implements CommunityRepository {
  static const maxPhotoBytes = 5 * 1024 * 1024;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _posts => _db.collection('community_posts');
  Reference _photo(String path) => FirebaseStorage.instance.ref(path);
  DateTime? _date(Map<String, dynamic> d) => (d['createdAt'] as Timestamp?)?.toDate();

  @override
  Stream<List<CommunityPost>> watchPosts() => _posts.orderBy('createdAt', descending: true)
    .limit(50).snapshots().map((snapshot) => [
      for (final doc in snapshot.docs)
        CommunityPost(id: doc.id, authorId: doc.data()['authorId'] as String,
          authorName: doc.data()['authorName'] as String, text: doc.data()['text'] as String,
          photoPath: doc.data()['photoPath'] as String? ?? '', createdAt: _date(doc.data())),
    ]);

  @override
  Stream<List<CommunityComment>> watchComments(String postId) => _posts.doc(postId)
    .collection('comments').orderBy('createdAt', descending: true).limit(50).snapshots().map((snapshot) => [
      for (final doc in snapshot.docs)
        CommunityComment(id: doc.id, authorId: doc.data()['authorId'] as String,
          authorName: doc.data()['authorName'] as String, text: doc.data()['text'] as String,
          createdAt: _date(doc.data())),
    ]);

  @override
  Stream<Set<String>> watchReactions(String postId) => _posts.doc(postId).collection('reactions')
    .snapshots().map((snapshot) => snapshot.docs.map((d) => d.id).toSet());

  @override
  Future<void> publish(UserModel author, String body, {AiPhoto? photo}) async {
    final text = body.trim();
    if (text.isEmpty || text.length > 2000) throw ArgumentError('Invalid post');
    if (photo != null && photo.bytes.length > maxPhotoBytes) {
      throw const AiPhotoException(AiPhotoProblem.tooLarge);
    }
    final ref = _posts.doc();
    final path = photo == null ? '' : 'communityPhotos/${author.uid}/${ref.id}';
    if (photo != null) {
      await _photo(path).putData(photo.bytes, SettableMetadata(contentType: photo.mimeType));
    }
    try {
      await _db.runTransaction<void>((transaction) async {
        transaction.set(ref, {'authorId': author.uid, 'authorName': author.name,
          'text': text, 'photoPath': path, 'createdAt': FieldValue.serverTimestamp()});
      }, timeout: const Duration(seconds: 20));
    } catch (_) {
      if (path.isNotEmpty) {
        try { await _photo(path).delete(); } catch (_) { /* best-effort cleanup */ }
      }
      rethrow;
    }
  }

  @override
  Future<void> comment(String postId, UserModel author, String body) {
    final text = body.trim();
    if (text.isEmpty || text.length > 1000) throw ArgumentError('Invalid comment');
    final post = _posts.doc(postId);
    final ref = post.collection('comments').doc();
    return _db.runTransaction<void>((transaction) async {
      if (!(await transaction.get(post)).exists) throw StateError('Post was removed');
      transaction.set(ref, {'authorId': author.uid, 'authorName': author.name,
        'text': text, 'createdAt': FieldValue.serverTimestamp()});
    }, timeout: const Duration(seconds: 20));
  }

  @override
  Future<void> react(String postId, String uid, bool liked) {
    final post = _posts.doc(postId);
    final ref = post.collection('reactions').doc(uid);
    return _db.runTransaction<void>((transaction) async {
      if (!(await transaction.get(post)).exists) throw StateError('Post was removed');
      final current = await transaction.get(ref);
      if (liked && !current.exists) {
        transaction.set(ref, {'createdAt': FieldValue.serverTimestamp()});
      } else if (!liked && current.exists) {
        transaction.delete(ref);
      }
    }, timeout: const Duration(seconds: 20));
  }

  @override
  Future<void> deletePost(CommunityPost post) async {
    final ref = _posts.doc(post.id);
    await _db.runTransaction<void>((transaction) async {
      if ((await transaction.get(ref)).exists) transaction.delete(ref);
    }, timeout: const Duration(seconds: 20));
    if (post.photoPath.isNotEmpty) {
      try { await _photo(post.photoPath).delete(); } catch (_) { /* removed post stays hidden */ }
    }
  }

  @override
  Future<Uint8List?> loadPhoto(String path) => _photo(path).getData(maxPhotoBytes);
}
