class NewsComment {
  final String id;
  final String newsId;
  final String? userId;
  final String userName;
  final String comment;
  final DateTime createdAt;

  NewsComment({
    required this.id,
    required this.newsId,
    this.userId,
    required this.userName,
    required this.comment,
    required this.createdAt,
  });

  factory NewsComment.fromMap(Map<String, dynamic> map) {
    return NewsComment(
      id: map['id'],
      newsId: map['news_id'],
      userId: map['user_id'],
      userName: map['user_name'] ?? 'Alumni',
      comment: map['comment'] ?? '',
      createdAt: DateTime.parse(map['created_at']),
    );
  }
}