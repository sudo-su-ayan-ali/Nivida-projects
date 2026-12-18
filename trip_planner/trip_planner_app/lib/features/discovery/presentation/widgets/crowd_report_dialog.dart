import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../merchant/data/repositories/merchant_repository_impl.dart';
import '../../domain/models/attraction_model.dart';

class CrowdReportDialog extends ConsumerStatefulWidget {
  final AttractionModel attraction;

  const CrowdReportDialog({super.key, required this.attraction});

  @override
  ConsumerState<CrowdReportDialog> createState() => _CrowdReportDialogState();
}

class _CrowdReportDialogState extends ConsumerState<CrowdReportDialog> {
  double _waitTimeMinutes = 20;
  String _crowdDensity = 'moderate';
  bool _isSubmitting = false;

  Future<void> _submitReport() async {
    setState(() => _isSubmitting = true);
    final repo = ref.read(merchantRepositoryProvider);

    try {
      final success = await repo.submitCrowdReport(
        attractionId: widget.attraction.id,
        waitTimeMinutes: _waitTimeMinutes.toInt(),
        crowdDensity: _crowdDensity,
        latitude: widget.attraction.latitude,
        longitude: widget.attraction.longitude,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? 'Thank you! Live crowd status updated for fellow yatris.'
                  : 'Unable to submit report. Please ensure you are near the temple.',
            ),
            backgroundColor:
                success ? AppColors.satvikGreen : AppColors.errorRed,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit report: $e'),
            backgroundColor: AppColors.errorRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.people_alt_rounded,
              color: AppColors.saffronPrimary, size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Report Live Crowd',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.attraction.nameEn,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 16),

            // Estimated Wait Time Slider
            Text(
              'Darshan Queue Wait Time: ${_waitTimeMinutes.toInt()} mins',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            Slider(
              value: _waitTimeMinutes,
              min: 5,
              max: 120,
              divisions: 23,
              label: '${_waitTimeMinutes.toInt()}m',
              activeColor: AppColors.saffronPrimary,
              onChanged: (val) => setState(() => _waitTimeMinutes = val),
            ),
            const SizedBox(height: 16),

            // Crowd Density Options
            const Text(
              'Current Temple Crowd Density:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildDensityOption('low', 'Low', Icons.sentiment_satisfied),
                const SizedBox(width: 6),
                _buildDensityOption('moderate', 'Moderate', Icons.sentiment_neutral),
                const SizedBox(width: 6),
                _buildDensityOption('heavy', 'Heavy', Icons.sentiment_dissatisfied),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.saffronPrimary,
            foregroundColor: Colors.white,
          ),
          onPressed: _isSubmitting ? null : _submitReport,
          child: Text(_isSubmitting ? 'Submitting...' : 'Submit Report'),
        ),
      ],
    );
  }

  Widget _buildDensityOption(String key, String label, IconData icon) {
    final isSelected = _crowdDensity == key;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _crowdDensity = key),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.saffronPrimary : AppColors.templeStoneSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppColors.saffronPrimary : AppColors.stoneBorder,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? Colors.white : AppColors.darkSlate,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : AppColors.darkSlate,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
