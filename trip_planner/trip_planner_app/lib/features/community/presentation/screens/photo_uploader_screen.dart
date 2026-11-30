import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/community_controller.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/community_controller.dart';
import 'sacred_camera_screen.dart';

class PhotoUploaderScreen extends ConsumerStatefulWidget {
  final String? initialDestination;
  final String? initialMediaType;

  const PhotoUploaderScreen({
    super.key,
    this.initialDestination,
    this.initialMediaType,
  });

  @override
  ConsumerState<PhotoUploaderScreen> createState() => _PhotoUploaderScreenState();
}

class _PhotoUploaderScreenState extends ConsumerState<PhotoUploaderScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _photoUrlController;
  late final TextEditingController _captionController;
  late final TextEditingController _darshanTipController;
  late final TextEditingController _audioTitleController;
  final ImagePicker _picker = ImagePicker();

  late String _selectedDestination;
  late String _selectedMediaType;
  bool _isUploading = false;

  final List<String> _destinations = [
    'Ambaji',
    'Mount Abu',
    'Varanasi',
    'Somnath',
    'Dwarka',
    'Rishikesh',
    'Amritsar',
    'Tirupati',
    'Madurai',
    'Puri Jagannath',
  ];

  // Curated pilgrimage photo & video captures that yatris can pick immediately
  final List<Map<String, String>> _sampleDarshanMoments = [
    {
      'title': 'Ambaji Temple Mangla Aarti & Shankhnaad',
      'url': 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=800&q=80',
      'dest': 'Ambaji',
      'type': 'reel',
      'audio': 'Ambaji Temple Shankhnaad & Mangla Aarti (Official Audio)',
    },
    {
      'title': 'Dilwara Jain Temple Carved Marble',
      'url': 'https://images.unsplash.com/photo-1590050752117-238cb0fb12b1?auto=format&fit=crop&w=800&q=80',
      'dest': 'Mount Abu',
      'type': 'snap',
      'audio': 'Serene Flute Raga Bhairavi',
    },
    {
      'title': 'Ganga Maha Aarti Ghat at Sunset',
      'url': 'https://images.unsplash.com/photo-1561361513-2d000a50f0dc?auto=format&fit=crop&w=800&q=80',
      'dest': 'Varanasi',
      'type': 'reel',
      'audio': 'Har Har Gange • Shiv Stuti',
    },
    {
      'title': 'Somnath Sea-Facing Temple Shikhara',
      'url': 'https://images.unsplash.com/photo-1598890777032-bde835ba27c2?auto=format&fit=crop&w=800&q=80',
      'dest': 'Somnath',
      'type': 'snap',
      'audio': 'Om Namah Shivaya Soundscape',
    },
    {
      'title': 'Golden Temple Amrit Sarovar Reflections',
      'url': 'https://images.unsplash.com/photo-1609342122563-a43ac8917a3a?auto=format&fit=crop&w=800&q=80',
      'dest': 'Amritsar',
      'type': 'reel',
      'audio': 'Gurbani Kirtan Live',
    },
  ];

  @override
  void initState() {
    super.initState();
    _selectedDestination = widget.initialDestination ?? 'Ambaji';
    _selectedMediaType = widget.initialMediaType ?? 'reel';
    final initialSample = _sampleDarshanMoments.first;
    _photoUrlController = TextEditingController(text: initialSample['url']);
    _captionController = TextEditingController(text: initialSample['title']);
    _audioTitleController = TextEditingController(text: initialSample['audio']);
    _darshanTipController = TextEditingController();
  }

  @override
  void dispose() {
    _photoUrlController.dispose();
    _captionController.dispose();
    _audioTitleController.dispose();
    _darshanTipController.dispose();
    super.dispose();
  }

  Future<void> _pickWithNativeImagePicker({
    required ImageSource source,
    required bool isVideo,
  }) async {
    try {
      if (isVideo) {
        final XFile? video = await _picker.pickVideo(
          source: source,
          maxDuration: const Duration(seconds: 60),
        );
        if (video != null && mounted) {
          setState(() {
            _photoUrlController.text = video.path;
            _selectedMediaType = 'reel';
            if (_captionController.text.isEmpty) {
              _captionController.text = 'Devotional Video at $_selectedDestination';
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🎬 Video loaded from ${source == ImageSource.camera ? "Hardware Camera" : "Gallery"}!'),
              backgroundColor: AppColors.satvikGreen,
            ),
          );
        }
      } else {
        final XFile? image = await _picker.pickImage(
          source: source,
          imageQuality: 85,
        );
        if (image != null && mounted) {
          setState(() {
            _photoUrlController.text = image.path;
            _selectedMediaType = 'photo';
            if (_captionController.text.isEmpty) {
              _captionController.text = 'Sacred Darshan Moment at $_selectedDestination';
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('📸 Photo loaded from ${source == ImageSource.camera ? "Hardware Camera" : "Gallery"}!'),
              backgroundColor: AppColors.satvikGreen,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Camera/Picker access notice: ${e.toString()}'),
            backgroundColor: AppColors.saffronPrimary,
          ),
        );
      }
    }
  }

  Future<void> _openCamera({required CameraCaptureMode mode}) async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (ctx) => SacredCameraScreen(
          initialDestination: _selectedDestination,
          initialMode: mode,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        if (result['url'] != null) _photoUrlController.text = result['url'] as String;
        if (result['title'] != null) _captionController.text = result['title'] as String;
        if (result['mediaType'] != null) _selectedMediaType = result['mediaType'] as String;
        if (result['destination'] != null) _selectedDestination = result['destination'] as String;
        if (result['audio'] != null) _audioTitleController.text = result['audio'] as String;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['source'] == 'camera_recorded'
                ? '🎬 Video recording ready for preview & publication!'
                : result['source'] == 'camera_photo'
                    ? '📸 Photo captured successfully!'
                    : 'Selected from gallery successfully!',
          ),
          backgroundColor: AppColors.satvikGreen,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _submitPhoto() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isUploading = true);

    final user = ref.read(currentUserProvider);
    final authorName = user?.fullName?.isNotEmpty == true
        ? user!.fullName!
        : (user?.email?.split('@').first ?? 'Devotee Yatri');

    final success = await ref
        .read(communityControllerProvider.notifier)
        .submitDarshanPhoto(
          destination: _selectedDestination,
          photoUrl: _photoUrlController.text.trim(),
          caption: _captionController.text.trim(),
          mediaType: _selectedMediaType,
          reelAudioTitle: _audioTitleController.text.trim().isNotEmpty
              ? _audioTitleController.text.trim()
              : null,
          darshanTip: _darshanTipController.text.trim().isNotEmpty
              ? _darshanTipController.text.trim()
              : null,
          authorName: authorName,
        );

    setState(() => _isUploading = false);

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _selectedMediaType == 'reel'
                ? '🎬 Sacred Yatra Reel published to Explore & Community feed!'
                : '📸 Sacred darshan photo published to Explore & Community feed!',
          ),
          backgroundColor: AppColors.peacockTeal,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Capture & Upload Sacred Moments'),
        backgroundColor: Colors.white,
        elevation: 0.5,
        actions: [
          IconButton(
            tooltip: 'Open Live Camera',
            icon: const Icon(Icons.videocam_rounded, color: Colors.redAccent, size: 28),
            onPressed: () => _openCamera(mode: CameraCaptureMode.video),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Direct Camera & Gallery Action Cards (Hero Actions)
              Row(
                children: [
                  // Record Video / Reel Card
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickWithNativeImagePicker(
                        source: ImageSource.camera,
                        isVideo: true,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF416C), Color(0xFFFF4B2B)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.redAccent.withAlpha(50),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.videocam_rounded, color: Colors.white, size: 32),
                            SizedBox(height: 8),
                            Text(
                              'Record Real Video / Reel',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Hardware Camera',
                              style: TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Snap Photo Card
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickWithNativeImagePicker(
                        source: ImageSource.camera,
                        isVideo: false,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.peacockTeal, Color(0xFF00796B)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.peacockTeal.withAlpha(50),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.camera_alt_rounded, color: Colors.white, size: 32),
                            SizedBox(height: 8),
                            Text(
                              'Snap Real Photo',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Hardware Camera',
                              style: TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Secondary Quick Action Row: Choose From Device Gallery vs In-App Viewfinder
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: AppColors.peacockTeal),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => _pickWithNativeImagePicker(
                        source: ImageSource.gallery,
                        isVideo: _selectedMediaType == 'reel',
                      ),
                      icon: const Icon(Icons.photo_library_rounded, color: AppColors.peacockTeal, size: 18),
                      label: Text(
                        _selectedMediaType == 'reel'
                            ? 'Pick Device Video'
                            : 'Pick Device Photo',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.peacockTeal, fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: AppColors.saffronPrimary),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => _openCamera(
                        mode: _selectedMediaType == 'reel'
                            ? CameraCaptureMode.video
                            : CameraCaptureMode.photo,
                      ),
                      icon: const Icon(Icons.view_in_ar_rounded, color: AppColors.saffronPrimary, size: 18),
                      label: const Text(
                        'In-App Viewfinder',
                        style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.saffronPrimary, fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Sacred Photography Guidelines Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.peacockTeal.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.peacockTeal.withAlpha(50)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: AppColors.peacockTeal),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Shoot live in-app or choose from the sacred gallery below. Sacred reels & darshan snaps inspire millions of yatris across India!',
                        style: TextStyle(fontSize: 13, color: AppColors.darkSlate, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Media Type Selector (Reel / Snap / Photo)
              const Text('Format / Media Type',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      avatar: const Icon(Icons.play_circle_fill_rounded, size: 16),
                      label: const Text('🎬 Yatra Reel'),
                      selected: _selectedMediaType == 'reel',
                      selectedColor: Colors.redAccent,
                      labelStyle: TextStyle(
                        color: _selectedMediaType == 'reel' ? Colors.white : AppColors.darkSlate,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (val) {
                        if (val) setState(() => _selectedMediaType = 'reel');
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      avatar: const Icon(Icons.camera_alt_rounded, size: 16),
                      label: const Text('⚡ Sacred Snap'),
                      selected: _selectedMediaType == 'snap',
                      selectedColor: AppColors.peacockTeal,
                      labelStyle: TextStyle(
                        color: _selectedMediaType == 'snap' ? Colors.white : AppColors.darkSlate,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (val) {
                        if (val) setState(() => _selectedMediaType = 'snap');
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      avatar: const Icon(Icons.photo_library_rounded, size: 16),
                      label: const Text('📸 Photo'),
                      selected: _selectedMediaType == 'photo',
                      selectedColor: AppColors.saffronPrimary,
                      labelStyle: TextStyle(
                        color: _selectedMediaType == 'photo' ? Colors.white : AppColors.darkSlate,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (val) {
                        if (val) setState(() => _selectedMediaType = 'photo');
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Destination Selection
              const Text('Pilgrimage Destination / Shrine',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedDestination,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.place_rounded, color: AppColors.peacockTeal),
                ),
                items: _destinations
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedDestination = val);
                },
              ),
              const SizedBox(height: 18),

              // Quick Pick Sample Darshan Moments / Gallery Picker
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Select from Curated Pilgrimage Gallery:',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.subtleGrey),
                  ),
                  TextButton.icon(
                    onPressed: () => _openCamera(mode: CameraCaptureMode.video),
                    icon: const Icon(Icons.photo_library_outlined, size: 16),
                    label: const Text('Full Gallery', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 95,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _sampleDarshanMoments.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (ctx, index) {
                    final item = _sampleDarshanMoments[index];
                    final isSelected = _photoUrlController.text == item['url'];
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _photoUrlController.text = item['url']!;
                          _captionController.text = item['title']!;
                          _selectedDestination = item['dest']!;
                          _selectedMediaType = item['type']!;
                          _audioTitleController.text = item['audio']!;
                        });
                      },
                      child: Container(
                        width: 110,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.peacockTeal
                                : Colors.grey.shade300,
                            width: 2,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              item['url']!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.image, color: Colors.grey),
                              ),
                            ),
                            Container(
                              color: Colors.black38,
                              alignment: Alignment.bottomCenter,
                              padding: const EdgeInsets.all(4),
                              child: Text(
                                item['dest']!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Icon(
                                item['type'] == 'reel'
                                    ? Icons.play_circle_fill_rounded
                                    : Icons.camera_alt_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),

              // Live Image / Video Preview
              if (_photoUrlController.text.trim().isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Media Preview',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    TextButton.icon(
                      onPressed: () => _openCamera(
                        mode: _selectedMediaType == 'reel'
                            ? CameraCaptureMode.video
                            : CameraCaptureMode.photo,
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Retake / Reselect', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(15),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.network(
                        _photoUrlController.text.trim(),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder: (context, error, stackTrace) => const Center(
                          child: Text('Unable to load photo preview'),
                        ),
                      ),
                      if (_selectedMediaType == 'reel')
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 36),
                        ),
                      Positioned(
                        bottom: 8,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(160),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _selectedMediaType == 'reel'
                                    ? Icons.videocam_rounded
                                    : Icons.camera_alt_rounded,
                                color: Colors.white,
                                size: 12,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _selectedMediaType == 'reel' ? 'READY TO PUBLISH' : 'PHOTO READY',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],

              // Photo Caption
              const Text('Sacred Moment Caption / Title',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _captionController,
                decoration: InputDecoration(
                  hintText: 'e.g., Akhand Jyoti lamp at Gabbar Hill #AmbajiYatra',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.title_rounded),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Please enter a caption';
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // Background Audio / Bhajan Track
              const Text('Background Mantra / Audio Track (Optional)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _audioTitleController,
                decoration: InputDecoration(
                  hintText: 'e.g., Ambaji Temple Shankhnaad & Mangla Aarti',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.music_note_rounded),
                ),
              ),
              const SizedBox(height: 18),

              // Optional Darshan Tip
              const Text('Darshan Context / Helpful Tip (Optional)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _darshanTipController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'e.g., Captured right before 8 AM when the morning aarti concludes.',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 28),

              // Upload Button
              ElevatedButton.icon(
                onPressed: _isUploading ? null : _submitPhoto,
                icon: _isUploading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Icon(
                        _selectedMediaType == 'reel'
                            ? Icons.video_collection_rounded
                            : Icons.cloud_upload_rounded,
                        color: Colors.white,
                      ),
                label: Text(
                  _isUploading
                      ? 'Publishing...'
                      : _selectedMediaType == 'reel'
                          ? 'Publish Sacred Reel'
                          : _selectedMediaType == 'snap'
                              ? 'Publish Darshan Snap'
                              : 'Publish Darshan Photo',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _selectedMediaType == 'reel' ? Colors.redAccent : AppColors.peacockTeal,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
