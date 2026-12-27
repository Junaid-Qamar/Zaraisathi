enum QuestionCategory { irrigation, pest, soil, fertilizer, other }

enum RequestStatus { pending, underReview, answered, closed }

/// A farmer's question to the advisor they authorized.
class AdviceRequest {
  const AdviceRequest({
    this.id = '',
    required this.farmerId,
    required this.farmerName,
    required this.advisorId,
    required this.category,
    required this.question,
    this.status = RequestStatus.pending,
    this.createdAt,
  });

  final String id;
  final String farmerId;
  final String farmerName;
  final String advisorId;
  final QuestionCategory category;
  final String question;
  final RequestStatus status;
  final DateTime? createdAt;
}

class AdviceResponse {
  const AdviceResponse({required this.message, this.createdAt});

  final String message;
  final DateTime? createdAt;
}

/// An entry in the public advisor directory.
class AdvisorEntry {
  const AdvisorEntry(this.id, this.name, this.district);

  final String id;
  final String name;
  final String district;
}

/// Announcement, guidance, village, category or log entry.
class ContentItem {
  const ContentItem({
    required this.id,
    required this.title,
    this.detail = '',
    this.tag = '',
    this.createdBy = '',
    this.createdAt,
  });

  final String id;
  final String title;
  final String detail;
  final String tag;
  final String createdBy;
  final DateTime? createdAt;
}
