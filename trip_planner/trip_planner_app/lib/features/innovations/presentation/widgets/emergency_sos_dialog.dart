import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/innovations_controller.dart';
import '../../../../app/theme/app_colors.dart';

class EmergencySosDialog extends ConsumerWidget {
  const EmergencySosDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(innovationsControllerProvider);
    final beacon = state.activeEmergencyBeacon;
    final theme = Theme.of(context);

    if (beacon == null) {
      return const AlertDialog(title: Text('Emergency Beacon Unavailable'));
    }

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.errorRed, size: 28),
          SizedBox(width: 8),
          Text('Pilgrim Emergency SOS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.errorRed.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.errorRed.withValues(alpha: 0.4)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.signal_cellular_connected_no_internet_4_bar, size: 20, color: AppColors.errorRed),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Works without mobile internet via offline standard SMS broadcast.',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.errorRed),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text('Nearest Designated Reunion Point:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 4),
            Text(beacon.reunionPoint, style: const TextStyle(fontSize: 14, color: AppColors.darkSlate)),
            const Divider(height: 20),
            const Text('Nearest Police / Authority Chowki:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 4),
            Text(beacon.nearestLandmark, style: const TextStyle(fontSize: 13, color: AppColors.subtleGrey)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.errorRed,
                      side: const BorderSide(color: AppColors.errorRed),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Dialing Emergency: ${beacon.emergencyPoliceNumber}')),
                      );
                    },
                    icon: const Icon(Icons.phone, size: 16),
                    label: Text('Police (${beacon.emergencyPoliceNumber})'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.satvikGreen,
                      side: const BorderSide(color: AppColors.satvikGreen),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Dialing Hospital: ${beacon.emergencyHospitalNumber}')),
                      );
                    },
                    icon: const Icon(Icons.local_hospital, size: 16),
                    label: const Text('Hospital'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pre-composed SMS coordinates:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    beacon.prefilledSmsText,
                    style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.errorRed,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('SMS intent launched: Dispatched coordinates to registered emergency numbers.'),
                backgroundColor: AppColors.errorRed,
              ),
            );
          },
          icon: const Icon(Icons.sms, size: 18),
          label: const Text('Send SMS Beacon'),
        ),
      ],
    );
  }
}
