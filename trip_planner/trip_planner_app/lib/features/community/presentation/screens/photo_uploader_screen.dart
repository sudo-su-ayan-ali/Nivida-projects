import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/media_url_helper.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/community_controller.dart';

class PhotoUploaderScreen extends ConsumerStatefulWidget {
  final String? initialDestination;
  final String? initialMediaType;

  const PhotoUploaderScreen({
    super.key,
    this.initialDestination,
    this.initialMediaType,
  });

  @override
  ConsumerState<PhotoUploaderScreen> createState() =>
      _PhotoUploaderScreenState();
}

class _PhotoUploaderScreenState extends ConsumerState<PhotoUploaderScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _photoUrlController;
  late final TextEditingController _locationController;
  late final TextEditingController _captionController;
  late final TextEditingController _darshanTipController;

  String _selectedPlatform = 'Instagram';
  bool _isUploading = false;

  static const List<String> _platforms = [
    'Instagram',
    'YouTube',
  ];

  @override
  void initState() {
    super.initState();
    _photoUrlController = TextEditingController();
    _locationController = TextEditingController(
      text: widget.initialDestination ?? '',
    );
    _captionController = TextEditingController();
    _darshanTipController = TextEditingController();
  }

  @override
  void dispose() {
    _photoUrlController.dispose();
    _locationController.dispose();
    _captionController.dispose();
    _darshanTipController.dispose();
    super.dispose();
  }

  Future<void> _submitPost() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isUploading = true);

    final user = ref.read(currentUserProvider);
    final authorName = user?.fullName?.isNotEmpty == true
        ? user!.fullName!
        : (user?.email?.split('@').first ?? 'Devotee Yatri');

    final rawUrl = _photoUrlController.text.trim();
    final urlKind = MediaUrlHelper.classify(rawUrl, preferVideo: true);
    final isVideoLink = urlKind == MediaUrlKind.directVideo ||
        urlKind == MediaUrlKind.externalVideo;
    final resolvedPhotoUrl = isVideoLink
        ? (MediaUrlHelper.deriveThumbnailUrl(rawUrl) ?? '')
        : rawUrl;
    final resolvedVideoUrl = isVideoLink ? rawUrl : null;

    final success = await ref
        .read(communityControllerProvider.notifier)
        .submitDarshanPhoto(
          destination: _locationController.text.trim(),
          photoUrl: resolvedPhotoUrl,
          caption: _captionController.text.trim(),
          mediaType: 'reel',
          videoUrl: resolvedVideoUrl,
          darshanTip: _darshanTipController.text.trim().isNotEmpty
              ? _darshanTipController.text.trim()
              : null,
          authorName: authorName,
        );

    setState(() => _isUploading = false);

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Published to Yatra Moments!'),
          backgroundColor: AppColors.peacockTeal,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawUrl = _photoUrlController.text.trim();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Share Yatra Moment'),
        backgroundColor: Colors.white,
        elevation: 0.5,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Platform Selector: Instagram, YouTube, Snapchat
              const Text(
                'Post From',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Row(
                children: _platforms.map((platform) {
                  final isSelected = _selectedPlatform == platform;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: platform == _platforms.last ? 0 : 8,
                      ),
                      child: ChoiceChip(
                        label: Center(child: Text(platform)),
                        selected: isSelected,
                        selectedColor: AppColors.saffronPrimary,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : AppColors.darkSlate,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (val) {
                          if (val) {
                            setState(() => _selectedPlatform = platform);
                          }
                        },
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),

              // Typed Location
              const Text(
                'Location',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _locationController,
                decoration: InputDecoration(
                  hintText: 'e.g., Ambaji, Mount Abu, Varanasi...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(
                    Icons.place_rounded,
                    color: AppColors.peacockTeal,
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter a location';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // Link Input (empty by default)
              Text(
                '$_selectedPlatform Link (Photo / Video URL)',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _photoUrlController,
                decoration: InputDecoration(
                  hintText: 'Paste $_selectedPlatform link (https://...)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.link_rounded),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please paste a link';
                  }
                  if (!val.trim().startsWith('http://') &&
                      !val.trim().startsWith('https://')) {
                    return 'URL must start with http:// or https://';
                  }
                  return null;
                },
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 18),

              // Live Media Preview
              if (rawUrl.isNotEmpty) ...[
                const Text(
                  'Media Preview',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 180,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Builder(
                    builder: (context) {
                      final kind =
                          MediaUrlHelper.classify(rawUrl, preferVideo: true);
                      final thumbUrl =
                          MediaUrlHelper.deriveThumbnailUrl(rawUrl);
                      if (kind == MediaUrlKind.image || thumbUrl != null) {
                        return Image.network(
                          thumbUrl ?? rawUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          errorBuilder: (_, _, _) => const Center(
                            child: Text('Unable to load preview'),
                          ),
                        );
                      }
                      return Container(
                        width: double.infinity,
                        height: double.infinity,
                        color: AppColors.darkSlate,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.ondemand_video_rounded,
                              color: AppColors.saffronPrimary,
                              size: 40,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$_selectedPlatform Link Ready',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              rawUrl,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),
              ],

              // Caption / Title
              const Text(
                'Caption / Title',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _captionController,
                decoration: InputDecoration(
                  hintText: 'e.g., Morning Aarti at Ambaji Temple',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.title_rounded),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter a caption';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // Darshan Context / Helpful Tip
              const Text(
                'Darshan Context / Helpful Tip (Optional)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _darshanTipController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText:
                      'e.g., Best time to visit, parking tip, or darshan guidance...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Submit Button
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isUploading ? null : _submitPost,
                  icon: _isUploading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                    _isUploading ? 'Publishing...' : 'Publish to Yatra Moments',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.saffronPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
