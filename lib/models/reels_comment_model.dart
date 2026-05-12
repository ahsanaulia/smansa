class ReelsComment {
  final String id;
  final int alumniId;
  final String userId;
  final String userFullName;
  final String commentBody;
  final DateTime createdAt;

  ReelsComment({
    required this.id,
    required this.alumniId,
    required this.userId,
    required this.userFullName,
    required this.commentBody,
    required this.createdAt,
  });

  factory ReelsComment.fromMap(Map<String, dynamic> map) {
    return ReelsComment(
      id: map['id'].toString(),
      alumniId: map['alumni_id'] as int,
      userId: map['user_id'] as String,
      userFullName: map['user_full_name'] ?? 'Alumni',
      commentBody: map['comment_body'] ?? '',
      createdAt: DateTime.parse(map['created_at']),
    );
  }
}