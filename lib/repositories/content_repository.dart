import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/advice_model.dart';
import 'stamps.dart';

/// Announcements, villages, guidance categories and activity logs.
abstract class ContentRepository {
  Stream<List<ContentItem>> watch(String collection);
  Future<void> add(String collection,
      {required String title, String detail = '', String tag = ''});
  Future<void> delete(String collection, String id);
  Future<int> count(String collection);
}

class FirestoreContentRepository implements ContentRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  @override
  Stream<List<ContentItem>> watch(String collection) =>
      _db.collection(collection).snapshots().map((result) => [
            for (final doc in result.docs)
              ContentItem(
                id: doc.id,
                title: doc.data()['title'] as String? ?? '',
                detail: doc.data()['detail'] as String? ?? '',
                tag: doc.data()['tag'] as String? ?? '',
                createdBy: doc.data()['createdBy'] as String? ?? '',
                createdAt: (doc.data()['createdAt'] as Timestamp?)?.toDate(),
              ),
          ]..sort((a, b) {
            if (a.createdAt == null) return b.createdAt == null ? a.id.compareTo(b.id) : 1;
            if (b.createdAt == null) return -1;
            final result = b.createdAt!.compareTo(a.createdAt!);
            return result == 0 ? a.id.compareTo(b.id) : result;
          }));

  @override
  Future<void> add(String collection,
      {required String title, String detail = '', String tag = ''}) {
    final ref = _db.collection(collection).doc();
    return _db.runTransaction<void>((transaction) async {
      transaction.set(ref, {'title': title.trim(), 'detail': detail.trim(),
        'tag': tag, ...stamps(isNew: true)});
    }, timeout: const Duration(seconds: 20));
  }

  @override
  Future<void> delete(String collection, String id) {
    final ref = _db.collection(collection).doc(id);
    return _db.runTransaction<void>((transaction) async {
      final item = await transaction.get(ref);
      if (item.exists) transaction.delete(ref);
    }, timeout: const Duration(seconds: 20));
  }

  @override
  Future<int> count(String collection) async =>
      (await _db.collection(collection).count().get()).count ?? 0;
}
