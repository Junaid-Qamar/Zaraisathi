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
    this.updatedAt,
    this.updatedBy = '',
    this.photoPath = '',
  });

  final String id;
  final String farmerId;
  final String farmerName;
  final String advisorId;
  final QuestionCategory category;
  final String question;
  final RequestStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String updatedBy;
  final String photoPath;
}

class AdviceResponse {
  const AdviceResponse({required this.message, this.createdAt, this.id = '', this.fromAdvisor = true});

  final String message;
  final DateTime? createdAt;
  final String id;
  /// Older replies were advisor-only; the sender of new messages is derived
  /// from the authenticated createdBy field, not an untrusted client flag.
  final bool fromAdvisor;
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
