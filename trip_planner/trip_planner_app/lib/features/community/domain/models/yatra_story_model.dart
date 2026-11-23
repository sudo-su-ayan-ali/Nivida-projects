class YatraStoryModel {
  final String id;
  final String? userId;
  final String authorName;
  final String? authorCity;
  final String title;
  final String targetDestination;
  final String category; // 'story', 'darshan_tip', 'elder_guidance', 'ritual_review'
  final String content;
  final int rating; // 1 to 5
  final String? photoUrl;
  final String? photoCaption;
  final bool isVerified;
  final int likesCount;
  final DateTime createdAt;

  const YatraStoryModel({
    required this.id,
    this.userId,
    required this.authorName,
    this.authorCity,
    required this.title,
    required this.targetDestination,
    required this.category,
    required this.content,
    this.rating = 5,
    this.photoUrl,
    this.photoCaption,
    this.isVerified = true,
    this.likesCount = 0,
    required this.createdAt,
  });

  factory YatraStoryModel.fromJson(Map<String, dynamic> json) {
    return YatraStoryModel(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      authorName: json['author_name'] as String? ?? 'Devotee Yatri',
      authorCity: json['author_city'] as String?,
      title: json['title'] as String? ?? '',
      targetDestination: json['target_destination'] as String? ?? 'All India',
      category: json['category'] as String? ?? 'story',
      content: json['content'] as String? ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      photoUrl: json['photo_url'] as String?,
      photoCaption: json['photo_caption'] as String?,
      isVerified: json['is_verified'] as bool? ?? true,
      likesCount: (json['likes_count'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'author_name': authorName,
      'author_city': authorCity,
      'title': title,
      'target_destination': targetDestination,
      'category': category,
      'content': content,
      'rating': rating,
      'photo_url': photoUrl,
      'photo_caption': photoCaption,
      'is_verified': isVerified,
      'likes_count': likesCount,
      'created_at': createdAt.toIso8601String(),
    };
  }

  YatraStoryModel copyWith({
    String? id,
    String? userId,
    String? authorName,
    String? authorCity,
    String? title,
    String? targetDestination,
    String? category,
    String? content,
    int? rating,
    String? photoUrl,
    String? photoCaption,
    bool? isVerified,
    int? likesCount,
    DateTime? createdAt,
  }) {
    return YatraStoryModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      authorName: authorName ?? this.authorName,
      authorCity: authorCity ?? this.authorCity,
      title: title ?? this.title,
      targetDestination: targetDestination ?? this.targetDestination,
      category: category ?? this.category,
      content: content ?? this.content,
      rating: rating ?? this.rating,
      photoUrl: photoUrl ?? this.photoUrl,
      photoCaption: photoCaption ?? this.photoCaption,
      isVerified: isVerified ?? this.isVerified,
      likesCount: likesCount ?? this.likesCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
