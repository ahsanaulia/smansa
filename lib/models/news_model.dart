class News {
  final String id;
  final DateTime createdAt;
  final String title;
  final String content;
  final String? imageUrl;
  final String category;
  final int likesCount;
  final DateTime? eventDate;

  News({
    required this.id,
    required this.createdAt,
    required this.title,
    required this.content,
    this.imageUrl,
    required this.category,
    this.likesCount = 0,
    this.eventDate,
  });

  factory News.fromMap(Map<String, dynamic> map) {
    return News(
      id: map['id'],
      createdAt: DateTime.parse(map['created_at']),
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      imageUrl: map['image_url'],
      category: map['category'] ?? 'umum',
      likesCount: map['likes_count'] ?? 0,
      eventDate: map['event_date'] != null ? DateTime.parse(map['event_date']) : null,
    );
  }
}