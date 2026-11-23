import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/community_controller.dart';

class PhotoUploaderScreen extends ConsumerStatefulWidget {
  final String? initialDestination;

  const PhotoUploaderScreen({
    super.key,
    this.initialDestination,
  });

  @override
  ConsumerState<PhotoUploaderScreen> createState() => _PhotoUploaderScreenState();
}

class _PhotoUploaderScreenState extends ConsumerState<PhotoUploaderScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _photoUrlController;
  late final TextEditingController _captionController;
  late final TextEditingController _darshanTipController;

  late String _selectedDestination;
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

  // Curated pilgrimage photo samples that yatris can pick immediately
  final List<Map<String, String>> _sampleDarshanMoments = [
    {
      'title': 'Ambaji Temple Gopuram & Chhatra',
      'url': 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=800&q=80',
      'dest': 'Ambaji',
    },
    {
      'title': 'Dilwara Jain Temple Carved Marble',
      'url': 'https://images.unsplash.com/photo-1590050752117-238cb0fb12b1?auto=format&fit=crop&w=800&q=80',
      'dest': 'Mount Abu',
    },
    {
      'title': 'Ganga Aarti Ghat at Sunset',
      'url': 'https://images.unsplash.com/photo-1561361513-2d000a50f0dc?auto=format&fit=crop&w=800&q=80',
      'dest': 'Varanasi',
    },
    {
      'title': 'Somnath Sea-Facing Temple',
      'url': 'https://images.unsplash.com/photo-1598890777032-bde835ba27c2?auto=format&fit=crop&w=800&q=80',
      'dest': 'Somnath',
    },
  ];

  @override
  void initState() {
    super.initState();
    _selectedDestination = widget.initialDestination ?? 'Ambaji';
    _photoUrlController = TextEditingController(
      text: _sampleDarshanMoments.first['url'],
    );
    _captionController = TextEditingController(
      text: _sampleDarshanMoments.first['title'],
    );
    _darshanTipController = TextEditingController();
  }

  @override
  void dispose() {
    _photoUrlController.dispose();
    _captionController.dispose();
    _darshanTipController.dispose();
    super.dispose();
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
          darshanTip: _darshanTipController.text.trim().isNotEmpty
              ? _darshanTipController.text.trim()
              : null,
          authorName: authorName,
        );

    setState(() => _isUploading = false);

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('📸 Sacred darshan photo published to the community feed!'),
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
        title: const Text('Upload Sacred Darshan Photo'),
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
                    Icon(Icons.camera_alt_outlined, color: AppColors.peacockTeal),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Preserve shrine dignity: only share public courtyard, temple complex, mountain viewpoints, or prasadam photos. Respect photography restrictions in inner sanctums.',
                        style: TextStyle(fontSize: 13, color: AppColors.darkSlate, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Destination Selection
              const Text('Pilgrimage Destination',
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

              // Quick Pick Sample Darshan Moments
              const Text('Or Select from Sacred Circuit Captures:',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.subtleGrey)),
              const SizedBox(height: 8),
              SizedBox(
                height: 90,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _sampleDarshanMoments.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (ctx, index) {
                    final item = _sampleDarshanMoments[index];
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _photoUrlController.text = item['url']!;
                          _captionController.text = item['title']!;
                          _selectedDestination = item['dest']!;
                        });
                      },
                      child: Container(
                        width: 110,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _photoUrlController.text == item['url']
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
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),

              // Photo URL Input
              const Text('Photo Web / Cloud Storage URL',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _photoUrlController,
                decoration: InputDecoration(
                  hintText: 'https://...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.link_rounded),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Please provide an image URL';
                  if (!val.trim().startsWith('http://') && !val.trim().startsWith('https://')) {
                    return 'URL must start with http:// or https://';
                  }
                  return null;
                },
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 18),

              // Live Image Preview
              if (_photoUrlController.text.trim().isNotEmpty) ...[
                const Text('Preview',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                Container(
                  height: 180,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.network(
                    _photoUrlController.text.trim(),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Text('Unable to load photo preview from URL'),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
              ],

              // Photo Caption
              const Text('Sacred Moment Caption',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _captionController,
                decoration: InputDecoration(
                  hintText: 'e.g., Akhand Jyoti lamp at Gabbar Hill peak',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.title_rounded),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Please enter a caption';
                  return null;
                },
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
                  hintText: 'e.g., Captured before 8 AM when morning sunlight illuminates the shrine.',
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
                    : const Icon(Icons.cloud_upload_rounded, color: Colors.white),
                label: Text(
                  _isUploading ? 'Uploading...' : 'Publish Darshan Photo',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.peacockTeal,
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
