import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/advice_model.dart';
import 'firestore_write.dart';
import 'stamps.dart';

/// [field] is "farmerId" or "advisorId": which side is looking.
/// Security rules only allow queries filtered this way.
abstract class AdvisorRepository {
  Stream<List<AdvisorEntry>> watchDirectory();
  Stream<List<AdviceRequest>> watchRequests(String field, String id);
  Stream<List<AdviceResponse>> watchResponses(
      String requestId, String field, String id);
  Future<void> ask(AdviceRequest request);
  Future<void> setStatus(String requestId, RequestStatus status);
  Future<void> respond(AdviceRequest request, String message);
}

class FirestoreAdvisorRepository implements AdvisorRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  @override
  Stream<List<AdvisorEntry>> watchDirectory() =>
      _db.collection('advisors').snapshots().map((result) => [
            for (final doc in result.docs)
              AdvisorEntry(doc.id, doc.data()['name'] as String? ?? '',
                  doc.data()['district'] as String? ?? ''),
          ]);

  @override
  Stream<List<AdviceRequest>> watchRequests(String field, String id) => _db
      .collection('advisor_requests')
      .where(field, isEqualTo: id)
      .snapshots()
      .map((result) => [
            for (final doc in result.docs)
              AdviceRequest(
                id: doc.id,
                farmerId: doc.data()['farmerId'] as String? ?? '',
                farmerName: doc.data()['farmerName'] as String? ?? '',
                advisorId: doc.data()['advisorId'] as String? ?? '',
                category: QuestionCategory.values
                        .asNameMap()[doc.data()['category']] ??
                    QuestionCategory.other,
                question: doc.data()['question'] as String? ?? '',
                status:
                    RequestStatus.values.asNameMap()[doc.data()['status']] ??
                        RequestStatus.pending,
                createdAt: (doc.data()['createdAt'] as Timestamp?)?.toDate(),
              ),
          ]..sort((a, b) => (b.createdAt ?? DateTime.now())
              .compareTo(a.createdAt ?? DateTime.now())));

  @override
  Stream<List<AdviceResponse>> watchResponses(
          String requestId, String field, String id) =>
      _db
          .collection('advisor_responses')
          .where('requestId', isEqualTo: requestId)
          .where(field, isEqualTo: id)
          .snapshots()
          .map((result) => [
                for (final doc in result.docs)
                  AdviceResponse(
                    message: doc.data()['message'] as String? ?? '',
                    createdAt:
                        (doc.data()['createdAt'] as Timestamp?)?.toDate(),
                  ),
              ]..sort((a, b) => (a.createdAt ?? DateTime.now())
                  .compareTo(b.createdAt ?? DateTime.now())));

  @override
  Future<void> ask(AdviceRequest r) =>
      finishWrite(_db.collection('advisor_requests').doc().set({
        'farmerId': r.farmerId,
        'farmerName': r.farmerName,
        'advisorId': r.advisorId,
        'category': r.category.name,
        'question': r.question,
        'status': RequestStatus.pending.name,
        ...stamps(isNew: true),
      }));

  @override
  Future<void> setStatus(String requestId, RequestStatus status) =>
      finishWrite(_db.collection('advisor_requests').doc(requestId).update(
          {'status': status.name, ...stamps(isNew: false)}));

  @override
  Future<void> respond(AdviceRequest request, String message) {
    final batch = _db.batch();
    batch.set(_db.collection('advisor_responses').doc(), {
      'requestId': request.id,
      'farmerId': request.farmerId,
      'advisorId': request.advisorId,
      'message': message,
      ...stamps(isNew: true),
    });
    batch.update(_db.collection('advisor_requests').doc(request.id),
        {'status': RequestStatus.answered.name, ...stamps(isNew: false)});
    return finishWrite(batch.commit());
  }
}
