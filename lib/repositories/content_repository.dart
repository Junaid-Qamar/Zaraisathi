import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/advice_model.dart';
import 'firestore_write.dart';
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
                createdAt: (doc.data()['createdAt'] as Timestamp?)?.toDate(),
              ),
          ]..sort((a, b) => (b.createdAt ?? DateTime.now())
              .compareTo(a.createdAt ?? DateTime.now())));

  @override
  Future<void> add(String collection,
          {required String title, String detail = '', String tag = ''}) =>
      finishWrite(_db.collection(collection).doc().set(
          {'title': title, 'detail': detail, 'tag': tag, ...stamps(isNew: true)}));

  @override
  Future<void> delete(String collection, String id) =>
      finishWrite(_db.collection(collection).doc(id).delete());

  @override
  Future<int> count(String collection) async =>
      (await _db.collection(collection).count().get()).count ?? 0;
}
