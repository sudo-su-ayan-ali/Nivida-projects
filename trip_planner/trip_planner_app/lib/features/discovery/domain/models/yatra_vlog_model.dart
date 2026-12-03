/// Represents a long-form YouTube creator vlog or pilgrimage documentary
/// for a listed sacred destination.
class YatraVlogModel {
  final String id;
  final String title;
  final String creatorName;
  final String creatorAvatarInitial;
  final String destinationName;
  final String category; // 'temple', 'nature', 'viewpoint', 'heritage'
  final String duration; // e.g. '14:28'
  final String viewsLabel; // e.g. '124K views'
  final String publishedAgo; // e.g. '2 weeks ago'
  final String thumbnailUrl;
  final String youtubeUrl;
  final String description;
  final bool isVerifiedCreator;

  const YatraVlogModel({
    required this.id,
    required this.title,
    required this.creatorName,
    required this.creatorAvatarInitial,
    required this.destinationName,
    required this.category,
    required this.duration,
    required this.viewsLabel,
    required this.publishedAgo,
    required this.thumbnailUrl,
    required this.youtubeUrl,
    required this.description,
    this.isVerifiedCreator = true,
  });

  static const List<YatraVlogModel> curatedVlogs = [
    YatraVlogModel(
      id: 'vlog-001',
      title: 'Ambaji Temple & Gabbar Hill Ropeway Full Yatra Vlog | Mangla Aarti & Darshan Guide',
      creatorName: 'Bharat Yatra Vlogs',
      creatorAvatarInitial: 'B',
      destinationName: 'Ambaji',
      category: 'temple',
      duration: '14:28',
      viewsLabel: '185K views',
      publishedAgo: '2 weeks ago',
      thumbnailUrl: 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=1000&q=80',
      youtubeUrl: 'https://www.youtube.com/results?search_query=Ambaji+Temple+Gabbar+Hill+Yatra+Vlog',
      description: 'Complete family yatra guide to Ambaji Shakti Peeth, Gabbar Hill Udan Khatola ropeway timings, and satvik bhojanalaya.',
    ),
    YatraVlogModel(
      id: 'vlog-002',
      title: 'Dilwara Jain Temples & Nakki Lake Sunset | Mount Abu Complete Travel Documentary',
      creatorName: 'Sacred Trails India',
      creatorAvatarInitial: 'S',
      destinationName: 'Mount Abu',
      category: 'heritage',
      duration: '18:45',
      viewsLabel: '312K views',
      publishedAgo: '1 month ago',
      thumbnailUrl: 'https://images.unsplash.com/photo-1590050752117-238cb0fb12b1?auto=format&fit=crop&w=1000&q=80',
      youtubeUrl: 'https://www.youtube.com/results?search_query=Dilwara+Temples+Mount+Abu+Vlog',
      description: 'Exploring the 11th-century marble architecture of Dilwara Temples, Guru Shikhar peak, and Nakki Lake evening boating.',
    ),
    YatraVlogModel(
      id: 'vlog-003',
      title: 'Varanasi Ganga Aarti & Kashi Vishwanath Corridor | Spiritual Walk & Boat Ride',
      creatorName: 'Kashi Diaries',
      creatorAvatarInitial: 'K',
      destinationName: 'Varanasi',
      category: 'temple',
      duration: '22:10',
      viewsLabel: '1.2M views',
      publishedAgo: '3 weeks ago',
      thumbnailUrl: 'https://images.unsplash.com/photo-1561361513-2d000a50f0dc?auto=format&fit=crop&w=1000&q=80',
      youtubeUrl: 'https://www.youtube.com/results?search_query=Varanasi+Ganga+Aarti+Full+Vlog',
      description: 'Sunrise Subah-e-Banaras boat ride, Kashi Vishwanath Dham darshan tips, and evening Maha Aarti at Dashashwamedh Ghat.',
    ),
    YatraVlogModel(
      id: 'vlog-004',
      title: 'Somnath Jyotirlinga & Arabian Sea Coast | Light & Sound Show Full Experience',
      creatorName: 'Gujarat Pilgrim',
      creatorAvatarInitial: 'G',
      destinationName: 'Somnath',
      category: 'temple',
      duration: '16:05',
      viewsLabel: '240K views',
      publishedAgo: '5 days ago',
      thumbnailUrl: 'https://images.unsplash.com/photo-1598890777032-bde835ba27c2?auto=format&fit=crop&w=1000&q=80',
      youtubeUrl: 'https://www.youtube.com/results?search_query=Somnath+Jyotirlinga+Temple+Vlog',
      description: 'First Jyotirlinga darshan, Bhalka Tirth, Triveni Sangam, and the evening Sound & Light show at Somnath.',
    ),
    YatraVlogModel(
      id: 'vlog-005',
      title: 'Guru Shikhar Sunrise & Achalgarh Fort | Mount Abu Nature & Viewpoints Vlog',
      creatorName: 'Aravalli Explorer',
      creatorAvatarInitial: 'A',
      destinationName: 'Mount Abu',
      category: 'viewpoint',
      duration: '11:52',
      viewsLabel: '94K views',
      publishedAgo: '1 week ago',
      thumbnailUrl: 'https://images.unsplash.com/photo-1506905925346-21bda4d32df4?auto=format&fit=crop&w=1000&q=80',
      youtubeUrl: 'https://www.youtube.com/results?search_query=Guru+Shikhar+Mount+Abu+Vlog',
      description: 'Trekking up to the highest peak of the Aravalli Range for sunrise darshan at Guru Dattatreya Temple.',
    ),
    YatraVlogModel(
      id: 'vlog-006',
      title: 'Golden Temple Amritsar & Guru Ka Langar | Peaceful Morning Kirtan Documentary',
      creatorName: 'Yatri Soul',
      creatorAvatarInitial: 'Y',
      destinationName: 'Amritsar',
      category: 'heritage',
      duration: '19:30',
      viewsLabel: '890K views',
      publishedAgo: '2 months ago',
      thumbnailUrl: 'https://images.unsplash.com/photo-1609342122563-a43ac8917a3a?auto=format&fit=crop&w=1000&q=80',
      youtubeUrl: 'https://www.youtube.com/results?search_query=Golden+Temple+Amritsar+Full+Vlog',
      description: 'Inside Harmandir Sahib at 4 AM Palki Sahib ceremony and volunteering at the world\'s largest community kitchen.',
    ),
  ];
}
