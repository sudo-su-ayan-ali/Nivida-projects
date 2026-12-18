class YatraComment {
  final String id;
  final String authorName;
  final String text;
  final bool isPinned;
  final DateTime createdAt;

  const YatraComment({
    required this.id,
    required this.authorName,
    required this.text,
    this.isPinned = false,
    required this.createdAt,
  });

  factory YatraComment.fromJson(Map<String, dynamic> json) {
    return YatraComment(
      id: json['id'] as String? ?? 'cmt-${DateTime.now().millisecondsSinceEpoch}',
      authorName: json['author_name'] as String? ?? 'Devotee Yatri',
      text: json['text'] as String? ?? '',
      isPinned: (json['is_pinned'] as bool?) ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'author_name': authorName,
      'text': text,
      'is_pinned': isPinned,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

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
  final List<YatraComment> comments;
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
    this.comments = const [],
    required this.createdAt,
  });

  factory YatraStoryModel.fromJson(Map<String, dynamic> json) {
    var rawComments = json['yatra_story_comments'] ?? json['comments'];
    List<YatraComment> parsedComments = [];
    if (rawComments is List) {
      parsedComments = rawComments
          .map((c) => YatraComment.fromJson(Map<String, dynamic>.from(c as Map)))
          .toList();
    }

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
      comments: parsedComments,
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
      'comments': comments.map((c) => c.toJson()).toList(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Payload for inserting a new row into `public.yatra_stories`
  /// (omits client-side `id` and `comments` so Postgres generates the UUID).
  Map<String, dynamic> toSupabaseInsertJson() {
    return {
      if (userId != null) 'user_id': userId,
      'author_name': authorName,
      if (authorCity != null) 'author_city': authorCity,
      'title': title,
      'target_destination': targetDestination,
      if (attractionId != null) 'attraction_id': attractionId,
      'category': category,
      'media_type': mediaType,
      'content': content,
      'rating': rating,
      if (photoUrl != null) 'photo_url': photoUrl,
      if (photoCaption != null) 'photo_caption': photoCaption,
      if (videoUrl != null) 'video_url': videoUrl,
      if (reelAudioTitle != null) 'reel_audio_title': reelAudioTitle,
      'views_count': viewsCount,
      'is_verified': isVerified,
      'likes_count': likesCount,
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
    List<YatraComment>? comments,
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
      comments: comments ?? this.comments,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
