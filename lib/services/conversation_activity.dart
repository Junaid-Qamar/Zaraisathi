import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/advice_model.dart';

/// Live conversation notifications can be calculated from existing Firestore
/// threads even when optional Cloud Functions have not been deployed.
class ConversationActivity {
  const ConversationActivity(this.request, this.fromAdvisor, this.version);
  final AdviceRequest request;
  final bool fromAdvisor;
  final String version;
  DateTime? get date => request.updatedAt ?? request.createdAt;

  static ConversationActivity? forRequest(AdviceRequest request, bool viewerIsAdvisor) {
    // The request's transactional status identifies the side awaiting action.
    // Read only the permitted request documents, never another user's inbox.
    final incoming = viewerIsAdvisor
      ? request.status == RequestStatus.pending
      : request.status == RequestStatus.answered;
    if (!incoming) return null;
    final stamp = (request.updatedAt ?? request.createdAt)?.millisecondsSinceEpoch ?? 0;
    return ConversationActivity(request, !viewerIsAdvisor,
      '${request.id}:${request.status.name}:$stamp');
  }

  static List<ConversationActivity> fromRequests(List<AdviceRequest> requests, bool viewerIsAdvisor) {
    final result = <ConversationActivity>[];
    for (final request in requests) {
      final event = forRequest(request, viewerIsAdvisor);
      if (event != null) result.add(event);
    }
    return result..sort((a, b) =>
      (b.date?.millisecondsSinceEpoch ?? 0).compareTo(a.date?.millisecondsSinceEpoch ?? 0));
  }
}

/// Read markers are private to the signed-in uid on this device. No message
/// bodies, farm data or email addresses are written to preferences.
class ConversationReadState extends ChangeNotifier {
  ConversationReadState(this._preferences);
  final SharedPreferences _preferences;
  final Map<String, Set<String>> _seen = {};
  Set<String> _forUser(String uid) => _seen.putIfAbsent(uid,
    () => (_preferences.getStringList('conversation-read-v1-$uid') ?? []).toSet());

  bool isUnread(String uid, ConversationActivity event) => !_forUser(uid).contains(event.version);

  Future<void> markRead(String uid, ConversationActivity event) => markAllRead(uid, [event]);

  Future<void> markAllRead(String uid, Iterable<ConversationActivity> events) async {
    final values = _forUser(uid);
    var changed = false;
    for (final event in events) {
      if (values.add(event.version)) changed = true;
    }
    if (!changed) return;
    // Bounded storage; never retain unbounded historical activity.
    while (values.length > 300) { values.remove(values.first); }
    notifyListeners();
    try { await _preferences.setStringList('conversation-read-v1-$uid', values.toList()); }
    catch (_) { /* keep the current-session read marker */ }
  }
}
