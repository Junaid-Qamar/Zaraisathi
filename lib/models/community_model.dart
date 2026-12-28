/// Public-to-active-members community records. Private contact, farm and
/// advisor data are deliberately not copied into these documents.
class CommunityPost {
  const CommunityPost({required this.id, required this.authorId,
    required this.authorName, required this.text, required this.photoPath,
    this.createdAt});
  final String id, authorId, authorName, text, photoPath;
  final DateTime? createdAt;
}

class CommunityComment {
  const CommunityComment({required this.id, required this.authorId,
    required this.authorName, required this.text, this.createdAt});
  final String id, authorId, authorName, text;
  final DateTime? createdAt;
}
