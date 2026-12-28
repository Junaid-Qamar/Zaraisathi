import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/advice_model.dart';
import '../services/ai/ai_photo.dart';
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

/// Optional image support keeps in-memory repositories and existing text
/// requests compatible. Images are accessed with authenticated Storage reads.
abstract interface class AdvisorPhotoRepository {
  Future<void> askWithPhoto(AdviceRequest request, AiPhoto photo);
  Future<Uint8List?> loadRequestPhoto(String path);
}
class FirestoreAdvisorRepository implements AdvisorRepository, AdvisorPhotoRepository {
  static const maxPhotoBytes = 5 * 1024 * 1024;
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
                photoPath: doc.data()['photoPath'] as String? ?? '',
                status:
                    RequestStatus.values.asNameMap()[doc.data()['status']] ??
                        RequestStatus.pending,
                createdAt: (doc.data()['createdAt'] as Timestamp?)?.toDate(),
                updatedAt: (doc.data()['updatedAt'] as Timestamp?)?.toDate(),
                updatedBy: doc.data()['updatedBy'] as String? ?? '',
              ),
          ]..sort((a, b) => (b.updatedAt ?? b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
              .compareTo(a.updatedAt ?? a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))));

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
                    id: doc.id,
                    message: doc.data()['message'] as String? ?? '',
                    fromAdvisor: doc.data()['createdBy'] == null ||
                      doc.data()['createdBy'] == doc.data()['advisorId'],
                    createdAt:
                        (doc.data()['createdAt'] as Timestamp?)?.toDate(),
                  ),
              ]..sort((a, b) {
                if (a.createdAt == null) return b.createdAt == null ? a.id.compareTo(b.id) : 1;
                if (b.createdAt == null) return -1;
                final result = a.createdAt!.compareTo(b.createdAt!);
                return result == 0 ? a.id.compareTo(b.id) : result;
              }));

  @override
  Future<void> ask(AdviceRequest r) => _ask(r);

  @override
  Future<void> askWithPhoto(AdviceRequest r, AiPhoto photo) => _ask(r, photo: photo);

  @override
  Future<Uint8List?> loadRequestPhoto(String path) =>
    FirebaseStorage.instance.ref(path).getData(maxPhotoBytes);

  Future<void> _ask(AdviceRequest r, {AiPhoto? photo}) async {
    final ref = _db.collection('advisor_requests').doc();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Not signed in');
    if (photo != null && photo.bytes.length > maxPhotoBytes) {
      throw const AiPhotoException(AiPhotoProblem.tooLarge);
    }
    final path = photo == null ? '' : 'advisorPhotos/$uid/${ref.id}';
    if (photo != null) {
      await FirebaseStorage.instance.ref(path).putData(photo.bytes,
        SettableMetadata(contentType: photo.mimeType));
    }
    try {
      await _db.runTransaction<void>((transaction) async {
        final farmer = await transaction.get(_db.collection('users').doc(r.farmerId));
        final advisor = await transaction.get(_db.collection('advisors').doc(r.advisorId));
        if (!farmer.exists || farmer.data()?['advisorId'] != r.advisorId || !advisor.exists) {
          throw StateError('Selected advisor is unavailable');
        }
        transaction.set(ref, {
          'farmerId': r.farmerId,
          'farmerName': farmer.data()!['name'],
          'advisorId': r.advisorId,
          'category': r.category.name,
          'question': r.question.trim(),
          'status': RequestStatus.pending.name,
          if (path.isNotEmpty) 'photoPath': path,
          ...stamps(isNew: true),
        });
      }, timeout: const Duration(seconds: 20));
    } catch (_) {
      if (path.isNotEmpty) {
        try { await FirebaseStorage.instance.ref(path).delete(); } catch (_) { /* best effort */ }
      }
      rethrow;
    }
  }

  @override
  Future<void> setStatus(String requestId, RequestStatus status) {
    final ref = _db.collection('advisor_requests').doc(requestId);
    return _db.runTransaction<void>((transaction) async {
      final current = await transaction.get(ref);
      if (!current.exists || current.data()?['status'] == 'closed') {
        throw StateError('Question is closed or unavailable');
      }
      transaction.update(ref, {'status': status.name, ...stamps(isNew: false)});
    }, timeout: const Duration(seconds: 20));
  }

  @override
  Future<void> respond(AdviceRequest request, String message) {
    final response = _db.collection('advisor_responses').doc();
    final ref = _db.collection('advisor_requests').doc(request.id);
    return _db.runTransaction<void>((transaction) async {
      final current = await transaction.get(ref);
      if (!current.exists || current.data()?['status'] == 'closed') {
        throw StateError('Question is closed or unavailable');
      }
      final data = current.data()!;
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null || message.trim().isEmpty || message.trim().length > 1000) {
        throw StateError('Message unavailable');
      }
      final fromAdvisor = uid == data['advisorId'];
      if (!fromAdvisor) {
        final farmer = await transaction.get(_db.collection('users').doc(data['farmerId'] as String));
        final advisor = await transaction.get(_db.collection('advisors').doc(data['advisorId'] as String));
        if (farmer.data()?['advisorId'] != data['advisorId'] || !advisor.exists) {
          throw StateError('Choose an available advisor before sending a message');
        }
      }
      transaction.set(response, {
        'requestId': request.id, 'farmerId': data['farmerId'],
        'advisorId': data['advisorId'], 'message': message.trim(),
        ...stamps(isNew: true),
      });
      transaction.update(ref,
        {'status': (fromAdvisor ? RequestStatus.answered : RequestStatus.pending).name, ...stamps(isNew: false)});
    }, timeout: const Duration(seconds: 20));
  }
}
