import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/community_controller.dart';

class StoryComposerScreen extends ConsumerStatefulWidget {
  final String? initialDestination;
  final String? initialCategory;

  const StoryComposerScreen({
    super.key,
    this.initialDestination,
    this.initialCategory,
  });

  @override
  ConsumerState<StoryComposerScreen> createState() => _StoryComposerScreenState();
}

class _StoryComposerScreenState extends ConsumerState<StoryComposerScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final TextEditingController _photoUrlController;
  late final TextEditingController _photoCaptionController;

  late String _selectedDestination;
  late String _selectedCategory;
  int _selectedRating = 5;
  bool _isSubmitting = false;

  final List<String> _destinations = [
    'Mount Abu',
    'Ambaji',
    'Varanasi',
    'Somnath',
    'Dwarka',
    'Rishikesh',
    'Amritsar',
    'Tirupati',
    'Madurai',
    'Puri Jagannath',
  ];

  final Map<String, String> _categories = {
    'story': '📖 Pilgrimage Yatra Story',
    'darshan_tip': '💡 Darshan / Aarti Tip',
    'elder_guidance': '🧓 Elder / Mobility Guidance',
    'ritual_review': '🪔 Ritual & Temple Review',
  };

  @override
  void initState() {
    super.initState();
    _selectedDestination = widget.initialDestination ?? 'Ambaji';
    _selectedCategory = widget.initialCategory ?? 'story';
    _titleController = TextEditingController();
    _contentController = TextEditingController();
    _photoUrlController = TextEditingController();
    _photoCaptionController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _photoUrlController.dispose();
    _photoCaptionController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final user = ref.read(currentUserProvider);
    final authorName = user?.fullName?.isNotEmpty == true
        ? user!.fullName!
        : (user?.email?.split('@').first ?? 'Devotee Yatri');
    final authorCity = user?.homeCity ?? 'Gujarat / Rajasthan';

    final success = await ref
        .read(communityControllerProvider.notifier)
        .submitStory(
          title: _titleController.text.trim(),
          destination: _selectedDestination,
          category: _selectedCategory,
          content: _contentController.text.trim(),
          rating: _selectedRating,
          photoUrl: _photoUrlController.text.trim().isNotEmpty
              ? _photoUrlController.text.trim()
              : null,
          photoCaption: _photoCaptionController.text.trim().isNotEmpty
              ? _photoCaptionController.text.trim()
              : null,
          authorName: authorName,
          authorCity: authorCity,
        );

    setState(() => _isSubmitting = false);

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🎉 Your sacred experience was shared with fellow yatris!'),
          backgroundColor: AppColors.satvikGreen,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Share Yatra Story / Review'),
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
              // Sacred Guidance Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.saffronPrimary.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.saffronPrimary.withAlpha(50)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.volunteer_activism_rounded, color: AppColors.saffronPrimary),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Your insights guide thousands of devotees, senior pilgrims, and families planning their pilgrimage.',
                        style: TextStyle(fontSize: 13, color: AppColors.darkSlate, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Destination Selector
              const Text('Target Destination / Sacred Circuit',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedDestination,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.place_rounded, color: AppColors.saffronPrimary),
                ),
                items: _destinations
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedDestination = val);
                },
              ),
              const SizedBox(height: 18),

              // Category Selector
              const Text('Experience Category',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.category_rounded, color: AppColors.peacockTeal),
                ),
                items: _categories.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedCategory = val);
                },
              ),
              const SizedBox(height: 18),

              // Rating Stars
              const Text('Pilgrimage & Darshan Rating',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              Row(
                children: List.generate(5, (index) {
                  final starIndex = index + 1;
                  return IconButton(
                    iconSize: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    icon: Icon(
                      starIndex <= _selectedRating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: AppColors.marigoldSecondary,
                    ),
                    onPressed: () => setState(() => _selectedRating = starIndex),
                  );
                }),
              ),
              const SizedBox(height: 18),

              // Title Field
              const Text('Title / Headline',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  hintText: 'e.g., Morning Aarti experience with elderly mother',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.title_rounded),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Please enter a title';
                  if (val.trim().length < 5) return 'Title must be at least 5 characters';
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // Detailed Content
              const Text('Share Your Experience & Practical Tips',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _contentController,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText:
                      'Describe queue wait times, accessibility steps, doli options, satvik food, dress code, or best time for darshan...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Please share your experience';
                  if (val.trim().length < 20) return 'Please write at least 20 characters';
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // Optional Photo URL
              const Text('Darshan Photo URL (Optional)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _photoUrlController,
                decoration: InputDecoration(
                  hintText: 'https://example.com/sacred_darshan.jpg',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.image_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _photoCaptionController,
                decoration: InputDecoration(
                  hintText: 'Photo Caption (e.g., Sanctum gopuram at dawn)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.short_text_rounded),
                ),
              ),
              const SizedBox(height: 28),

              // Submit Button
              ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submitForm,
                icon: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.send_rounded, color: Colors.white),
                label: Text(
                  _isSubmitting ? 'Publishing Story...' : 'Publish Yatra Story',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.saffronPrimary,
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
