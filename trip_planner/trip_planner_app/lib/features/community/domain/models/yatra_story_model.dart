class YatraStoryModel {
  final String id;
  final String? userId;
  final String authorName;
  final String? authorCity;
  final String title;
  final String targetDestination;
  final String? attractionId; // Optional link to specific attraction (e.g. 'attraction-001')
  final String category; // 'story', 'darshan_tip', 'elder_guidance', 'ritual_review'
  final String mediaType; // 'photo', 'reel', 'snap'
  final String content;
  final int rating; // 1 to 5
  final String? photoUrl;
  final String? photoCaption;
  final String? videoUrl; // Video/Reel streaming link or asset
  final String? reelAudioTitle; // e.g. 'Ambaji Temple Shankhnaad & Mangla Aarti'
  final int viewsCount;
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
    this.attractionId,
    required this.category,
    this.mediaType = 'photo',
    required this.content,
    this.rating = 5,
    this.photoUrl,
    this.photoCaption,
    this.videoUrl,
    this.reelAudioTitle,
    this.viewsCount = 120,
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
      attractionId: json['attraction_id'] as String?,
      category: json['category'] as String? ?? 'story',
      mediaType: json['media_type'] as String? ?? 'photo',
      content: json['content'] as String? ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      photoUrl: json['photo_url'] as String?,
      photoCaption: json['photo_caption'] as String?,
      videoUrl: json['video_url'] as String?,
      reelAudioTitle: json['reel_audio_title'] as String?,
      viewsCount: (json['views_count'] as num?)?.toInt() ?? 120,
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
      'attraction_id': attractionId,
      'category': category,
      'media_type': mediaType,
      'content': content,
      'rating': rating,
      'photo_url': photoUrl,
      'photo_caption': photoCaption,
      'video_url': videoUrl,
      'reel_audio_title': reelAudioTitle,
      'views_count': viewsCount,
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
    String? attractionId,
    String? category,
    String? mediaType,
    String? content,
    int? rating,
    String? photoUrl,
    String? photoCaption,
    String? videoUrl,
    String? reelAudioTitle,
    int? viewsCount,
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
      attractionId: attractionId ?? this.attractionId,
      category: category ?? this.category,
      mediaType: mediaType ?? this.mediaType,
      content: content ?? this.content,
      rating: rating ?? this.rating,
      photoUrl: photoUrl ?? this.photoUrl,
      photoCaption: photoCaption ?? this.photoCaption,
      videoUrl: videoUrl ?? this.videoUrl,
      reelAudioTitle: reelAudioTitle ?? this.reelAudioTitle,
      viewsCount: viewsCount ?? this.viewsCount,
      isVerified: isVerified ?? this.isVerified,
      likesCount: likesCount ?? this.likesCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
