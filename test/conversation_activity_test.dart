import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarai_saathi/models/advice_model.dart';
import 'package:zarai_saathi/services/conversation_activity.dart';

AdviceRequest request(RequestStatus status, DateTime updatedAt) => AdviceRequest(
  id: 'thread', farmerId: 'farmer', farmerName: 'Farmer', advisorId: 'advisor',
  category: QuestionCategory.irrigation, question: 'When should I water?',
  status: status, updatedAt: updatedAt);

void main() {
  test('only incoming activity appears and another message produces a new unread event', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final state = ConversationReadState(preferences);
    addTearDown(state.dispose);
    final now = DateTime(2026,12,28);
    final first = request(RequestStatus.pending, now);
    expect(ConversationActivity.forRequest(first, false), isNull);
    final incoming = ConversationActivity.forRequest(first, true)!;
    expect(state.isUnread('advisor', incoming), isTrue);
    await state.markRead('advisor', incoming);
    expect(state.isUnread('advisor', incoming), isFalse);
    expect(state.isUnread('another-user', incoming), isTrue);
    final next = ConversationActivity.forRequest(
      request(RequestStatus.pending, now.add(const Duration(minutes: 2))), true)!;
    expect(state.isUnread('advisor', next), isTrue);
    final answer = request(RequestStatus.answered, now);
    expect(ConversationActivity.forRequest(answer, true), isNull);
    expect(ConversationActivity.forRequest(answer, false)!.fromAdvisor, isTrue);
    expect(ConversationActivity.forRequest(request(RequestStatus.closed, now), false), isNull);
    final reloaded = ConversationReadState(preferences);
    addTearDown(reloaded.dispose);
    expect(reloaded.isUnread('advisor', incoming), isFalse);
  });
}
