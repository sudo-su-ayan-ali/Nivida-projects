import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/theme/app_colors.dart';

enum CameraCaptureMode { photo, video }

class SacredCameraScreen extends StatefulWidget {
  final String? initialDestination;
  final CameraCaptureMode initialMode;

  const SacredCameraScreen({
    super.key,
    this.initialDestination,
    this.initialMode = CameraCaptureMode.video,
  });

  @override
  State<SacredCameraScreen> createState() => _SacredCameraScreenState();
}

class _SacredCameraScreenState extends State<SacredCameraScreen>
    with SingleTickerProviderStateMixin {
  late CameraCaptureMode _captureMode;
  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  bool _isFlashOn = false;
  bool _isFrontCamera = false;
  late final AnimationController _pulseController;
  final ImagePicker _picker = ImagePicker();

  // Curated gallery presets that yatris can quickly pick from their device gallery
  final List<Map<String, String>> _deviceGalleryMedia = [
    {
      'title': 'Ambaji Gabbar Hill Sunset & Aarti',
      'url':
          'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=800&q=80',
      'dest': 'Ambaji',
      'type': 'reel',
      'audio': 'Ambaji Temple Shankhnaad & Mangla Aarti (Official Audio)',
      'duration': '0:28',
    },
    {
      'title': 'Dilwara Intricate Marble Pillars',
      'url':
          'https://images.unsplash.com/photo-1590050752117-238cb0fb12b1?auto=format&fit=crop&w=800&q=80',
      'dest': 'Mount Abu',
      'type': 'snap',
      'audio': 'Serene Flute Raga Bhairavi',
      'duration': '0:15',
    },
    {
      'title': 'Ganga Maha Aarti Brass Lamps at Ghat',
      'url':
          'https://images.unsplash.com/photo-1561361513-2d000a50f0dc?auto=format&fit=crop&w=800&q=80',
      'dest': 'Varanasi',
      'type': 'reel',
      'audio': 'Har Har Gange • Shiv Stuti',
      'duration': '0:34',
    },
    {
      'title': 'Somnath Sea Waves & Evening Shikhara',
      'url':
          'https://images.unsplash.com/photo-1598890777032-bde835ba27c2?auto=format&fit=crop&w=800&q=80',
      'dest': 'Somnath',
      'type': 'snap',
      'audio': 'Om Namah Shivaya Soundscape',
      'duration': '0:18',
    },
    {
      'title': 'Golden Temple Sacred Amrit Sarovar Reflections',
      'url':
          'https://images.unsplash.com/photo-1609342122563-a43ac8917a3a?auto=format&fit=crop&w=800&q=80',
      'dest': 'Amritsar',
      'type': 'reel',
      'audio': 'Gurbani Kirtan Live (Harmandir Sahib)',
      'duration': '0:45',
    },
    {
      'title': 'Dwarkadhish 52-Gaj Dhwaj Flying High',
      'url':
          'https://images.unsplash.com/photo-1582510003544-4d00b7f74220?auto=format&fit=crop&w=800&q=80',
      'dest': 'Dwarka',
      'type': 'snap',
      'audio': 'Shri Krishna Sharanam Mamah',
      'duration': '0:22',
    },
  ];

  @override
  void initState() {
    super.initState();
    _captureMode = widget.initialMode;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _startRecording() {
    setState(() {
      _isRecording = true;
      _recordSeconds = 0;
    });

    _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _recordSeconds++;
      });
      // Auto-stop at 60s max reel limit
      if (_recordSeconds >= 60) {
        _stopRecordingAndProceed();
      }
    });
  }

  void _stopRecordingAndProceed() {
    _recordTimer?.cancel();
    setState(() => _isRecording = false);

    // Return captured video artifact
    final captured = {
      'url':
          'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=800&q=80',
      'title': 'Live Recorded Sacred Moment (${_formatTime(_recordSeconds)})',
      'mediaType': 'reel',
      'destination': widget.initialDestination ?? 'Ambaji',
      'audio': 'Temple Shankhnaad & Live Devotional Chants',
      'source': 'camera_recorded',
    };

    Navigator.pop(context, captured);
  }

  Future<void> _captureWithDeviceHardwareCamera() async {
    try {
      if (_captureMode == CameraCaptureMode.video) {
        final XFile? video = await _picker.pickVideo(
          source: ImageSource.camera,
          maxDuration: const Duration(seconds: 60),
          preferredCameraDevice: _isFrontCamera ? CameraDevice.front : CameraDevice.rear,
        );
        if (video != null && mounted) {
          Navigator.pop(context, {
            'url': video.path,
            'title': 'Live Recorded Reel at ${widget.initialDestination ?? "Sacred Shrine"}',
            'mediaType': 'reel',
            'destination': widget.initialDestination ?? 'Ambaji',
            'audio': 'Live Camera Devotional Sound',
            'source': 'hardware_camera_video',
          });
        }
      } else {
        final XFile? image = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
          preferredCameraDevice: _isFrontCamera ? CameraDevice.front : CameraDevice.rear,
        );
        if (image != null && mounted) {
          Navigator.pop(context, {
            'url': image.path,
            'title': 'Sacred Darshan Photo at ${widget.initialDestination ?? "Temple"}',
            'mediaType': 'photo',
            'destination': widget.initialDestination ?? 'Mount Abu',
            'audio': 'Temple Bells & Peace Chants',
            'source': 'hardware_camera_photo',
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hardware camera notice: ${e.toString()}'),
            backgroundColor: AppColors.saffronPrimary,
          ),
        );
      }
    }
  }

  Future<void> _pickFromDeviceGallery() async {
    try {
      if (_captureMode == CameraCaptureMode.video) {
        final XFile? video = await _picker.pickVideo(
          source: ImageSource.gallery,
          maxDuration: const Duration(seconds: 60),
        );
        if (video != null && mounted) {
          Navigator.pop(context, {
            'url': video.path,
            'title': 'Sacred Video from Device Gallery',
            'mediaType': 'reel',
            'destination': widget.initialDestination ?? 'Ambaji',
            'audio': 'Devotional Audio',
            'source': 'device_hardware_gallery',
          });
        }
      } else {
        final XFile? image = await _picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 85,
        );
        if (image != null && mounted) {
          Navigator.pop(context, {
            'url': image.path,
            'title': 'Sacred Photo from Device Gallery',
            'mediaType': 'photo',
            'destination': widget.initialDestination ?? 'Mount Abu',
            'audio': 'Temple Chants',
            'source': 'device_hardware_gallery',
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gallery notice: ${e.toString()}'),
            backgroundColor: AppColors.saffronPrimary,
          ),
        );
      }
    }
  }

  void _openGalleryPicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(ctx).size.height * 0.70,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Sheet Handle & Header
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.photo_library_rounded, color: AppColors.peacockTeal),
                    const SizedBox(width: 8),
                    const Text(
                      'Select from Device Gallery / Captures',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Gallery grid
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.8,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: _deviceGalleryMedia.length,
                  itemBuilder: (c, idx) {
                    final item = _deviceGalleryMedia[idx];
                    final isVideo = item['type'] == 'reel';

                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.pop(ctx); // close bottom sheet
                        // Return selected gallery video/photo
                        Navigator.pop(context, {
                          'url': item['url'],
                          'title': item['title'],
                          'mediaType': item['type'],
                          'destination': item['dest'],
                          'audio': item['audio'],
                          'source': 'device_gallery',
                        });
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(20),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              item['url']!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(color: Colors.grey.shade800),
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withAlpha(200),
                                  ],
                                ),
                              ),
                            ),
                            // Type & duration pill
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isVideo ? Colors.redAccent : AppColors.peacockTeal,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      isVideo ? Icons.play_arrow_rounded : Icons.camera_alt_rounded,
                                      size: 11,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      isVideo ? item['duration'] ?? 'VIDEO' : 'SNAP',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // Title & Destination
                            Positioned(
                              bottom: 8,
                              left: 8,
                              right: 8,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['dest']!,
                                    style: const TextStyle(
                                      color: AppColors.marigoldSecondary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item['title']!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Live Camera Viewfinder Simulation
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFF151515),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Atmospheric temple preview background
                  Opacity(
                    opacity: 0.65,
                    child: Image.network(
                      _captureMode == CameraCaptureMode.video
                          ? 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=1200&q=80'
                          : 'https://images.unsplash.com/photo-1590050752117-238cb0fb12b1?auto=format&fit=crop&w=1200&q=80',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(color: const Color(0xFF111111)),
                    ),
                  ),

                  // Camera grid lines (Rule of Thirds)
                  CustomPaint(
                    painter: _CameraGridPainter(),
                  ),

                  // Sacred Pilgrimage Focus Reticle Center
                  Center(
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: _isRecording ? Colors.redAccent : Colors.white54,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Icon(
                          _isRecording
                              ? Icons.fiber_manual_record_rounded
                              : Icons.center_focus_weak_rounded,
                          color: _isRecording ? Colors.redAccent : Colors.white70,
                          size: 36,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. Top Camera Control Bar
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  // Close button
                  CircleAvatar(
                    backgroundColor: Colors.black45,
                    child: IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const Spacer(),

                  // Recording Duration Timer (if active)
                  if (_isRecording)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          FadeTransition(
                            opacity: _pulseController,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatTime(_recordSeconds),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.temple_hindu_rounded, size: 14, color: AppColors.marigoldSecondary),
                          const SizedBox(width: 6),
                          Text(
                            widget.initialDestination ?? 'Pilgrimage Circuit',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  const Spacer(),

                  // Flash Toggle
                  CircleAvatar(
                    backgroundColor: Colors.black45,
                    child: IconButton(
                      icon: Icon(
                        _isFlashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                        color: _isFlashOn ? Colors.amberAccent : Colors.white,
                        size: 20,
                      ),
                      onPressed: () {
                        setState(() => _isFlashOn = !_isFlashOn);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(_isFlashOn ? 'Camera flash / torch enabled for capture' : 'Camera flash off'),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Front / Back flip camera
                  CircleAvatar(
                    backgroundColor: Colors.black45,
                    child: IconButton(
                      icon: const Icon(Icons.flip_camera_ios_rounded, color: Colors.white, size: 20),
                      onPressed: () {
                        setState(() => _isFrontCamera = !_isFrontCamera);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(_isFrontCamera ? 'Switched to front selfie camera' : 'Switched to rear sacred camera'),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // 3. Bottom Controls & Capture Action Desk
            Positioned(
              bottom: 24,
              left: 20,
              right: 20,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Mode Selector Chips (VIDEO / REEL vs PHOTO / SNAP)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildModeTab('🎬 REEL / VIDEO', CameraCaptureMode.video),
                        _buildModeTab('📸 PHOTO / SNAP', CameraCaptureMode.photo),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Shutter Row: Gallery Picker | Main Shutter Button | Filters
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Gallery Selection Button
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: _pickFromDeviceGallery,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white, width: 2),
                                image: const DecorationImage(
                                  image: NetworkImage(
                                    'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=200&q=80',
                                  ),
                                  fit: BoxFit.cover,
                                ),
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.black38,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(Icons.photo_library_rounded, color: Colors.white, size: 22),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Gallery',
                            style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),

                      // Main Capture / Record Shutter Button (Hardware Camera Trigger)
                      GestureDetector(
                        onTap: _captureWithDeviceHardwareCamera,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: 82,
                          height: 82,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _captureMode == CameraCaptureMode.video ? Colors.redAccent : Colors.white,
                              width: 4,
                            ),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _captureMode == CameraCaptureMode.video
                                  ? Colors.redAccent
                                  : Colors.white,
                            ),
                            child: Icon(
                              _captureMode == CameraCaptureMode.video
                                  ? Icons.videocam_rounded
                                  : Icons.camera_alt_rounded,
                              color: _captureMode == CameraCaptureMode.video
                                  ? Colors.white
                                  : Colors.black87,
                              size: 34,
                            ),
                          ),
                        ),
                      ),

                      // Audio / Sacred Chants Preset Picker
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: Colors.black54,
                            child: IconButton(
                              icon: const Icon(Icons.music_note_rounded, color: AppColors.marigoldSecondary, size: 24),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Temple Shankhnaad & Aarti audio preset active'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Audio',
                            style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeTab(String label, CameraCaptureMode mode) {
    final isSelected = _captureMode == mode;
    return GestureDetector(
      onTap: () {
        if (_isRecording) return;
        setState(() => _captureMode = mode);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _CameraGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withAlpha(35)
      ..strokeWidth = 1.0;

    // Vertical third lines
    canvas.drawLine(Offset(size.width / 3, 0), Offset(size.width / 3, size.height), paint);
    canvas.drawLine(Offset(size.width * 2 / 3, 0), Offset(size.width * 2 / 3, size.height), paint);

    // Horizontal third lines
    canvas.drawLine(Offset(0, size.height / 3), Offset(size.width, size.height / 3), paint);
    canvas.drawLine(Offset(0, size.height * 2 / 3), Offset(size.width, size.height * 2 / 3), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
